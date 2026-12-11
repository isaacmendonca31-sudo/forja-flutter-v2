import 'package:material_ui/material_ui.dart';

import '../../data/library.dart';
import '../../logic/workout.dart';
import '../../models/models.dart';
import '../../state/app_store.dart';
import '../widgets/common.dart';

/// Edição da ficha. Fica fora do caminho do treino.
class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Editar ficha')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final day in store.plan.days)
              Card(
                child: ListTile(
                  title: Text('${day.name} · ${day.title}'),
                  subtitle: Text('${day.items.length} exercícios'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => DayScreen(dayId: day.id),
                    ),
                  ),
                ),
              ),
            TextButton(
              onPressed: () async {
                final ok = await confirm(
                  context,
                  title: 'Restaurar a ficha padrão?',
                  message: 'Suas mudanças na ficha serão perdidas. O histórico '
                      'não muda.',
                  action: 'Restaurar',
                );
                if (ok) await store.resetPlan();
              },
              child: const Text('Restaurar ficha padrão'),
            ),
          ],
        ),
      ),
    );
  }
}

class DayScreen extends StatelessWidget {
  const DayScreen({super.key, required this.dayId});

  final String dayId;

  Future<Exercise?> _pick(BuildContext context) => Navigator.push<Exercise>(
        context,
        MaterialPageRoute(builder: (_) => const _ExercisePicker()),
      );

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final matches = store.plan.days.where((d) => d.id == dayId);
    if (matches.isEmpty) return Scaffold(appBar: AppBar());
    final day = matches.first;

    void move(int from, int to) {
      final item = day.items.removeAt(from);
      day.items.insert(to, item);
      store.savePlan();
    }

    return Scaffold(
      appBar: AppBar(title: Text('${day.name} · ${day.title}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final e = await _pick(context);
          if (e == null) return;
          day.items.add(PlanItem(
              id: newId(), exerciseId: e.id, sets: 3, repMin: 8, repMax: 12));
          await store.savePlan();
        },
        icon: const Icon(Icons.add),
        label: const Text('Exercício'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
          children: [
            for (var i = 0; i < day.items.length; i++)
              _itemCard(context, store, day, i, move),
          ],
        ),
      ),
    );
  }

  Widget _itemCard(BuildContext context, AppStore store, PlanDay day, int i,
      void Function(int, int) move) {
    final item = day.items[i];

    Widget counter(String label, int value, void Function(int) set,
        {required int low, required int high}) {
      return Row(
        children: [
          Expanded(child: Text(label)),
          IconButton(
            tooltip: 'Diminuir $label',
            onPressed: value > low
                ? () {
                    set(value - 1);
                    store.savePlan();
                  }
                : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
          SizedBox(
              width: 36, child: Text('$value', textAlign: TextAlign.center)),
          IconButton(
            tooltip: 'Aumentar $label',
            onPressed: value < high
                ? () {
                    set(value + 1);
                    store.savePlan();
                  }
                : null,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                  store.exercise(item.exerciseId)?.name ?? 'Exercício'),
              subtitle: const Text('Tocar para trocar'),
              onTap: () async {
                final e = await _pick(context);
                if (e == null) return;
                item.exerciseId = e.id;
                item.note = '';
                await store.savePlan();
              },
            ),
            counter('Séries', item.sets, (v) => item.sets = v,
                low: 1, high: 10),
            counter('Reps mínimas', item.repMin, (v) => item.repMin = v,
                low: 1, high: item.repMax),
            counter('Reps máximas', item.repMax, (v) => item.repMax = v,
                low: item.repMin, high: 100),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Subir',
                  onPressed: i > 0 ? () => move(i, i - 1) : null,
                  icon: const Icon(Icons.arrow_upward),
                ),
                IconButton(
                  tooltip: 'Descer',
                  onPressed:
                      i < day.items.length - 1 ? () => move(i, i + 1) : null,
                  icon: const Icon(Icons.arrow_downward),
                ),
                IconButton(
                  tooltip: 'Remover da ficha',
                  onPressed: () async {
                    final ok = await confirm(
                      context,
                      title: 'Remover da ficha?',
                      message: 'O histórico do exercício é mantido.',
                      action: 'Remover',
                    );
                    if (!ok) return;
                    day.items.remove(item);
                    await store.savePlan();
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ExercisePicker extends StatelessWidget {
  const _ExercisePicker();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escolher exercício')),
      body: SafeArea(
        child: ListView(
          children: [
            for (final group in kGroups.entries)
              ExpansionTile(
                title: Text(group.value),
                children: [
                  for (final e in kLibrary)
                    if (e.group == group.key)
                      ListTile(
                        title: Text(e.name),
                        subtitle: Text(kEquipment[e.equipment] ?? ''),
                        onTap: () => Navigator.pop(context, e),
                      ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
