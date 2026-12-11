import 'package:flutter/material.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// A neutral grey ground with a brass accent. The ground used to be blue-slate
/// — every surface carried its blue channel 20-40 points above its red one —
/// and that tint fought the brass instead of receding behind it. The greys
/// below keep the exact same dark-to-light order; only the hue is gone.
///
/// Material's seeded schemes cannot reproduce this — seeding from any hue
/// drags every role toward that hue — so every role is pinned explicitly here.
/// La letra de toda la app: JetBrains Mono, empaquetada en
/// `assets/fonts/jetbrains_mono`. Una sola familia para todo, también donde
/// antes se pedía la monoespaciada del sistema.
abstract final class AppFonts {
  static const mono = 'JetBrainsMono';
}

/// Las formas de la app. Lo que se pulsa (botones, filtros, fichas que
/// abren algo) es un rectángulo con esquinas suaves; lo que informa un
/// estado («in use», «pendiente», «conectado») es una pastilla. Antes estaba
/// al revés y no se distinguía qué se podía tocar.
/// Los pesos de la letra. Lo secundario (argumentos, datos, duraciones) va
/// más fino que el texto principal para que se lea como subtexto; lo de
/// fondo (el razonamiento) más fino todavía.
abstract final class AppWeights {
  static const FontWeight secondary = FontWeight.w300;
  static const FontWeight faint = FontWeight.w200;
}

abstract final class AppRadius {
  static const double control = 8;
  static const double pill = 999;
}

abstract final class AppColors {
  static const void_ = Color(0xFF0F0F0F);
  static const bg = Color(0xFF181818);
  static const panel = Color(0xFF1F1F1F);
  static const raise = Color(0xFF262626);
  static const rule = Color(0xFF303030);
  static const ink = Color(0xFFECECEC);
  static const inkSoft = Color(0xFF9A9A9A);

  /// Only ever used as `outline` — a non-text component, so the bar is WCAG
  /// 1.4.11 (3:1), not 4.5:1. A darker grey looked closer to the mockup but
  /// fell to 2.97:1 over `raise`; this one clears 3:1 over every surface.
  static const inkFaint = Color(0xFF787878);
  static const brass = Color(0xFFD9A93C);
  static const brassDeep = Color(0xFF6B5420);
  static const onBrass = Color(0xFF17120A);
  static const added = Color(0xFF4E9E6A);
  static const removed = Color(0xFFB85C5C);

  /// A pull request that already went in: GitHub's merged violet.
  static const merged = Color(0xFF8259DD);

  /// Text over [merged]: white clears 4.5:1 there, [ink] does not.
  static const onMerged = Color(0xFFFFFFFF);

  /// Texto de error sobre fondo oscuro: el mismo que `onErrorContainer`.
  static const errInk = Color(0xFFE9B4B4);

  /// Your own messages: a lighter step off the chat ground that reads as
  /// "you" without competing with the brass the workflow chrome uses.
  static const userBubble = Color(0xFF2E2E2E);
  static const userBubbleBorder = Color(0xFF3A3A3A);

  // Code colors: Darcula, the Android Studio theme, for every code view.
  static const codePlain = Color(0xFFA9B7C6);
  static const codeKeyword = Color(0xFFCC7832);
  static const codeString = Color(0xFF6A8759);
  static const codeNumber = Color(0xFF6897BB);
  static const codeComment = Color(0xFF808080);
  static const codeAnnotation = Color(0xFFBBB529);
  static const codeFunction = Color(0xFFFFC66D);
  static const codeField = Color(0xFF9876AA);

  /// Project classes and user types: what is searched most in a file.
  static const codeType = Color(0xFF4EC9B0);

  /// The language's own types (`String`, `int`, `Vec`): apart from the
  /// project's classes so these keep standing out.
  static const codeBuiltinType = Color(0xFF8AA8E8);
}

/// The mockup commits to a single dark world, so the app does too — there is
/// no light variant to keep honest.
ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.brass,
    onPrimary: AppColors.onBrass,
    primaryContainer: AppColors.brassDeep,
    onPrimaryContainer: AppColors.brass,
    secondary: AppColors.brass,
    onSecondary: AppColors.onBrass,
    secondaryContainer: AppColors.brassDeep,
    onSecondaryContainer: AppColors.brass,
    tertiary: AppColors.added,
    onTertiary: AppColors.onBrass,
    error: AppColors.removed,
    onError: AppColors.ink,
    errorContainer: Color(0xFF3A1F1F),
    onErrorContainer: AppColors.errInk,
    surface: AppColors.bg,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.inkSoft,
    surfaceContainerLowest: AppColors.void_,
    surfaceContainerLow: AppColors.panel,
    surfaceContainer: AppColors.panel,
    surfaceContainerHigh: AppColors.raise,
    surfaceContainerHighest: AppColors.raise,
    outline: AppColors.inkFaint,
    outlineVariant: AppColors.rule,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: AppColors.ink,
    onInverseSurface: AppColors.bg,
    inversePrimary: AppColors.brassDeep,
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: AppFonts.mono,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    dividerColor: AppColors.rule,
    dividerTheme: const DividerThemeData(
      color: AppColors.rule,
      space: 1,
      thickness: 1,
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: AppColors.void_,
      indicatorColor: AppColors.brassDeep,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.ink,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    // No global iconTheme: it leaks into filled buttons and overrides their
    // `onPrimary` foreground, which is what turned the send arrow grey-blue
    // on its brass circle. Material 3 already derives icon colours per
    // component from the scheme.
    // Lo que se pulsa, rectángulo con esquinas suaves (ver [AppRadius]).
    filledButtonTheme: FilledButtonThemeData(style: _controlShape),
    outlinedButtonTheme: OutlinedButtonThemeData(style: _controlShape),
    textButtonTheme: TextButtonThemeData(style: _controlShape),
    elevatedButtonTheme: ElevatedButtonThemeData(style: _controlShape),
    segmentedButtonTheme: SegmentedButtonThemeData(style: _controlShape),
    chipTheme: ChipThemeData(
      shape: AppRadius.control.smoothBorder(),
      backgroundColor: AppColors.panel,
      selectedColor: AppColors.brassDeep,
      side: BorderSide(color: AppColors.rule),
      showCheckmark: true,
      checkmarkColor: AppColors.brass,
    ),
    // Los diálogos que quedan —los selectores de un workflow, los
    // formularios que viven en diálogo— con el mismo radio y el mismo fondo
    // que la tarjeta de confirmación. Sin esto son lo único de la app con
    // esquinas de 28 y fondo de fábrica.
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.raise,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.rule),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: AppColors.raise,
        border: Border.all(color: AppColors.rule),
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: const TextStyle(color: AppColors.ink, fontSize: 12),
    ),
  );
}

/// La forma de todos los botones de la app.
/// Esquinas «smooth» (squircle), las mismas de las tarjetas.
final _controlShape = ButtonStyle(
  shape: WidgetStatePropertyAll(AppRadius.control.smoothBorder()),
);
