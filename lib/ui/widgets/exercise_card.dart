import 'package:material_ui/material_ui.dart';

import '../../data/library.dart';
import '../../logic/format.dart';
import '../../logic/rank.dart';
import '../../logic/suggest.dart';
import '../../logic/workout.dart';
import '../../models/models.dart';
import '../../state/app_store.dart';
import '../theme.dart';
import 'common.dart';
import 'set_row.dart';

/// Cartão de um exercício no treino, como no PWA.
class ExerciseCard extends StatefulWidget {
  const ExerciseCard({
    super.key,
    required this.item,
    required this.index,
    required this.current,
    required this.onToggle,
    required this.onSwap,
    required this.onBusy,
  });

  final DraftItem item;
  final int index;
  final bool current;
  final ({bool weight, bool reps}) Function(
      int setIndex, String weight, String reps) onToggle;
  final VoidCallback onSwap;
  final VoidCallback onBusy;

  @override
  State<ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<ExerciseCard> {
  bool _expanded = false;
  bool _notes = false;

  Widget _banner(Color color, String title, String text, [Widget? action]) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x0DFFFFFF),
        borderRadius: BorderRadius.circular(Forja.radiusMedium),
        border: Border.all(color: Forja.hair),
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: color, width: 4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(text),
            ?action,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final item = widget.item;
    final exercise = store.exercise(item.exerciseId);
    final finished = item.allDone;
    final collapsed = finished && !_expanded;

    ExerciseGrade? grade;
    if (finished && !item.skipped) {
      grade = gradeExercise(
        exerciseId: item.exerciseId,
        sets: [
          for (final s in item.sets)
            if (s.weight != null && s.reps != null)
              SetEntry(s.weight!, s.reps!),
        ],
        plannedSets: item.planned.sets,
        priorSessions: store.sessions,
      );
    }

