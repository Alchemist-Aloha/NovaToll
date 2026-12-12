import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'planner_page.dart';
import 'pricing.dart';

ColorScheme _scheme(Brightness brightness) {
  if (brightness == Brightness.light) {
    return const ColorScheme(
      brightness: Brightness.light,
      primary: Brand.coral,
      onPrimary: Brand.white,
      primaryContainer: Color(0xfff7ddd5),
      onPrimaryContainer: Color(0xff5c1d12),
      secondary: Brand.ink,
      onSecondary: Brand.white,
      secondaryContainer: Color(0xffdbe3ec),
      onSecondaryContainer: Brand.ink,
      tertiary: Brand.teal,
      onTertiary: Brand.white,
      tertiaryContainer: Brand.tint,
      onTertiaryContainer: Color(0xff0b3e3f),
      error: Color(0xffb3261e),
      onError: Brand.white,
      errorContainer: Color(0xfffadcd7),
      onErrorContainer: Color(0xff5f1410),
      surface: Brand.paper,
      onSurface: Brand.ink,
      onSurfaceVariant: Brand.muted,
      surfaceDim: Color(0xffe2ded4),
      surfaceBright: Brand.white,
      surfaceContainerLowest: Brand.white,
      surfaceContainerLow: Color(0xfff8f6f0),
      surfaceContainer: Color(0xffeeebe3),
      surfaceContainerHigh: Brand.tabsSurface,
      surfaceContainerHighest: Color(0xffdedbd2),
      outline: Brand.controlLine,
      outlineVariant: Brand.line,
      shadow: Brand.ink,
      scrim: Color(0xff0b1421),
      inverseSurface: Brand.ink,
      onInverseSurface: Brand.white,
      inversePrimary: Color(0xfff08a73),
      surfaceTint: Colors.transparent,
    );
  }
  return const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xfff08a73),
    onPrimary: Color(0xff3d0e06),
    primaryContainer: Color(0xff7a2a1c),
    onPrimaryContainer: Color(0xffffdbd1),
    secondary: Color(0xffc9d6e8),
    onSecondary: Brand.ink,
    secondaryContainer: Color(0xff2f4563),
    onSecondaryContainer: Color(0xffdbe5f2),
    tertiary: Color(0xff7fcfcf),
    onTertiary: Color(0xff003738),
    tertiaryContainer: Color(0xff0f4a4b),
    onTertiaryContainer: Color(0xffb7eded),
    error: Color(0xffffb4ab),
    onError: Color(0xff690005),
    errorContainer: Color(0xff8c1d18),
    onErrorContainer: Color(0xffffdad6),
    surface: Color(0xff101b2b),
    onSurface: Color(0xffede9df),
    onSurfaceVariant: Color(0xffa9b5c4),
    surfaceDim: Color(0xff0b1421),
    surfaceBright: Color(0xff2b3b52),
    surfaceContainerLowest: Color(0xff0b1421),
    surfaceContainerLow: Color(0xff152236),
    surfaceContainer: Color(0xff1a283d),
    surfaceContainerHigh: Color(0xff213048),
    surfaceContainerHighest: Color(0xff283a54),
    outline: Color(0xff6c7a8c),
    outlineVariant: Color(0xff2f405a),
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: Color(0xffede9df),
    onInverseSurface: Brand.ink,
    inversePrimary: Brand.coral,
    surfaceTint: Colors.transparent,
  );
}

ThemeData novaTollTheme(Brightness brightness) {
  final scheme = _scheme(brightness);
  final light = brightness == Brightness.light;
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: brightness,
    fontFamily: 'DM',
  );
  final text = base.textTheme;
  TextStyle? display(TextStyle? style, {double tracking = -.02}) =>
      style?.copyWith(
        fontFamily: 'Manrope',
        fontWeight: FontWeight.w700,
        letterSpacing: (style.fontSize ?? 16) * tracking,
        color: scheme.onSurface,
      );
  const control = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(Brand.controlRadius)),
  );
  const buttonText = TextStyle(
    fontFamily: 'DM',
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );
  final selectedNav = light ? Brand.ink : scheme.secondary;
  final onSelectedNav = light ? Brand.white : Brand.ink;
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    extensions: [light ? NovaPalette.light : NovaPalette.dark],
    textTheme: text.copyWith(
      headlineLarge: display(text.headlineLarge, tracking: -.04),
      headlineMedium: display(text.headlineMedium, tracking: -.03),
      headlineSmall: display(text.headlineSmall),
      titleLarge: display(text.titleLarge),
      titleMedium: text.titleMedium?.copyWith(
        fontFamily: 'Manrope',
        fontWeight: FontWeight.w700,
      ),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      centerTitle: false,
      scrolledUnderElevation: 0,
      titleTextStyle: display(text.titleLarge)?.copyWith(fontSize: 22),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: selectedNav,
      indicatorShape: control,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? onSelectedNav
              : scheme.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'DM',
          fontSize: 13,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? scheme.onSurface
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: selectedNav,
      indicatorShape: control,
      selectedIconTheme: IconThemeData(color: onSelectedNav),
      unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      labelType: NavigationRailLabelType.all,
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Brand.controlRadius),
        borderSide: BorderSide(color: scheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Brand.controlRadius),
        borderSide: BorderSide(color: scheme.outline),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Brand.controlRadius),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Brand.controlRadius),
        borderSide: BorderSide(color: scheme.secondary, width: 2),
      ),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) => TextStyle(
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.disabled)
              ? scheme.onSurfaceVariant.withValues(alpha: .6)
              : scheme.onSurface,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLowest,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Brand.panelRadius),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: control,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: control,
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outline),
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: control,
        foregroundColor: scheme.tertiary,
        textStyle: buttonText.copyWith(fontSize: 15),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: control,
        backgroundColor: scheme.surfaceContainerLowest,
        foregroundColor: scheme.onSurface,
        selectedBackgroundColor: selectedNav,
        selectedForegroundColor: onSelectedNav,
        side: BorderSide(color: scheme.outline),
        textStyle: buttonText.copyWith(fontSize: 15),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.onTertiary
            : scheme.outline,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.tertiary
            : scheme.surfaceContainerHighest,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.tertiary,
      linearTrackColor: scheme.tertiaryContainer,
      borderRadius: BorderRadius.circular(2),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.onSurfaceVariant,
      shape: control,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: control,
      actionTextColor: light ? const Color(0xfff6b9aa) : Brand.coral,
    ),
    searchBarTheme: SearchBarThemeData(
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerLowest),
      side: WidgetStatePropertyAll(BorderSide(color: scheme.outline)),
      shape: const WidgetStatePropertyAll(control),
      constraints: const BoxConstraints(minHeight: 52),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Brand.panelRadius + 6),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      modalBackgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: scheme.outline,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      iconColor: scheme.onSurfaceVariant,
      collapsedIconColor: scheme.onSurfaceVariant,
      shape: const Border(),
      collapsedShape: const Border(),
    ),
  );
}

class NovaTollApp extends StatelessWidget {
  const NovaTollApp({
    super.key,
    this.service,
    this.themeMode = ThemeMode.system,
  });
  final PricingService? service;
  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Nova Toll',
    debugShowCheckedModeBanner: false,
    theme: novaTollTheme(Brightness.light),
    darkTheme: novaTollTheme(Brightness.dark),
    themeMode: themeMode,
    home: PlannerPage(service: service),
  );
}
