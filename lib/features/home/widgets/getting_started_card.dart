import 'package:flutter/material.dart';

import '../../../core/models/user.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/screens/verify_email_screen.dart';
import '../../profile/screens/id_verification_screen.dart';
import 'intent_cards.dart';

/// Three steps that make an account trustworthy and useful: confirmed email,
/// verified ID, a first post. Disappears once all three are done.
class GettingStartedCard extends StatelessWidget {
  const GettingStartedCard({
    super.key,
    required this.user,
    required this.hasPosted,
  });

  final User user;

  /// Null while still loading, so the card does not flash the wrong state.
  final bool? hasPosted;

  @override
  Widget build(BuildContext context) {
    if (hasPosted == null) return const SizedBox.shrink();

    final steps = <_StepData>[
      _StepData(
        title: 'Confirm your email',
        subtitle: 'So we can reach you about your bookings',
        done: user.emailVerified,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const VerifyEmailScreen()),
        ),
      ),
      _StepData(
        title: 'Verify your ID',
        subtitle: 'Needed to post or book. Takes about a minute',
        done: user.isIdVerified,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const IdVerificationScreen()),
        ),
      ),
      _StepData(
        title: 'Post your first trip or parcel',
        subtitle: 'Travelers earn, senders get delivery',
        done: hasPosted!,
        onTap: () => showSendOptions(context),
      ),
    ];

    final doneCount = steps.where((s) => s.done).length;
    if (doneCount == steps.length) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.tile),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Get set up',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ),
              Text(
                '$doneCount of ${steps.length} done',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: doneCount / steps.length,
              minHeight: 6,
              backgroundColor: AppColors.border,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 6),
          for (final step in steps) _StepRow(step: step),
        ],
      ),
    );
  }
}

class _StepData {
  const _StepData({
    required this.title,
    required this.subtitle,
    required this.done,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool done;
  final VoidCallback onTap;
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step});

  final _StepData step;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: step.done ? null : step.onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Icon(
              step.done
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: step.done ? AppColors.success : AppColors.textTertiary,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      decoration: step.done ? TextDecoration.lineThrough : null,
                      color: step.done
                          ? AppColors.textTertiary
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (!step.done)
                    Text(
                      step.subtitle,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            if (!step.done)
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textTertiary,
              ),
          ],
        ),
      ),
    );
  }
}
