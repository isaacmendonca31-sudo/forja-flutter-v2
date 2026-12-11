// Componentes visuais repetidos: vidro, selos, barras e entradas animadas.
import 'package:material_ui/material_ui.dart';

import '../../logic/rank.dart';
import '../../state/app_store.dart';
import '../theme.dart';

/// Animações ligadas? O pedido do sistema sempre vence a preferência do app.
bool motionOn(BuildContext context) =>
    !MediaQuery.disableAnimationsOf(context) &&
    StoreScope.of(context).settings.motion != 'reduced';

const Map<Rank, Color> kRankColors = {
  Rank.c: Color(0xFFFFC233),
  Rank.b: Color(0xFF6CB4FF),
  // O A segue a cor do tema (como no fundo); este verde é só reserva.
  Rank.a: Color(0xFF76E06F),
  Rank.s: Color(0xFFB894FF),
  Rank.sss: Color(0xFFB894FF),
};

/// Cor do rank; o A acompanha o accent do tema escolhido.
Color rankColor(BuildContext context, Rank rank) => rank == Rank.a
    ? Theme.of(context).colorScheme.primary
    : kRankColors[rank]!;

const List<Color> _rainbow = [
  Color(0xFFFF7A7A),
  Color(0xFFFFC233),
  Color(0xFF8BE67F),
  Color(0xFF62B4FF),
  Color(0xFFB894FF),
  Color(0xFFFF7A7A),
];

/// Controlador em loop que só roda com as animações ligadas, pausa em
/// segundo plano e pode ter teto de ciclos (ex.: o reflexo do botão
/// principal não precisa passar para sempre).
class Loop extends StatefulWidget {
  const Loop({
    super.key,
    required this.duration,
    required this.builder,
    this.reverse = false,
    this.maxCycles,
  });

  final Duration duration;
  final bool reverse;
  final int? maxCycles;
  final Widget Function(BuildContext context, double t) builder;

  @override
  State<Loop> createState() => _LoopState();
}

class _LoopState extends State<Loop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration)
        ..addStatusListener(_onStatus);
  bool _resumed = true;
  int _cycles = 0;

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _cycles++;
    final max = widget.maxCycles;
    if (max != null && _cycles >= max) _controller.stop();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  void _sync() {
    final max = widget.maxCycles;
    final done = max != null && _cycles >= max;
    if (!mounted) return;
    if (motionOn(context) && _resumed && !done) {
      if (!_controller.isAnimating) {
        _controller.repeat(reverse: widget.reverse);
      }
    } else if (!motionOn(context)) {
      _controller
        ..stop()
        ..value = 0;
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => widget.builder(context, _controller.value),
      );
}

/// Letra do rank. A letra sempre aparece; a cor só reforça.
class RankBadge extends StatelessWidget {
  const RankBadge(this.rank, {super.key, this.size = 30});

  final Rank rank;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = rankColor(context, rank);
    Widget badge(double t) {
      final rainbow = rank == Rank.sss;
      return Container(
        constraints: BoxConstraints(minWidth: size * 1.4),
        height: size,
        padding: EdgeInsets.symmetric(horizontal: size * 0.2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.34),
          border: rainbow ? null : Border.all(color: color, width: 1.5),
          color: rainbow
              ? null
              : Color.alphaBlend(
                  color.withValues(alpha: 0.16), const Color(0x59000000)),
          gradient: rainbow
              ? LinearGradient(
                  begin: Alignment(-1 - 2 * t, 0),
                  end: Alignment(1 - 2 * t, 0),
                  colors: _rainbow,
                  tileMode: TileMode.repeated,
                )
              : null,
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            rank.label,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              color: rainbow ? const Color(0xFF0B0C0E) : color,
              fontSize: size * 0.56,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: 'Rank ${rank.label}',
      excludeSemantics: true,
      child: rank == Rank.sss
          ? Loop(
              duration: const Duration(seconds: 7),
              builder: (_, t) => badge(t),
            )
          : badge(0),
    );
  }
}

/// Entra "carimbado", com leve ultrapassagem.
class StampIn extends StatelessWidget {
  const StampIn({
    super.key,
    required this.child,
    this.from = 0.6,
    this.duration = const Duration(milliseconds: 340),
  });

  final Widget child;
  final double from;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (!motionOn(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: from, end: 1),
      duration: duration,
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: child,
    );
  }
}

/// Entrada escalonada: sobe 10 px e aparece.
class RiseIn extends StatelessWidget {
  const RiseIn({
    super.key,
    required this.child,
    this.index = 0,
    this.step = 45,
  });

  final Widget child;
  final int index;

  /// Atraso por posição, em ms.
  final int step;

