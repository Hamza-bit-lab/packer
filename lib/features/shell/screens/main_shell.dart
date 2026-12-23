import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/deep_link_router.dart';
import '../../../core/services/push_notification_service.dart';
import '../../../core/widgets/bottom_tab_bar.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/screens/home_screen.dart';
import '../../inbox/providers/inbox_provider.dart';
import '../../inbox/screens/inbox_screen.dart';
import '../../legal/safety_disclaimer.dart';
import '../../listings/screens/my_listings_screen.dart';
import '../../notifications/providers/notification_provider.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../profile/screens/profile_screen.dart';

const _hasSeenSafetyDisclaimerKey = 'has_seen_safety_disclaimer';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final PageController _pageController = PageController();
  bool _isAnimating = false;
  late final NotificationProvider _notificationProvider;
  late final InboxProvider _inboxProvider;
  StreamSubscription<dynamic>? _foregroundPushSubscription;

  // Tabs are built lazily on first select, then cached.
  static const _screenBuilders = <Widget Function()>[
    HomeScreen.new,
    MyListingsScreen.new,
    NotificationsScreen.new,
    InboxScreen.new,
    ProfileScreen.new,
  ];

  final _builtScreens = List<Widget?>.filled(_screenBuilders.length, null);

  Widget _screenAt(int index) =>
      _builtScreens[index] ??= _screenBuilders[index]();

  void _onTabChanged(int index) {
    if (index == 2) _notificationProvider.refreshNow();
    if (index == 3) _inboxProvider.refreshNow();
  }

  /// Slides to a tab. Far jumps hop next to the target first, so the tabs in
  /// between are never built and the slide stays one smooth step.
  Future<void> _goTo(int index) async {
    if (index == _index || _isAnimating) return;
    final distance = (index - _index).abs();
    setState(() => _index = index);
    _onTabChanged(index);
    _isAnimating = true;
    if (distance > 1) {
      _pageController.jumpToPage(
        index > _pageController.page!.round() ? index - 1 : index + 1,
      );
    }
    await _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
    _isAnimating = false;
  }

  @override
  void initState() {
    super.initState();
    final client = context.read<AuthProvider>().client;
    _notificationProvider = NotificationProvider(client)..start();
    _inboxProvider = InboxProvider(client)..start();
    // Update badges right away on a foreground push.
    _foregroundPushSubscription = PushNotificationService
        .instance
        .foregroundMessages
        .listen((_) {
          _notificationProvider.refreshNow();
          _inboxProvider.refreshNow();
        });
    _maybeShowSafetyDisclaimer();
    // Opens any notification tap that arrived before the app was ready.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => DeepLinkRouter.instance.setReady(true),
    );
  }

  /// Shown once per device; a permanent copy is in Profile → Safety Guidelines.
  Future<void> _maybeShowSafetyDisclaimer() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_hasSeenSafetyDisclaimerKey) ?? false) return;

    await prefs.setBool(_hasSeenSafetyDisclaimerKey, true);
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) SafetyDisclaimerDialog.showOnce(context);
    });
  }

  @override
  void dispose() {
    DeepLinkRouter.instance.setReady(false);
    _pageController.dispose();
    _foregroundPushSubscription?.cancel();
    _notificationProvider.dispose();
    _inboxProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<NotificationProvider>.value(
          value: _notificationProvider,
        ),
        ChangeNotifierProvider<InboxProvider>.value(value: _inboxProvider),
      ],
      // Use `builder`'s context (below MultiProvider), not the outer one.
      builder: (context, child) => _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    final unreadMessages = context.watch<InboxProvider>().unreadCount > 0;
    final unreadNotifications =
        context.watch<NotificationProvider>().unreadCount > 0;

    // Back on another tab returns to Home; back on Home leaves the app with no
    // "press again" prompt, the way WhatsApp, Instagram and Uber behave.
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(0);
      },
      child: Scaffold(
        body: PageView.builder(
          controller: _pageController,
          itemCount: _screenBuilders.length,
          onPageChanged: (index) {
            // A swipe changes the page; taps already set the index.
            if (_isAnimating || index == _index) return;
            setState(() => _index = index);
            _onTabChanged(index);
          },
          itemBuilder: (context, i) => _KeepAlive(child: _screenAt(i)),
        ),
        bottomNavigationBar: BottomTabBar(
          selectedIndex: _index,
          onDestinationSelected: _goTo,
          items: [
            const TabBarNavItem(
              icon: Icons.home_outlined,
              selectedIcon: Icons.home_rounded,
              label: 'Home',
            ),
            const TabBarNavItem(
              icon: Icons.inventory_2_outlined,
              selectedIcon: Icons.inventory_2_rounded,
              label: 'Listings',
            ),
            TabBarNavItem(
              icon: Icons.notifications_outlined,
              selectedIcon: Icons.notifications_rounded,
              label: 'Notifications',
              showDot: unreadNotifications,
            ),
            TabBarNavItem(
              icon: Icons.chat_bubble_outline_rounded,
              selectedIcon: Icons.chat_bubble_rounded,
              label: 'Inbox',
              showDot: unreadMessages,
            ),
            const TabBarNavItem(
              icon: Icons.settings_outlined,
              selectedIcon: Icons.settings_rounded,
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

/// Keeps a tab's state (scroll position, loaded data) alive while it is
/// swiped out of view.
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
