import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../logic/format.dart';

/// Gráfico de linha simples (um ponto por treino).
class LineChart extends StatelessWidget {
  const LineChart({super.key, required this.values, required this.labels});

  final List<double> values;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final low = values.reduce(min);
    final high = values.reduce(max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Máx. ${fmtNum(high, 1)}   Mín. ${fmtNum(low, 1)}',
            style: theme.textTheme.labelMedium),
        const SizedBox(height: 8),
        SizedBox(
          height: 160,
          width: double.infinity,
          child: CustomPaint(
            painter: _ChartPainter(values, theme.colorScheme.primary),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(labels.first, style: theme.textTheme.labelSmall),
            Text(labels.last, style: theme.textTheme.labelSmall),
          ],
        ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final low = values.reduce(min);
    final high = values.reduce(max);
    final range = high - low;
    Offset point(int i) {
      final x = values.length == 1
          ? size.width / 2
          : 6 + (size.width - 12) * i / (values.length - 1);
      final y = range == 0
          ? size.height / 2
          : 6 + (size.height - 12) * (1 - (values[i] - low) / range);
      return Offset(x, y);
    }

    final line = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(point(i).dx, point(i).dy);
    }
    canvas.drawPath(path, line);
    final dot = Paint()..color = color;
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(point(i), 4, dot);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.values != values || old.color != color;
}
