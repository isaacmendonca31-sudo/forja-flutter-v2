import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/app_store.dart';
import 'ui/screens/home_screen.dart';
import 'ui/theme.dart';
import 'ui/widgets/ambient.dart';

// Um tema por cor, criado uma vez: recriar a cada mudança faria o Flutter
// animar o tema a cada tecla digitada.
final Map<String, ThemeData> _themes = {};

class ForjaApp extends StatelessWidget {
  const ForjaApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    // Acima do MaterialApp para todas as rotas enxergarem o estado.
    return StoreScope(
      store: store,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) => MaterialApp(
          title: 'Forja',
          debugShowCheckedModeBanner: false,
          theme: _themes[store.settings.theme] ??=
              buildTheme(store.settings.theme),
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: AmbientBackground(child: child!),
          ),
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
