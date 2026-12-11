import 'package:material_ui/material_ui.dart';

import '../../logic/format.dart';

/// Linha "− valor +" com alvos grandes. Tocar no valor abre o teclado.
class NumberStepper extends StatelessWidget {
  const NumberStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    required this.onTapValue,
  });

  final String label;
  final String value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onTapValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        IconButton.filledTonal(
          key: Key('menos-$label'),
          tooltip: 'Diminuir $label',
          iconSize: 32,
          style: IconButton.styleFrom(minimumSize: const Size(72, 60)),
          onPressed: onMinus,
          icon: const Icon(Icons.remove),
        ),
        Expanded(
          child: InkWell(
            key: Key('valor-$label'),
            onTap: onTapValue,
            borderRadius: BorderRadius.circular(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  child: Text(
                    value,
                    style: theme.textTheme.displaySmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(label, style: theme.textTheme.labelMedium),
              ],
            ),
          ),
        ),
        IconButton.filledTonal(
          key: Key('mais-$label'),
          tooltip: 'Aumentar $label',
          iconSize: 32,
          style: IconButton.styleFrom(minimumSize: const Size(72, 60)),
          onPressed: onPlus,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

/// Digitação direta. Nulo se cancelado ou fora do intervalo.
Future<double?> askNumber(
  BuildContext context, {
  required String title,
  required double min,
  required double max,
  bool decimal = false,
  double? initial,
}) {
  return showDialog<double>(
    context: context,
    builder: (context) => _NumberDialog(
      title: title,
      min: min,
      max: max,
      decimal: decimal,
      initial: initial,
    ),
  );
}

class _NumberDialog extends StatefulWidget {
  const _NumberDialog({
    required this.title,
    required this.min,
    required this.max,
    required this.decimal,
    this.initial,
  });

  final String title;
  final double min;
  final double max;
  final bool decimal;
  final double? initial;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    final text =
        initial == null ? '' : fmtNum(initial).replaceAll('.', '');
    _controller = TextEditingController(text: text)
      ..selection = TextSelection(baseOffset: 0, extentOffset: text.length);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final v = parseDecimal(_controller.text);
    final whole = v != null && v == v.roundToDouble();
    if (v == null ||
        v < widget.min ||
        v > widget.max ||
        (!widget.decimal && !whole)) {
      setState(() => _error =
          'Digite de ${fmtNum(widget.min)} a ${fmtNum(widget.max)}');
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType:
            TextInputType.numberWithOptions(decimal: widget.decimal),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.displaySmall,
        decoration: InputDecoration(errorText: _error),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('OK')),
      ],
    );
  }
}