    final title = Text.rich(
      TextSpan(children: [
        TextSpan(text: item.name),
        if (finished)
          const TextSpan(
              text: '  ✓', style: TextStyle(color: Forja.success)),
      ]),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        // Pulado apagado pela cor, sem Opacity global (saveLayer caro).
        color: item.skipped ? Forja.muted : Forja.text,
      ),
    );
    final head = Row(
      children: [
        Expanded(
          // Concluído: o título inteiro expande/recolhe, não só a setinha.
          child: finished
              ? Pressable(
                  scale: 0.99,
                  label: collapsed
                      ? 'Expandir exercício concluído'
                      : 'Recolher exercício concluído',
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: title,
                )
              : title,
        ),
        const SizedBox(width: 8),
        Tag(kGroups[item.group] ?? ''),
        if (finished)
          IconButton(
            tooltip: collapsed
                ? 'Expandir exercício concluído'
                : 'Recolher exercício concluído',
            onPressed: () => setState(() => _expanded = !_expanded),
            icon: AnimatedRotation(
              turns: collapsed ? -0.25 : 0,
              duration: const Duration(milliseconds: 300),
              child: const Icon(Icons.expand_more),
            ),
          ),
        if (grade != null) ...[
          const SizedBox(width: 6),
          StampIn(
            key: ValueKey(grade.rank),
            from: 1.8,
            child: RankBadge(grade.rank),
          ),
        ],
      ],
    );

    final body = <Widget>[head];
    if (item.skipped) {
      body.addAll([
        const Text('Exercício pulado neste treino.',
            style: TextStyle(color: Forja.muted)),
        OutlinedButton(
          onPressed: () {
            item.skipped = false;
            store.saveDraft();
          },
          child: const Text('Desfazer'),
        ),
      ]);
    } else if (!collapsed) {
      body.addAll(_details(context, store, exercise, accent));
    }

    return GlassCard(
        fill: item.skipped ? const Color(0x99111318) : Forja.cardFill,
        borderColor: widget.current
            ? accent
            : finished
                ? accent.withValues(alpha: 0.35)
                : Forja.hair,
        glow: widget.current ? accent.withValues(alpha: 0.22) : null,
        child: AnimatedSize(
          duration: motionOn(context)
              ? const Duration(milliseconds: 220)
              : Duration.zero,
          curve: Forja.ease,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: body,
          ),
        ),
    );
  }

  List<Widget> _details(
      BuildContext context, AppStore store, Exercise? exercise, Color accent) {
    final item = widget.item;
    final history = exerciseHistory(store.sessions, item.exerciseId);
    final last = history.isEmpty ? null : history.last;
    final step = exercise?.step ?? 2.5;
    final progression = suggestProgression(item.planned, last, step);
    final pending = item.sets.any((s) => !s.done);
    final next = widget.current ? item.sets.indexWhere((s) => !s.done) : -1;
    const headStyle = TextStyle(
        color: Forja.muted, fontSize: 12, fontWeight: FontWeight.w700);
    final small = OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 12),
    );

    return [
      if (item.swapNote.isNotEmpty)
        Text(item.swapNote,
            style: const TextStyle(color: Forja.muted, fontSize: 13)),
      Text.rich(TextSpan(children: [
        TextSpan(
          text: '${item.planned.sets} × '
              '${item.planned.repMin}–${item.planned.repMax}',
          style: TextStyle(color: accent, fontWeight: FontWeight.w800),
        ),
        TextSpan(
          text: ' · ${kEquipment[exercise?.equipment] ?? ''}'
              '${exercise?.compound ?? false ? ' · composto' : ''}',
          style: const TextStyle(color: Forja.muted),
        ),
      ])),
      if (item.planNote.isNotEmpty)
        Text(item.planNote, style: const TextStyle(color: Forja.muted)),
      Text(
        last == null
            ? 'Sem registro anterior deste exercício.'
            : 'Anterior (${fmtDate(last.date)}): ${[
                for (final s in last.sets) '${fmtNum(s.weight)}×${s.reps}'
              ].join(' · ')}',
        style: const TextStyle(color: Forja.muted, fontSize: 14),
      ),
      if (progression != null && pending)
        _banner(
          progression.type == ProgressionType.increase
              ? Forja.success
              : Forja.info,
          'Sugestão',
          progression.message,
          progression.to == null
              ? null
              : OutlinedButton(
                  style: small,
                  onPressed: () {
                    for (final s in item.sets) {
                      if (!s.done) s.weight = progression.to;
                    }
                    store.saveDraft();
                  },
                  child:
                      Text('Usar ${fmtNum(progression.to!)} kg nas séries'),
                ),
        ),
      if (isStagnated(history))
        _banner(
          Forja.warning,
          'Sem melhora há 3 sessões',
          'Teste uma variação (Trocar), faça este exercício mais cedo ou '
              'reduza um pouco a carga e suba as repetições.',
        ),
      const Row(
        spacing: 8,
        children: [
          SizedBox(width: 30, child: Text('SÉRIE', style: headStyle, softWrap: false, overflow: TextOverflow.visible)),
          Expanded(
              child: Text('CARGA (KG)',
                  style: headStyle, textAlign: TextAlign.center)),
          Expanded(
              child:
                  Text('REPS', style: headStyle, textAlign: TextAlign.center)),
          SizedBox(width: 56),
        ],
      ),
      for (var i = 0; i < item.sets.length; i++)
        Builder(builder: (context) {
          final hint = placeholderFor(item, i, last, step);
          return SetRow(
            key: ValueKey('${item.key}-$i'),
            id: '${widget.index}-$i',
            number: i + 1,
            set: item.sets[i],
            weightHint: hint.weight,
            repsHint: hint.reps,
            isNext: i == next,
            onChanged: () => store.saveDraft(notify: false),
            onToggle: (w, r) => widget.onToggle(i, w, r),
          );
        }),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton(
            style: small,
            onPressed: () {
              item.sets.add(DraftSet());
              store.saveDraft();
            },
            child: const Text('+ Série'),
          ),
          if (item.sets.length > 1 && !item.sets.last.done)
            OutlinedButton(
              style: small,
              onPressed: () {
                item.sets.removeLast();
                store.saveDraft();
              },
              child: const Text('− Série'),
            ),
          if (pending) ...[
            OutlinedButton.icon(
              style: small,
              onPressed: widget.onSwap,
              icon: const Icon(Icons.swap_horiz, size: 20),
              label: const Text('Trocar'),
            ),
            OutlinedButton(
              style: small,
              onPressed: widget.onBusy,
              child: const Text('Máquina ocupada'),
            ),
          ],
          OutlinedButton.icon(
            style: small,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(item.name),
                content: Text('${exercise?.how ?? 'Sem instruções.'}\n\n'
                    'Em caso de dor, interrompa o exercício.'),
                actions: [
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Fechar'),
                  ),
                ],
              ),
            ),
            icon: const Icon(Icons.info_outline, size: 20),
            label: const Text('Como fazer'),
          ),
          TextButton(
            onPressed: () => setState(() => _notes = !_notes),
            child: const Text('Observações'),
          ),
          if (!item.sets.any((s) => s.done))
            TextButton(
              onPressed: () {
                item.skipped = true;
                store.saveDraft();
              },
              child: const Text('Pular exercício'),
            ),
        ],
      ),
      if (_notes || item.note.isNotEmpty)
        NotesField(
          initial: item.note,
          hint: 'Ex.: ajuste do banco, dor, sensação…',
          onChanged: (v) {
            item.note = v;
            store.saveDraft(notify: false);
          },
        ),
    ];
  }
}
