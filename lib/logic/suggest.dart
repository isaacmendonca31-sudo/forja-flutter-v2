// Motor de sugestões (port de js/suggest.js). Só PROPÕE: nada aqui altera
// a ficha ou o treino.
import 'dart:math';

import '../data/library.dart';
import '../models/models.dart';

const int kStagnationWindow = 3;

/// 1RM estimado (Epley), com repetições limitadas a 15.
double estimate1RM(double weight, int reps) {
  if (weight <= 0 || reps <= 0) return 0;
  return weight * (1 + min(reps, 15) / 30);
}

class HistoryEntry {
  HistoryEntry({
    required this.date,
    required this.startedAt,
    required this.sessionId,
    required this.sets,
  })  : topWeight = sets.map((s) => s.weight).reduce(max),
        e1rm = sets.map((s) => estimate1RM(s.weight, s.reps)).reduce(max),
        bestReps = sets.map((s) => s.reps).reduce(max),
        volume = sets.fold(0.0, (sum, s) => sum + s.weight * s.reps);

  final String date;
  final int startedAt;
  final String sessionId;
  final List<SetEntry> sets;
  final double topWeight;
  final double e1rm;
  final int bestReps;
  final double volume;

  /// Exercícios sem carga são comparados por repetições.
  double get score => e1rm > 0 ? e1rm : bestReps.toDouble();
}

/// Histórico cronológico (antigo -> recente) de um exercício.
List<HistoryEntry> exerciseHistory(
    Iterable<Session> sessions, String exerciseId) {
  final out = <HistoryEntry>[];
  for (final s in sessions) {
    for (final item in s.items) {
      if (item.exerciseId != exerciseId || item.sets.isEmpty) continue;
      out.add(HistoryEntry(
        date: s.date,
        startedAt: s.startedAt,
        sessionId: s.id,
        sets: item.sets,
      ));
      break;
    }
  }
  out.sort((a, b) {
    final byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.startedAt.compareTo(b.startedAt);
  });
  return out;
}

enum ProgressionType { increase, harder, maintain }

class Progression {
  const Progression(this.type, this.message, {this.to});

  final ProgressionType type;
  final String message;

  /// Nova carga sugerida (só em [ProgressionType.increase]).
  final double? to;
}

String _kg(double v) => (v == v.roundToDouble() ? v.toInt().toString() : v.toString())
    .replaceFirst('.', ',');

/// Aumento de carga só quando TODAS as séries previstas atingem o topo da faixa.
Progression? suggestProgression(
    Planned planned, HistoryEntry? last, double step) {
  if (last == null) return null;
  final doneAll = last.sets.length >= planned.sets;
  final allAtTop = doneAll && last.sets.every((s) => s.reps >= planned.repMax);

  if (allAtTop) {
    if (step > 0 && last.topWeight > 0) {
      final to = ((last.topWeight + step) * 100).round() / 100;
      return Progression(
        ProgressionType.increase,
        'Você completou ${planned.sets}×${planned.repMax} com '
        '${_kg(last.topWeight)} kg. Se a técnica estiver boa, tente ${_kg(to)} kg.',
        to: to,
      );
    }
    return const Progression(
      ProgressionType.harder,
      'Você atingiu o topo das repetições. Considere adicionar carga ou uma '
      'variação mais difícil.',
    );
  }
  if (doneAll && last.topWeight > 0) {
    return Progression(
      ProgressionType.maintain,
      'Mantenha ${_kg(last.topWeight)} kg e busque ${planned.repMax} '
      'repetições em todas as séries.',
    );
  }
  return null;
}

/// Nas últimas [window] sessões nenhuma superou em mais de 1% a anterior à janela.
bool isStagnated(List<HistoryEntry> history,
    [int window = kStagnationWindow]) {
  if (history.length < window + 1) return false;
  final baseline = history[history.length - window - 1].score;
  if (baseline <= 0) return false;
  final recent = history.sublist(history.length - window).map((h) => h.score);
  return recent.reduce(max) <= baseline * 1.01;
}

class Alternative {
  const Alternative(this.exercise, this.score, this.reasons);

  final Exercise exercise;
  final double score;
  final List<String> reasons;
}

/// Ordenação alfabética que ignora acentos.
String _fold(String s) {
  const from = 'áàâãäéêèíîìóôõòúûùüç';
  const to = 'aaaaaeeeiiioooouuuuc';
  var out = s.toLowerCase();
  for (var i = 0; i < from.length; i++) {
    out = out.replaceAll(from[i], to[i]);
  }
  return out;
}

/// Exercícios do mesmo grupo: mesma porção > mesmo tipo > outro equipamento.
List<Alternative> rankAlternatives(
  Exercise target,
  List<Exercise> library, {
  Set<String> exclude = const {},
  Set<String> unavailable = const {},
  bool avoidSameEquipment = false,
  int limit = 8,
}) {
  final out = <Alternative>[];
  for (final e in library) {
    if (e.id == target.id ||
        exclude.contains(e.id) ||
        e.group != target.group ||
        unavailable.contains(e.equipment)) {
      continue;
    }
    var score = 0.0;
    final reasons = <String>[];
    if (e.portion.isNotEmpty && e.portion == target.portion) {
      score += 4;
      reasons.add('Mesma porção (${e.portion})');
    } else {
      reasons.add('Mesmo grupo: ${kGroups[e.group]}');
    }
    if (e.type == target.type) score += 1;
    if (e.equipment != target.equipment) {
      score += avoidSameEquipment ? 1.5 : 0.25;
      reasons.add('Equipamento: ${kEquipment[e.equipment] ?? e.equipment}');
    }
    out.add(Alternative(e, score, reasons));
  }
  out.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0
        ? byScore
        : _fold(a.exercise.name).compareTo(_fold(b.exercise.name));
  });
  return out.take(limit).toList();
}

class BusySuggestion {
  const BusySuggestion(this.item, this.reason);

  final DraftItem item;
  final String reason;
}

/// O que fazer agora se o aparelho de [busy] está ocupado:
/// +3 músculo diferente do último trabalhado, +2 antagonista do ocupado;
/// desempate pela ordem da ficha.
BusySuggestion? suggestBusy(List<DraftItem> items, DraftItem busy) {
  String? lastGroup;
  var lastAt = 0;
  for (final it in items) {
    if (it.doneAt > lastAt) {
      lastAt = it.doneAt;
      lastGroup = it.group;
    }
  }

  BusySuggestion? best;
  var bestScore = double.negativeInfinity;
  for (var i = 0; i < items.length; i++) {
    final item = items[i];
    if (identical(item, busy) || item.finished) continue;
    var score = -i * 0.01;
    final why = <String>[];
    if (lastGroup != null && item.group != lastGroup) {
      score += 3;
      why.add('${kGroups[lastGroup]} descansa (último músculo trabalhado)');
    }
    if (kAntagonist[busy.group] == item.group) {
      score += 2;
      why.add('alterna com ${kGroups[item.group]}, mantendo o ritmo');
    }
    if (score > bestScore) {
      bestScore = score;
      best = BusySuggestion(
          item, why.isEmpty ? 'Próximo exercício da ficha' : why.join('; '));
    }
  }
  return best;
}
