import 'package:flutter_test/flutter_test.dart';
import 'package:forja/logic/rank.dart';
import 'package:forja/models/models.dart';

List<SetEntry> sets(double weight, List<int> reps) =>
    [for (final r in reps) SetEntry(weight, r)];

Session session(String id, String date, List<SetEntry> s,
        {int startedAt = 0, int? deletedAt}) =>
    Session(
      id: id,
      date: date,
      startedAt: startedAt,
      deletedAt: deletedAt,
      items: [
        SessionItem(
          exerciseId: 'x',
          name: 'x',
          group: 'peito',
          planned: Planned(sets: s.length),
          sets: s,
        ),
      ],
    );

final history = [
  session('a', '2026-09-01', sets(40, [10, 10, 10])),
  session('b', '2026-09-08', sets(40, [10, 10, 10])),
];

Rank rankOf(List<SetEntry> s, {int planned = 3, List<Session>? prior}) =>
    gradeExercise(
      exerciseId: 'x',
      sets: s,
      plannedSets: planned,
      priorSessions: prior ?? history,
    )!
        .rank;

List<GradeInput> grades(List<Rank> ranks) =>
    [for (final r in ranks) GradeInput(r, sets: 3)];

void main() {
  test('primeira vez é B', () {
    expect(rankOf(sets(40, [10, 10, 10]), prior: []), Rank.b);
  });

  test('manter é A', () {
    expect(rankOf(sets(40, [10, 10, 10])), Rank.a);
    expect(rankOf(sets(40, [10, 10, 9])), Rank.a);
  });

  test('subir vale S, evolução expressiva vale SSS', () {
    expect(rankOf(sets(42.5, [10, 10, 10])), Rank.s);
    expect(rankOf(sets(40, [12, 12, 12])), Rank.s);
    expect(rankOf(sets(40, [14, 14, 14])), Rank.sss);
    expect(rankOf(sets(45, [10, 10, 10])), Rank.sss);
  });

  test('queda leve é B, queda grande é C', () {
    expect(rankOf(sets(40, [9, 9, 9])), Rank.b);
    expect(rankOf(sets(30, [10, 10, 10])), Rank.c);
  });

  test('poucas séries limitam a A', () {
    expect(rankOf(sets(50, [10]), planned: 4), Rank.a);
    expect(rankOf(sets(50, [10, 10, 10]), planned: 4), Rank.sss);
  });

  test('voltar de semana leve não vira SSS', () {
    final prior = [
      session('a', '2026-09-01', sets(40, [10, 10, 10])),
      session('b', '2026-09-08', sets(32, [10, 10, 10])),
    ];
    expect(rankOf(sets(40, [10, 10, 10]), prior: prior), isNot(Rank.sss));
  });

  test('peso corporal compara repetições', () {
    final prior = [session('a', '2026-09-01', sets(0, [10, 10]))];
    expect(rankOf(sets(0, [10, 10]), planned: 2, prior: prior), Rank.a);
    expect(rankOf(sets(0, [14, 14]), planned: 2, prior: prior), Rank.sss);
  });

  test('rank do treino por quantidade e por média', () {
    expect(
        gradeSession(
            grades([Rank.s, Rank.s, Rank.s, Rank.c, Rank.c, Rank.c])),
        Rank.sss);
    expect(
        gradeSession(
            grades([Rank.a, Rank.a, Rank.a, Rank.b, Rank.c, Rank.c])),
        Rank.s);
    expect(gradeSession(grades([Rank.b, Rank.b, Rank.b])), Rank.b);
    expect(gradeSession(grades([Rank.a, Rank.b, Rank.c])), Rank.b);
    expect(gradeSession(grades([Rank.s, Rank.a])), Rank.s);
    expect(gradeSession([]), isNull);
  });

  test('só treinos anteriores e ativos contam', () {
    final a = session('a', '2026-09-01', sets(40, [10]));
    final b = session('b', '2026-09-01', sets(40, [10]),
        startedAt: 5, deletedAt: 1);
    final c = session('c', '2026-09-01', sets(40, [10]), startedAt: 10);
    expect(priorSessionsOf(c, [a, b, c]).map((s) => s.id), ['a']);
  });
}
