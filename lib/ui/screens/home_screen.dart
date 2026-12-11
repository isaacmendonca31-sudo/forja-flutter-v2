import 'package:material_ui/material_ui.dart';

import '../../state/app_store.dart';
import '../widgets/common.dart';
import '../widgets/forja_nav.dart';
import '../widgets/rest_bar.dart';
import '../widgets/splash.dart';
import 'history_screen.dart';
import 'library_screen.dart';
import 'progress_screen.dart';
import 'settings_screen.dart';
import 'today_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool? _splash;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _splash ??= motionOn(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final error = store.saveError;
    final tab = store.tab;
    return Stack(
      children: [
        Scaffold(
          extendBody: true,
          body: Column(
            children: [
              const BrandHeader(),
              if (error != null)
                Container(
                  width: double.infinity,
                  color: Theme.of(context).colorScheme.errorContainer,
                  padding: const EdgeInsets.all(12),
                  child: Text(error),
                ),
              Expanded(
                child: KeyedSubtree(
                  key: ValueKey(tab),
                  child: switch (tab) {
                    0 => const TodayScreen(),
                    1 => const ProgressScreen(),
                    2 => const HistoryScreen(),
                    3 => const LibraryScreen(),
                    _ => const SettingsScreen(),
                  },
                ),
              ),
            ],
          ),
          bottomNavigationBar: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [RestBar(), ForjaNav()],
          ),
        ),
        if (_splash == true)
          Positioned.fill(
            child: Splash(onDone: () {
              if (mounted && _splash == true) setState(() => _splash = false);
            }),
          ),
      ],
    );
  }
}
