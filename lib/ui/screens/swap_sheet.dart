import 'package:material_ui/material_ui.dart';

import '../../data/library.dart';
import '../../logic/suggest.dart';
import '../../logic/workout.dart';
import '../../models/models.dart';
import '../../state/app_store.dart';
import '../widgets/common.dart';

/// "Trocar" (mesmo músculo) ou "Máquina ocupada". Devolve o item a fazer agora.
Future<DraftItem?> showSwapSheet(
  BuildContext context,
  Draft draft,
  DraftItem item, {
  required bool busy,
}) {
  return showModalBottomSheet<DraftItem>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _SwapSheet(draft: draft, item: item, busy: busy),
  );
}

class _SwapSheet extends StatefulWidget {
  const _SwapSheet({
    required this.draft,
    required this.item,
    required this.busy,
  });

  final Draft draft;
  final DraftItem item;
  final bool busy;

  @override
  State<_SwapSheet> createState() => _SwapSheetState();
}

class _SwapSheetState extends State<_SwapSheet> {
  bool _alsoPlan = false;

  Future<void> _apply(Exercise to) async {
    final store = StoreScope.of(context);
    final navigator = Navigator.of(context);
    final planItemId = widget.item.planItemId;
    final target = swapExercise(widget.draft, widget.item, to);
    navigator.pop(target);
    await store.saveDraft();
    if (!_alsoPlan) return;
    // Alteração permanente: só com a opção marcada.
    for (final day in store.plan.days) {
      if (day.id != widget.draft.dayId) continue;
      for (final p in day.items) {
        if (p.id == planItemId) {
          p.exerciseId = to.id;
          p.note = '';
        }
      }
    }
    await store.savePlan();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final item = widget.item;
    final target = store.exercise(item.exerciseId);
    final used = {for (final i in widget.draft.items) i.exerciseId};
    final alternatives = target == null
        ? <Alternative>[]
        : rankAlternatives(
            target,
            kLibrary,
            exclude: used,
            unavailable: store.settings.unavailableEquipment,
            avoidSameEquipment: widget.busy,
            limit: widget.busy ? 3 : 8,
          );
    final next = widget.busy ? suggestBusy(widget.draft.items, item) : null;

    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      children: [
        if (widget.busy) ...[
          const SectionTitle('Fazer outro exercício agora'),
          if (next == null)
            const ListTile(title: Text('Não há outros exercícios pendentes.'))
          else
            Card(
              child: ListTile(
                title: Text(next.item.name),
                subtitle: Text(next.reason),
                onTap: () {
                  doBeforeBusy(widget.draft, item, next.item);
                  Navigator.pop(context, next.item);
                  store.saveDraft();
                },
              ),
            ),
          if (next != null)
            OutlinedButton(
              onPressed: () {
                moveToEnd(widget.draft, item);
                Navigator.pop(context, next.item);
                store.saveDraft();
              },
              child: const Text('Deixar este para o final'),
            ),
        ],
        SectionTitle(widget.busy
            ? 'Ou trocar por um equivalente'
            : 'Alternativas para ${item.name}'),
        if (alternatives.isEmpty)
          const ListTile(
            title: Text('Nenhuma alternativa com o equipamento disponível.'),
          ),
        for (final a in alternatives)
          Card(
            child: ListTile(
              title: Text(a.exercise.name),
              subtitle: Text(a.reasons.join(' · ')),
              onTap: () => _apply(a.exercise),
            ),
          ),
        if (item.planItemId.isNotEmpty && alternatives.isNotEmpty)
          CheckboxListTile(
            value: _alsoPlan,
            onChanged: (v) => setState(() => _alsoPlan = v ?? false),
            title: const Text('Trocar também na ficha (permanente)'),
          ),
      ],
    );
  }
}
