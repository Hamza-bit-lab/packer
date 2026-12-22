import 'package:flutter/material.dart';

import '../../../core/models/trip.dart';
import '../../../core/theme/app_theme.dart';

/// Small facts that help someone decide quickly: is the ticket checked, and
/// how soon does the traveler leave.
class TripTags extends StatelessWidget {
  const TripTags({super.key, required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final days = trip.departureDateTime.difference(DateTime.now()).inDays;
    final leaves = days < 0
        ? null
        : days == 0
        ? 'Leaves today'
        : days == 1
        ? 'Leaves tomorrow'
        : days <= 7
        ? 'Leaves in $days days'
        : null;

    if (!trip.ticketVerified && leaves == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 5, bottom: 2),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          if (trip.ticketVerified)
            const _Tag(
              icon: Icons.confirmation_number_rounded,
              label: 'Ticket checked',
              color: AppColors.success,
              background: AppColors.successSoft,
            ),
          if (leaves != null)
            _Tag(
              icon: Icons.schedule_rounded,
              label: leaves,
              color: days <= 1 ? AppColors.warning : AppColors.textSecondary,
              background: days <= 1
                  ? AppColors.warningSoft
                  : AppColors.surfaceMuted,
            ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
