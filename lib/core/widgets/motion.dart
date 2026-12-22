import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared motion primitives so every screen moves the same way.
///
/// Rules: entrances are short (420ms) and staggered by 55ms; presses scale to
/// 0.97 with a light haptic; nothing loops except the single plane on Home.
class Motion {
  Motion._();

  static const Duration enter = Duration(milliseconds: 420);
  static const Duration quick = Duration(milliseconds: 160);
  static const Duration stagger = Duration(milliseconds: 55);
  static const Curve curve = Curves.easeOutCubic;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;
}

/// Fades and slides its child up on first build. Use [index] to stagger a
/// list or a column of sections (capped so long lists don't wait).
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.delay,
    this.offset = 18,
  });

  final Widget child;
  final int index;

  /// Overrides [index] when you want an exact delay.
  final Duration? delay;
  final double offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.enter,
  );
  late final Animation<double> _curved = CurvedAnimation(
    parent: _controller,
    curve: Motion.curve,
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final wait = widget.delay ?? Motion.stagger * widget.index.clamp(0, 8);
    if (wait == Duration.zero) {
      _controller.forward();
    } else {
      _timer = Timer(wait, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return widget.child;
    return AnimatedBuilder(
      animation: _curved,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curved.value,
        child: Transform.translate(
          offset: Offset(0, (1 - _curved.value) * widget.offset),
          child: child,
        ),
      ),
    );
  }
}

/// Scales its child down slightly while a finger is on it. Listens with a
/// [Listener], so it never steals taps from the child's own InkWell.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.scale = 0.97});

  final Widget child;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) {
        _set(true);
        HapticFeedback.selectionClick();
      },
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: Motion.quick,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// A plane that glides along a line, then loops. Sits between two city codes.
class FlightLine extends StatefulWidget {
  const FlightLine({
    super.key,
    required this.lineColor,
    required this.planeColor,
    this.animate = true,
  });

  final Color lineColor;
  final Color planeColor;
  final bool animate;

  @override
  State<FlightLine> createState() => _FlightLineState();
}

class _FlightLineState extends State<FlightLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = !widget.animate || Motion.reduced(context);
    return LayoutBuilder(
      builder: (context, box) {
        const plane = 22.0;
        final travel = box.maxWidth - plane;
        return SizedBox(
          height: 24,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = still
                  ? 0.5
                  : Curves.easeInOut.transform(_controller.value);
              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Positioned.fill(
                    child: Center(
                      child: CustomPaint(
                        size: Size(box.maxWidth, 2),
                        painter: _DashPainter(widget.lineColor),
                      ),
                    ),
                  ),
                  Positioned(
                    left: travel * t,
                    child: Opacity(
                      opacity: still ? 1 : (t < 0.08 || t > 0.92 ? 0.3 : 1),
                      child: RotatedBox(
                        quarterTurns: 1,
                        child: Icon(
                          Icons.airplanemode_active_rounded,
                          color: widget.planeColor,
                          size: plane,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    const dash = 5.0;
    const gap = 5.0;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset((x + dash).clamp(0, size.width), size.height / 2),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// Gently fades its child in and out to draw the eye (e.g. a pending dot).
class Blink extends StatefulWidget {
  const Blink({super.key, required this.child, this.min = 0.3});

  final Widget child;
  final double min;

  @override
  State<Blink> createState() => _BlinkState();
}

class _BlinkState extends State<Blink> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(
        begin: widget.min,
        end: 1,
      ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: widget.child,
    );
  }
}

/// A soft coloured glow that breathes around [child]: "tap me / look here".
class PulseGlow extends StatefulWidget {
  const PulseGlow({
    super.key,
    required this.child,
    required this.color,
    this.radius = 14,
    this.active = true,
  });

  final Widget child;
  final Color color;
  final double radius;
  final bool active;

  @override
  State<PulseGlow> createState() => _PulseGlowState();
}

class _PulseGlowState extends State<PulseGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.active || MediaQuery.of(context).disableAnimations) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.18 + 0.32 * t),
                blurRadius: 4 + 12 * t,
                spreadRadius: 4 * t,
              ),
            ],
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
