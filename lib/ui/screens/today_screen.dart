import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../data/library.dart';
import '../../logic/format.dart';
import '../../logic/rank.dart';
import '../../logic/summary.dart';
import '../../models/models.dart';
import '../../state/app_store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'plan_screen.dart';
import 'session_screen.dart';
import 'workout_screen.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  Future<void> _open(BuildContext context, PlanDay? day) async {
    final store = StoreScope.of(context);
    final draft = store.draft;
    final navigator = Navigator.of(context);
    if (day != null && (draft == null || draft.dayId != day.id)) {
      if (draft != null) {
        final ok = await confirm(
          context,
          title: 'Descartar o treino em andamento?',
          message: 'As séries de "${draft.title}" serão perdidas.',
          action: 'Descartar e começar',
        );
        if (!ok) return;
      }
      await store.startWorkout(day);
    }
    await navigator.push(
      MaterialPageRoute<void>(builder: (_) => const WorkoutScreen()),
    );
  }

  /// ~40 s por série + o descanso configurado, arredondado em 5 min.
  int _minutes(AppStore store, PlanDay day) {
    var seconds = 0;
    for (final it in day.items) {
      final rest = store.isCompound(it.exerciseId)
          ? store.settings.restCompound
          : store.settings.restIsolation;
      seconds += it.sets * (40 + rest);
    }
    return max(5, (seconds / 60 / 5).round() * 5);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final draft = store.draft;
    final today = store.today;
    final sessions = store.sessions;

    return ScreenList(
      children: [
        PageHead('Treino',
            subtitle:
                '${greeting(store.now.hour)} · ${fmtDateLong(store.now)}'),
        if (draft != null) _draftCard(context, store, draft),
        today == null
            ? _restCard(context, store)
            : _heroCard(context, store, today),
        _weekCard(context, store),
        if (sessions.isNotEmpty) _lastCard(context, store, sessions),
        _rail(context, store),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const PlanScreen()),
          ),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Editar ficha'),
        ),
      ],
    );
  }

  Widget _draftCard(BuildContext context, AppStore store, Draft draft) {
    final accent = Theme.of(context).colorScheme.primary;
    return GlassCard(
      borderColor: accent.withValues(alpha: 0.6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          const Text('Treino em andamento',
              style: TextStyle(fontWeight: FontWeight.w800)),
          Text(
            '${draft.title} · ${draft.doneSets} de ${draft.totalSets} séries · '
            'iniciado em ${fmtDate(draft.date)}',
            style: const TextStyle(color: Forja.muted),
          ),
          ForjaProgress(
              draft.totalSets == 0 ? 0 : draft.doneSets / draft.totalSets),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => _open(context, null),
                  child: const Text('Continuar'),
                ),
              ),
              OutlinedButton(
                onPressed: () async {
                  final ok = await confirm(
                    context,
                    title: 'Descartar treino em andamento?',
                    message: 'As séries registradas serão perdidas.',
                    action: 'Descartar',
                  );
                  if (ok) await store.discardDraft();
                },
                child: const Text('Descartar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroCard(BuildContext context, AppStore store, PlanDay day) {
    final accent = Theme.of(context).colorScheme.primary;
    final doneToday = store.sessions
        .any((s) => s.dayId == day.id && s.date == isoDate(store.now));
    final resuming = store.draft?.dayId == day.id;
    final names = [
      for (final it in day.items)
        store.exercise(it.exerciseId)?.name ?? 'Exercício'
    ];
    final groups = <String>{
      for (final it in day.items)
        if (kGroups[store.exercise(it.exerciseId)?.group] case final String g) g
    };
    final shown = names.take(4).toList();
    final sets = day.items.fold(0, (sum, it) => sum + it.sets);

    return GlassCard(
      padding: EdgeInsets.zero,
      borderColor: accent.withValues(alpha: 0.4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Forja.radius),
        child: Stack(
          children: [
            // Brilho que "respira" no canto.
            Positioned(
              right: -110,
              top: -130,
              child: IgnorePointer(
                child: Loop(
                  duration: const Duration(seconds: 7),
                  reverse: true,
                  builder: (context, t) => Transform.scale(
                    scale: 0.95 + 0.15 * t,
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [
                          accent.withValues(alpha: 0.18 + 0.14 * t),
                          accent.withValues(alpha: 0),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Kicker(doneToday ? 'Treino de hoje' : 'Próximo treino'),
                      const Tag('Hoje', kind: TagKind.accent),
                      if (doneToday)
                        const Tag('✓ Concluído', kind: TagKind.ok),
                    ],
                  ),
                  Text(day.title,
                      style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8)),
                  Text(
                    '${day.items.length} exercícios · $sets séries · '
                    '~${_minutes(store, day)} min · ${groups.join(', ')}',
                    style: const TextStyle(color: Forja.muted),
                  ),
                  for (var i = 0; i < shown.length; i++)
                    _line(accent, i + 1, shown[i]),
                  if (names.length > shown.length)
                    _line(accent, shown.length + 1,
                        'e mais ${names.length - shown.length}',
                        muted: true),
                  const SizedBox(height: 4),
                  _SheenButton(
                    label: resuming
                        ? 'Continuar treino'
                        : doneToday
                            ? 'Treinar novamente'
                            : 'Iniciar treino',
                    onPressed: day.items.isEmpty
                        ? null
                        : () => _open(context, day),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(Color accent, int number, String text, {bool muted = false}) {
    return Row(
      children: [
        SizedBox(
          width: 26,
          child: Text('$number',
              style: TextStyle(color: accent, fontWeight: FontWeight.w800)),
        ),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Forja.muted,
              fontStyle: muted ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ),
      ],
    );
  }

  Widget _restCard(BuildContext context, AppStore store) {
    final weekday = store.now.weekday % 7;
    final days = store.plan.days;
    PlanDay? next;
    for (final d in days) {
      if (d.weekday > weekday) {
        next = d;
        break;
      }
    }
    next ??= days.isEmpty ? null : days.first;
    final target = next;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          const Row(
              spacing: 8, children: [Kicker('Descanso'), Tag('Hoje')]),
          const Text('Dia de descanso',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const Text(
            'A recuperação também faz parte da hipertrofia. Se quiser, dá para '
            'adiantar o próximo treino.',
            style: TextStyle(color: Forja.muted),
          ),
          if (target != null)
            _SheenButton(
              label: 'Adiantar: ${target.name}',
              onPressed: () => _open(context, target),
            ),
        ],
      ),
    );
  }

  Widget _weekCard(BuildContext context, AppStore store) {
    final accent = Theme.of(context).colorScheme.primary;
    final now = store.now;
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final weekStart = isoDate(monday);
    final sessions = store.sessions;
    final doneDays = {
      for (final s in sessions)
        if (s.date.compareTo(weekStart) >= 0) s.dayId
    };
    final planned = store.plan.days.length;
    final done = store.plan.days.where((d) => doneDays.contains(d.id)).length;
    const labels = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

    Widget chip(int i) {
      final date = DateTime(monday.year, monday.month, monday.day + i);
      final key = isoDate(date);
      PlanDay? day;
      for (final d in store.plan.days) {
        if (d.weekday == date.weekday % 7) day = d;
      }
      final complete = sessions.any((s) => s.date == key);
      final isToday = key == isoDate(now);
      final target = day;
      return Pressable(
        onTap: target == null ? null : () => _open(context, target),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: const Color(0x0AFFFFFF),
            border: Border.all(
                color: isToday ? accent : Forja.hair,
                width: isToday ? 2 : 1),
          ),
          child: Column(
            spacing: 6,
            children: [
              FittedBox(
                child: Text(labels[i],
                    style: const TextStyle(
                        color: Forja.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ),
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: complete ? Forja.success : const Color(0x1AFFFFFF),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  complete
                      ? '✓'
                      : target == null
                          ? '·'
                          : target.name.substring(0, 1),
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    color: complete ? Forja.onAccent : Forja.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
              Text('${date.day}'.padLeft(2, '0'),
                  style: const TextStyle(color: Forja.muted, fontSize: 11)),
            ],
          ),
        ),
      );
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Seu ritmo na semana',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              Tag('$done/$planned treinos',
                  kind: planned > 0 && done >= planned
                      ? TagKind.ok
                      : TagKind.accent),
            ],
          ),
          ForjaProgress(planned == 0 ? 0 : done / planned, slow: true),
          Row(
            spacing: 4,
            children: [
              for (var i = 0; i < 7; i++) Expanded(child: chip(i)),
            ],
          ),
          Text(
            planned > 0 && done >= planned
                ? 'Semana completa. Bom trabalho!'
                : 'Toque em um dia para abrir o treino planejado.',
            style: const TextStyle(color: Forja.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _lastCard(
      BuildContext context, AppStore store, List<Session> sessions) {
    final last = sessions.first;
    final stats = sessionStats(last);
    final rank =
        rankSession(last, sessions, isCompound: store.isCompound).overall;
    return Pressable(
      scale: 0.99,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => SessionScreen(sessionId: last.id)),
      ),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Kicker('Último treino'),
                      Text(last.title,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                if (rank != null) RankBadge(rank),
                const SizedBox(width: 8),
                Text(fmtDate(last.date),
                    style: const TextStyle(color: Forja.muted)),
              ],
            ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                    child: StatBox('${fmtNum(stats.volume)} kg', 'volume',
                        small: true)),
                Expanded(
                    child: StatBox('${stats.sets}', 'séries', small: true)),
                Expanded(
                    child: StatBox(fmtDuration(stats.minutes), 'duração',
                        small: true)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Trilho dos dias, com a letra gigante ao fundo.
  Widget _rail(BuildContext context, AppStore store) {
    final accent = Theme.of(context).colorScheme.primary;
    final sessions = store.sessions;
    final weekday = store.now.weekday % 7;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Divisão semanal'),
        SizedBox(
          height: 188,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: store.plan.days.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final day = store.plan.days[i];
              Session? last;
              for (final s in sessions) {
                if (s.dayId == day.id) {
                  last = s;
                  break;
                }
              }
              final rank = last == null
                  ? null
                  : rankSession(last, sessions, isCompound: store.isCompound)
                      .overall;
              final isToday = day.weekday == weekday;
              return Pressable(
                onTap: day.items.isEmpty ? null : () => _open(context, day),
                child: SizedBox(
                  width: 168,
                  child: GlassCard(
                    padding: EdgeInsets.zero,
                    borderColor:
                        isToday ? accent.withValues(alpha: 0.6) : Forja.hair,
                    glow: isToday ? accent.withValues(alpha: 0.28) : null,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(Forja.radius),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Positioned(
                            right: -6,
                            top: -30,
                            child: Text(
                              day.name.substring(0, 1),
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(
                                fontSize: 150,
                                height: 1,
                                fontWeight: FontWeight.w900,
                                color: isToday
                                    ? accent.withValues(alpha: 0.12)
                                    : const Color(0x0FFFFFFF),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Kicker(day.name),
                                    if (rank != null)
                                      RankBadge(rank, size: 24),
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  day.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 17,
                                      height: 1.15,
                                      fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  '${day.items.length} exercícios · '
                                  '${last == null ? 'novo' : fmtDate(last.date)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Forja.muted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Botão principal com um reflexo que passa de tempos em tempos.
class _SheenButton extends StatelessWidget {
  const _SheenButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.fitness_center),
              label: Text(label),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Loop(
                duration: const Duration(milliseconds: 5500),
                builder: (context, t) {
                  // Parado em 70% do ciclo; depois atravessa o botão.
                  final x = t < 0.7 ? -1.3 : -1.3 + 2.6 * ((t - 0.7) / 0.3);
                  return FractionalTranslation(
                    translation: Offset(x, 0),
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(-1, -0.3),
                          end: Alignment(1, 0.3),
                          stops: [0.38, 0.5, 0.62],
                          colors: [
                            Color(0x00FFFFFF),
                            Color(0x66FFFFFF),
                            Color(0x00FFFFFF),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
