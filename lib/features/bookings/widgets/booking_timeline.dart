import 'package:flutter/material.dart';

import '../../../core/models/booking.dart';
import '../../../core/theme/app_theme.dart';

/// The journey of a booking, one line per step, with the time each step
/// happened. Steps not reached yet are greyed out.
class BookingTimeline extends StatelessWidget {
  const BookingTimeline({super.key, required this.booking});

  final Booking booking;

  static String _when(DateTime t) {
    final l = t.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final h = l.hour.toString().padLeft(2, '0');
    final m = l.minute.toString().padLeft(2, '0');
    return '${l.day} ${months[l.month - 1]}, $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final t = booking.timeline;
    final steps = <(String, DateTime?)>[
      ('Request sent', t.requestedAt),
      ('Accepted by traveler', t.acceptedAt),
      ('Picked up, trip started', t.inTransitAt),
      ('Arrived at destination', t.arrivedAt),
      ('Delivered', t.completedAt),
    ];
    final cancelled = t.cancelledAt;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.tile),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Progress',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < steps.length; i++)
            _Step(
              label: steps[i].$1,
              time: steps[i].$2,
              isLast: i == steps.length - 1 && cancelled == null,
            ),
          if (cancelled != null)
            _Step(
              label: 'Cancelled',
              time: cancelled,
              isLast: true,
              danger: true,
            ),
          if (booking.pickupProofPhotoUrl != null ||
              booking.deliveryProofPhotoUrl != null) ...[
            const SizedBox(height: 4),
            Text(
              'Photos taken at pickup and delivery are saved on this booking.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.label,
    required this.time,
    required this.isLast,
    this.danger = false,
  });

  final String label;
  final DateTime? time;
  final bool isLast;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final done = time != null;
    final color = danger
        ? AppColors.error
        : done
        ? AppColors.accent
        : AppColors.border;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                  child: done
                      ? const Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: Colors.white,
                        )
                      : null,
                ),
                if (!isLast) Expanded(child: Container(width: 2, color: color)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 14,
                      color: done
                          ? AppColors.textPrimary
                          : AppColors.textTertiary,
                    ),
                  ),
                  if (done)
                    Text(
                      BookingTimeline._when(time!),
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
