// Modelos do Forja. O JSON segue o mesmo formato do PWA (incluindo deletedAt),
// o que permite importar o histórico antigo no futuro.

double _dbl(Object? v, [double fallback = 0]) => v is num ? v.toDouble() : fallback;
int _int(Object? v, [int fallback = 0]) => v is num ? v.toInt() : fallback;
String _str(Object? v, [String fallback = '']) => v is String ? v : fallback;
List<Map<String, dynamic>> _maps(Object? v) =>
    v is List ? v.whereType<Map<String, dynamic>>().toList() : [];
Map<String, dynamic> _map(Object? v) => v is Map<String, dynamic> ? v : {};

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.group,
    required this.portion,
    required this.equipment,
    required this.type,
    required this.step,
    this.how = '',
  });

  final String id;
  final String name;
  final String group;
  final String portion;
  final String equipment;

  /// 'composto' ou 'isolador'.
  final String type;

  /// Salto de carga em kg (0 = progressão por repetições).
  final double step;
  final String how;

  bool get compound => type == 'composto';
}

class PlanItem {
  PlanItem({
    required this.id,
    required this.exerciseId,
    required this.sets,
    required this.repMin,
    required this.repMax,
    this.note = '',
  });

  factory PlanItem.fromJson(Map<String, dynamic> j) => PlanItem(
        id: _str(j['id']),
        exerciseId: _str(j['exerciseId']),
        sets: _int(j['sets'], 3),
        repMin: _int(j['repMin'], 8),
        repMax: _int(j['repMax'], 12),
        note: _str(j['note']),
      );

  final String id;
  String exerciseId;
  int sets;
  int repMin;
  int repMax;
  String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'exerciseId': exerciseId,
        'sets': sets,
        'repMin': repMin,
        'repMax': repMax,
        'note': note,
      };
}

class PlanDay {
  PlanDay({
    required this.id,
    required this.weekday,
    required this.name,
    required this.title,
    required this.items,
  });

  factory PlanDay.fromJson(Map<String, dynamic> j) => PlanDay(
        id: _str(j['id']),
        weekday: _int(j['weekday'], 1),
        name: _str(j['name'], 'Dia'),
        title: _str(j['title'], 'Treino'),
        items: _maps(j['items']).map(PlanItem.fromJson).toList(),
      );

  final String id;

  /// Como no PWA: 0 = domingo, 1 = segunda … 6 = sábado.
  final int weekday;
  final String name;
  String title;
  final List<PlanItem> items;

  Map<String, dynamic> toJson() => {
        'id': id,
        'weekday': weekday,
        'name': name,
        'title': title,
        'items': [for (final i in items) i.toJson()],
      };
}

class Plan {
  Plan({required this.days, this.updatedAt = 0});

  factory Plan.fromJson(Map<String, dynamic> j) => Plan(
        days: _maps(j['days']).map(PlanDay.fromJson).toList(),
        updatedAt: _int(j['updatedAt']),
      );

  final List<PlanDay> days;
  int updatedAt;

  Map<String, dynamic> toJson() => {
        'days': [for (final d in days) d.toJson()],
        'updatedAt': updatedAt,
      };
}

class SetEntry {
  const SetEntry(this.weight, this.reps);

  factory SetEntry.fromJson(Map<String, dynamic> j) =>
      SetEntry(_dbl(j['weight']), _int(j['reps']));

  final double weight;
  final int reps;

  Map<String, dynamic> toJson() => {'weight': weight, 'reps': reps};
}

class Planned {
  const Planned({required this.sets, this.repMin = 1, this.repMax = 100});

  factory Planned.fromJson(Map<String, dynamic> j) => Planned(
        sets: _int(j['sets']),
        repMin: _int(j['repMin'], 1),
        repMax: _int(j['repMax'], 100),
      );

  final int sets;
  final int repMin;
  final int repMax;

  Map<String, dynamic> toJson() =>
      {'sets': sets, 'repMin': repMin, 'repMax': repMax};
}

class SessionItem {
  SessionItem({
    required this.exerciseId,
    required this.name,
    required this.group,
    required this.planned,
    required this.sets,
    this.note = '',
  });

