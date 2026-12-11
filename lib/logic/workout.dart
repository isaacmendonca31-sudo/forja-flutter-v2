// Operações sobre o treino em andamento (port da lógica de js/views/workout.js).
import 'dart:math';

import '../models/models.dart';
import 'suggest.dart';

final Random _random = Random();

String newId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}-'
    '${_random.nextInt(1 << 32).toRadixString(16)}';

List<DraftSet> emptySets(int n) => List.generate(n, (_) => DraftSet());

DraftItem buildDraftItem(PlanItem plan, Exercise? exercise) => DraftItem(
      key: newId(),
      planItemId: plan.id,
      exerciseId: plan.exerciseId,
      name: exercise?.name ?? 'Exercício',
      group: exercise?.group ?? 'peito',
      planned: Planned(
          sets: plan.sets, repMin: plan.repMin, repMax: plan.repMax),
      planNote: plan.note,
      sets: emptySets(plan.sets),
    );

/// Sugestão (texto de fundo do campo) para a série [i].
/// Carga: a da série anterior deste treino, senão a do último treino.
/// Repetições: as do último treino, senão as da série anterior.
({double? weight, int? reps}) placeholderFor(
    DraftItem item, int i, HistoryEntry? last, double step) {
  final ref = last == null
      ? null
      : (i < last.sets.length ? last.sets[i] : last.sets.last);
  final prev = i > 0 && item.sets[i - 1].done ? item.sets[i - 1] : null;
  return (
    weight: prev?.weight ?? ref?.weight ?? (step == 0 ? 0.0 : null),
    reps: ref?.reps ?? prev?.reps,
  );
}

/// O que vale se a pessoa só tocar no ✓: o digitado ou a sugestão.
({double? weight, int? reps}) suggestionFor(
    DraftItem item, int i, HistoryEntry? last, double step) {
  final hint = placeholderFor(item, i, last, step);
  return (
    weight: item.sets[i].weight ?? hint.weight,
    reps: item.sets[i].reps ?? hint.reps,
  );
}

/// Troca o exercício. Séries já feitas continuam no exercício original e o
/// substituto recebe só as que faltavam. Retorna o item a fazer agora.
DraftItem swapExercise(Draft draft, DraftItem item, Exercise to) {
  final done = item.sets.where((s) => s.done).toList();
  final oldName = item.name;
  var target = item;
  if (done.isNotEmpty) {
    final pending = max(1, item.sets.length - done.length);
    target = DraftItem(
      key: newId(),
      planItemId: item.planItemId,
      exerciseId: to.id,
      name: to.name,
      group: to.group,
      planned: Planned(
          sets: pending,
          repMin: item.planned.repMin,
          repMax: item.planned.repMax),
      sets: emptySets(pending),
    );
    item.sets = done;
    item.swapNote = 'Trocado por ${to.name} no meio do treino';
    item.planItemId = '';
    draft.items.insert(draft.items.indexOf(item) + 1, target);
  } else {
    target.exerciseId = to.id;
    target.name = to.name;
    target.group = to.group;
    target.planNote = '';
    target.sets = emptySets(target.sets.length);
  }
  target.swapNote = 'Substitui $oldName';
  return target;
}

/// Faz [next] agora; [busy] volta logo depois.
void doBeforeBusy(Draft draft, DraftItem busy, DraftItem next) {
  draft.items.remove(busy);
  draft.items.insert(draft.items.indexOf(next) + 1, busy);
}

void moveToEnd(Draft draft, DraftItem item) {
  draft.items.remove(item);
  draft.items.add(item);
}

/// Treino salvo: só séries concluídas. Nulo se não houve nenhuma. A duração
/// termina na última série (esquecer de finalizar não infla o tempo).
Session? sessionFromDraft(Draft draft, int now) {
  final items = <SessionItem>[];
  var lastDone = 0;
  for (final it in draft.items) {
    final sets = [
      for (final s in it.sets)
        if (s.done && s.weight != null && s.reps != null)
          SetEntry(s.weight!, s.reps!),
    ];
    if (sets.isEmpty) continue;
    lastDone = max(lastDone, it.doneAt);
    items.add(SessionItem(
      exerciseId: it.exerciseId,
      name: it.name,
      group: it.group,
      planned: it.planned,
      sets: sets,
      note: it.note.trim(),
    ));
  }
  if (items.isEmpty) return null;
  return Session(
    id: draft.id,
    date: draft.date,
    dayId: draft.dayId,
    title: draft.title,
    startedAt: draft.startedAt,
    // Descontadas as pausas; nunca antes do início.
    endedAt: max(
        draft.startedAt, (lastDone > 0 ? lastDone : now) - draft.pausedMs),
    note: draft.note.trim(),
    items: items,
    updatedAt: now,
  );
}
