import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../services/app_settings.dart';
import '../widgets/glass_box.dart';
import '../widgets/mochi_background.dart';

/// "Love Compatibility" landing screen (design #1).
class IntroScreen extends StatelessWidget {
  const IntroScreen({super.key, required this.onStart});

  /// Called when "Start Chat Test" is pressed.
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    return Scaffold(
      body: MochiBackground(
        kind: MochiBg.intro,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) {
              final h = c.maxHeight;
              return Stack(
                children: [
                  // top bar
                  Positioned(
                    left: 12,
                    right: 12,
                    top: 8,
                    height: 44,
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.maybePop(context),
                          icon: const Icon(Icons.chevron_left_rounded,
                              color: Colors.white, size: 36),
                        ),
                        Expanded(
                          child: Center(
                            child: Text('Love Compatibility',
                                style: mcText(17,
                                    w: FontWeight.w800, color: Colors.white)),
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              settings.update(musicOn: !settings.musicOn),
                          icon: Icon(
                              settings.musicOn
                                  ? Icons.music_note_rounded
                                  : Icons.music_off_rounded,
                              color: Colors.white,
                              size: 28),
                        ),
                      ],
                    ),
                  ),
                  // headline block
                  Positioned(
                    left: 28,
                    right: 20,
                    top: h * 0.205,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 15, vertical: 4),
                          decoration: BoxDecoration(
                            color: Mc.black,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: alpha(Colors.white, 0.35), width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                  color: alpha(Colors.white, 0.35),
                                  blurRadius: 10),
                            ],
                          ),
                          child: Text('MBTI Version',
                              style: mcText(18,
                                  w: FontWeight.w800, color: Colors.white)),
                        ),
                        const SizedBox(height: 6),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Text(
                              'Test Your\nLove Style',
                              style: mcText(50,
                                  w: FontWeight.w900,
                                  color: Mc.black,
                                  height: 1.02),
                            ),
                            Positioned(
                              left: 168,
                              top: 98,
                              child: CustomPaint(
                                size: const Size(140, 30),
                                painter: _SquigglePainter(),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Text(
                          "This test will help you uncover your love style,\nso you'll never be the same as your MBTI again~",
                          style: mcText(14,
                              w: FontWeight.w700,
                              color: const Color(0xFF2B1A6B),
                              height: 1.35),
                        ),
                        const SizedBox(height: 26),
                        _chips(),
                      ],
                    ),
                  ),
                  // start button + footer
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 8,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: onStart,
                          child: Container(
                            width: 259,
                            height: 46,
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            decoration: BoxDecoration(
                              color: Mc.black,
                              borderRadius: BorderRadius.circular(23),
                              boxShadow: [
                                BoxShadow(
                                    color: alpha(Mc.accent, 0.35),
                                    blurRadius: 16,
                                    offset: const Offset(0, 5)),
                              ],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Center(
                                    child: Text('Start Chat Test',
                                        style: mcText(17.5,
                                            w: FontWeight.w800,
                                            color: Colors.white)),
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded,
                                    color: Colors.white, size: 24),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.diamond_outlined,
                                size: 14, color: Mc.accent),
                            const SizedBox(width: 6),
                            Text('Discover Your Love Personality with Myers–Briggs',
                                style: mcText(10.5,
                                    w: FontWeight.w600, color: Mc.accent)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _chips() {
    Widget chip(String t) => GlassBox(
          radius: 20,
          height: 37,
          opacity: 0.42,
          glow: false,
          child: Center(
            child: Text(t, style: mcText(14.5, w: FontWeight.w800, color: Mc.accent)),
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(flex: 10, child: chip('Your Love Style')),
              const SizedBox(width: 9),
              Expanded(flex: 12, child: chip('Your Soulmate Type')),
            ],
          ),
          const SizedBox(height: 9),
          chip('Perfect Match'),
        ],
      ),
    );
  }
}

/// Hand-drawn pink underline with a loop and a tiny heart.
class _SquigglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 280;
    final sy = size.height / 60;
    Offset p(double x, double y) => Offset(x * sx, y * sy);
    final path = Path()
      ..moveTo(p(0, 30).dx, p(0, 30).dy)
      ..cubicTo(p(40, 38).dx, p(40, 38).dy, p(90, 46).dx, p(90, 46).dy,
          p(140, 40).dx, p(140, 40).dy)
      ..cubicTo(p(168, 36).dx, p(168, 36).dy, p(172, 54).dx, p(172, 54).dy,
          p(150, 54).dx, p(150, 54).dy)
      ..cubicTo(p(128, 54).dx, p(128, 54).dy, p(136, 30).dx, p(136, 30).dy,
          p(165, 33).dx, p(165, 33).dy)
      ..cubicTo(p(200, 36).dx, p(200, 36).dy, p(245, 22).dx, p(245, 22).dy,
          p(268, 8).dx, p(268, 8).dy);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3
      ..shader = const LinearGradient(
        colors: [Color(0xFFFF2D9B), Color(0xFFFF6EC7)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, paint);
    // heart
    final hc = p(272, 6);
    final heart = Path()
      ..moveTo(hc.dx, hc.dy + 4)
      ..cubicTo(hc.dx - 7, hc.dy - 2, hc.dx - 2, hc.dy - 7, hc.dx, hc.dy - 3)
      ..cubicTo(hc.dx + 2, hc.dy - 7, hc.dx + 7, hc.dy - 2, hc.dx, hc.dy + 4);
    canvas.drawPath(heart, Paint()..color = const Color(0xFFFF4FB0));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
