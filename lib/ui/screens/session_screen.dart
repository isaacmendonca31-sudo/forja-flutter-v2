import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../logic/format.dart';
import '../../logic/rank.dart';
import '../../logic/summary.dart';
import '../../models/models.dart';
import '../../state/app_store.dart';
import '../theme.dart';
import '../widgets/ambient.dart';
import '../widgets/common.dart';
import '../widgets/rank_hero.dart';

/// Resumo ao finalizar e detalhe no histórico.
class SessionScreen extends StatefulWidget {
  const SessionScreen({
    super.key,
    required this.sessionId,
    this.justFinished = false,
  });

  final String sessionId;
  final bool justFinished;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

/// Qual tela está tingindo o fundo (a mais recente manda).
Object? _tintOwner;

class _SessionScreenState extends State<SessionScreen> {
  @override
  void initState() {
    super.initState();
    _tintOwner = this;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = StoreScope.of(context);
      final session = _find(store.sessions);
      if (session == null) return;
      ambientRank.value =
          rankSession(session, store.sessions, isCompound: store.isCompound)
              .overall;
      if (widget.justFinished) {
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 200),
            HapticFeedback.heavyImpact);
      }
    });
  }

  @override
  void dispose() {
    final me = this;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_tintOwner == me) ambientRank.value = null;
    });
    super.dispose();
  }

  Session? _find(List<Session> all) {
    for (final s in all) {
      if (s.id == widget.sessionId) return s;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final all = store.sessions;
    final session = _find(all);
    if (session == null) return const Scaffold();
    final ranks = rankSession(session, all, isCompound: store.isCompound);
    final stats = sessionStats(session);
    final prior = priorSessionsOf(session, all);
    final records = findRecords(session, prior);
    final overall = ranks.overall;
    final finished = widget.justFinished;

    // Treino anterior do mesmo dia, para comparar o volume.
    Session? before;
    for (final s in all) {
      if (s.dayId == session.dayId && prior.any((p) => p.id == s.id)) {
        before = s;
        break;
      }
    }
    final beforeVolume = before == null ? 0 : sessionStats(before).volume;

    final blocks = <Widget>[
      if (finished)
        const Text('Treino concluído!',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))
      else
        PageHead(
          session.title,
          subtitle: fmtDate(session.date),
          back: true,
          trailing: IconButton(
            tooltip: 'Excluir treino',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(store, session),
          ),
        ),
      if (overall != null)
        Column(
          children: [
            const Kicker('Rank do treino'),
            RankHero(
              overall,
              effects: finished && store.settings.rankEffects,
              intense: store.settings.motion == 'intense',
            ),
            if (finished)
              Text('${session.title} · ${fmtDate(session.date)}',
                  style: const TextStyle(color: Forja.muted)),
          ],
        ),
      Column(
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                  child:
                      StatBox(fmtDuration(stats.minutes), 'duração')),
              Expanded(
                  child: StatBox(
                      '${fmtNum(stats.volume)} kg', 'volume total')),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              Expanded(child: StatBox('${stats.sets}', 'séries')),
              Expanded(
                  child: StatBox('${session.items.length}', 'exercícios')),
            ],
          ),
        ],
      ),
      if (before != null && beforeVolume > 0)
        _compare(context, before, beforeVolume, stats.volume),
      if (ranks.items.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            const Text('Nota por exercício',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            for (final r in ranks.items)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  RankBadge(r.grade.rank),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.item.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        if (!finished)
                          Text([
                            for (final s in r.item.sets)
                              '${fmtNum(s.weight)}×${s.reps}'
                          ].join(' · ')),
                        Text(r.grade.reason,
                            style: const TextStyle(
                                color: Forja.muted, fontSize: 13)),
                        if (!finished && r.item.note.isNotEmpty)
                          Text(r.item.note,
                              style: const TextStyle(color: Forja.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            const Text(
              'Cada exercício é comparado com o seu próprio histórico. Manter o '
              'desempenho já é uma boa nota; o rank é só informação e não altera '
              'a ficha.',
              style: TextStyle(color: Forja.muted, fontSize: 13),
            ),
          ],
        ),
      if (records.isEmpty)
        const Text(
          'Sem recordes desta vez — consistência também é progresso.',
          style: TextStyle(color: Forja.muted, fontSize: 13),
        )
      else
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(records.length == 1 ? '1 recorde' : '${records.length} recordes',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700)),
            for (final record in records.entries)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0x1FFFC233),
                  borderRadius: BorderRadius.circular(Forja.radiusSmall),
                  border: Border.all(color: const Color(0x59FFC233)),
                ),
                child: Text('🏆 ${record.key}: ${record.value}'),
              ),
          ],
        ),
      if (!finished && session.note.isNotEmpty) Text(session.note),
      _effort(store, session),
      if (finished)
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Ir para o início',
                    textAlign: TextAlign.center),
              ),
            ),
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute<void>(
                      builder: (_) =>
                          SessionScreen(sessionId: session.id)),
                ),
                child: const Text('Ver detalhes'),
              ),
            ),
          ],
        ),
    ];

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        for (var i = 0; i < blocks.length; i++)
          RiseIn(index: i, step: finished ? 110 : 45, child: blocks[i]),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: finished
              ? GlassCard(
                  fill: const Color(0xE6101217),
                  borderColor: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.22),
                  child: column,
                )
              : column,
        ),
      ),
    );
  }

  Future<void> _delete(AppStore store, Session session) async {
    final navigator = Navigator.of(context);
    final ok = await confirm(
      context,
      title: 'Excluir este treino?',
      message: 'Ele deixa de contar no histórico e nos ranks.',
      action: 'Excluir',
    );
    if (!ok) return;
    navigator.pop();
    await store.setDeleted(session, true);
  }

  Widget _compare(
      BuildContext context, Session before, int previous, int current) {
    final top = max(previous, current);
    final diff = (current - previous) / previous * 100;

    Widget bar(String label, int value, Color? color) => Row(
          children: [
            SizedBox(
              width: 68,
              child: Text(label,
                  style: const TextStyle(color: Forja.muted, fontSize: 13)),
            ),
            Expanded(
              child: ForjaProgress(top == 0 ? 0 : value / top,
                  color: color, slow: true),
            ),
            const SizedBox(width: 8),
            Text('${fmtNum(value)} kg',
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          'Volume ${diff >= 0 ? '▲ +' : '▼ −'}${fmtNum(diff.abs(), 1)}% em '
          'relação ao treino anterior (${fmtDate(before.date)}).',
          style: const TextStyle(color: Forja.muted, fontSize: 14),
        ),
        bar('Anterior', previous, const Color(0xFF7D8594)),
        bar('Este', current, null),
      ],
    );
  }

  /// Esforço percebido: opcional, tocar de novo limpa.
  Widget _effort(AppStore store, Session session) {
    final accent = Theme.of(context).colorScheme.primary;
    Widget button(int n) {
      final on = session.effort == n;
      return Expanded(
        child: Pressable(
          scale: 0.92,
          label: 'Esforço $n',
          onTap: () => store.setEffort(session, on ? null : n),
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? accent : const Color(0x0FFFFFFF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: on ? accent : Forja.border),
            ),
            child: Text('$n',
                style: TextStyle(
                    color: on ? Forja.onAccent : Forja.text,
                    fontWeight: FontWeight.w700)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        const Text('Como foi o esforço? (opcional)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        Row(spacing: 6, children: [for (var n = 1; n <= 5; n++) button(n)]),
        Row(spacing: 6, children: [for (var n = 6; n <= 10; n++) button(n)]),
      ],
    );
  }
}
