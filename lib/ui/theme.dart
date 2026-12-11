// Tokens visuais do PWA (css/style.css): "forja incandescente".
import 'package:material_ui/material_ui.dart';

class Forja {
  static const bg = Color(0xFF07080A);
  static const panel = Color(0xFF14171C);
  static const surface = Color(0x9E181B21);
  static const surface2 = Color(0x8C2C313A);
  static const surface3 = Color(0x80464C5A);
  static const border = Color(0x1AFFFFFF);
  static const hair = Color(0x14FFFFFF);
  static const hairHi = Color(0x29FFFFFF);
  static const text = Color(0xFFF2F3F5);
  static const muted = Color(0xFFAAB0BD);
  static const onAccent = Color(0xFF111214);
  static const success = Color(0xFF3DDC97);
  static const warning = Color(0xFFFFC233);
  static const danger = Color(0xFFFF6B6B);
  static const info = Color(0xFF6CB4FF);
  static const radius = 24.0;
  static const radiusMedium = 18.0;
  static const radiusSmall = 12.0;
  static const radiusPill = 99.0;
  // Alphas recorrentes sobre o fundo escuro.
  static const borderStrong = Color(0x1FFFFFFF);
  static const fillSoft = Color(0x0FFFFFFF);
  static const fillFaint = Color(0x0AFFFFFF);
  static const cardFill = Color(0xE6111318);
  static const inputFill = Color(0x52000000);
  static const outlinedFill = Color(0x8C3C424E);
  static const successSoft = Color(0x1A3DDC97);
  static const successBorder = Color(0x523DDC97);
  static const ease = Cubic(0.2, 0.8, 0.2, 1);
}

class ForjaPalette {
  const ForjaPalette(this.label, this.accent, this.deep);

  final String label;
  final Color accent;
  final Color deep;
}

const Map<String, ForjaPalette> kPalettes = {
  'green': ForjaPalette('Verde', Color(0xFF76E06F), Color(0xFF0B2112)),
  'blue': ForjaPalette('Azul', Color(0xFF70B7FF), Color(0xFF0B1628)),
  'purple': ForjaPalette('Roxo', Color(0xFFC49AFF), Color(0xFF1A1028)),
  'orange': ForjaPalette('Laranja', Color(0xFFFFB86B), Color(0xFF281709)),
};

ForjaPalette paletteOf(String theme) => kPalettes[theme] ?? kPalettes['green']!;

/// A tela antiga some rápido e a nova entra subindo (como no PWA).
class _FadeRise extends PageTransitionsBuilder {
  const _FadeRise();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = CurvedAnimation(
        parent: animation, curve: const Interval(0.35, 1, curve: Forja.ease));
    return FadeTransition(
      opacity: secondaryAnimation.drive(Tween<double>(begin: 1, end: 0)
          .chain(CurveTween(curve: const Interval(0, 0.35)))),
      child: FadeTransition(
        opacity: enter,
        child: SlideTransition(
          position: enter.drive(
              Tween<Offset>(begin: const Offset(0, 0.015), end: Offset.zero)),
          child: child,
        ),
      ),
    );
  }
}

ThemeData buildTheme(String theme) {
  final accent = paletteOf(theme).accent;
  const buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)));
  const buttonText = TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700);
  OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(Forja.radiusSmall),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    brightness: Brightness.dark,
    colorScheme: ColorScheme.dark(
      primary: accent,
      onPrimary: Forja.onAccent,
      secondary: accent,
      onSecondary: Forja.onAccent,
      surface: Forja.panel,
      onSurface: Forja.text,
      error: Forja.danger,
    ),
    // O fundo animado fica atrás de todas as telas (ver app.dart).
    // Escala tipográfica única, nos tamanhos que as telas já usavam soltos.
    textTheme: const TextTheme(
      displaySmall: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
          color: Forja.text,
          fontFeatures: [FontFeature.tabularFigures()]),
      headlineLarge: TextStyle(
          fontSize: 30,
          height: 1.1,
          fontWeight: FontWeight.w800,
          letterSpacing: -1,
          color: Forja.text),
      headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
          color: Forja.text),
      titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          color: Forja.text),
      titleMedium: TextStyle(
          fontSize: 17, fontWeight: FontWeight.w700, color: Forja.text),
      titleSmall: TextStyle(
          fontSize: 15.5, fontWeight: FontWeight.w700, color: Forja.text),
      bodyLarge: TextStyle(fontSize: 16, color: Forja.text),
      bodyMedium: TextStyle(fontSize: 14, color: Forja.text),
      bodySmall: TextStyle(fontSize: 13, color: Forja.muted),
      labelLarge: TextStyle(
          fontSize: 14, fontWeight: FontWeight.w600, color: Forja.text),
      labelMedium: TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600, color: Forja.muted),
      labelSmall: TextStyle(
          fontSize: 11, fontWeight: FontWeight.w500, color: Forja.muted),
    ),
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: Forja.panel,
    appBarTheme: const AppBarThemeData(
      backgroundColor: Colors.transparent,
      foregroundColor: Forja.text,
      scrolledUnderElevation: 0,
      elevation: 0,
    ),
    cardTheme: const CardThemeData(
      color: Forja.surface,
      elevation: 0,
      margin: EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Forja.radiusMedium)),
        side: BorderSide(color: Forja.hair),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: _FadeRise()},
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: buttonShape,
        textStyle: buttonText,
        foregroundColor: Forja.text,
        backgroundColor: Forja.outlinedFill,
        side: const BorderSide(color: Forja.borderStrong),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: Forja.text,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Forja.inputFill,
      hintStyle: const TextStyle(color: Forja.muted),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: inputBorder(Forja.borderStrong),
      border: inputBorder(Forja.borderStrong),
      focusedBorder: inputBorder(accent, 2),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xF5101217),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Forja.radiusMedium),
        side: BorderSide(color: accent.withValues(alpha: 0.22)),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xFA101217),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Color(0xF21E2128),
      contentTextStyle: TextStyle(color: Forja.text),
    ),
  );
}
