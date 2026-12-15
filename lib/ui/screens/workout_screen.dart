import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../logic/format.dart';
import '../../logic/haptics.dart';
import '../../logic/summary.dart';
import '../../logic/workout.dart';
import '../../models/models.dart';
import '../../state/app_store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_card.dart';
import '../widgets/forja_nav.dart';
import '../widgets/rest_bar.dart';
import '../widgets/set_row.dart';
import 'session_screen.dart';
import 'swap_sheet.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen>
    with WidgetsBindingObserver {
  final Map<String, GlobalKey> _cards = {};
  bool _finishing = false;
  bool _keyboardOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Só reconstrói quando o teclado abre ou fecha. Ler viewInsets no build
  // reconstruía a tela inteira a cada quadro da animação do teclado.
  @override
  void didChangeMetrics() {
    final open =
        WidgetsBinding.instance.platformDispatcher.views.first.viewInsets.bottom > 0;
    if (open != _keyboardOpen && mounted) {
      setState(() => _keyboardOpen = open);
    }
  }

  DraftItem? _current(Draft draft) {
    for (final it in draft.items) {
      if (!it.finished) return it;
    }
    return null;
  }

  /// Rola até o cartão depois que a tela se redesenhar.
  void _scrollTo(DraftItem item) {
    final animate = motionOn(context);
    Future<void>.delayed(Duration(milliseconds: animate ? 300 : 0), () {
      if (!mounted) return;
      final target = _cards[item.key]?.currentContext;
      if (target == null || !target.mounted) return;
      Scrollable.ensureVisible(
        target,
        duration: Duration(milliseconds: animate ? 350 : 0),
        curve: Forja.ease,
      );
    });
  }

  ({bool weight, bool reps}) _toggle(
      Draft draft, DraftItem item, int index, String wText, String rText) {
    const fine = (weight: false, reps: false);
    final store = StoreScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final entry = item.sets[index];

    if (entry.done) {
      entry.done = false;
      HapticFeedback.selectionClick();
      store.saveDraft();
      return fine;
    }

    final hint = placeholderFor(item, index, store.lastOf(item.exerciseId),
        store.exercise(item.exerciseId)?.step ?? 2.5);
    final weight =
        wText.trim().isEmpty ? hint.weight : parseDecimal(wText);
    final reps = rText.trim().isEmpty ? hint.reps : int.tryParse(rText.trim());
    final badWeight = weight == null || weight < 0 || weight > 1000;
    final badReps = reps == null || reps < 1 || reps > 100;
    if (weight == null || reps == null || badWeight || badReps) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(
          content: Text('Série ${index + 1}: informe a carga (0 a 1000 kg) e '
              'as repetições (1 a 100).'),
        ));
      return (weight: badWeight, reps: badReps);
    }

    // Recorde em relação ao histórico e às séries anteriores de hoje.
    final before = [
      for (final s in store.sessions)
        for (final it in s.items)
          if (it.exerciseId == item.exerciseId) ...it.sets,
    ];
    final record = before.isEmpty
        ? null
        : recordLabel(
            Best.of([
              ...before,
              for (final s in item.sets)
                if (s.done) SetEntry(s.weight!, s.reps!),
            ]),
            Best.of([SetEntry(weight, reps)]),
          );

    entry
      ..weight = weight
      ..reps = reps
      ..done = true;
    item.doneAt = store.now.millisecondsSinceEpoch;
    if (draft.paused) draft.togglePause(store.now.millisecondsSinceEpoch);
    ForjaHaptics.serie();

    if (store.settings.autoRest && draft.doneSets < draft.totalSets) {
      store.startRest(store.isCompound(item.exerciseId)
          ? store.settings.restCompound
          : store.settings.restIsolation);
    } else {
      store.stopRest();
    }

    String? message = record == null ? null : '🏆 $record!';
    if (draft.doneSets >= draft.totalSets) {
      message = 'Todas as séries concluídas. Toque em "Finalizar treino".';
    }
    if (message != null) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
        ));
    }

    store.saveDraft();
    if (item.allDone) {
      final next = _current(draft);
      if (next != null) _scrollTo(next);
    }
    return fine;
  }

  Future<void> _swap(Draft draft, DraftItem item, {required bool busy}) async {
    final next = await showSwapSheet(context, draft, item, busy: busy);
    if (next != null && mounted) _scrollTo(next);
  }

  Future<void> _finish(Draft draft) async {
    if (_finishing) return;
    final store = StoreScope.of(context);
    final navigator = Navigator.of(context);
    final missing = draft.totalSets - draft.doneSets;
    final nothing = !draft.items.any((i) => i.sets.any((s) => s.done));
    if (missing > 0 || nothing) {
      final ok = await confirm(
        context,
        title: nothing ? 'Nenhuma série registrada' : 'Finalizar treino?',
        message: nothing
            ? 'Não há nada para salvar. Descartar este treino?'
            : '${draft.doneSets} séries registradas. As $missing não feitas '
                'serão ignoradas.',
        action: nothing ? 'Descartar' : 'Finalizar',
      );
      if (!ok) return;
    }
    _finishing = true;
    final session = await store.finishWorkout();
    if (session == null) {
      navigator.pop();
      return;
    }
    await navigator.pushReplacement(MaterialPageRoute<void>(
      builder: (_) => SessionScreen(sessionId: session.id, justFinished: true),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final draft = store.draft;
    if (draft == null) return const Scaffold();
    final current = _current(draft);
    String dayName = '';
    for (final d in store.plan.days) {
      if (d.id == draft.dayId) dayName = d.name;
    }

    return Scaffold(
      extendBody: true,
      bottomNavigationBar: _keyboardOpen
          ? null
          : const Column(
              mainAxisSize: MainAxisSize.min,
              children: [RestBar(), ForjaNav()],
            ),
      body: Builder(
        builder: (context) => Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                  16, MediaQuery.paddingOf(context).top + 8, 16, 8),
              child: Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'Voltar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          draft.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          '$dayName · rascunho salvo automaticamente',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Forja.muted, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _bar(store, draft, current),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                    12, 12, 12, MediaQuery.paddingOf(context).bottom + 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    for (var i = 0; i < draft.items.length; i++)
                      KeyedSubtree(
                        key: _cards.putIfAbsent(
                            draft.items[i].key, GlobalKey.new),
                        // Pintura em cache: redimensionar com o teclado
                        // não repinta os cards, só reposiciona.
                        child: RepaintBoundary(
                          child: ExerciseCard(
                          item: draft.items[i],
                          index: i,
                          current: identical(draft.items[i], current),
                          onToggle: (set, w, r) =>
                              _toggle(draft, draft.items[i], set, w, r),
                          onSwap: () =>
                              _swap(draft, draft.items[i], busy: false),
                            onBusy: () =>
                                _swap(draft, draft.items[i], busy: true),
                          ),
                        ),
                      ),
                    NotesField(
                      initial: draft.note,
                      hint: 'Observações do treino: sono, energia, dores…',
                      onChanged: (v) {
                        draft.note = v;
                        store.saveDraft(notify: false);
                      },
                    ),
                    SizedBox(
                      height: 56,
                      child: FilledButton.icon(
                        onPressed: () => _finish(draft),
                        icon: const Icon(Icons.check),
                        label: const Text('Finalizar treino'),
                      ),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Forja.danger,
                        backgroundColor: Colors.transparent,
                        side: const BorderSide(color: Forja.danger),
                      ),
                      onPressed: () async {
                        final navigator = Navigator.of(context);
                        final ok = await confirm(
                          context,
                          title: 'Descartar este treino?',
                          message: 'Todas as séries registradas agora serão '
                              'perdidas.',
                          action: 'Descartar',
                        );
                        if (!ok) return;
                        navigator.pop();
                        await store.discardDraft();
                      },
                      child: const Text('Descartar treino'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Barra fixa: onde estou, tempo, descanso e progresso.
  Widget _bar(AppStore store, Draft draft, DraftItem? current) {
    var now = draft.totalSets > 0 ? 'Tudo concluído' : 'Sem séries';
    if (current != null) {
      final next = current.sets.indexWhere((s) => !s.done);
      now = 'Série ${next + 1} de ${current.sets.length} · ${current.name}';
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      decoration: const BoxDecoration(
        color: Color(0xE60A0C0F),
        border: Border(bottom: BorderSide(color: Forja.border)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  now,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              // Com o teclado aberto a barra inferior some; o descanso
              // continua visível aqui, sem reconstruir a tela.
              if (_keyboardOpen) const _RestChip(),
              _Clock(draft),
              IconButton(
                tooltip: draft.paused ? 'Retomar treino' : 'Pausar treino',
                onPressed: () {
                  draft.togglePause(store.now.millisecondsSinceEpoch);
                  store.saveDraft();
                },
                icon: Icon(draft.paused ? Icons.play_arrow : Icons.pause),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${draft.doneSets} de ${draft.totalSets} séries',
                  style: const TextStyle(color: Forja.muted),
                ),
              ),
              TextButton.icon(
                onPressed: () =>
                    store.startRest(store.settings.restIsolation),
                icon: const Icon(Icons.timer_outlined, size: 20),
                label: const Text('Descanso'),
              ),
            ],
          ),
          ForjaProgress(
            draft.totalSets == 0 ? 0 : draft.doneSets / draft.totalSets,
            height: 6,
          ),
        ],
      ),
    );
  }
}

class _Clock extends StatefulWidget {
  const _Clock(this.draft);

  final Draft draft;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final seconds =
        widget.draft.elapsedMs(store.now.millisecondsSinceEpoch) ~/ 1000;
    final h = seconds ~/ 3600;
    final text = h > 0
        ? '$h:${fmtClock(seconds % 3600).padLeft(5, '0')}'
        : fmtClock(seconds);
    return Text(
      text,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: widget.draft.paused ? Forja.warning : Forja.text,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Mini-indicador do descanso na barra fixa, visível com o teclado aberto
/// (quando a barra inferior some). Timer próprio de 1 s, isolado: não
/// reconstrói a tela de treino.
class _RestChip extends StatefulWidget {
  const _RestChip();

  @override
  State<_RestChip> createState() => _RestChipState();
}

class _RestChipState extends State<_RestChip> {
  Timer? _timer;
  int? _shown;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = StoreScope.of(context).restEnd != null;
    if (active && _timer == null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    } else if (!active) {
      _timer?.cancel();
      _timer = null;
      _shown = null;
    }
  }

  void _tick() {
    if (!mounted) return;
    final store = StoreScope.of(context);
    final end = store.restEnd;
    if (end == null) return;
    final left = (end.difference(store.now).inMilliseconds / 1000).ceil();
    if (left != _shown) {
      _shown = left;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final end = store.restEnd;
    if (end == null) return const SizedBox.shrink();
    final left = (end.difference(store.now).inMilliseconds / 1000).ceil();
    final over = left <= 0;
    final accent = Theme.of(context).colorScheme.primary;
    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: over ? accent : Forja.fillSoft,
          borderRadius: BorderRadius.circular(Forja.radiusPill),
          border: Border.all(color: accent.withValues(alpha: 0.6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.timer_outlined,
                size: 16, color: over ? Forja.onAccent : accent),
            const SizedBox(width: 4),
            Text(
              fmtClock(left),
              style: TextStyle(
                color: over ? Forja.onAccent : Forja.text,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
