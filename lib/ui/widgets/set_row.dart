import 'package:material_ui/material_ui.dart';

import '../../logic/format.dart';
import '../../models/models.dart';
import '../theme.dart';
import 'common.dart';

String _plain(double? v) => v == null ? '' : fmtNum(v).replaceAll('.', '');

/// Uma série: nº, carga, repetições e ✓. O texto de fundo é a sugestão.
class SetRow extends StatefulWidget {
  const SetRow({
    super.key,
    required this.id,
    required this.number,
    required this.set,
    required this.weightHint,
    required this.repsHint,
    required this.isNext,
    required this.onChanged,
    required this.onToggle,
  });

  /// Usado nas chaves dos campos.
  final String id;
  final int number;
  final DraftSet set;
  final double? weightHint;
  final int? repsHint;
  final bool isNext;
  final VoidCallback onChanged;

  /// Marca ou desmarca. Devolve quais campos estão inválidos.
  final ({bool weight, bool reps}) Function(String weight, String reps)
      onToggle;

  @override
  State<SetRow> createState() => _SetRowState();
}

class _SetRowState extends State<SetRow> {
  late final TextEditingController _weight =
      TextEditingController(text: _plain(widget.set.weight));
  late final TextEditingController _reps =
      TextEditingController(text: widget.set.reps?.toString() ?? '');
  ({bool weight, bool reps}) _invalid = (weight: false, reps: false);
  final _weightFocus = FocusNode();
  final _repsFocus = FocusNode();

  @override
  void didUpdateWidget(SetRow old) {
    super.didUpdateWidget(old);
    // Só reescreve o campo se o valor mudou por fora (ex.: "Usar X kg").
    if (parseDecimal(_weight.text) != widget.set.weight) {
      _weight.text = _plain(widget.set.weight);
    }
    if (int.tryParse(_reps.text) != widget.set.reps) {
      _reps.text = widget.set.reps?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _weight.dispose();
    _reps.dispose();
    _weightFocus.dispose();
    _repsFocus.dispose();
    super.dispose();
  }

  void _confirm() {
    final result = widget.onToggle(_weight.text, _reps.text);
    if (mounted) setState(() => _invalid = result);
  }

  Widget _field({
    required Key key,
    required TextEditingController controller,
    required String hint,
    required String label,
    required bool invalid,
    required bool decimal,
    required ValueChanged<String> onChanged,
    required FocusNode focusNode,
    required TextInputAction action,
    required VoidCallback onSubmitted,
  }) {
    final accent = Theme.of(context).colorScheme.primary;
    final done = widget.set.done;
    final border = done
        ? Colors.transparent
        : invalid
            ? Forja.danger
            : widget.isNext
                ? accent.withValues(alpha: 0.8)
                : Forja.borderStrong;
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Forja.radiusSmall),
      borderSide: BorderSide(color: border),
    );
    return Expanded(
      child: Semantics(
        label: 'Série ${widget.number}, $label',
        child: TextField(
          key: key,
          controller: controller,
          focusNode: focusNode,
          readOnly: done,
          // Avanço pelo teclado: carga → reps → confirmar a série.
          textInputAction: action,
          onSubmitted: (_) => onSubmitted(),
          textAlign: TextAlign.center,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          // Mantém o campo visível acima do teclado e do descanso.
          scrollPadding: const EdgeInsets.only(bottom: 160),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: done ? Forja.success : Forja.text,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.w700, color: Forja.muted),
            filled: !done,
            enabledBorder: shape,
            focusedBorder: done
                ? shape
                : shape.copyWith(
                    borderSide: BorderSide(color: accent, width: 2)),
          ),
          onChanged: (text) {
            onChanged(text);
            widget.onChanged();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.set.done;
    final weightHint = widget.weightHint;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.fromLTRB(0, 4, 4, 4),
      decoration: BoxDecoration(
        color: done ? Forja.successSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: done ? Forja.successBorder : Colors.transparent),
      ),
      child: Row(
        spacing: 8,
        children: [
          SizedBox(
            width: 30,
            child: Text(
              '${widget.number}',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: done ? Forja.success : Forja.muted),
            ),
          ),
          _field(
            key: Key('kg-${widget.id}'),
            controller: _weight,
            hint: weightHint == null ? 'kg' : _plain(weightHint),
            label: 'carga em quilos',
            invalid: _invalid.weight,
            decimal: true,
            onChanged: (t) {
              widget.set.weight = parseDecimal(t);
              _invalid = (weight: false, reps: _invalid.reps);
            },
            focusNode: _weightFocus,
            action: TextInputAction.next,
            onSubmitted: () => _repsFocus.requestFocus(),
          ),
          _field(
            key: Key('reps-${widget.id}'),
            controller: _reps,
            hint: widget.repsHint?.toString() ?? 'reps',
            label: 'repetições',
            invalid: _invalid.reps,
            decimal: false,
            onChanged: (t) {
              widget.set.reps = int.tryParse(t);
              _invalid = (weight: _invalid.weight, reps: false);
            },
            focusNode: _repsFocus,
            action: TextInputAction.done,
            onSubmitted: () {
              // Confirmar pelo teclado marca a série e fecha o teclado.
              if (!widget.set.done) _confirm();
              _repsFocus.unfocus();
            },
          ),
          Pressable(
            key: Key('check-${widget.id}'),
            scale: 0.9,
            label: done
                ? 'Série ${widget.number}: desmarcar'
                : 'Série ${widget.number}: marcar como feita',
            onTap: _confirm,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: done ? Forja.success : Forja.fillSoft,
                borderRadius: BorderRadius.circular(Forja.radiusSmall),
                border: Border.all(
                    color: done ? Forja.success : Forja.border, width: 2),
              ),
              child: StampIn(
                key: ValueKey(done),
                from: done ? 0.4 : 1,
                child: Icon(Icons.check,
                    color: done ? Forja.onAccent : Forja.muted, size: 28),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Campo de observações que guarda o próprio texto.
class NotesField extends StatefulWidget {
  const NotesField({
    super.key,
    required this.initial,
    required this.hint,
    required this.onChanged,
  });

  final String initial;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<NotesField> createState() => _NotesFieldState();
}

class _NotesFieldState extends State<NotesField> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _controller,
        minLines: 2,
        maxLines: 4,
        maxLength: 500,
        decoration:
            InputDecoration(hintText: widget.hint, counterText: ''),
        onChanged: widget.onChanged,
      );
}
