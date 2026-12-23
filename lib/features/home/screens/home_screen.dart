import '../../ads/banner_ad_slot.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/booking_repository.dart';
import '../../../core/api/notification_repository.dart';
import '../../../core/models/booking.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/screens/verify_email_screen.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/motion.dart';
import '../../bookings/screens/booking_detail_screen.dart';
import '../../bookings/screens/bookings_screen.dart';
import '../../feed/widgets/user_avatar.dart';
import '../../bookings/screens/history_screen.dart';
import '../../feed/screens/feed_screen.dart';
import '../../feedback/screens/feature_requests_screen.dart';
import '../../notifications/screens/notifications_screen.dart';
// Go Premium — on hold, re-enable later:
// import '../../premium/widgets/go_premium_banner.dart';
import '../widgets/featured_travelers_section.dart';
import '../widgets/intent_cards.dart';
import '../widgets/recent_activity_section.dart';
import '../widgets/getting_started_card.dart';
import '../../../core/api/trip_repository.dart';
import '../../../core/api/good_repository.dart';
import '../../../core/models/good.dart';

const _activeStatuses = {
  BookingStatus.pending,
  BookingStatus.accepted,
  BookingStatus.inTransit,
  BookingStatus.arrivedAtDestination,
};

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Fetched once here and shared with RecentActivitySection.
  List<Booking>? _bookings;
  bool? _hasPosted;
  int _routeAlertMatchCount = 0;
  String? _routeAlertMatchBody;

  int? get _activeShipmentsCount =>
      _bookings?.where((b) => _activeStatuses.contains(b.status)).length;

  @override
  void initState() {
    super.initState();
    _loadBookings();
    _loadRouteAlertMatches();
    _loadPosted();
  }

  /// Whether this user has ever posted a trip or a parcel (for the setup card).
  Future<void> _loadPosted() async {
    try {
      final auth = context.read<AuthProvider>();
      final id = auth.user?.id;
      if (id == null) return;
      final trips = await TripRepository(auth.client).fetchMine(id);
      final goods = trips.isNotEmpty
          ? const <Good>[]
          : await GoodRepository(auth.client).fetchMine(id);
      if (mounted)
        setState(() => _hasPosted = trips.isNotEmpty || goods.isNotEmpty);
    } catch (_) {
      // The setup card simply stays hidden.
    }
  }

  Future<void> _loadBookings() async {
    try {
      final bookings = await BookingRepository(
        context.read<AuthProvider>().client,
      ).fetchMine();
      if (mounted) {
        setState(() => _bookings = bookings);
      }
    } catch (_) {
      // Home screen stays useful even if this one summary fails to load.
    }
  }

  Future<void> _loadRouteAlertMatches() async {
    try {
      final notifications = await NotificationRepository(
        context.read<AuthProvider>().client,
      ).fetchMine();
      final matches = notifications.items
          .where((n) => n.isUnread && n.type == 'route_alert_matched')
          .toList();
      if (mounted) {
        setState(() {
          _routeAlertMatchCount = matches.length;
          _routeAlertMatchBody = matches.length == 1
              ? matches.first.body
              : null;
        });
      }
    } catch (_) {
      // Home screen stays useful even if this one summary fails to load.
    }
  }

  /// The booking most worth showing on Home: furthest along, then newest.
  Booking? get _nextBooking {
    const order = [
      BookingStatus.arrivedAtDestination,
      BookingStatus.inTransit,
      BookingStatus.accepted,
      BookingStatus.pending,
    ];
    for (final status in order) {
      for (final booking in _bookings ?? const <Booking>[]) {
        if (booking.status == status) return booking;
      }
    }
    return null;
  }

  int _refreshKey = 0;

  Future<void> _refresh() async {
    setState(() => _refreshKey++);
    await Future.wait([
      _loadBookings(),
      _loadRouteAlertMatches(),
      _loadPosted(),
      context.read<AuthProvider>().refreshUser(),
    ]);
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              12,
              AppSpacing.page,
              28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FadeSlideIn(
                  child: Row(
                    children: [
                      if (user != null) ...[
                        UserAvatar(user: user, size: 46),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _greeting(),
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user?.name ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      CircleIconButton(
                        icon: Icons.lightbulb_outline_rounded,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const FeatureRequestsScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                FadeSlideIn(
                  index: 1,
                  child: Text(
                    'What would you\nlike to do?',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 31,
                      fontWeight: FontWeight.w800,
                      height: 1.08,
                      letterSpacing: -0.9,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const FadeSlideIn(index: 2, child: IntentCards()),
                const SizedBox(height: 14),
                FadeSlideIn(
                  index: 2,
                  child: Pressable(
                    scale: 0.985,
                    child: _SearchPill(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const FeedScreen(type: FeedType.travelers),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Center(child: BannerAdSlot()),
                const SizedBox(height: 4),
                FadeSlideIn(
                  index: 3,
                  child: Pressable(
                    scale: 0.985,
                    child: _NextUpCard(
                      booking: _nextBooking,
                      onOpenBooking: (booking) => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              BookingDetailScreen(bookingId: booking.id),
                        ),
                      ),
                      onFindTraveler: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const FeedScreen(type: FeedType.travelers),
                        ),
                      ),
                    ),
                  ),
                ),
                // Go Premium — on hold, re-enable later:
                // const SizedBox(height: 18),
                // const GoPremiumBanner(),
                if (user != null) ...[
                  const SizedBox(height: 14),
                  GettingStartedCard(user: user, hasPosted: _hasPosted),
                ],
                const SizedBox(height: 14),
                NextStepSuggestion(bookings: _bookings),
                const SizedBox(height: 14),
                FadeSlideIn(
                  index: 4,
                  child: GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 2.35,
                    children: [
                      _QuickAction(
                        icon: Icons.local_shipping_rounded,
                        label: 'My shipments',
                        badgeCount: _activeShipmentsCount,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const BookingsScreen(),
                          ),
                        ),
                      ),
                      _QuickAction(
                        icon: Icons.history_rounded,
                        label: 'Past shipments',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const HistoryScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_routeAlertMatchCount > 0) ...[
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.travel_explore_rounded,
                    label:
                        _routeAlertMatchBody ??
                        '$_routeAlertMatchCount new matches on your saved routes',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    ),
                  ),
                ],
                if (user != null && !user.emailVerified) ...[
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.mark_email_unread_outlined,
                    label: 'Verify your email to build trust',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const VerifyEmailScreen(),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                FadeSlideIn(
                  index: 5,
                  child: FeaturedTravelersSection(key: ValueKey(_refreshKey)),
                ),
                const SizedBox(height: 26),
                FadeSlideIn(
                  index: 6,
                  child: RecentActivitySection(bookings: _bookings),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.tile),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.tile),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.tile),
            boxShadow: AppShadows.card,
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.accent, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quick-action tile: icon chip on top, label below, on a white card.
class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeCount,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final int? badgeCount;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.tile),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.tile),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.tile),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: AppColors.onPrimary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      height: 1.2,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
                if (badgeCount != null && badgeCount! > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// White search pill that opens the travelers feed.
class _SearchPill extends StatelessWidget {
  const _SearchPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.pill),
        onTap: onTap,
        child: Container(
          height: 58,
          padding: const EdgeInsets.fromLTRB(20, 6, 6, 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            boxShadow: AppShadows.card,
          ),
          child: Row(
            children: [
              Icon(
                Icons.search_rounded,
                color: AppColors.textPrimary,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Search a route, e.g. Lahore to Dubai',
                  style: TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.ink,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The one dark card on Home: the booking that needs attention next, or a
/// prompt to send something when there is none.
class _NextUpCard extends StatelessWidget {
  const _NextUpCard({
    required this.booking,
    required this.onOpenBooking,
    required this.onFindTraveler,
  });

  final Booking? booking;
  final ValueChanged<Booking> onOpenBooking;
  final VoidCallback onFindTraveler;

  static String _code(String city) {
    final letters = city.replaceAll(RegExp(r'[^A-Za-z]'), '');
    if (letters.isEmpty) return city;
    return (letters.length >= 3 ? letters.substring(0, 3) : letters)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final eyebrow = b == null ? 'Send with a traveler' : 'Next up';
    final from = b?.trip.fromCity ?? 'Your city';
    final to = b?.trip.toCity ?? 'Anywhere';

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: AppDecorations.inkCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  eyebrow,
                  style: const TextStyle(
                    color: AppColors.onInkMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (b != null) _OnInkStatus(status: b.status),
            ],
          ),
          const SizedBox(height: 14),
          if (b != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _CityCode(code: _code(from), city: from),
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(12, 0, 12, 22),
                    child: FlightLine(
                      lineColor: Colors.white30,
                      planeColor: AppColors.primary,
                    ),
                  ),
                ),
                _CityCode(code: _code(to), city: to, alignEnd: true),
              ],
            )
          else
            const Text(
              'Someone is already flying\nyour route.',
              style: TextStyle(
                color: AppColors.onInk,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                height: 1.2,
                letterSpacing: -0.5,
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  b == null
                      ? 'Pay per kilo. Hand it over in person.'
                      : '${b.good.itemDescription} · ${b.good.weightKg.toStringAsFixed(1)} kg',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.onInkMuted,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 44,
                child: ElevatedButton(
                  onPressed: b == null
                      ? onFindTraveler
                      : () => onOpenBooking(b),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                  ),
                  child: Text(b == null ? 'Find a traveler' : 'Open'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CityCode extends StatelessWidget {
  const _CityCode({
    required this.code,
    required this.city,
    this.alignEnd = false,
  });

  final String code;
  final String city;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          code,
          style: const TextStyle(
            color: AppColors.onInk,
            fontSize: 34,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            height: 1,
          ),
        ),
        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 110),
          child: Text(
            city,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.onInkMuted, fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}

/// Status chip for use on the dark card: white text on a translucent white
/// pill with a butter dot, so it reads at any status.
class _OnInkStatus extends StatelessWidget {
  const _OnInkStatus({required this.status});

  final BookingStatus status;

  String get _label => switch (status) {
    BookingStatus.pending => 'Pending',
    BookingStatus.accepted => 'Accepted',
    BookingStatus.inTransit => 'In transit',
    BookingStatus.arrivedAtDestination => 'Arrived',
    BookingStatus.completed => 'Completed',
    BookingStatus.rejected => 'Rejected',
    BookingStatus.cancelled => 'Cancelled',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        _label,
        style: const TextStyle(
          color: AppColors.onInk,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
