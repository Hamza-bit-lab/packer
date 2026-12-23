import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'motion.dart';

/// A round icon with soft rings around it, shared by the empty and error views.
class _StateBadge extends StatelessWidget {
  const _StateBadge({
    required this.icon,
    required this.color,
    required this.soft,
  });

  final IconData icon;
  final Color color;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      height: 132,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: soft.withValues(alpha: 0.45),
            ),
          ),
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: soft.withValues(alpha: 0.8),
            ),
          ),
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.18),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(icon, size: 34, color: color),
          ),
        ],
      ),
    );
  }
}

class _StateContent extends StatelessWidget {
  const _StateContent({
    required this.badge,
    required this.title,
    required this.message,
    this.actions = const [],
  });

  final Widget badge;
  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: FadeSlideIn(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            badge,
            const SizedBox(height: 22),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}

/// Lays [child] in the middle of the available space and scrolls if the space
/// is too short. With [onRefresh] pulling down also reloads.
Widget _centered(Widget child, Future<void> Function()? onRefresh) {
  const padding = EdgeInsets.symmetric(horizontal: 28, vertical: 24);
  return LayoutBuilder(
    builder: (context, box) {
      final centered = Center(
        child: Padding(padding: padding, child: child),
      );
      // Inside a list or other unbounded parent: just size to the content.
      if (!box.maxHeight.isFinite) return centered;

      final scroll = SingleChildScrollView(
        physics: onRefresh != null
            ? const AlwaysScrollableScrollPhysics()
            : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: centered,
        ),
      );
      if (onRefresh == null) return scroll;
      return RefreshIndicator(
        onRefresh: onRefresh,
        color: AppColors.primary,
        child: scroll,
      );
    },
  );
}

/// Friendly "nothing here yet" screen with at most one clear next step.
/// Pass [onRefresh] when it fills a screen, so pulling down reloads.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
    this.onRefresh,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    return _centered(
      _StateContent(
        badge: _StateBadge(
          icon: icon,
          color: AppColors.accent,
          soft: AppColors.primarySoft,
        ),
        title: title,
        message: message,
        actions: [
          if (actionLabel != null) ...[
            const SizedBox(height: 24),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
          if (secondaryLabel != null) ...[
            const SizedBox(height: 6),
            TextButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
          ],
        ],
      ),
      onRefresh,
    );
  }
}

/// Shown when loading failed. Retry shows a spinner until the reload ends.
class ErrorState extends StatefulWidget {
  const ErrorState({
    super.key,
    required this.onRetry,
    this.title = "Couldn't load this",
    this.message = 'Check your internet connection and try again.',
  });

  final FutureOr<void> Function() onRetry;
  final String title;
  final String message;

  @override
  State<ErrorState> createState() => _ErrorStateState();
}

class _ErrorStateState extends State<ErrorState> {
  bool _retrying = false;

  Future<void> _retry() async {
    setState(() => _retrying = true);
    try {
      await widget.onRetry();
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _centered(
      _StateContent(
        badge: const _StateBadge(
          icon: Icons.cloud_off_rounded,
          color: AppColors.error,
          soft: AppColors.errorSoft,
        ),
        title: widget.title,
        message: widget.message,
        actions: [
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _retrying ? null : _retry,
            icon: _retrying
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded, size: 18),
            label: Text(_retrying ? 'Trying…' : 'Try again'),
          ),
        ],
      ),
      null,
    );
  }
}
