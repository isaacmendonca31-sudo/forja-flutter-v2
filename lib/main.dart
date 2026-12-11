import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/sqlite_storage.dart';
import 'state/app_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore(await SqliteStorage.open());
  await store.load();
  runApp(ForjaApp(store: store));
}
