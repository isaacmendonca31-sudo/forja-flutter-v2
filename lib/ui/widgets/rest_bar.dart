// Cronômetro de descanso do PWA: anel, −15/+15 e tempos prontos.
import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../logic/format.dart';
import '../../logic/haptics.dart';
import '../../state/app_store.dart';
import '../theme.dart';
import 'common.dart';

class RestBar extends StatefulWidget {
  const RestBar({super.key});

  @override
  State<RestBar> createState() => _RestBarState();
}

class _RestBarState extends State<RestBar> {
  static const _presets = [60, 90, 120, 180];

  Timer? _timer;
  int? _shownSecond;
  double? _shownFraction;

  /// Compartilhado: a tela de baixo também tem um cronômetro montado.
  static DateTime? _notified;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // O timer só existe enquanto há descanso ativo; parado, não acorda.
    final active = StoreScope.of(context).restEnd != null;
    if (active && _timer == null) {
      _timer =
          Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
    } else if (!active) {
      _timer?.cancel();
      _timer = null;
      _shownSecond = null;
      _shownFraction = null;
    }
  }

  int _syncTick = 0;

  void _tick() {
    if (++_syncTick % 10 == 0) {
      StoreScope.of(context).syncRest();
    }
    if (!mounted) return;
    final store = StoreScope.of(context);
    final end = store.restEnd;
    if (end == null) return;
    if (!store.now.isBefore(end) && _notified != end) {
      _notified = end;
      if (store.settings.vibrate) {
        // Dois pulsos fortes pelo Vibrator direto: o HapticFeedback comum
        // some quando o feedback ao toque do aparelho está desligado.
        ForjaHaptics.forte();
      }
    }
    // Só reconstrói se o segundo exibido ou o anel mudaram de forma visível.
    final msLeft = end.difference(store.now).inMilliseconds;
    final second = (msLeft / 1000).ceil();
    final fraction = store.restSeconds <= 0
        ? 0.0
        : (msLeft / (store.restSeconds * 1000)).clamp(0.0, 1.0);
    if (second != _shownSecond ||
        _shownFraction == null ||
        (fraction - _shownFraction!).abs() > 0.002) {
      _shownSecond = second;
      _shownFraction = fraction;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final end = store.restEnd;
    if (end == null) return const SizedBox.shrink();
    final msLeft = end.difference(store.now).inMilliseconds;
    final left = (msLeft / 1000).ceil();
    final over = left <= 0;
    final fraction = store.restSeconds <= 0
        ? 0.0
        : (msLeft / (store.restSeconds * 1000)).clamp(0.0, 1.0);
    final accent = Theme.of(context).colorScheme.primary;
    final ink = over ? Forja.onAccent : Forja.text;
    final style = TextButton.styleFrom(
      foregroundColor: ink,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 6),
    );

    final panel = Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: over ? accent : const Color(0xF016191E),
        borderRadius: BorderRadius.circular(Forja.radius),
        border: Border.all(color: accent.withValues(alpha: 0.6)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x80000000), blurRadius: 24, offset: Offset(0, 8)),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: CustomPaint(
              painter: _RingPainter(fraction, over ? Forja.onAccent : accent),
              child: Center(
                child: FittedBox(
                  child: Text(
                  fmtClock(left),
                  style: TextStyle(
                    color: ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        over ? 'Descanso concluído' : 'Descanso',
                        maxLines: 2,
                        style: TextStyle(
                            color: ink, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (!over) ...[
                      TextButton(
                        style: style,
                        onPressed: () => store.addRest(-15),
                        child: const Text('−15'),
                      ),
                      TextButton(
                        style: style,
                        onPressed: () => store.addRest(15),
                        child: const Text('+15'),
                      ),
                    ],
                    TextButton(
                      style: style,
                      onPressed: store.stopRest,
                      child: Text(over ? 'Fechar' : 'Pular'),
                    ),
                  ],
                ),
                Row(
                  spacing: 6,
                  children: [
                    for (final seconds in _presets)
                      Expanded(
                        child: Pressable(
                          scale: 0.94,
                          label: _presetLabel(seconds),
                          onTap: () => store.startRest(seconds),
                          child: Container(
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(Forja.radiusPill),
                              border: Border.all(
                                  color: over
                                      ? Forja.onAccent
                                      : Forja.hairHi),
                            ),
                            child: Text(
                              fmtClock(seconds),
                              style: TextStyle(
                                  color: ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    // Um "pulso" quando o descanso termina.
    if (!over || !motionOn(context)) return panel;
    return TweenAnimationBuilder<double>(
      key: ValueKey(end),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      builder: (context, t, child) =>
          Transform.scale(scale: 1 + 0.035 * sin(t * pi), child: child),
      child: panel,
    );
  }
}

/// Rótulo falado dos tempos prontos ("1:30" não diz nada no leitor).
String _presetLabel(int seconds) {
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  final head = minutes == 1 ? 'Descanso de 1 minuto' : 'Descanso de $minutes minutos';
  return rest == 0 ? head : '$head e $rest segundos';
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.fraction, this.color);

  final double fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(4);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..color = Forja.borderStrong;
    canvas.drawArc(rect, 0, 2 * pi, false, paint);
    if (fraction > 0) {
      canvas.drawArc(
          rect, -pi / 2, 2 * pi * fraction, false, paint..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.color != color;
}
