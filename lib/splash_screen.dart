import 'package:flutter/material.dart';
import 'theme.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _a =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..forward();

  @override
  void initState() {
    super.initState();
    _a.addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    });
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  double _seg(double from, double to) =>
      Curves.easeOutCubic.transform(((_a.value - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBF8F1),
      body: AnimatedBuilder(
        animation: _a,
        builder: (context, _) {
          final logo = _seg(0.0, 0.3);
          final word = _seg(0.25, 0.5);
          final out = 1 - _seg(0.88, 1.0);
          return Opacity(
            opacity: out,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Opacity(
                    opacity: logo,
                    child: Transform.scale(
                      scale: 0.8 + 0.2 * logo,
                      child: Image.asset('assets/wasl-mark.png', width: 220),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Opacity(
                    opacity: word,
                    child: Transform.translate(
                      offset: Offset(0, 12 * (1 - word)),
                      child: const Text('وصل',
                          style: TextStyle(color: waslPurple, fontSize: 56, fontWeight: FontWeight.w600, height: 1)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
