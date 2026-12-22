import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/motion.dart';

/// Dark ink panel at the top of every auth screen. A mint plane glides along a
/// dotted route, so the first thing people see says what the app does.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
      decoration: const BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(AppRadii.sheet + 8),
          bottomRight: Radius.circular(AppRadii.sheet + 8),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/brand/app_icon.png',
                  width: 42,
                  height: 42,
                  semanticLabel: 'Packer',
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Packer',
                style: TextStyle(
                  color: AppColors.onInk,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 40),
          Text(
            title,
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: AppColors.onInk,
              height: 1.08,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.onInkMuted,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 26),
          const FlightLine(
            lineColor: Colors.white24,
            planeColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
