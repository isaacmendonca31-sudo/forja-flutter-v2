import 'package:material_ui/material_ui.dart';

import '../../data/library.dart';
import '../../logic/format.dart';
import '../../logic/haptics.dart';
import '../../state/app_store.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final settings = store.settings;

    Widget restTile(String label, int value, void Function(int) set) {
      void change(int delta) {
        set((value + delta).clamp(15, 900));
        store.saveSettings();
      }

      return Row(
        children: [
          Expanded(child: Text(label)),
          IconButton(
            tooltip: '$label: menos 15 segundos',
            onPressed: () => change(-15),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          SizedBox(
            width: 44,
            child: Text(fmtClock(value),
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          IconButton(
            tooltip: '$label: mais 15 segundos',
            onPressed: () => change(15),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      );
    }

    Widget toggle(String label, bool value, void Function(bool) set) {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        value: value,
        onChanged: (v) {
          set(v);
          store.saveSettings();
        },
      );
    }

    Widget card(String title, List<Widget> children) => GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
              ...children,
            ],
          ),
        );

    Widget themeOption(String key, ForjaPalette palette) {
      final selected = settings.theme == key;
      return Semantics(
        selected: selected,
        child: Pressable(
          scale: 0.96,
          onTap: () {
            settings.theme = key;
            store.saveSettings();
          },
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: palette.deep,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: selected ? palette.accent : Forja.hair,
                  width: selected ? 2 : 1),
            ),
            child: Row(
              children: [
                CircleAvatar(radius: 9, backgroundColor: palette.accent),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(palette.label,
                        style:
                            const TextStyle(fontWeight: FontWeight.w700))),
                if (selected) Icon(Icons.check, color: palette.accent),
              ],
            ),
          ),
        ),
      );
    }

    final palettes = kPalettes.entries.toList();

    return ScreenList(
      children: [
        const PageHead('Ajustes'),
        card('Treino', [
          toggle('Iniciar descanso após cada série', settings.autoRest,
              (v) => settings.autoRest = v),
          restTile('Descanso em compostos', settings.restCompound,
              (v) => settings.restCompound = v),
          restTile('Descanso em isoladores', settings.restIsolation,
              (v) => settings.restIsolation = v),
        ]),
        card('Animações e feedback', [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in const [
                ('reduced', 'Reduzida'),
                ('normal', 'Normal'),
                ('intense', 'Intensa'),
              ])
                ForjaChip(m.$2, selected: settings.motion == m.$1, onTap: () {
                  settings.motion = m.$1;
                  store.saveSettings();
                }),
            ],
          ),
          toggle('Efeitos de rank no resumo', settings.rankEffects,
              (v) => settings.rankEffects = v),
          toggle('Vibrar ao fim do descanso', settings.vibrate,
              (v) => settings.vibrate = v),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: ForjaHaptics.forte,
              icon: const Icon(Icons.vibration),
              label: const Text('Testar vibração'),
            ),
          ),
        ]),
        card('Cor do tema', [
          for (var i = 0; i < palettes.length; i += 2)
            Row(
              spacing: 8,
              children: [
                for (final p in palettes.skip(i).take(2))
                  Expanded(child: themeOption(p.key, p.value)),
              ],
            ),
        ]),
        card('Equipamentos da academia', [
          for (final e in kEquipment.entries)
            toggle(
              e.value,
              !settings.unavailableEquipment.contains(e.key),
              (available) => available
                  ? settings.unavailableEquipment.remove(e.key)
                  : settings.unavailableEquipment.add(e.key),
            ),
        ]),
      ],
    );
  }
}
