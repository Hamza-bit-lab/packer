import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Animated top toast. Drop-in for `ScaffoldMessenger.showSnackBar`: pass the
/// same [SnackBar] and its text + success/error colour are turned into a pill
/// that bounces in, shows a popping icon and slides away.
class AppToast {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static void show(BuildContext context, SnackBar bar) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    final content = bar.content;
    final message = content is Text
        ? (content.data ?? content.textSpan?.toPlainText() ?? '')
        : '';
    if (message.isEmpty) return;

    final bg = bar.backgroundColor;
    final kind = bg == AppColors.error
        ? _Kind.error
        : bg == AppColors.success
        ? _Kind.success
        : _Kind.info;

    _dismiss();
    HapticFeedback.lightImpact();
    final entry = OverlayEntry(
      builder: (_) =>
          _ToastView(message: message, kind: kind, onClose: _dismiss),
    );
    _entry = entry;
    overlay.insert(entry);
    _timer = Timer(
      Duration(milliseconds: kind == _Kind.error ? 4200 : 2800),
      _dismiss,
    );
  }

  static void _dismiss() {
    _timer?.cancel();
    _entry?.remove();
    _entry = null;
  }
}

enum _Kind { success, error, info }

class _ToastView extends StatefulWidget {
  const _ToastView({
    required this.message,
    required this.kind,
    required this.onClose,
  });

  final String message;
  final _Kind kind;
  final VoidCallback onClose;

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (icon, chip) = switch (widget.kind) {
      _Kind.success => (Icons.check_rounded, AppColors.primary),
      _Kind.error => (Icons.priority_high_rounded, const Color(0xFFFF8A80)),
      _Kind.info => (Icons.info_outline_rounded, AppColors.primary),
    };
    final slide = CurvedAnimation(parent: _c, curve: Curves.elasticOut);
    final fade = CurvedAnimation(
      parent: _c,
      curve: const Interval(0, 0.35, curve: Curves.easeOut),
    );
    final pop = CurvedAnimation(
      parent: _c,
      curve: const Interval(0.35, 1, curve: Curves.elasticOut),
    );

    return Positioned(
      top: MediaQuery.of(context).padding.top + 10,
      left: 16,
      right: 16,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) => Opacity(
          opacity: fade.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, -60 * (1 - slide.value)),
            child: Transform.scale(
              scale: 0.92 + 0.08 * slide.value.clamp(0.0, 1.2),
              child: child,
            ),
          ),
        ),
        child: Dismissible(
          key: UniqueKey(),
          direction: DismissDirection.up,
          onDismissed: (_) => widget.onClose(),
          child: GestureDetector(
            onTap: widget.onClose,
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 10, 18, 10),
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  boxShadow: AppShadows.floating,
                ),
                child: Row(
                  children: [
                    ScaleTransition(
                      scale: pop,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: chip,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, size: 20, color: AppColors.ink),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.message,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
