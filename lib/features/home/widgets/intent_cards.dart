import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/booking.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/trust_helpers.dart';
import '../../auth/providers/auth_provider.dart';
import '../../feed/screens/feed_screen.dart';
import '../../goods/screens/good_form_screen.dart';
import '../../trips/screens/trip_form_screen.dart';

/// Two plain-language starting points. Nobody is "a sender" or "a traveler":
/// one account can do both, so the choice is about what you want to do now.
class IntentCards extends StatelessWidget {
  const IntentCards({super.key});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _IntentCard(
              icon: Icons.inventory_2_rounded,
              title: 'Send a parcel',
              subtitle: 'Get something delivered by a traveler',
              dark: true,
              onTap: () => showSendOptions(context),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _IntentCard(
              icon: Icons.flight_takeoff_rounded,
              title: "I'm traveling",
              subtitle: 'Earn by carrying a parcel on your trip',
              dark: false,
              onTap: () => showTravelOptions(context),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showSendOptions(BuildContext context) {
  return _showOptions(
    context,
    title: 'Send a parcel',
    options: [
      _Option(
        icon: Icons.search_rounded,
        title: 'Find a traveler',
        subtitle:
            'See who is flying to your destination and ask them to carry it.',
        onTap: (ctx) => Navigator.of(ctx).push(
          MaterialPageRoute<void>(
            builder: (_) => const FeedScreen(type: FeedType.travelers),
          ),
        ),
      ),
      _Option(
        icon: Icons.add_box_rounded,
        title: 'Post my parcel',
        subtitle:
            'Describe what you want to send. Travelers going your way can offer to carry it.',
        needsVerifiedId: true,
        onTap: (ctx) => Navigator.of(
          ctx,
        ).push(MaterialPageRoute<void>(builder: (_) => const GoodFormScreen())),
      ),
    ],
  );
}

Future<void> showTravelOptions(BuildContext context) {
  return _showOptions(
    context,
    title: "I'm traveling",
    options: [
      _Option(
        icon: Icons.add_road_rounded,
        title: 'Post my trip',
        subtitle:
            'Tell senders where you are flying and how much space you have. They send you requests.',
        needsVerifiedId: true,
        onTap: (ctx) => Navigator.of(
          ctx,
        ).push(MaterialPageRoute<void>(builder: (_) => const TripFormScreen())),
      ),
      _Option(
        icon: Icons.travel_explore_rounded,
        title: 'See parcels to carry',
        subtitle:
            'Browse parcels waiting to be delivered on your route and offer to take one.',
        onTap: (ctx) => Navigator.of(ctx).push(
          MaterialPageRoute<void>(
            builder: (_) => const FeedScreen(type: FeedType.goods),
          ),
        ),
      ),
    ],
  );
}

class _Option {
  const _Option({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.needsVerifiedId = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final void Function(BuildContext context) onTap;
  final bool needsVerifiedId;
}

Future<void> _showOptions(
  BuildContext context, {
  required String title,
  required List<_Option> options,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
            ),
            const SizedBox(height: 14),
            for (final option in options) ...[
              InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () async {
                  if (option.needsVerifiedId &&
                      !await ensureIdVerified(sheetContext)) {
                    return;
                  }
                  if (!sheetContext.mounted) return;
                  Navigator.of(sheetContext).pop();
                  if (context.mounted) option.onTap(context);
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(option.icon, color: AppColors.onPrimary),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              option.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              option.subtitle,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12.5,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    ),
  );
}

class _IntentCard extends StatelessWidget {
  const _IntentCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.dark,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? AppColors.onInk : AppColors.onPrimary;
    return Material(
      color: dark ? AppColors.ink : AppColors.primary,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                color: dark ? AppColors.primary : AppColors.onPrimary,
                size: 28,
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: dark
                      ? AppColors.onInkMuted
                      : AppColors.onPrimary.withValues(alpha: 0.75),
                  fontSize: 12.5,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nudges people towards the side they have not tried yet. Someone who only
/// ever sent parcels is told they can earn on their next trip, and the other
/// way round. Shown only when the history is clearly one-sided.
class NextStepSuggestion extends StatelessWidget {
  const NextStepSuggestion({super.key, required this.bookings});

  final List<Booking>? bookings;

  @override
  Widget build(BuildContext context) {
    final myId = context.watch<AuthProvider>().user?.id;
    final list = bookings;
    if (myId == null || list == null || list.isEmpty) {
      return const SizedBox.shrink();
    }
    final sent = list.any((b) => b.sender.id == myId);
    final carried = list.any((b) => b.traveler.id == myId);
    if (sent == carried) return const SizedBox.shrink();

    final onlySent = sent;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () =>
          onlySent ? showTravelOptions(context) : showSendOptions(context),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.accentSoft,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(
              onlySent
                  ? Icons.flight_takeoff_rounded
                  : Icons.inventory_2_rounded,
              color: AppColors.accent,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                onlySent
                    ? 'Going somewhere soon? Post your trip and earn from the free space in your bag.'
                    : 'Need to send something? Find a traveler going to your destination.',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  height: 1.3,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}
