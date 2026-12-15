import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../data/library.dart';
import '../data/plan.dart';
import '../data/storage.dart';
import '../logic/format.dart';
import '../logic/haptics.dart';
import '../logic/suggest.dart';
import '../logic/workout.dart';
import '../models/models.dart';

/// Estado do app: tudo em memória, gravando no [Storage] a cada mudança.
class AppStore extends ChangeNotifier with WidgetsBindingObserver {
  AppStore(this._storage, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) syncRest();
  }

  final Storage _storage;
  final DateTime Function() _clock;

  Plan plan = buildDefaultPlan();
  Settings settings = Settings();
  Draft? draft;
  final List<Session> _sessions = [];

  /// Aba aberta na navegação inferior.
  int tab = 0;

  void setTab(int value) {
    tab = value;
    notifyListeners();
  }

  /// Mensagem quando o aparelho não consegue gravar.
  String? saveError;

  DateTime get now => _clock();

  /// Descanso em andamento (só em memória). Usa o instante final, então
  /// continua certo mesmo com a tela bloqueada.
  DateTime? restEnd;
  int restSeconds = 0;

  void startRest(int seconds) {
    restSeconds = seconds;
    restEnd = now.add(Duration(seconds: seconds));
    if (settings.vibrate) ForjaHaptics.agendarDescanso(restEnd!);
    notifyListeners();
  }

  void addRest(int seconds) {
    final end = restEnd;
    if (end == null) return;
    restEnd = end.add(Duration(seconds: seconds));
    restSeconds += seconds;
    if (settings.vibrate) ForjaHaptics.agendarDescanso(restEnd!);
    notifyListeners();
  }

  /// Sincroniza com a notificação: se pulou ou ajustou por lá,
  /// o card reflete aqui.
  Future<void> syncRest() async {
    if (restEnd == null) return;
    final fim = await ForjaHaptics.fimDescanso();
    if (fim == 0) {
      restEnd = null;
      notifyListeners();
    } else if (fim > 0) {
      final novo = DateTime.fromMillisecondsSinceEpoch(fim);
      if (novo.difference(restEnd!).inSeconds.abs() >= 2) {
        restEnd = novo;
        notifyListeners();
      }
    }
  }

  void stopRest() {
    restEnd = null;
    ForjaHaptics.cancelarDescanso();
    notifyListeners();
  }

  Future<void> load() async {
    for (final r in await _storage.readAll()) {
      try {
        final json = jsonDecode(r.data) as Map<String, dynamic>;
        switch (r.kind) {
          case 'plan':
            final p = Plan.fromJson(json);
            if (p.days.isNotEmpty) plan = p;
          case 'settings':
            settings = Settings.fromJson(json);
          case 'draft':
            final d = Draft.fromJson(json);
            if (d.items.isNotEmpty) draft = d;
          case 'session':
            _sessions.add(Session.fromJson(json));
        }
      } catch (e) {
        // Um registro ilegível não impede os outros; ele permanece no banco.
        debugPrint('Registro ignorado (${r.kind}/${r.id}): $e');
      }
    }
    notifyListeners();
  }

  Future<void> _write(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      saveError = 'Não foi possível salvar neste aparelho.';
      debugPrint('Falha ao gravar: $e');
      notifyListeners();
    }
  }

  Future<void> _put(String kind, String id, Map<String, dynamic> json) =>
      _write(() => _storage.put(kind, id, jsonEncode(json)));

  // ───── Leituras ─────

  /// Treinos ativos, do mais recente para o mais antigo.
  List<Session> get sessions {
    final list = _sessions.where((s) => !s.isDeleted).toList();
    list.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.startedAt.compareTo(a.startedAt);
    });
    return list;
  }

  Exercise? exercise(String id) {
    for (final e in kLibrary) {
      if (e.id == id) return e;
    }
    return null;
  }

  bool isCompound(String id) => exercise(id)?.compound ?? false;

  HistoryEntry? lastOf(String exerciseId) {
    final history = exerciseHistory(sessions, exerciseId);
    return history.isEmpty ? null : history.last;
  }

  PlanDay? get today {
    final weekday = now.weekday % 7; // domingo = 0, como no PWA
    for (final d in plan.days) {
      if (d.weekday == weekday) return d;
    }
    return null;
  }

  // ───── Treino em andamento ─────

  Future<void> startWorkout(PlanDay day) async {
    final d = Draft(
      id: newId(),
      dayId: day.id,
      title: day.title,
      date: isoDate(now),
      startedAt: now.millisecondsSinceEpoch,
      items: [
        for (final it in day.items)
          buildDraftItem(it, exercise(it.exerciseId)),
      ],
    );
    draft = d;
    await saveDraft();
  }

  Timer? _draftTimer;

  /// Chame depois de alterar [draft].
  ///
  /// Na digitação, use `notify: false`: grava com um pequeno atraso e sem
  /// reconstruir o app inteiro a cada tecla.
  Future<void> saveDraft({bool notify = true}) async {
    if (!notify) {
      _draftTimer?.cancel();
      _draftTimer = Timer(const Duration(milliseconds: 500), () {
        final d = draft;
        if (d != null) _put('draft', 'current', d.toJson());
      });
      return;
    }
    _draftTimer?.cancel();
    final d = draft;
    notifyListeners();
    if (d != null) await _put('draft', 'current', d.toJson());
  }

  Future<void> discardDraft() async {
    _draftTimer?.cancel();
    draft = null;
    restEnd = null;
    notifyListeners();
    await _write(() => _storage.remove('draft', 'current'));
  }

  /// Salva o treino e apaga o rascunho. Nulo se não houve série.
  Future<Session?> finishWorkout() async {
    final d = draft;
    if (d == null) return null;
    final session = sessionFromDraft(d, now.millisecondsSinceEpoch);
    if (session == null) {
      await discardDraft();
      return null;
    }
    _sessions.add(session);
    await _put('session', session.id, session.toJson());
    await discardDraft();
    return session;
  }

  // ───── Histórico, ficha e ajustes ─────

  /// Exclusão lógica (deletedAt), como no PWA.
  Future<void> setDeleted(Session session, bool deleted) async {
    session.deletedAt = deleted ? now.millisecondsSinceEpoch : null;
    session.updatedAt = now.millisecondsSinceEpoch;
    notifyListeners();
    await _put('session', session.id, session.toJson());
  }

  /// Esforço percebido (1 a 10), ou nulo para limpar.
  Future<void> setEffort(Session session, int? effort) async {
    session.effort = effort;
    session.updatedAt = now.millisecondsSinceEpoch;
    notifyListeners();
    await _put('session', session.id, session.toJson());
  }

  /// Chame depois de alterar [plan].
  Future<void> savePlan() async {
    plan.updatedAt = now.millisecondsSinceEpoch;
    notifyListeners();
    await _put('plan', 'main', plan.toJson());
  }

  Future<void> resetPlan() {
    plan = buildDefaultPlan();
    return savePlan();
  }

  /// Chame depois de alterar [settings].
  Future<void> saveSettings() async {
    notifyListeners();
    await _put('settings', 'main', settings.toJson());
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    super.dispose();
  }
}

class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({
    super.key,
    required AppStore store,
    required super.child,
  }) : super(notifier: store);

  static AppStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
