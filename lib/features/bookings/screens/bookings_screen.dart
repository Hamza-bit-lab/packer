import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/motion.dart';

import '../../../core/api/booking_repository.dart';
import '../../../core/api/rating_repository.dart';
import '../../../core/models/booking.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/segmented_pill_toggle.dart';
import '../../../core/widgets/skeleton.dart';
import '../../auth/providers/auth_provider.dart';
import '../../legal/safety_disclaimer.dart';
import '../widgets/booking_card.dart';
import '../widgets/delivery_confirmation_flow.dart';
import '../widgets/rate_user_dialog.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../feed/screens/feed_screen.dart';
import '../../../core/widgets/trust_helpers.dart';

const _kFilterLabels = ['All', 'Pending', 'Active', 'Done'];

bool _matchesFilter(Booking booking, int filterIndex) {
  return switch (filterIndex) {
    1 => booking.status == BookingStatus.pending,
    2 => const {
      BookingStatus.accepted,
      BookingStatus.inTransit,
      BookingStatus.arrivedAtDestination,
    }.contains(booking.status),
    3 => const {
      BookingStatus.completed,
      BookingStatus.rejected,
      BookingStatus.cancelled,
    }.contains(booking.status),
    _ => true,
  };
}

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  List<Booking> _bookings = [];
  bool _isLoading = true;
  String? _errorMessage;
  int? _loadingBookingId;
  int _filterIndex = 0;
  int _roleIndex = 0; // 0 all, 1 I'm sending, 2 I'm carrying

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final auth = context.read<AuthProvider>();
      _bookings = await BookingRepository(auth.client).fetchMine();
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage =
            'Could not load your bookings. Pull down to try again.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handle(
    int bookingId,
    Future<Booking> Function(BookingRepository) action,
  ) async {
    setState(() => _loadingBookingId = bookingId);

    try {
      final auth = context.read<AuthProvider>();
      final updated = await action(BookingRepository(auth.client));
      if (!mounted) return;
      setState(() {
        _bookings = [
          for (final booking in _bookings)
            if (booking.id == bookingId) updated else booking,
        ];
      });
    } catch (e) {
      if (!mounted) return;
      if (handleIdRequired(context, e)) return;
      AppToast.show(
        context,
        SnackBar(
          content: Text(e.toString().replaceFirst('ApiException: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _loadingBookingId = null);
    }
  }

  /// Accepting is gated on the safety confirmation.
  Future<void> _acceptBooking(int bookingId) async {
    final agreed = await SafetyDisclaimerDialog.confirm(context);
    if (!agreed || !mounted) return;
    await _handle(bookingId, (repo) => repo.accept(bookingId));
  }

  Future<void> _rate(Booking booking, String otherPartyName) async {
    final result = await showDialog<RatingSubmission>(
      context: context,
      builder: (context) => RateUserDialog(userName: otherPartyName),
    );
    if (result == null || !mounted) return;

    try {
      final auth = context.read<AuthProvider>();
      await RatingRepository(auth.client).rate(
        bookingId: booking.id,
        stars: result.stars,
        comment: result.comment,
      );
      if (!mounted) return;
      AppToast.show(
        context,
        SnackBar(
          content: const Text('Thanks for your feedback!'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        SnackBar(
          content: Text(e.toString().replaceFirst('ApiException: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _confirmComplete(Booking booking) async {
    final result = await confirmDelivery(
      context,
      repository: BookingRepository(context.read<AuthProvider>().client),
      bookingId: booking.id,
    );
    if (result == null) return;

    _handle(
      booking.id,
      (repo) => repo.complete(
        booking.id,
        otp: result.otp,
        proofPhotoPath: result.photoPath,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myId = context.watch<AuthProvider>().user?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('My shipments')),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: SegmentedPillToggle(
                labels: _kFilterLabels,
                selectedIndex: _filterIndex,
                onChanged: (index) => setState(() => _filterIndex = index),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final (i, label) in const [
                    (0, 'All'),
                    (1, "I'm sending"),
                    (2, "I'm carrying"),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _roleIndex == i,
                      onSelected: (_) => setState(() => _roleIndex = i),
                    ),
                ],
              ),
            ),
            Expanded(child: _buildBody(myId)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(int? myId) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: SkeletonCards(count: 3, cardHeight: 220),
      );
    }

    if (_errorMessage != null && _bookings.isEmpty) {
      return _MessageView(message: _errorMessage!, onRetry: _load);
    }

    if (_bookings.isEmpty) {
      return EmptyState(
        icon: Icons.luggage_rounded,
        title: 'No shipments yet',
        message: 'Find a traveler heading your way, or an item you can carry.',
        actionLabel: 'Find a traveler',
        onAction: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const FeedScreen(type: FeedType.travelers),
          ),
        ),
        secondaryLabel: 'Browse items to carry',
        onSecondary: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const FeedScreen(type: FeedType.goods),
          ),
        ),
      );
    }

    final visible = _bookings
        .where((booking) => _matchesFilter(booking, _filterIndex))
        .where(
          (booking) => switch (_roleIndex) {
            1 => booking.sender.id == myId,
            2 => booking.traveler.id == myId,
            _ => true,
          },
        )
        .toList();

    if (visible.isEmpty) {
      return _MessageView(
        message: _roleIndex == 0
            ? 'Nothing in "${_kFilterLabels[_filterIndex]}" right now.'
            : 'No ${_roleIndex == 1 ? "parcels you are sending" : "parcels you are carrying"} here right now.',
        onRetry: _load,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: visible.length,
        itemBuilder: (context, index) {
          final booking = visible[index];
          final isTraveler = booking.traveler.id == myId;
          final otherPartyName = isTraveler
              ? booking.sender.name
              : booking.traveler.name;

          return FadeSlideIn(
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Pressable(
                child: BookingCard(
                  booking: booking,
                  currentUserId: myId ?? -1,
                  isActionLoading: _loadingBookingId == booking.id,
                  onAccept: () => _acceptBooking(booking.id),
                  onReject: () async {
                    if (await confirmAction(
                      context,
                      title: 'Decline this request?',
                      message:
                          'The sender will be told you are not taking this parcel.',
                      confirmLabel: 'Decline',
                      icon: Icons.close_rounded,
                      danger: true,
                    )) {
                      _handle(booking.id, (repo) => repo.reject(booking.id));
                    }
                  },
                  onMarkInTransit: () async {
                    if (await confirmAction(
                      context,
                      title: 'Start the trip?',
                      message:
                          'Check the parcel is legal and safe to carry, then take a photo of it. The photo protects you both if its condition is questioned later.',
                      confirmLabel: 'Take photo & start',
                      icon: Icons.flight_takeoff_rounded,
                    )) {
                      final photo = await takeProofPhoto();
                      if (photo == null) return;
                      _handle(
                        booking.id,
                        (repo) => repo.markInTransit(
                          booking.id,
                          pickupPhotoPath: photo,
                        ),
                      );
                    }
                  },
                  onMarkArrived: () async {
                    if (await confirmAction(
                      context,
                      title: 'Mark as arrived?',
                      message:
                          'The sender and receiver will be told you have reached the destination.',
                      confirmLabel: 'Yes, arrived',
                      icon: Icons.flag_rounded,
                    )) {
                      _handle(
                        booking.id,
                        (repo) => repo.markArrived(booking.id),
                      );
                    }
                  },
                  onCancel: () async {
                    if (await confirmAction(
                      context,
                      title: 'Cancel this booking?',
                      message:
                          'This cannot be undone. The other person will be notified.',
                      confirmLabel: 'Cancel booking',
                      icon: Icons.cancel_outlined,
                      danger: true,
                    )) {
                      _handle(booking.id, (repo) => repo.cancel(booking.id));
                    }
                  },
                  onComplete: () => _confirmComplete(booking),
                  onRate: () => _rate(booking, otherPartyName),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              color: AppColors.textSecondary,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
