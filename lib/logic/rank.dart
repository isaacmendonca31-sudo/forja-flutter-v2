// Ranks por exercício e por treino (port de js/rank.js).
// Cada exercício é comparado só com o PRÓPRIO histórico. Calculado na hora:
// nada é gravado.
import 'dart:math';

import '../models/models.dart';
import 'suggest.dart';

enum Rank {
  c('C'),
  b('B'),
  a('A'),
  s('S'),
  sss('SSS');

  const Rank(this.label);
  final String label;

  /// C = 1 … SSS = 5.
  int get value => index + 1;
}

/// Limiares em fração.
class Thresholds {
  static const double sssOverBest = 0.08;
  static const double sssOverLast = 0.10;
  static const double sOverBest = 0.005;
  static const double sOverLast = 0.025;
  static const double keep = -0.02;

  /// Queda maior que isto = C. Para nunca mostrar C, use -1.
  static const double slightlyBelow = -0.08;
  static const double minSetsShare = 0.6;
}

class ExerciseGrade {
  const ExerciseGrade(this.rank, this.reason, {this.first = false});

  final Rank rank;
  final String reason;
  final bool first;
}

double scoreOfSets(List<SetEntry> sets) {
  var e1 = 0.0;
  var reps = 0;
  for (final s in sets) {
    e1 = max(e1, estimate1RM(s.weight, s.reps));
    reps = max(reps, s.reps);
  }
  return e1 > 0 ? e1 : reps.toDouble();
}

/// Nota de um exercício. [priorSessions] = treinos anteriores a este.
ExerciseGrade? gradeExercise({
  required String exerciseId,
  required List<SetEntry> sets,
  required int plannedSets,
  required Iterable<Session> priorSessions,
}) {
  final valid = sets.where((s) => s.weight >= 0 && s.reps > 0).toList();
  if (valid.isEmpty) return null;
  final hist = exerciseHistory(priorSessions, exerciseId);
  if (hist.isEmpty) {
    return const ExerciseGrade(Rank.b, 'Primeira referência deste exercício.',
        first: true);
  }
  final now = scoreOfSets(valid);
  final last = hist.last.score;
  final best = hist.map((x) => x.score).reduce(max);
  final delta = last > 0 ? now / last - 1 : 0.0;
  final vsBest = best > 0 ? now / best - 1 : 0.0;

  Rank rank;
  String reason;
  if (vsBest >= Thresholds.sssOverBest ||
      (delta >= Thresholds.sssOverLast && vsBest >= 0.03)) {
    rank = Rank.sss;
    reason = 'Evolução expressiva sobre a sua melhor marca.';
  } else if (vsBest > Thresholds.sOverBest) {
    rank = Rank.s;
    reason = 'Nova melhor marca neste exercício.';
  } else if (delta >= Thresholds.sOverLast && vsBest >= -0.02) {
    rank = Rank.s;
    reason = 'Evolução clara sobre o último treino.';
  } else if (delta >= Thresholds.keep) {
    rank = Rank.a;
    reason = delta > 0.005
        ? 'Pequena evolução sobre o último treino.'
        : 'Desempenho mantido. Boa consistência.';
  } else if (delta >= Thresholds.slightlyBelow) {
    rank = Rank.b;
    reason = 'Um pouco abaixo do último treino. Acontece.';
  } else {
    rank = Rank.c;
    reason = 'Abaixo do último treino. Sono, fadiga ou semana leve '
        'influenciam; siga o plano.';
  }

  final planned = plannedSets > 0 ? plannedSets : valid.length;
  if (valid.length < (planned * Thresholds.minSetsShare).ceil() &&
      rank.value > Rank.a.value) {
    rank = Rank.a;
    reason = 'Boa marca, mas com poucas séries para pontuar mais alto.';
  }
  return ExerciseGrade(rank, reason);
}

/// Treinos que aconteceram antes de [session], sem os excluídos.
List<Session> priorSessionsOf(Session session, Iterable<Session> all) => [
      for (final s in all)
        if (s.id != session.id &&
            !s.isDeleted &&
            (s.date.compareTo(session.date) < 0 ||
                (s.date == session.date && s.startedAt < session.startedAt)))
          s,
    ];

class GradeInput {
  const GradeInput(this.rank, {this.sets = 1, this.compound = false});

  final Rank rank;
  final int sets;
  final bool compound;
}

/// S ou melhor em >= N exercícios -> SSS; A ou melhor em >= N -> S, com
/// N = max(3, 40%). Nunca abaixo da média ponderada.
Rank? gradeSession(List<GradeInput> grades) {
  if (grades.isEmpty) return null;
  final need = max(3, (grades.length * 0.4).ceil());
  int atLeast(Rank r) => grades.where((g) => g.rank.value >= r.value).length;

  var totalWeight = 0.0;
  var sum = 0.0;
  for (final g in grades) {
    final w = g.sets.clamp(1, 5) * (g.compound ? 1.5 : 1.0);
    totalWeight += w;
    sum += g.rank.value * w;
  }
  var byCount = 1;
  if (atLeast(Rank.s) >= need) {
    byCount = 5;
  } else if (atLeast(Rank.a) >= need) {
    byCount = 4;
  }
  final value = max(byCount, (sum / totalWeight).round()).clamp(1, 5);
  return Rank.values[value - 1];
}

class RankedItem {
  const RankedItem(this.item, this.grade);

  final SessionItem item;
  final ExerciseGrade grade;
}

class SessionRank {
  const SessionRank(this.overall, this.items);

  final Rank? overall;
  final List<RankedItem> items;
}

SessionRank rankSession(
  Session session,
  Iterable<Session> all, {
  bool Function(String exerciseId)? isCompound,
}) {
  final prior = priorSessionsOf(session, all);
  final items = <RankedItem>[];
  final inputs = <GradeInput>[];
  for (final it in session.items) {
    final grade = gradeExercise(
      exerciseId: it.exerciseId,
      sets: it.sets,
      plannedSets: it.planned.sets,
      priorSessions: prior,
    );
    if (grade == null) continue;
    items.add(RankedItem(it, grade));
    inputs.add(GradeInput(
      grade.rank,
      sets: it.sets.length,
      compound: isCompound?.call(it.exerciseId) ?? false,
    ));
  }
  return SessionRank(gradeSession(inputs), items);
}
