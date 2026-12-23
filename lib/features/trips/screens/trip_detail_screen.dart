import '../../ads/banner_ad_slot.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/booking_repository.dart';
import '../../../core/api/good_repository.dart';
import '../../../core/api/trip_repository.dart';
import '../../../core/models/booking.dart';
import '../../../core/models/good.dart';
import '../../../core/models/trip.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/contact_actions.dart';
import '../../../core/widgets/detail_photo_box.dart';
import '../../auth/providers/auth_provider.dart';
import '../../chat/screens/chat_screen.dart';
import '../../feed/screens/trip_comparison_screen.dart';
import '../../feed/widgets/date_format.dart';
import '../../feed/widgets/route_row.dart';
import '../../feed/widgets/user_avatar.dart';
import '../../feed/widgets/verified_badge.dart';
import '../../profile/screens/public_profile_screen.dart';
import 'trip_form_screen.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/utils/require_login.dart';
import '../../../core/widgets/trust_helpers.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/utils/share_link.dart';
import '../../feed/widgets/trip_tags.dart';

/// Faint brand tint, same as My Posts cards.
const _cardTint = Color(0x0AFF5A46);

class TripDetailScreen extends StatefulWidget {
  const TripDetailScreen({super.key, required this.trip});

  final Trip trip;

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  bool _isRequesting = false;
  bool _isUploadingTicket = false;

  /// Newer copy of the trip after a ticket upload; falls back to the one passed in.
  Trip? _updatedTrip;
  Trip get _trip => _updatedTrip ?? widget.trip;