  factory SessionItem.fromJson(Map<String, dynamic> j) => SessionItem(
        exerciseId: _str(j['exerciseId']),
        name: _str(j['name'], 'Exercício'),
        group: _str(j['group'], 'peito'),
        planned: Planned.fromJson(_map(j['planned'])),
        sets: _maps(j['sets']).map(SetEntry.fromJson).toList(),
        note: _str(j['note']),
      );

  final String exerciseId;
  final String name;
  final String group;
  final Planned planned;

  /// Apenas séries concluídas.
  final List<SetEntry> sets;
  final String note;

  Map<String, dynamic> toJson() => {
        'exerciseId': exerciseId,
        'name': name,
        'group': group,
        'note': note,
        'planned': planned.toJson(),
        'sets': [for (final s in sets) s.toJson()],
      };
}

class Session {
  Session({
    required this.id,
    required this.date,
    required this.items,
    this.dayId = '',
    this.title = 'Treino',
    this.startedAt = 0,
    this.endedAt = 0,
    this.note = '',
    this.updatedAt = 0,
    this.deletedAt,
    this.effort,
  });

  factory Session.fromJson(Map<String, dynamic> j) => Session(
        id: _str(j['id']),
        date: _str(j['date']),
        dayId: _str(j['dayId']),
        title: _str(j['title'], 'Treino'),
        startedAt: _int(j['startedAt']),
        endedAt: _int(j['endedAt']),
        note: _str(j['note']),
        items: _maps(j['items']).map(SessionItem.fromJson).toList(),
        updatedAt: _int(j['updatedAt']),
        deletedAt: j['deletedAt'] is num ? _int(j['deletedAt']) : null,
        effort: j['effort'] is num ? _int(j['effort']) : null,
      );

  final String id;

  /// AAAA-MM-DD no fuso do aparelho.
  final String date;
  final String dayId;
  final String title;
  final int startedAt;
  final int endedAt;
  final String note;
  final List<SessionItem> items;
  int updatedAt;
  int? deletedAt;
  int? effort;

  bool get isDeleted => deletedAt != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'dayId': dayId,
        'title': title,
        'startedAt': startedAt,
        'endedAt': endedAt,
        'note': note,
        'items': [for (final i in items) i.toJson()],
        'updatedAt': updatedAt,
        if (deletedAt != null) 'deletedAt': deletedAt,
        if (effort != null) 'effort': effort,
      };
}

class Settings {
  Settings({
    this.restCompound = 150,
    this.restIsolation = 90,
    this.autoRest = true,
    this.vibrate = true,
    this.theme = 'green',
    this.motion = 'normal',
    this.rankEffects = true,
    Set<String>? unavailableEquipment,
  }) : unavailableEquipment = unavailableEquipment ?? <String>{};

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        restCompound: _int(j['restCompound'], 150),
        restIsolation: _int(j['restIsolation'], 90),
        autoRest: j['autoRest'] != false,
        vibrate: j['vibrate'] != false,
        theme: _str(j['theme'], 'green'),
        motion: _str(j['motion'], 'normal'),
        rankEffects: j['rankEffects'] != false,
        unavailableEquipment: j['unavailableEquipment'] is List
            ? (j['unavailableEquipment'] as List).whereType<String>().toSet()
            : null,
      );

  int restCompound;
  int restIsolation;
  bool autoRest;
  bool vibrate;

  /// 'green', 'blue', 'purple' ou 'orange'.
  String theme;

  /// 'reduced', 'normal' ou 'intense'.
  String motion;
  bool rankEffects;
  final Set<String> unavailableEquipment;

  Map<String, dynamic> toJson() => {
        'restCompound': restCompound,
        'restIsolation': restIsolation,
        'autoRest': autoRest,
        'vibrate': vibrate,
        'theme': theme,
        'motion': motion,
        'rankEffects': rankEffects,
        'unavailableEquipment': unavailableEquipment.toList(),
      };
}

/// Série de um treino em andamento. Valores nulos = ainda não informados.
class DraftSet {
  DraftSet({this.weight, this.reps, this.done = false});

