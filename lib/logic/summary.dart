// Totais e recordes (port de js/summary.js).
import 'dart:math';

import '../models/models.dart';
import 'suggest.dart';

class SessionStats {
  const SessionStats(this.sets, this.volume, this.minutes);

  final int sets;
  final int volume;
  final int minutes;
}

SessionStats sessionStats(Session session) {
  var sets = 0;
  var volume = 0.0;
  for (final it in session.items) {
    for (final s in it.sets) {
      sets++;
      volume += s.weight * s.reps;
    }
  }
  final ms = session.endedAt - session.startedAt;
  final minutes = ms > 0 ? max(1, (ms / 60000).round()) : 0;
  return SessionStats(sets, volume.round(), minutes);
}

class Best {
  const Best(this.topWeight, this.e1rm, this.reps);

  factory Best.of(Iterable<SetEntry> sets) => Best(
        sets.fold(0.0, (m, s) => max(m, s.weight)),
        sets.fold(0.0, (m, s) => max(m, estimate1RM(s.weight, s.reps))),
        sets.fold(0, (m, s) => max(m, s.reps)),
      );

  final double topWeight;
  final double e1rm;
  final int reps;
}

/// "Nova carga máxima" etc., ou nulo. Sem histórico não existe recorde.
String? recordLabel(Best? previous, Best now) {
  if (previous == null) return null;
  if (previous.topWeight > 0 || now.topWeight > 0) {
    if (now.topWeight > previous.topWeight) return 'Nova carga máxima';
    if (now.e1rm > previous.e1rm + 0.005) return 'Novo 1RM estimado';
    return null;
  }
  return now.reps > previous.reps ? 'Novo recorde de repetições' : null;
}

/// Recordes de um treino em relação aos anteriores: nome -> tipo.
Map<String, String> findRecords(Session session, Iterable<Session> prior) {
  final out = <String, String>{};
  for (final it in session.items) {
    if (it.sets.isEmpty) continue;
    final before = [
      for (final s in prior)
        for (final other in s.items)
          if (other.exerciseId == it.exerciseId) ...other.sets,
    ];
    final label = recordLabel(
        before.isEmpty ? null : Best.of(before), Best.of(it.sets));
    if (label != null) out[it.name] = label;
  }
  return out;
}
