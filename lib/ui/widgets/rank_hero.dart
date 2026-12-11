// Revelação do rank no resumo, com os efeitos do PWA por nota.
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../logic/rank.dart';
import 'common.dart';

class RankHero extends StatefulWidget {
  const RankHero(this.rank, {super.key, required this.effects, this.intense = false});

  final Rank rank;
  final bool effects;
  final bool intense;

  @override
  State<RankHero> createState() => _RankHeroState();
}

class _RankHeroState extends State<RankHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.effects && motionOn(context)) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rank = widget.rank;
    final color = rankColor(context, rank);
    final big = rank == Rank.s || rank == Rank.sss;
    final particles = !widget.effects
        ? 0
        : switch (rank) {
            Rank.a => 6,
            Rank.s => 14,
            Rank.sss => 22,
            _ => 0,
          };

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final ms = _controller.value * 2800;
        // S e SSS crescem de 0,6 passando por 1,12.
        var scale = 1.0;
        if (big) {
          final t = (ms / 950).clamp(0.0, 1.0);
          scale = t < 0.6 ? 0.6 + 0.52 * (t / 0.6) : 1.12 - 0.12 * ((t - 0.6) / 0.4);
        }
        // A pulsa duas vezes.
        final pulse = rank == Rank.a ? (ms / 1400) % 1 : 0.0;
        // B e A ganham um reflexo atravessando.
        final sheen = ((ms - 500) / 1100).clamp(0.0, 1.0);
        return SizedBox(
          height: 118,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: scale,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      if (widget.effects)
                        BoxShadow(
                          color: color.withValues(alpha: big ? 0.6 : 0.4),
                          blurRadius: big ? 40 : 22,
                          blurStyle: BlurStyle.outer,
                        ),
                      if (pulse > 0 && ms < 2800)
                        BoxShadow(
                          color: color.withValues(alpha: 0.5 * (1 - pulse)),
                          spreadRadius: 14 * pulse,
                          blurStyle: BlurStyle.outer,
                        ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: Stack(
                      children: [
                        RankBadge(rank, size: 88),
                        if (widget.effects &&
                            (rank == Rank.a || rank == Rank.b) &&
                            sheen > 0 &&
                            sheen < 1)
                          Positioned.fill(
                            child: FractionalTranslation(
                              translation: Offset(-1.2 + 2.4 * sheen, 0),
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    stops: [0.35, 0.5, 0.65],
                                    colors: [
                                      Color(0x00FFFFFF),
                                      Color(0x59FFFFFF),
                                      Color(0x00FFFFFF),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (particles > 0 && ms < 1500)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _Particles(
                        ms,
                        (particles * (widget.intense ? 1.5 : 1)).round(),
                        rank == Rank.sss
                            ? const [
                                Color(0xFFFFC233),
                                Color(0xFF62B4FF),
                                Color(0xFFB894FF),
                              ]
                            : [color],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Particles extends CustomPainter {
  _Particles(this.ms, this.count, this.colors);

  final double ms;
  final int count;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(7); // mesmas trajetórias a cada quadro
    final center = size.center(Offset.zero);
    for (var k = 0; k < count; k++) {
      final angle = 2 * pi * k / count + random.nextDouble() * 0.4;
      final distance = 60 + random.nextDouble() * 90;
      final delay = random.nextDouble() * 180;
      final radius = 1.5 + random.nextDouble() * 2;
      final t = (ms - delay) / 1200;
      if (t < 0 || t > 1) continue;
      final eased = Curves.easeOutCubic.transform(t);
      final alpha = t < 0.15 ? t / 0.15 : 1 - (t - 0.15) / 0.85;
      final at = center +
          Offset(cos(angle) * distance, sin(angle) * distance - 30) * eased;
      final color = colors[k % colors.length];
      canvas.drawCircle(
        at,
        radius * 2.4,
        Paint()
          ..color = color.withValues(alpha: alpha * 0.8)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(
          at, radius, Paint()..color = Colors.white.withValues(alpha: alpha));
    }
  }

  @override
  bool shouldRepaint(_Particles old) => old.ms != ms;
}
