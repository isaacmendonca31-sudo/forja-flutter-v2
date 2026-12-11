// Abertura do PWA: martelo bate na bigorna, saltam faíscas, aparece FORJA.
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class Splash extends StatefulWidget {
  const Splash({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..forward().whenComplete(widget.onDone);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: widget.onDone, // toque pula
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          // Linha do tempo original (1200 ms) comprimida para 800 ms.
          final ms = _controller.value * 1200;
          final fade = 1 - ((ms - 900) / 300).clamp(0.0, 1.0);
          final word = ((ms - 450) / 400).clamp(0.0, 1.0);
          return Opacity(
            opacity: fade,
            child: Material(
              color: const Color(0xFF08090B),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CustomPaint(
                    size: const Size(120, 120),
                    painter: _AnvilPainter(ms, accent),
                  ),
                  const SizedBox(height: 10),
                  Opacity(
                    opacity: word,
                    child: Text(
                      'FORJA',
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 6.4,
                        fontSize: 16,
                      ),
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

class _AnvilPainter extends CustomPainter {
  _AnvilPainter(this.ms, this.accent);

  final double ms;
  final Color accent;

  /// -38° → 14° → 6° → 0°, entre 150 e 850 ms.
  double get _angle {
    final t = Forja.ease.transform(((ms - 150) / 700).clamp(0.0, 1.0));
    double between(double a, double b, double from, double to) =>
        a + (b - a) * ((t - from) / (to - from));
    if (t < 0.55) return between(-38, 14, 0, 0.55);
    if (t < 0.7) return between(14, 6, 0.55, 0.7);
    return between(6, 0, 0.7, 1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 96);
    final anvil = Path()
      ..moveTo(14, 56)
      ..lineTo(68, 56)
      ..cubicTo(72, 56, 74, 54, 76, 51)
      ..lineTo(58, 51)
      ..cubicTo(52, 51, 48, 47, 44, 47)
      ..lineTo(22, 47)
      ..cubicTo(18, 47, 14, 50, 14, 56)
      ..close()
      ..moveTo(34, 58)
      ..lineTo(54, 58)
      ..lineTo(57, 66)
      ..lineTo(31, 66)
      ..close()
      ..addRect(const Rect.fromLTWH(26, 66, 44, 6));
    canvas.drawPath(anvil, Paint()..color = const Color(0xFF3A3F49));
    canvas.drawPath(
      anvil,
      Paint()
        ..color = const Color(0xFF6A7280)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    canvas.save();
    canvas.translate(70, 48);
    canvas.rotate(_angle * pi / 180);
    canvas.translate(-70, -48);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(58, 14, 5, 34), const Radius.circular(2.5)),
      Paint()..color = const Color(0xFF9A6B3D),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(50, 10, 22, 11), const Radius.circular(3)),
      Paint()..color = const Color(0xFFC3C9D3),
    );
    canvas.restore();

    const sparks = [
      (Offset(46, 52), 2.0, -14.0, 520),
      (Offset(52, 48), 1.6, 16.0, 560),
      (Offset(41, 48), 1.4, 2.0, 600),
    ];
    for (final (origin, radius, dx, start) in sparks) {
      final t = (ms - start) / 500;
      if (t < 0 || t > 1) continue;
      final eased = Curves.easeOut.transform(t);
      canvas.drawCircle(
        origin + Offset(dx * eased, -22 * eased),
        radius * (1 + 1.4 * eased),
        Paint()..color = accent.withValues(alpha: 1 - eased),
      );
    }
  }

  @override
  bool shouldRepaint(_AnvilPainter old) => old.ms != ms;
}
