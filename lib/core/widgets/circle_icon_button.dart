import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// White circular icon button (44pt) with an optional unread dot.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.showDot = false,
    this.background = Colors.white,
    this.foreground,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;
  final Color background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: background,
          shape: const CircleBorder(),
          elevation: 0,
          shadowColor: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                icon,
                color: foreground ?? AppColors.textPrimary,
                size: 21,
              ),
            ),
          ),
        ),
        if (showDot)
          Positioned(
            top: 6,
            right: 6,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
                border: Border.all(color: background, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}
