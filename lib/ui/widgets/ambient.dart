// Fundo de luz: o redemoinho em shader do PWA, desenhado em 30% da
// resolução (teto 520×920) e a 30 quadros por segundo, como no PWA.
// A imagem é rasterizada de forma assíncrona fora do paint, para nunca
// travar a thread da interface; com o teclado aberto o fundo congela.
// Sem shader, ficam as duas manchas de luz derivando do PWA.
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
  final _look = _Look();

  /// Última imagem pronta do shader; o painter só desenha, não rasteriza.
  final _image = ValueNotifier<ui.Image?>(null);
  ui.FragmentShader? _shader;
  bool _shaderFailed = false;
  bool _rendering = false;
  bool _dirty = false;
  bool _resumed = true;
  Size? _size;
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
      if (mounted) setState(() => _shaderFailed = true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    if (_resumed) {
      _sync();
    } else {
      _ticker.stop();
      if (mounted) setState(() {}); // pausa também as manchas
    }
  }

  bool get _keyboardOpen =>
      WidgetsBinding.instance.platformDispatcher.views.first.viewInsets.bottom > 0;

  @override
  void didChangeMetrics() => _sync();

  bool get _animate => motionOn(context) && !_keyboardOpen && _resumed;

  void _sync() {
    // Com o teclado aberto (ou abrindo), o fundo congela: rasterizar o
    // shader a cada quadro disputava a thread com a animação do teclado.
    _look.theme = StoreScope.of(context).settings.theme;
    _look.intense = StoreScope.of(context).settings.motion == 'intense';
    if (_shader == null) {
      // Manchas: a cor acompanha tema/rank no próximo build.
      if (_shaderFailed && mounted) setState(() {});
      return;
    }
    if (_animate && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!_animate) {
      _ticker.stop();
      _look.snap();
      _render(); // quadro final estático, já na cor certa
    }
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    if (dt < 1 / 30) return;
    _last = elapsed;
    _look.step(min(dt, 0.1));
    _render();
  }

  /// Rasteriza um quadro em segundo plano e troca a imagem quando pronta.
  /// Se já houver um quadro em andamento, marca para gerar outro ao fim,
  /// sem enfileirar trabalho.
  void _render() {
    final effect = _shader;
    final size = _size;
    if (effect == null || size == null || size.isEmpty) return;
    if (_rendering) {
      _dirty = true;
      return;
    }
    // 30% da resolução, com piso e teto iguais aos do PWA.
    final width = max(64, min(520, (size.width * 0.3).round()));
    final height = max(64, min(920, (size.height * 0.3).round()));
    final color = _look.color ?? _look.target;
    final deep = paletteOf(_look.theme).deep;
    var i = 0;
    for (final value in [
      width.toDouble(),
      height.toDouble(),
      _look.time,
      color.r,
      color.g,
      color.b,
      deep.r,
      deep.g,
      deep.b,
      _look.rainbow,
    ]) {
      effect.setFloat(i++, value);
    }
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..shader = effect,
    );
    final picture = recorder.endRecording();
    _rendering = true;
    picture.toImage(width, height).then((image) {
      picture.dispose();
      _rendering = false;
      if (!mounted) {
        image.dispose();
        return;
      }
      final old = _image.value;
      _image.value = image;
      old?.dispose();
      if (_dirty) {
        _dirty = false;
        _render();
      }
    }, onError: (Object e) {
      picture.dispose();
      _rendering = false;
      debugPrint('Fundo: falha ao rasterizar quadro: $e');
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ambientRank.removeListener(_sync);
    _ticker.dispose();
    _image.value?.dispose();
    _image.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    if (size != _size) {
      _size = size;
      // Primeiro quadro (ou novo tamanho): gera fora do paint.
      if (_shader != null) _render();
    }
    return ColoredBox(
      color: Forja.bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: _shaderFailed
                ? _Blobs(
                    color: _look.color ?? _look.target,
                    animate: _animate,
                  )
                : CustomPaint(painter: _BackgroundPainter(_image)),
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

/// Só desenha a última imagem pronta, esticada para a tela toda.
class _BackgroundPainter extends CustomPainter {
  _BackgroundPainter(this.image) : super(repaint: image);

  final ValueNotifier<ui.Image?> image;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = image.value;
    if (frame == null || size.isEmpty) return;
    canvas.drawImageRect(
      frame,
      Rect.fromLTWH(0, 0, frame.width.toDouble(), frame.height.toDouble()),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_BackgroundPainter old) => old.image != image;
}

/// Alternativa sem shader, igual ao PWA: duas manchas de luz enormes
/// derivando devagar (46 s e 58 s, ida e volta). Paradas se o movimento
/// estiver reduzido ou o teclado aberto.
class _Blobs extends StatefulWidget {
  const _Blobs({required this.color, required this.animate});

  final Color color;
  final bool animate;

  @override
  State<_Blobs> createState() => _BlobsState();
}

class _BlobsState extends State<_Blobs> with TickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
      vsync: this, duration: const Duration(seconds: 46));
  late final AnimationController _b = AnimationController(
      vsync: this, duration: const Duration(seconds: 58));

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_Blobs old) {
    super.didUpdateWidget(old);
    if (old.animate != widget.animate) _sync();
  }

  void _sync() {
    if (widget.animate) {
      if (!_a.isAnimating) _a.repeat(reverse: true);
      if (!_b.isAnimating) _b.repeat(reverse: true);
    } else {
      _a.stop();
      _b.stop();
    }
  }

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_a, _b]),
      builder: (context, _) => CustomPaint(
        painter: _BlobsPainter(
          widget.color,
          Curves.easeInOut.transform(_a.value),
          Curves.easeInOut.transform(_b.value),
        ),
      ),
    );
  }
}

class _BlobsPainter extends CustomPainter {
  _BlobsPainter(this.color, this.ta, this.tb);

  final Color color;
  final double ta;
  final double tb;

  void _blob(Canvas canvas, Offset center, double radius,
      List<double> alphas, List<double> stops) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          radius,
          [for (final a in alphas) color.withValues(alpha: a)],
          stops,
        ),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final vmax = max(size.width, size.height) / 100;
    // Mancha 1: 120vmax, topo-esquerda, deriva (34, 26)vmax e escala 1,12.
    _blob(
      canvas,
      Offset((20 + 34 * ta) * vmax, (-2 + 26 * ta) * vmax),
      60 * vmax * (1 + 0.12 * ta),
      const [0.34, 0.14, 0],
      const [0, 0.48, 0.72],
    );
    // Mancha 2: 92vmax, base-direita, opacidade 0,7, deriva (-30, -28)vmax.
    _blob(
      canvas,
      Offset(size.width + (6 - 30 * tb) * vmax,
          size.height + (12 - 28 * tb) * vmax),
      46 * vmax * (1.05 - 0.13 * tb),
      const [0.21, 0.07, 0],
      const [0, 0.5, 0.72],
    );
  }

  @override
  bool shouldRepaint(_BlobsPainter old) =>
      old.color != color || old.ta != ta || old.tb != tb;
}
