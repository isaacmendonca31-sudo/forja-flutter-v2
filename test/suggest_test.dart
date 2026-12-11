import 'package:flutter_test/flutter_test.dart';
import 'package:forja/data/library.dart';
import 'package:forja/logic/suggest.dart';
import 'package:forja/models/models.dart';

HistoryEntry entry(String date, double weight, List<int> reps) => HistoryEntry(
      date: date,
      startedAt: 0,
      sessionId: date,
      sets: [for (final r in reps) SetEntry(weight, r)],
    );

DraftItem item(String key, String group, {bool done = false, int doneAt = 0}) =>
    DraftItem(
      key: key,
      exerciseId: key,
      name: key,
      group: group,
      planned: const Planned(sets: 1),
      sets: [DraftSet(done: done)],
      doneAt: doneAt,
    );

Exercise byId(String id) => kLibrary.firstWhere((e) => e.id == id);

void main() {
  const planned = Planned(sets: 3, repMin: 8, repMax: 12);

  test('sobe carga só com todas as séries no topo', () {
    final up = suggestProgression(
        planned, entry('2026-10-10', 40, [12, 12, 12]), 2.5);
    expect(up!.type, ProgressionType.increase);
    expect(up.to, 42.5);
    expect(
        suggestProgression(
                planned, entry('2026-10-10', 40, [12, 11, 12]), 2.5)!
            .type,
        ProgressionType.maintain);
    expect(
        suggestProgression(planned, entry('2026-10-10', 40, [12, 12]), 2.5),
        isNull);
    expect(
        suggestProgression(planned, entry('2026-10-10', 0, [12, 12, 12]), 0)!
            .type,
        ProgressionType.harder);
  });

  test('estagnação após 3 sessões sem melhora', () {
    final flat = [
      for (var d = 1; d <= 4; d++) entry('2026-09-0$d', 40, [10, 10]),
    ];
    expect(isStagnated(flat), isTrue);
    expect(isStagnated(flat.sublist(0, 3)), isFalse);
    expect(
        isStagnated([...flat.sublist(0, 3), entry('2026-09-09', 42.5, [11])]),
        isFalse);
  });

  test('alternativas: mesma porção primeiro, equipamento respeitado', () {
    final target = byId('supino-inclinado-barra');
    final alts =
        rankAlternatives(target, kLibrary, unavailable: {'halter'});
    expect(alts.first.exercise.portion, 'superior');
    expect(alts.every((a) => a.exercise.equipment != 'halter'), isTrue);
    expect(alts.every((a) => a.exercise.group == 'peito'), isTrue);
  });

  test('máquina ocupada prefere o antagonista', () {
    final items = [
      item('a', 'peito', done: true, doneAt: 100),
      item('b', 'peito'),
      item('c', 'peito'),
      item('d', 'costas'),
    ];
    expect(suggestBusy(items, items[1])!.item.key, 'd');
    expect(suggestBusy([items[1]], items[1]), isNull);
  });

  test('biblioteca tem ids únicos', () {
    expect(kLibrary.map((e) => e.id).toSet().length, kLibrary.length);
  });
}
