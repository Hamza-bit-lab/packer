import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/bookings/screens/booking_detail_screen.dart';
import '../../features/chat/screens/chat_screen.dart';
import '../../features/feedback/screens/feature_requests_screen.dart';
import '../../features/goods/screens/good_detail_screen.dart';
import '../../features/profile/screens/id_verification_screen.dart';
import '../../features/profile/screens/my_reports_screen.dart';
import '../../features/trips/screens/trip_detail_screen.dart';
import '../api/good_repository.dart';
import '../api/profile_repository.dart';
import '../api/trip_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_toast.dart';

/// Used by [MaterialApp.navigatorKey]; lets deep links navigate from anywhere.
final navigatorKey = GlobalKey<NavigatorState>();

enum DeepLinkKind {
  booking,
  trip,
  good,
  chat,
  featureRequests,
  idVerification,
  myReports,
}

/// Where a notification should take the user. The same shape comes from a
/// push payload (string values) and from an in-app notification (numbers).
class DeepLinkTarget {
  const DeepLinkTarget(this.kind, [this.id]);

  final DeepLinkKind kind;
  final int? id;

  static int? _int(Object? value) =>
      value is int ? value : int.tryParse('${value ?? ''}');

  static DeepLinkTarget? fromData(Map<String, dynamic> data) {
    final type = '${data['type'] ?? ''}';
    final senderId = _int(data['sender_id']);
    final bookingId = _int(data['booking_id']);
    final tripId = _int(data['trip_id']);
    final goodId = _int(data['good_id']);

    if (type == 'new_message' && senderId != null) {
      return DeepLinkTarget(DeepLinkKind.chat, senderId);
    }
    if (bookingId != null)
      return DeepLinkTarget(DeepLinkKind.booking, bookingId);
    if (tripId != null) return DeepLinkTarget(DeepLinkKind.trip, tripId);
    if (goodId != null) return DeepLinkTarget(DeepLinkKind.good, goodId);
    if (type == 'feature_request_status' || type == 'feature_request_votes') {
      return const DeepLinkTarget(DeepLinkKind.featureRequests);
    }
    if (type == 'id_verification_reviewed' ||
        type == 'id_verification_submitted') {
      return const DeepLinkTarget(DeepLinkKind.idVerification);
    }
    if (type == 'report_resolved') {
      return const DeepLinkTarget(DeepLinkKind.myReports);
    }
    return null;
  }
}

class _Pending {
  _Pending(this.target, this.resetStack) : at = DateTime.now();

  final DeepLinkTarget target;
  final bool resetStack;
  final DateTime at;
}

/// One place that turns a notification tap into a screen.
///
/// - A tap that arrives before the signed-in app is on screen (cold start,
///   splash, still logging in) is held and opened as soon as the shell is
///   ready, so it is never lost.
/// - The same push can be reported twice by the platform; a message id is
///   only handled once.
/// - A held link expires after [_maxAge] and is cleared on logout, so a
///   stale tap never opens for the wrong account.
/// - The destination is loaded first, then the stack is reset to the shell
///   and the screen pushed on top: Back always lands on Home, and repeated
///   taps never pile screens up.
class DeepLinkRouter {
  DeepLinkRouter._();

  static final DeepLinkRouter instance = DeepLinkRouter._();

  static const _maxAge = Duration(seconds: 90);

  bool _ready = false;
  bool _busy = false;
  _Pending? _pending;
  String? _lastKey;

  /// Opens the screen for [data]. [key] (e.g. the push message id) makes the
  /// call idempotent. In-app taps pass [resetStack] false to keep the list
  /// they came from underneath.
  void open(Map<String, dynamic> data, {String? key, bool resetStack = true}) {
    final target = DeepLinkTarget.fromData(data);
    if (target == null) return;
    if (key != null) {
      if (key == _lastKey) return;
      _lastKey = key;
    }
    _pending = _Pending(target, resetStack);
    if (_ready) _flush();
  }

  /// The signed-in shell calls this when it appears and disappears.
  void setReady(bool ready) {
    _ready = ready;
    if (ready) _flush();
  }

  /// Drops anything waiting (on logout).
  void clear() => _pending = null;

  Future<void> _flush() async {
    if (_busy) return;
    final pending = _pending;
    if (pending == null) return;
    _pending = null;
    if (DateTime.now().difference(pending.at) > _maxAge) return;

    _busy = true;
    try {
      await _go(pending);
    } catch (e) {
      debugPrint('Deep link failed: $e');
      final context = navigatorKey.currentContext;
      if (context != null && context.mounted) {
        AppToast.show(
          context,
          SnackBar(
            content: const Text('Could not open that. Please try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      _busy = false;
      if (_pending != null && _ready) _flush();
    }
  }

  Future<void> _go(_Pending pending) async {
    final context = navigatorKey.currentContext;
    if (context == null) return;
    final client = context.read<AuthProvider>().client;
    final target = pending.target;
    final id = target.id;

    // Load first, so the user never sees a half-open screen.
    final Route<void> route;
    switch (target.kind) {
      case DeepLinkKind.booking:
        route = MaterialPageRoute(
          builder: (_) => BookingDetailScreen(bookingId: id!),
        );
      case DeepLinkKind.trip:
        final trip = await TripRepository(client).fetchOne(id!);
        route = MaterialPageRoute(builder: (_) => TripDetailScreen(trip: trip));
      case DeepLinkKind.good:
        final good = await GoodRepository(client).fetchOne(id!);
        route = MaterialPageRoute(builder: (_) => GoodDetailScreen(good: good));
      case DeepLinkKind.chat:
        final other = await ProfileRepository(client).fetchPublicProfile(id!);
        route = MaterialPageRoute(
          builder: (_) => ChatScreen(otherParty: other),
        );
      case DeepLinkKind.featureRequests:
        route = MaterialPageRoute(
          builder: (_) => const FeatureRequestsScreen(),
        );
      case DeepLinkKind.idVerification:
        route = MaterialPageRoute(builder: (_) => const IdVerificationScreen());
      case DeepLinkKind.myReports:
        route = MaterialPageRoute(builder: (_) => const MyReportsScreen());
    }

    // The user may have signed out while it loaded.
    if (!_ready) return;
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;
    if (pending.resetStack) navigator.popUntil((r) => r.isFirst);
    await navigator.push(route);
  }
}
