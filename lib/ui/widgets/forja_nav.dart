// Cabeçalho da marca e navegação em pílula flutuante do PWA.
import 'package:material_ui/material_ui.dart';

import '../../state/app_store.dart';
import '../theme.dart';
import 'common.dart';

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.paddingOf(context).top + 6, 16, 6),
      decoration: const BoxDecoration(
        color: Color(0x9907080A),
        border: Border(bottom: BorderSide(color: Forja.hair)),
      ),
      child: Row(
        children: [
          CustomPaint(
            size: const Size(26, 26),
            painter: _LogoPainter(Theme.of(context).colorScheme.primary),
          ),
          const SizedBox(width: 10),
          const Text(
            'FORJA',
            style: TextStyle(
                fontWeight: FontWeight.w900, letterSpacing: 3, fontSize: 17),
          ),
        ],
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 32);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 32, 32), const Radius.circular(8)),
      Paint()..color = color,
    );
    final f = Path()
      ..moveTo(10, 7)
      ..relativeLineTo(13, 0)
      ..relativeLineTo(0, 4.2)
      ..lineTo(14.6, 11.2)
      ..relativeLineTo(0, 3.4)
      ..lineTo(21, 14.6)
      ..relativeLineTo(0, 4.2)
      ..relativeLineTo(-6.4, 0)
      ..lineTo(14.6, 25)
      ..lineTo(10, 25)
      ..close();
    canvas.drawPath(f, Paint()..color = const Color(0xFF0E0F12));
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.color != color;
}

class ForjaNav extends StatelessWidget {
  const ForjaNav({super.key});

  static const _items = [
    (Icons.fitness_center, 'Treino'),
    (Icons.show_chart, 'Evolução'),
    (Icons.schedule, 'Histórico'),
    (Icons.book_outlined, 'Biblioteca'),
    (Icons.tune, 'Ajustes'),
  ];

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final radius = BorderRadius.circular(26);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: ClipRRect(
          borderRadius: radius,
          // Sem BackdropFilter: borrar o fundo animado a cada quadro custava
          // GPU e bateria; fundo quase opaco dá o mesmo visual.
          child: Container(
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xEB0E1014),
                borderRadius: radius,
                border: Border.all(color: Forja.hairHi),
              ),
              child: Stack(
                children: [
                  // Indicador que desliza até a aba ativa.
                  AnimatedAlign(
                    duration: motionOn(context)
                        ? const Duration(milliseconds: 300)
                        : Duration.zero,
                    curve: Forja.ease,
                    alignment: Alignment(-1 + store.tab / 2, 0),
                    child: FractionallySizedBox(
                      widthFactor: 0.2,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(
                              bottom: BorderSide(color: accent, width: 2)),
                          gradient: RadialGradient(
                            center: Alignment.bottomCenter,
                            radius: 0.9,
                            colors: [
                              accent.withValues(alpha: 0.28),
                              accent.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < _items.length; i++)
                        Expanded(child: _item(context, store, i, accent)),
                    ],
                  ),
                ],
              ),
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, AppStore store, int i, Color accent) {
    final selected = store.tab == i;
    final color = selected ? accent : Forja.muted;
    final (icon, label) = _items[i];
    return Semantics(
      selected: selected,
      child: Pressable(
      scale: 0.94,
      label: label,
      onTap: () {
        // A partir do treino, volta para a raiz antes de trocar de aba.
        Navigator.of(context).popUntil((r) => r.isFirst);
        store.setTab(i);
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 23),
          const SizedBox(height: 2),
          FittedBox(
            child: Text(
              label,
              style: TextStyle(
                  color: color, fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
