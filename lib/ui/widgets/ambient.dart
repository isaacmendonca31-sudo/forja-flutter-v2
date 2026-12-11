// Fundo de luz: o redemoinho em shader do PWA, desenhado em 25% da resolução
// e a 20 quadros por segundo, pausado com o teclado aberto. Sem shader,
// fica um degradê parado.
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../logic/rank.dart';
import '../../state/app_store.dart';
import '../theme.dart';
import 'common.dart';

/// Rank em exibição (resumo e detalhe): tinge o fundo.
final ValueNotifier<Rank?> ambientRank = ValueNotifier<Rank?>(null);

class AmbientBackground extends StatefulWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<AmbientBackground>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  final _frame = ValueNotifier<int>(0);
  final _look = _Look();
  ui.FragmentShader? _shader;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_tick);
    ambientRank.addListener(_sync);
    _load();
  }

  Future<void> _load() async {
    try {
      final program =
          await ui.FragmentProgram.fromAsset('shaders/forja_bg.frag');
      if (!mounted) return;
      setState(() => _shader = program.fragmentShader());
      _sync();
    } catch (e) {
      debugPrint('Fundo sem shader: $e');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sync();
    } else {
      _ticker.stop();
    }
  }

  bool get _keyboardOpen =>
      WidgetsBinding.instance.platformDispatcher.views.first.viewInsets.bottom > 0;

  @override
  void didChangeMetrics() => _sync();

  void _sync() {
    // Com o teclado aberto (ou abrindo), o fundo congela: rasterizar o
    // shader a cada quadro disputava a thread com a animação do teclado.
    final animate = _shader != null && motionOn(context) && !_keyboardOpen;
    _look.theme = StoreScope.of(context).settings.theme;
    _look.intense = StoreScope.of(context).settings.motion == 'intense';
    if (animate && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!animate) {
      _ticker.stop();
      _look.snap();
      _frame.value++;
    }
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    if (dt < 0.05) return;
    _last = elapsed;
    _look.step(min(dt, 0.1));
    _frame.value++;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ambientRank.removeListener(_sync);
    _ticker.dispose();
    _frame.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Forja.bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _BackgroundPainter(_shader, _look, _frame),
            ),
          ),
          // Escurece topo e base para o texto continuar legível.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, 0.22, 0.7, 1],
                colors: [
                  Color(0x8C08090B),
                  Color(0x0008090B),
                  Color(0x0008090B),
                  Color(0x9908090B),
                ],
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _Look {
  String theme = 'green';
  bool intense = false;
  double time = 12;
  double rainbow = 0;
  Color? color;

  Color get target => switch (ambientRank.value) {
        Rank.c => const Color(0xFFFFC233),
        Rank.b => const Color(0xFF59A8FF),
        Rank.s => const Color(0xFFB88CFF),
        _ => paletteOf(theme).accent,
      };

  void step(double dt) {
    time += dt * (intense ? 1.7 : 1);
    color = Color.lerp(color ?? target, target, 0.06);
    rainbow += ((ambientRank.value == Rank.sss ? 1 : 0) - rainbow) * 0.05;
  }

  void snap() {
    color = target;
    rainbow = ambientRank.value == Rank.sss ? 1 : 0;
  }
}

class _BackgroundPainter extends CustomPainter {
  _BackgroundPainter(this.shader, this.look, Listenable repaint)
      : super(repaint: repaint);

  final ui.FragmentShader? shader;
  final _Look look;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final color = look.color ?? look.target;
    final effect = shader;
    if (effect == null) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(size.width * 0.1, 0),
            size.height * 0.75,
            [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
          ),
      );
      return;
    }
    final width = max(64, (size.width * 0.25).round());
    final height = max(64, (size.height * 0.25).round());
    final deep = paletteOf(look.theme).deep;
    var i = 0;
    for (final value in [
      width.toDouble(),
      height.toDouble(),
      look.time,
      color.r,
      color.g,
      color.b,
      deep.r,
      deep.g,
      deep.b,
      look.rainbow,
    ]) {
      effect.setFloat(i++, value);
    }
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..shader = effect,
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
    image.dispose();
    picture.dispose();
  }

  @override
  bool shouldRepaint(_BackgroundPainter old) => true;
}
