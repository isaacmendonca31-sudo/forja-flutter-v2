import 'package:material_ui/material_ui.dart';

import '../../logic/format.dart';
import '../../logic/rank.dart';
import '../../logic/summary.dart';
import '../../models/models.dart';
import '../../state/app_store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'session_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final sessions = store.sessions;
    final count = sessions.length;

    // Lista preguiçosa: o histórico cresce sem teto, então só os cartões
    // visíveis são construídos. A entrada animada fica nos primeiros itens.
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
          16, 10, 16, MediaQuery.paddingOf(context).bottom + 16),
      itemCount: sessions.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                PageHead(
                  'Histórico',
                  subtitle: '$count treino${count == 1 ? '' : 's'} '
                      'registrado${count == 1 ? '' : 's'}',
                ),
                if (sessions.isEmpty)
                  const GlassCard(
                    child: Column(
                      children: [
                        Icon(Icons.schedule, size: 40, color: Forja.muted),
                        SizedBox(height: 10),
                        Text(
                          'Seu histórico começa no primeiro treino',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Cada treino finalizado aparece aqui, com séries, '
                          'volume e o rank.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Forja.muted),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        }
        final session = sessions[i - 1];
        final month = fmtMonth(session.date);
        final newMonth =
            i == 1 || fmtMonth(sessions[i - 2].date) != month;
        final row = _row(context, store, sessions, session);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (newMonth)
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 8, 0, 10),
                  child: Text(
                    month,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              if (i <= 8) RiseIn(index: i, child: row) else row,
            ],
          ),
        );
      },
    );
  }

  Widget _row(BuildContext context, AppStore store, List<Session> all,
      Session session) {
    final stats = sessionStats(session);
    final rank =
        rankSession(session, all, isCompound: store.isCompound).overall;
    return Pressable(
      scale: 0.985,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => SessionScreen(sessionId: session.id),
        ),
      ),
      child: GlassCard(
        radius: Forja.radiusMedium,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Forja.hair,
                borderRadius: BorderRadius.circular(Forja.radiusSmall),
              ),
              child: Text(
                fmtDate(session.date),
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 13),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(session.title,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    '${stats.sets} séries · volume '
                    '${fmtNum(stats.volume)} kg',
                    style:
                        const TextStyle(color: Forja.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            if (rank != null) RankBadge(rank),
          ],
        ),
      ),
    );
  }
}
