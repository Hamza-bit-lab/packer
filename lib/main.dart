import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/providers/preferences_provider.dart';
import 'core/services/ads_service.dart';
import 'core/services/deep_link_router.dart';
import 'core/services/push_notification_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/verify_email_screen.dart';
import 'features/shell/screens/main_shell.dart';
import 'features/shell/screens/splash_screen.dart';
import 'firebase_options.dart';
import 'features/shell/screens/guest_shell.dart';
import 'features/onboarding/onboarding_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase init runs after the first frame so it doesn't block the splash.
  runApp(const PackerApp());
  unawaited(_initializeFirebase());
  unawaited(AdsService.instance.start());
}

Future<void> _initializeFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundMessageHandler);
    // Android drops pushes if the channel isn't registered first.
    await PushNotificationService.instance.createAndroidNotificationChannel();
    PushNotificationService.instance.listenForNotificationTaps();
    await PushNotificationService.instance.listenForForegroundMessages();
  } catch (e) {
    // Push is optional; the app works even if Firebase init fails.
    debugPrint(
      'Firebase init failed, push notifications will be unavailable: $e',
    );
  }
}

class PackerApp extends StatelessWidget {
  const PackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..tryAutoLogin()),
        ChangeNotifierProvider(create: (_) => PreferencesProvider()),
      ],
      child: MaterialApp(
        title: 'Packer',
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        theme: AppTheme.light(),
        // Light theme only, regardless of the device setting.
        themeMode: ThemeMode.light,
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  /// The splash stays up at least this long, so the logo and tagline are
  /// readable even when the session check returns instantly. Tests set it to
  /// zero.
  static Duration minSplash = const Duration(milliseconds: 2400);

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  int? _skippedVerificationForUserId;
  bool? _onboardingSeen;
  bool _splashDone = false;
  AuthStatus? _lastStatus;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    if (AuthGate.minSplash == Duration.zero) {
      _splashDone = true;
    } else {
      _splashTimer = Timer(AuthGate.minSplash, () {
        if (mounted) setState(() => _splashDone = true);
      });
    }
    SharedPreferences.getInstance().then((p) {
      if (mounted)
        setState(() => _onboardingSeen = p.getBool('onboarding_seen') ?? false);
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    setState(() => _onboardingSeen = true);
    (await SharedPreferences.getInstance()).setBool('onboarding_seen', true);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!_splashDone) return const SplashScreen();

    // Signed in while a login/register page is still open above the guest
    // feed: close them so the user lands on Home.
    // Only on the moment of signing in, not on every rebuild: otherwise a
    // screen opened by a push tap is popped again as soon as the user
    // refreshes (e.g. when the app resumes).
    final justSignedIn =
        auth.status == AuthStatus.authenticated &&
        _lastStatus != AuthStatus.authenticated;
    _lastStatus = auth.status;
    if (justSignedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).popUntil((r) => r.isFirst);
        }
      });
    }
    final userId = auth.user?.id;

    // Forget the skip on logout so the next sign-in sees the screen again.
    if (auth.status == AuthStatus.unauthenticated) {
      _skippedVerificationForUserId = null;
    }

    if (auth.status == AuthStatus.authenticated &&
        auth.user?.emailVerified == false &&
        _skippedVerificationForUserId != userId) {
      return VerifyEmailScreen(
        onSkip: () => setState(() => _skippedVerificationForUserId = userId),
      );
    }

    return switch (auth.status) {
      AuthStatus.checking => const SplashScreen(),
      AuthStatus.authenticated => const MainShell(),
      AuthStatus.unauthenticated =>
        _onboardingSeen == null
            ? const SplashScreen()
            : _onboardingSeen!
            ? const GuestShell()
            : OnboardingScreen(onDone: _finishOnboarding),
    };
  }
}
