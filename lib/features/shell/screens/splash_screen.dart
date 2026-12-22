import 'package:flutter/material.dart';

/// Matches the native launch screen (mint green, centred mark) so the
/// hand-off from system splash to Flutter is invisible; the tagline and
/// progress ring then fade in underneath.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _butter = Color(0xFF6EE7B7);
  static const _espresso = Color(0xFF0D2321);

  late final AnimationController _controller;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _textFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.25, 0.8, curve: Curves.easeOut),
    );
    _textSlide = Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.25, 0.8, curve: Curves.easeOutCubic),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _butter,
      body: Stack(
        children: [
          Center(
            child: Image.asset(
              'assets/brand/splash_logo.png',
              width: 160,
              height: 160,
              semanticLabel: 'Packer',
            ),
          ),
          Align(
            alignment: const Alignment(0, 0.42),
            child: FadeTransition(
              opacity: _textFade,
              child: SlideTransition(
                position: _textSlide,
                child: const Text(
                  'Carried by someone already going there',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _espresso,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 56,
            left: 0,
            right: 0,
            child: FadeTransition(
              opacity: _textFade,
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: _espresso,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
