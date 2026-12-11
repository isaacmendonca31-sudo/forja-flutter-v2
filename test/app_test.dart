import 'package:flutter_test/flutter_test.dart';
import 'package:forja/app.dart';
import 'package:forja/data/storage.dart';
import 'package:forja/logic/workout.dart';
import 'package:forja/models/models.dart';
import 'package:forja/state/app_store.dart';
import 'package:material_ui/material_ui.dart';

// 7/12/2026 é uma segunda-feira.
DateTime monday() => DateTime(2026, 12, 7, 18);

void main() {
  test('treino salvo e rascunho sobrevivem a reabrir o app', () async {
    final storage = MemoryStorage();
    final store = AppStore(storage, clock: monday);
    await store.load();
    await store.startWorkout(store.today!);
    store.draft!.items.first.sets.first
      ..weight = 40
      ..reps = 10
      ..done = true;
    await store.saveDraft();

    final reopened = AppStore(storage, clock: monday);
    await reopened.load();
    expect(reopened.draft!.doneSets, 1);

    final session = await reopened.finishWorkout();
    expect(session!.items.single.sets.single.weight, 40);

    final again = AppStore(storage, clock: monday);
    await again.load();
    expect(again.draft, isNull);
    expect(again.sessions, hasLength(1));

    await again.setDeleted(again.sessions.single, true);
    expect(again.sessions, isEmpty);
  });

  test('trocar no meio mantém as séries feitas', () async {
    final store = AppStore(MemoryStorage(), clock: monday);
    await store.startWorkout(store.today!);
    final draft = store.draft!;
    final item = draft.items.first;
    item.sets.first
      ..weight = 40
      ..reps = 10
      ..done = true;
    final target =
        swapExercise(draft, item, store.exercise('supino-reto-maquina')!);
    expect(item.sets, hasLength(1));
    expect(target.sets, hasLength(2));
    expect(draft.items[1], same(target));
  });

  test('máquina ocupada: o ocupado volta logo depois do escolhido', () async {
    final store = AppStore(MemoryStorage(), clock: monday);
    await store.startWorkout(store.today!);
    final draft = store.draft!;
    final a = draft.items[0];
    final b = draft.items[1];
    doBeforeBusy(draft, b, a);
    expect(draft.items.sublist(0, 2), [a, b]);
    doBeforeBusy(draft, a, b);
    expect(draft.items.sublist(0, 2), [b, a]);
  });

  test('a carga da série anterior vale para a próxima', () {
    final item = DraftItem(
      key: 'k',
      exerciseId: 'x',
      name: 'x',
      group: 'peito',
      planned: const Planned(sets: 2),
      sets: [DraftSet(weight: 42.5, reps: 9, done: true), DraftSet()],
    );
    final values = suggestionFor(item, 1, null, 2.5);
    expect(values.weight, 42.5);
    expect(values.reps, 9);
  });

  testWidgets('registrar duas séries e finalizar pela tela', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final store = AppStore(MemoryStorage(), clock: monday);
    await store.load();
    // Sem animações: não há abertura nem ciclos infinitos no teste.
    store.settings.motion = 'reduced';
    await tester.pumpWidget(ForjaApp(store: store));

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Iniciar treino'));

    // Sem histórico, marcar com os campos vazios não registra nada.
    await tap(find.byKey(const Key('check-0-0')));
    expect(store.draft!.doneSets, 0);

    await tester.enterText(find.byKey(const Key('kg-0-0')), '40');
    await tester.enterText(find.byKey(const Key('reps-0-0')), '10');
    await tap(find.byKey(const Key('check-0-0')));
    expect(store.draft!.doneSets, 1);

    // A segunda série sai com um toque, usando a anterior.
    await tap(find.byKey(const Key('check-0-1')));
    expect(store.draft!.doneSets, 2);
    expect(store.draft!.items.first.sets[1].weight, 40);

    await tap(find.text('Finalizar treino'));
    await tap(find.text('Finalizar'));
    expect(find.text('Treino concluído!'), findsOneWidget);
    expect(store.sessions, hasLength(1));

    await tester.pumpWidget(const SizedBox());
  });
}
