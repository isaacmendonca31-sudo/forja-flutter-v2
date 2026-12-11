import 'package:material_ui/material_ui.dart';

import '../../data/library.dart';
import '../../logic/format.dart';
import '../../logic/suggest.dart';
import '../../models/models.dart';
import '../../state/app_store.dart';
import '../widgets/common.dart';
import '../widgets/line_chart.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final sessions = store.sessions;
    final rows = <Widget>[];
    for (final e in kLibrary) {
      final history = exerciseHistory(sessions, e.id);
      if (history.isEmpty) continue;
      final last = history.last;
      final stuck = isStagnated(history);
      rows.add(Card(
        child: ListTile(
          title: Text(e.name),
          subtitle: Text(
            'Último: ${last.topWeight > 0 ? '${fmtNum(last.topWeight)} kg' : '${last.bestReps} reps'}'
            '${stuck ? ' · estagnado' : ''}',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => ExerciseProgressScreen(exercise: e),
            ),
          ),
        ),
      ));
    }
    return ScreenList(
      spacing: 6,
      children: [
        const PageHead('Evolução', subtitle: 'Seu progresso por exercício'),
        if (rows.isEmpty)
          const GlassCard(
            child: Text(
              'A evolução aparece depois do primeiro treino.',
              textAlign: TextAlign.center,
            ),
          ),
        ...rows,
      ],
    );
  }
}

enum _Metric { weight, oneRm, volume, reps }

class ExerciseProgressScreen extends StatefulWidget {
  const ExerciseProgressScreen({super.key, required this.exercise});

  final Exercise exercise;

  @override
  State<ExerciseProgressScreen> createState() => _ExerciseProgressScreenState();
}

class _ExerciseProgressScreenState extends State<ExerciseProgressScreen> {
  _Metric _metric = _Metric.weight;

  double _pick(HistoryEntry e) => switch (_metric) {
        _Metric.weight => e.topWeight,
        _Metric.oneRm => e.e1rm,
        _Metric.volume => e.volume,
        _Metric.reps => e.bestReps.toDouble(),
      };

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final history = exerciseHistory(store.sessions, widget.exercise.id);
    final alternatives = rankAlternatives(
      widget.exercise,
      kLibrary,
      unavailable: store.settings.unavailableEquipment,
      limit: 2,
    );

    return Scaffold(
      appBar: AppBar(title: Text(widget.exercise.name)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<_Metric>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: _Metric.weight, label: Text('Carga')),
                ButtonSegment(value: _Metric.oneRm, label: Text('1RM')),
                ButtonSegment(value: _Metric.volume, label: Text('Volume')),
                ButtonSegment(value: _Metric.reps, label: Text('Reps')),
              ],
              selected: {_metric},
              onSelectionChanged: (s) => setState(() => _metric = s.first),
            ),
            const SizedBox(height: 16),
            LineChart(
              values: [for (final e in history) _pick(e)],
              labels: [for (final e in history) fmtDate(e.date)],
            ),
            if (isStagnated(history)) ...[
              const SectionTitle('Possível estagnação'),
              Text(
                'Sem melhora há 3 sessões. Faça o exercício mais cedo no '
                'treino, reduza um pouco a carga e suba as repetições'
                '${alternatives.isEmpty ? '.' : ', ou teste: ${alternatives.map((a) => a.exercise.name).join(' ou ')}.'}',
              ),
            ],
            const SectionTitle('Treinos'),
            for (final e in history.reversed)
              ListTile(
                title: Text(fmtDate(e.date)),
                subtitle: Text([
                  for (final s in e.sets) '${fmtNum(s.weight)}×${s.reps}'
                ].join(' · ')),
              ),
          ],
        ),
      ),
    );
  }
}
