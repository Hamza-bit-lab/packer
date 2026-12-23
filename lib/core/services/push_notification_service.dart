import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../api/api_client.dart';
import '../api/device_token_repository.dart';
import 'deep_link_router.dart';

/// Must match the channel created on launch and the backend's channel_id.
const _androidChannelId = 'packer_notifications';

/// Must be top-level; runs in a separate isolate for background pushes.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundMessageHandler(RemoteMessage message) async {}

/// Registers this device for push and keeps its token synced with the backend.
class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  String? _lastRegisteredToken;
  StreamSubscription<String>? _tokenRefreshSub;

  final _localNotifications = FlutterLocalNotificationsPlugin();
  final _foregroundMessages = StreamController<RemoteMessage>.broadcast();

  /// Fires for pushes received while the app is in the foreground.
  Stream<RemoteMessage> get foregroundMessages => _foregroundMessages.stream;

  /// Shows pushes while the app is open; call once at startup.
  Future<void> listenForForegroundMessages() async {
    try {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          );

      if (Platform.isAndroid) {
        await _localNotifications.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          ),
          onDidReceiveNotificationResponse: (response) {
            _navigateFromPayload(response.payload);
          },
        );

        // Picks up a local-notification tap that launched the app.
        final launch = await _localNotifications
            .getNotificationAppLaunchDetails();
        if (launch?.didNotificationLaunchApp ?? false) {
          _navigateFromPayload(launch!.notificationResponse?.payload);
        }
      }

      FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    } catch (e) {
      debugPrint('Could not set up foreground notifications: $e');
    }
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    _foregroundMessages.add(message);

    // iOS already shows its own banner (see the presentation options above).
    if (!Platform.isAndroid) return;

    final title = message.notification?.title;
    final body = message.notification?.body;
    if (title == null && body == null) return;

    try {
      // Reusing the tag as id collapses repeated pushes into one notification.
      final key =
          message.notification?.android?.tag ??
          message.messageId ??
          DateTime.now().microsecondsSinceEpoch.toString();

      await _localNotifications.show(
        id: key.hashCode & 0x7fffffff,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _androidChannelId,
            'Packer notifications',
            channelDescription:
                'Messages, booking updates, and other Packer alerts.',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        payload: jsonEncode(message.data),
      );
    } catch (e) {
      debugPrint('Could not show foreground notification: $e');
    }
  }

  void _navigateFromPayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    try {
      DeepLinkRouter.instance.open(
        Map<String, dynamic>.from(jsonDecode(payload) as Map),
      );
    } catch (e) {
      debugPrint('Could not read notification payload: $e');
    }
  }

  /// Creates the high-importance Android channel; no-op on iOS.
  Future<void> createAndroidNotificationChannel() async {
    if (!Platform.isAndroid) return;

    try {
      const channel = AndroidNotificationChannel(
        _androidChannelId,
        'Packer notifications',
        description: 'Messages, booking updates, and other Packer alerts.',
        importance: Importance.high,
      );

      await FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
    } catch (e) {
      debugPrint('Could not create Android notification channel: $e');
    }
  }

  /// Handles taps on pushes from background/terminated; call after `runApp`.
  void listenForNotificationTaps() {
    FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);

    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) _handleTap(message);
    });
  }

  void _handleTap(RemoteMessage message) =>
      DeepLinkRouter.instance.open(message.data, key: message.messageId);

  Future<void> registerForCurrentUser(ApiClient client) async {
    // Best-effort: must never throw into the caller.
    if (const bool.fromEnvironment('SKIP_PUSH')) return; // dev/screenshot runs
    try {
      final messaging = FirebaseMessaging.instance;

      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      final token = await messaging.getToken();
      if (token == null) return;

      await _send(client, token);
      _lastRegisteredToken = token;

      // Keeps the backend token current when FCM rotates it. Replace any
      // listener left from an earlier login so they don't stack up.
      await _tokenRefreshSub?.cancel();
      _tokenRefreshSub = FirebaseMessaging.instance.onTokenRefresh.listen((
        newToken,
      ) {
        _send(client, newToken);
        _lastRegisteredToken = newToken;
      });
    } catch (e) {
      debugPrint('Could not register for push notifications: $e');
    }
  }

  Future<void> unregisterForCurrentUser(ApiClient client) async {
    // Best-effort: must never throw, logout has to succeed.
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    try {
      final token =
          _lastRegisteredToken ?? await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await DeviceTokenRepository(client).unregister(token);
      }
    } catch (e) {
      debugPrint('Could not unregister device token: $e');
    }
    _lastRegisteredToken = null;
  }

  Future<void> _send(ApiClient client, String token) async {
    try {
      await DeviceTokenRepository(
        client,
      ).register(token: token, platform: Platform.isIOS ? 'ios' : 'android');
    } catch (e) {
      debugPrint('Could not register device token: $e');
    }
  }
}