  Future<void> _uploadTicket() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 2000,
    );
    if (picked == null || !mounted) return;

    setState(() => _isUploadingTicket = true);
    try {
      final updated = await TripRepository(
        context.read<AuthProvider>().client,
      ).uploadTicket(widget.trip.id, picked.path);
      if (!mounted) return;
      setState(() => _updatedTrip = updated);
      AppToast.show(
        context,
        SnackBar(
          content: const Text('Ticket sent. We will check it soon.'),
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
    } finally {
      if (mounted) setState(() => _isUploadingTicket = false);
    }
  }

  // A just-posted item already passed the safety confirmation in its form.
  List<Trip> _otherTripsOnRoute = [];

  @override
  void initState() {
    super.initState();
    _loadOtherTripsOnRoute();
    _registerView();
  }

  /// Fires `GET /trips/{id}` in the background just to count a view.
  Future<void> _registerView() async {
    try {
      await TripRepository(
        context.read<AuthProvider>().client,
      ).fetchOne(widget.trip.id);
    } catch (_) {
      // Not user-visible — a failed view ping shouldn't affect this screen.
    }
  }

  Future<void> _loadOtherTripsOnRoute() async {
    try {
      final repository = TripRepository(context.read<AuthProvider>().client);
      final trips = await repository.fetchByRoute(
        fromCity: widget.trip.fromCity,
        toCity: widget.trip.toCity,
      );
      if (!mounted) return;
      setState(
        () => _otherTripsOnRoute = trips
            .where((trip) => trip.id != widget.trip.id)
            .toList(),
      );
    } catch (_) {
      // Comparison is a nice-to-have here — silently skip if it fails to load.
    }
  }

  void _openComparison() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            TripComparisonScreen(trips: [widget.trip, ..._otherTripsOnRoute]),
      ),
    );
  }

  Future<void> _requestToShip() async {
    if (!requireLogin(context)) return;
    if (!await ensureIdVerified(context)) return;
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final myGoods = await GoodRepository(
      auth.client,
    ).fetchMine(auth.user!.id).catchError((_) => <Good>[]);
    if (!mounted) return;

    final result = await showModalBottomSheet<_QuickSendResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => _QuickSendSheet(trip: widget.trip, saved: myGoods),
    );
    if (result == null || !mounted) return;

    setState(() => _isRequesting = true);
    try {
      var goodId = result.savedGood?.id;
      if (goodId == null) {
        final w = result.weightKg;
        final created = await GoodRepository(auth.client).create(
          fromCity: widget.trip.fromCity,
          toCity: widget.trip.toCity,
          itemDescription: result.description,
          receiverEmail: result.receiverEmail,
          weightKg: w,
          offeredReward: double.parse(
            (w * widget.trip.ratePerKg).toStringAsFixed(2),
          ),
          currencyType: widget.trip.currencyType,
          pickupPreference: result.pickup,
          termsAccepted: true,
        );
        goodId = created.id;
      }
      await BookingRepository(
        auth.client,
      ).create(tripId: widget.trip.id, goodId: goodId, payer: result.payer);
      if (!mounted) return;
      AppToast.show(
        context,
        SnackBar(
          content: const Text(
            'Request sent! Check the Bookings tab for updates.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      if (handleIdRequired(context, e)) return;
      AppToast.show(
        context,
        SnackBar(
          content: Text(
            'Could not send request: ${e.toString().replaceFirst('ApiException: ', '')}',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isRequesting = false);
    }
  }

  Future<void> _editTrip() async {
    final saved = await Navigator.of(context).push<Trip>(
      MaterialPageRoute(builder: (_) => TripFormScreen(trip: widget.trip)),
    );
    // The form already saved the edit server-side; just back out to My Posts
    // so the caller's list reloads with the fresh copy.
    if (saved != null && mounted) Navigator.of(context).pop();
  }

  Future<void> _deleteTrip() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this trip?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await TripRepository(
        context.read<AuthProvider>().client,
      ).delete(widget.trip.id);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      AppToast.show(
        context,
        SnackBar(
          content: const Text('Could not delete this trip.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = _trip;
    final myId = context.read<AuthProvider>().user?.id;
    final isMyOwnTrip = myId == trip.traveler.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip Details'),
        actions: [
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () => shareListing(
              text:
                  '${trip.fromCity} to ${trip.toCity} on ${formatShortDate(trip.departureDateTime)}, ${trip.ratePerKg.toStringAsFixed(0)} ${trip.currencyType}/kg. Send a parcel with Packer.',
              path: '/app/trips/${trip.id}',
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(child: _buildBody(trip, isMyOwnTrip)),
            isMyOwnTrip ? _buildOwnerBar() : _buildRequestBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(Trip trip, bool isMyOwnTrip) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadOtherTripsOnRoute,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isMyOwnTrip && !trip.ticketVerified) ...[
              _TicketCard(
                status: trip.ticketStatus,
                isUploading: _isUploadingTicket,
                onUpload: _uploadTicket,
              ),
              const SizedBox(height: 16),
            ],
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PublicProfileScreen(userId: trip.traveler.id),
                ),
              ),
              child: Row(
                children: [
                  UserAvatar(user: trip.traveler, size: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                trip.traveler.name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17,
                                ),
                              ),
                            ),
                            if (trip.traveler.emailVerified) ...[
                              const SizedBox(width: 6),
                              const VerifiedBadge(size: 17),
                            ],
                          ],
                        ),
                        TripTags(trip: trip),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.star_rounded,
                              color: AppColors.star,
                              size: 16,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${trip.traveler.averageRating.toStringAsFixed(1)} (${trip.traveler.totalReviews} reviews)',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        if (trip.traveler.completedDeliveriesCount > 0) ...[
                          const SizedBox(height: 2),
                          Text(
                            '${trip.traveler.completedDeliveriesCount} deliveries completed',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            DetailPhotoBox(
              photoUrl: trip.photoUrl,
              icon: Icons.flight_outlined,
              placeholderLabel: 'No photo added for this trip',
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _cardTint,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.14),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RouteRow(
                    fromCity: trip.fromCity,
                    toCity: trip.toCity,
                    background: _cardTint,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 1,
                    color: AppColors.primary.withValues(alpha: 0.1),
                  ),
                  const SizedBox(height: 18),
                  _DetailRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Departure',
                    value:
                        '${formatShortDate(trip.departureDateTime)}, ${trip.departureDateTime.toLocal().hour}:${trip.departureDateTime.toLocal().minute.toString().padLeft(2, '0')}',
                  ),
                  const SizedBox(height: 18),
                  _DetailRow(
                    icon: Icons.flight_rounded,
                    label: 'Airline',
                    value: trip.airlineName,
                  ),
                  const SizedBox(height: 18),
                  _DetailRow(
                    icon: Icons.scale_outlined,
                    label: 'Weight available',
                    value: '${trip.maxWeightKg.toStringAsFixed(1)} kg',
                  ),
                  const SizedBox(height: 18),
                  _DetailRow(
                    icon: Icons.payments_outlined,
                    label: 'Rate',
                    value:
                        '${trip.ratePerKg.toStringAsFixed(0)} ${trip.currencyType} / kg',
                  ),
                  const SizedBox(height: 18),
                  _DetailRow(
                    icon: trip.pickupMethod == PickupMethod.travelerPicksUp
                        ? Icons.luggage_outlined
                        : Icons.outbox_outlined,
                    label: 'Pickup at ${trip.fromCity}',
                    value: trip.pickupMethod == PickupMethod.travelerPicksUp
                        ? "Traveler collects it themselves"
                        : 'Sender delivers it to the traveler',
                  ),
                  const SizedBox(height: 18),
                  _DetailRow(
                    icon: trip.deliveryMethod == DeliveryMethod.travelerDelivers
                        ? Icons.delivery_dining_rounded
                        : Icons.storefront_outlined,
                    label: 'Delivery',
                    value: trip.deliveryMethod.label,
                  ),
                ],
              ),
            ),
            if (_otherTripsOnRoute.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _cardTint,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.14),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.compare_arrows_rounded,
                      color: AppColors.accent,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_otherTripsOnRoute.length} more ${_otherTripsOnRoute.length == 1 ? 'traveler is' : 'travelers are'} also flying ${trip.fromCity} → ${trip.toCity}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Compare their price, timing, space, and rating before choosing.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                            ),
                            onPressed: _openComparison,
                            child: const Text('Compare Prices'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 28),
            if (isMyOwnTrip)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _cardTint,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.14),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.flight_outlined,
                      color: AppColors.accent,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'This is your own trip',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Use the buttons below to edit or remove it.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              if (trip.travelerPhoneNumber != null) ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            callPhoneNumber(trip.travelerPhoneNumber!),
                        icon: const Icon(Icons.call_rounded, size: 18),
                        label: const Text('Call'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => openWhatsAppChat(
                          trip.travelerPhoneNumber!,
                          message:
                              "Hi ${trip.traveler.name}, I saw your trip from ${trip.fromCity} to ${trip.toCity} on Packer.",
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                        ),
                        icon: Icon(
                          Icons.chat_rounded,
                          size: 18,
                          color: AppColors.accent,
                        ),
                        label: const Text('WhatsApp'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(otherParty: trip.traveler),
                  ),
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                label: const Text('Chat on Packer'),
              ),
            ],
            const SizedBox(height: 18),
            const BannerAdSlot(),
          ],
        ),
      ),
    );
  }

  /// Fixed bottom bar for the primary action — same bottom-anchored weight
  /// as the form screens, instead of a button that scrolls away.
  Widget _buildRequestBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: ElevatedButton(
        onPressed: _isRequesting ? null : _requestToShip,
        child: _isRequesting
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppColors.onPrimary,
                ),
              )
            : const Text('Request to Ship an Item'),
      ),
    );
  }

  /// Bottom bar shown instead of [_buildRequestBar] when viewing your own
  /// trip — lets you manage it without going back to My Posts first.
  Widget _buildOwnerBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _editTrip,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Edit'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _deleteTrip,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: BorderSide(color: AppColors.error.withValues(alpha: 0.4)),
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('Delete'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 16, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickSendResult {
  _QuickSendResult({
    this.savedGood,
    this.description = '',
    this.receiverEmail = '',
    this.weightKg = 1,
    this.pickup = PickupMethod.senderDelivers,
    required this.payer,
  });

  final Good? savedGood;
  final String description;
  final String receiverEmail;
  final double weightKg;
  final PickupMethod pickup;
  final Payer payer;
}

/// One-screen request: describe the parcel, pick who pays, send.
class _QuickSendSheet extends StatefulWidget {
  const _QuickSendSheet({required this.trip, required this.saved});

  final Trip trip;
  final List<Good> saved;

  @override
  State<_QuickSendSheet> createState() => _QuickSendSheetState();
}

class _QuickSendSheetState extends State<_QuickSendSheet> {
  final _formKey = GlobalKey<FormState>();
  final _desc = TextEditingController();
  final _weight = TextEditingController(text: '1');
  final _email = TextEditingController();
  PickupMethod _pickup = PickupMethod.senderDelivers;
  Payer _payer = Payer.sender;
  Good? _saved;
  bool _agreed = false;

  @override
  void dispose() {
    _desc.dispose();
    _weight.dispose();
    _email.dispose();
    super.dispose();
  }

  double get _w =>
      _saved?.weightKg ?? (double.tryParse(_weight.text.trim()) ?? 0);

  void _submit() {
    if (_saved == null && !_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      _QuickSendResult(
        savedGood: _saved,
        description: _desc.text.trim(),
        receiverEmail: _email.text.trim(),
        weightKg: _w,
        pickup: _pickup,
        payer: _payer,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _w * widget.trip.ratePerKg;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Send a parcel',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.trip.fromCity} → ${widget.trip.toCity}. Just describe it, no need to post it first.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                if (widget.saved.isNotEmpty) ...[
                  DropdownButtonFormField<Good?>(
                    initialValue: _saved,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Parcel'),
                    items: [
                      const DropdownMenuItem<Good?>(
                        value: null,
                        child: Text('New parcel'),
                      ),
                      for (final g in widget.saved)
                        DropdownMenuItem<Good?>(
                          value: g,
                          child: Text(
                            '${g.itemDescription} (${g.weightKg.toStringAsFixed(1)} kg)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _saved = v),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_saved == null) ...[
                  TextFormField(
                    controller: _desc,
                    maxLength: 1000,
                    decoration: const InputDecoration(
                      labelText: 'What are you sending?',
                      hintText: 'Documents, a small gift box...',
                      counterText: '',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Describe the parcel'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _weight,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Weight (kg)',
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: (v) {
                            final n = double.tryParse((v ?? '').trim());
                            return (n == null || n < 0.1 || n > 1000)
                                ? 'Enter 0.1 - 1000'
                                : null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: "Receiver's email",
                          ),
                          validator: (v) {
                            final t = (v ?? '').trim();
                            return RegExp(
                                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                ).hasMatch(t)
                                ? null
                                : 'Valid email needed';
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<PickupMethod>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: PickupMethod.senderDelivers,
                        label: Text('I drop it off'),
                      ),
                      ButtonSegment(
                        value: PickupMethod.travelerPicksUp,
                        label: Text('Traveler picks up'),
                      ),
                    ],
                    selected: {_pickup},
                    onSelectionChanged: (v) =>
                        setState(() => _pickup = v.first),
                  ),
                  const SizedBox(height: 14),
                ],
                SegmentedButton<Payer>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: Payer.sender, label: Text('I pay')),
                    ButtonSegment(
                      value: Payer.receiver,
                      label: Text('Receiver pays'),
                    ),
                  ],
                  selected: {_payer},
                  onSelectionChanged: (v) => setState(() => _payer = v.first),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_w.toStringAsFixed(1)} kg × ${widget.trip.ratePerKg.toStringAsFixed(2)} ${widget.trip.currencyType}',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    Text(
                      '${total.toStringAsFixed(2)} ${widget.trip.currencyType}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const ProhibitedItemsNote(),
                const SizedBox(height: 10),
                TermsCheck(
                  value: _agreed,
                  onChanged: (v) => setState(() => _agreed = v),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _agreed ? _submit : null,
                  child: const Text('Send request'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Invites the traveler to upload their ticket for the "Ticket checked"
/// badge, and shows where the review stands.
class _TicketCard extends StatelessWidget {
  const _TicketCard({
    required this.status,
    required this.isUploading,
    required this.onUpload,
  });

  final String? status;
  final bool isUploading;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final pending = status == 'pending';
    final rejected = status == 'rejected';
    final title = pending
        ? 'Ticket under review'
        : rejected
        ? 'Ticket was not accepted'
        : 'Get the "Ticket checked" badge';
    final body = pending
        ? 'We are checking your ticket. The badge appears once it is approved.'
        : rejected
        ? 'Upload a clear photo of your ticket or boarding pass with your name and the flight date.'
        : 'Senders trust trips with a checked ticket and choose them first. Upload a photo of your ticket or boarding pass. Only our team sees it.';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: rejected ? AppColors.errorSoft : AppColors.accentSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                pending
                    ? Icons.hourglass_top_rounded
                    : Icons.confirmation_number_rounded,
                color: rejected ? AppColors.error : AppColors.accent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          if (!pending) ...[
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: isUploading ? null : onUpload,
              icon: isUploading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_rounded, size: 18),
              label: Text(rejected ? 'Upload again' : 'Upload ticket'),
            ),
          ],
        ],
      ),
    );
  }
}
