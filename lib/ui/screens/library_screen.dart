import 'package:material_ui/material_ui.dart';

import '../../data/library.dart';
import '../../models/models.dart';
import '../../state/app_store.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Minúsculas e sem acentos, para a busca.
String _plain(String text) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const to = 'aaaaaeeeeiiiiooooouuuuc';
  var out = text.toLowerCase();
  for (var i = 0; i < from.length; i++) {
    out = out.replaceAll(from[i], to[i]);
  }
  return out;
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  String? _group;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final unavailable = store.settings.unavailableEquipment;
    final query = _plain(_query.trim());
    final items = [
      for (final e in kLibrary)
        if ((_group == null || e.group == _group) &&
            (query.isEmpty ||
                _plain('${e.name} ${kGroups[e.group]} ${e.portion} '
                        '${kEquipment[e.equipment]}')
                    .contains(query)))
          e
    ]..sort((a, b) => _plain(a.name).compareTo(_plain(b.name)));

    // Lista preguiçosa: são dezenas de cartões.
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
          16, 10, 16, MediaQuery.paddingOf(context).bottom + 16),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: items.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) return _header(items.length);
        final e = items[i - 1];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _row(context, e, unavailable.contains(e.equipment)),
        );
      },
    );
  }

  Widget _header(int count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHead('Biblioteca'),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: _query,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Buscar por nome, músculo ou equipamento',
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ForjaChip('Todos',
                selected: _group == null,
                onTap: () => setState(() => _group = null)),
            for (final g in kGroups.entries)
              ForjaChip(g.value,
                  selected: _group == g.key,
                  onTap: () => setState(() => _group = g.key)),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          count == 0
              ? 'Nenhum exercício encontrado.'
              : '$count exercício${count == 1 ? '' : 's'}',
          style: const TextStyle(color: Forja.muted, fontSize: 13),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _row(BuildContext context, Exercise e, bool unavailable) {
    return Pressable(
      scale: 0.985,
      onTap: () => _detail(context, e),
      child: GlassCard(
        radius: Forja.radiusMedium,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    '${kGroups[e.group]} · ${e.portion} · '
                    '${kEquipment[e.equipment]}',
                    style:
                        const TextStyle(color: Forja.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            if (unavailable) const Tag('Indisponível', kind: TagKind.warn),
          ],
        ),
      ),
    );
  }

  void _detail(BuildContext context, Exercise e) {
    final plan = StoreScope.of(context).plan;
    final usedIn = [
      for (final d in plan.days)
        if (d.items.any((i) => i.exerciseId == e.id)) d.name
    ];
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(e.name),
        scrollable: true,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Tag(kGroups[e.group] ?? ''),
                Tag(e.portion),
                Tag(kEquipment[e.equipment] ?? ''),
                Tag(e.compound ? 'Composto' : 'Isolador'),
              ],
            ),
            Text(e.how.isEmpty ? 'Sem instruções cadastradas.' : e.how),
            Text(
              usedIn.isEmpty
                  ? 'Não está na sua ficha atual.'
                  : 'Na sua ficha: ${usedIn.join(', ')}.',
              style: const TextStyle(color: Forja.muted, fontSize: 13),
            ),
            const Text(
              'Orientação básica de execução; não substitui acompanhamento '
              'profissional.',
              style: TextStyle(color: Forja.muted, fontSize: 13),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }
}