  @override
  Widget build(BuildContext context) {
    if (!motionOn(context)) return child;
    final delay = index.clamp(0, 7) * step;
    final total = delay + 300;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Forja.ease),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child:
            Transform.translate(offset: Offset(0, 10 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

/// Encolhe um pouco enquanto o dedo está em cima.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.scale = 0.97,
    this.label,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final String? label;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool value) {
    if (widget.onTap != null) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: const Duration(milliseconds: 120),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Painel de "vidro fumê" com aresta de luz no topo.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderColor = Forja.hair,
    this.fill = Forja.surface,
    this.radius = Forja.radius,
    this.glow,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color borderColor;
  final Color fill;
  final double radius;
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    final halo = glow;
    // Sem AnimatedContainer: interpolar sombras borradas de vários cards
    // ao mesmo tempo custava caro e a transição era quase invisível.
    return Container(
      decoration: BoxDecoration(
        borderRadius: shape,
        color: fill,
        border: Border.all(color: borderColor),
        boxShadow: [
          if (halo != null)
            BoxShadow(
                color: halo, blurRadius: 24, blurStyle: BlurStyle.outer),
          const BoxShadow(
            color: Color(0x59000000),
            blurRadius: 18,
            offset: Offset(0, 8),
            blurStyle: BlurStyle.outer,
          ),
        ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0, 0.4, 1],
            colors: [Color(0x0EFFFFFF), Color(0x04FFFFFF), Color(0x04FFFFFF)],
          ),
        ),
        child: Padding(
          padding: padding,
          // Para o toque de botões e interruptores aparecer sobre o vidro.
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

/// Rótulo pequeno em maiúsculas, na cor do tema.
class Kicker extends StatelessWidget {
  const Kicker(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.7,
        ),
      );
}

enum TagKind { neutral, accent, ok, warn }

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.kind = TagKind.neutral});

  final String text;
  final TagKind kind;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final (background, foreground) = switch (kind) {
      TagKind.neutral => (Forja.border, Forja.text),
      TagKind.accent => (accent, Forja.onAccent),
      TagKind.ok => (Forja.success.withValues(alpha: 0.16), Forja.success),
      TagKind.warn => (Forja.warning.withValues(alpha: 0.16), Forja.warning),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(Forja.radiusPill),
      ),
      child: Text(
        text,
        style: TextStyle(
            color: foreground, fontSize: 12.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Barra que cresce de 0 até o valor.
class ForjaProgress extends StatelessWidget {
  const ForjaProgress(
    this.value, {
    super.key,
    this.height = 8,
    this.color,
    this.slow = false,
  });

  final double value;
  final double height;
  final Color? color;
  final bool slow;

  @override
  Widget build(BuildContext context) {
    final fill = color ?? Theme.of(context).colorScheme.primary;
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: ColoredBox(
        color: const Color(0x17FFFFFF),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
            duration: motionOn(context)
                ? Duration(milliseconds: slow ? 900 : 300)
                : Duration.zero,
            curve: Forja.ease,
            builder: (context, v, _) => FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: v,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Título grande da tela, com voltar opcional.
class PageHead extends StatelessWidget {
  const PageHead(
    this.title, {
    super.key,
    this.subtitle,
    this.back = false,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final bool back;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final sub = subtitle;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (back) ...[
          IconButton.outlined(
            tooltip: 'Voltar',
            onPressed: () => Navigator.maybePop(context),
            style: IconButton.styleFrom(
              side: const BorderSide(color: Forja.border),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.chevron_left),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              if (sub != null) ...[
                const SizedBox(height: 2),
                Text(sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class StatBox extends StatelessWidget {
  const StatBox(this.value, this.label, {super.key, this.small = false});

  final String value;
  final String label;
  final bool small;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(small ? 10 : 14),
        decoration: BoxDecoration(
          color: Forja.fillFaint,
          borderRadius: BorderRadius.circular(Forja.radiusSmall),
          border: Border.all(color: Forja.hair),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: small ? 17 : 23,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Text(label,
                style: const TextStyle(color: Forja.muted, fontSize: 13)),
          ],
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 20, 2, 8),
        child: Text(
          text,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontSize: 18),
        ),
      );
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Corpo padrão das telas: rolagem com blocos que entram em sequência.
class ScreenList extends StatelessWidget {
  const ScreenList({super.key, required this.children, this.spacing = 16});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          16, 10, 16, MediaQuery.paddingOf(context).bottom + 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: spacing,
        children: [
          for (var i = 0; i < children.length; i++)
            RiseIn(index: i, child: children[i]),
        ],
      ),
    );
  }
}

/// Botão em pílula para filtros e escolhas.
class ForjaChip extends StatelessWidget {
  const ForjaChip(
    this.label, {
    super.key,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      selected: selected,
      child: Pressable(
        scale: 0.94,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? accent : Forja.fillSoft,
            borderRadius: BorderRadius.circular(Forja.radiusPill),
            border: Border.all(color: selected ? accent : Forja.border),
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Forja.onAccent : Forja.text,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