  factory DraftSet.fromJson(Map<String, dynamic> j) => DraftSet(
        weight: j['weight'] is num ? _dbl(j['weight']) : null,
        reps: j['reps'] is num ? _int(j['reps']) : null,
        done: j['done'] == true,
      );

  double? weight;
  int? reps;
  bool done;

  Map<String, dynamic> toJson() =>
      {'weight': weight, 'reps': reps, 'done': done};
}

class DraftItem {
  DraftItem({
    required this.key,
    required this.exerciseId,
    required this.name,
    required this.group,
    required this.planned,
    required this.sets,
    this.planItemId = '',
    this.planNote = '',
    this.swapNote = '',
    this.skipped = false,
    this.doneAt = 0,
    this.note = '',
  });

  factory DraftItem.fromJson(Map<String, dynamic> j) => DraftItem(
        key: _str(j['key']),
        planItemId: _str(j['planItemId']),
        exerciseId: _str(j['exerciseId']),
        name: _str(j['name'], 'Exercício'),
        group: _str(j['group'], 'peito'),
        planned: Planned.fromJson(_map(j['planned'])),
        planNote: _str(j['planNote']),
        swapNote: _str(j['swapNote']),
        skipped: j['skipped'] == true,
        doneAt: _int(j['doneAt']),
        note: _str(j['note']),
        sets: _maps(j['sets']).map(DraftSet.fromJson).toList(),
      );

  final String key;
  String planItemId;
  String exerciseId;
  String name;
  String group;
  Planned planned;
  String planNote;
  String swapNote;
  bool skipped;

  /// Instante da última série concluída (usado em "máquina ocupada").
  int doneAt;
  String note;
  List<DraftSet> sets;

  bool get allDone => sets.isNotEmpty && sets.every((s) => s.done);
  bool get finished => skipped || allDone;

  Map<String, dynamic> toJson() => {
        'key': key,
        'planItemId': planItemId,
        'exerciseId': exerciseId,
        'name': name,
        'group': group,
        'planned': planned.toJson(),
        'planNote': planNote,
        'swapNote': swapNote,
        'skipped': skipped,
        'doneAt': doneAt,
        'note': note,
        'sets': [for (final s in sets) s.toJson()],
      };
}

class Draft {
  Draft({
    required this.id,
    required this.dayId,
    required this.title,
    required this.date,
    required this.startedAt,
    required this.items,
    this.note = '',
    this.pausedMs = 0,
    this.pausedAt = 0,
  });

  factory Draft.fromJson(Map<String, dynamic> j) => Draft(
        id: _str(j['id']),
        dayId: _str(j['dayId']),
        title: _str(j['title'], 'Treino'),
        date: _str(j['date']),
        startedAt: _int(j['startedAt']),
        items: _maps(j['items']).map(DraftItem.fromJson).toList(),
        note: _str(j['note']),
        pausedMs: _int(j['pausedMs']),
        pausedAt: _int(j['pausedAt']),
      );

  final String id;
  final String dayId;
  final String title;
  final String date;
  final int startedAt;
  final List<DraftItem> items;
  String note;

  /// Tempo total já pausado e, se != 0, o início da pausa atual.
  int pausedMs;
  int pausedAt;

  bool get paused => pausedAt != 0;

  /// Tempo de treino sem as pausas.
  int elapsedMs(int now) {
    final current = paused ? now - pausedAt : 0;
    final ms = now - startedAt - pausedMs - current;
    return ms < 0 ? 0 : ms;
  }

  void togglePause(int now) {
    if (paused) {
      pausedMs += now - pausedAt;
      pausedAt = 0;
    } else {
      pausedAt = now;
    }
  }

  int get totalSets => items
      .where((i) => !i.skipped)
      .fold(0, (sum, i) => sum + i.sets.length);
  int get doneSets => items
      .where((i) => !i.skipped)
      .fold(0, (sum, i) => sum + i.sets.where((s) => s.done).length);

  Map<String, dynamic> toJson() => {
        'id': id,
        'dayId': dayId,
        'title': title,
        'date': date,
        'startedAt': startedAt,
        'note': note,
        'pausedMs': pausedMs,
        'pausedAt': pausedAt,
        'items': [for (final i in items) i.toJson()],
      };
}
