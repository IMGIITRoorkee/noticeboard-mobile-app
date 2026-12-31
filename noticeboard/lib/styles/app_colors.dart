import 'package:flutter/material.dart';

/// The colours that differ between the light and the dark theme. Read them
/// with `context.colors`, so that a widget follows a change of theme.
class AppColors extends ThemeExtension<AppColors> {
  final Color background;

  /// Blue tinted panels, and the search fields.
  final Color tint;
  final Color readNotice;
  final Color text;
  final Color mutedText;
  final Color gap;
  final Color field;
  final Color menu;
  final Color shimmerBase;
  final Color shimmerHighlight;

  /// The search chips. The panel of an active one is [tint].
  final Color chipBorder;
  final Color disabledChip;
  final Color disabledChipBorder;
  final Color disabledChipText;
  final Color sheetHandle;

  /// The bottom navigation and the app bar of a notice.
  final Color bar;
  final Color barSelected;
  final Color barUnselected;

  const AppColors._({
    required this.background,
    required this.tint,
    required this.readNotice,
    required this.text,
    required this.mutedText,
    required this.gap,
    required this.field,
    required this.menu,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.chipBorder,
    required this.disabledChip,
    required this.disabledChipBorder,
    required this.disabledChipText,
    required this.sheetHandle,
    required this.bar,
    required this.barSelected,
    required this.barUnselected,
  });

  static const AppColors light = AppColors._(
    background: Color(0xFFFFFFFF),
    tint: Color(0xFFedf4ff),
    readNotice: Color(0xFFf2f2f2),
    text: Color(0xFF000000),
    mutedText: Color(0xFF444444),
    gap: Color(0xFFC4C4C4),
    field: Color(0xFFEEEEEE),
    menu: Color(0xFFFFFFFF),
    shimmerBase: Color(0xFFE0E0E0),
    shimmerHighlight: Color(0xFFEEEEEE),
    chipBorder: Color(0xFFC4C7C5),
    disabledChip: Color(0xFFF1F1F1),
    disabledChipBorder: Color(0xFFE3E3E3),
    disabledChipText: Color(0xFFB0B0B0),
    sheetHandle: Color(0xFFD0D0D0),
    bar: Color(0xFF5288da),
    barSelected: Color(0xFFFFFFFF),
    barUnselected: Color(0xFFD4D4D4),
  );

  static const AppColors dark = AppColors._(
    background: Color(0xFF121212),
    tint: Color(0xFF1C2634),
    readNotice: Color(0xFF1E1E1E),
    text: Color(0xFFE6E6E6),
    mutedText: Color(0xFFB8B8B8),
    gap: Color(0xFF4A4A4A),
    field: Color(0xFF2A2A2A),
    menu: Color(0xFF2A2A2A),
    shimmerBase: Color(0xFF2A2A2A),
    shimmerHighlight: Color(0xFF3A3A3A),
    chipBorder: Color(0xFF5A5A5A),
    disabledChip: Color(0xFF1E1E1E),
    disabledChipBorder: Color(0xFF2E2E2E),
    disabledChipText: Color(0xFF666666),
    sheetHandle: Color(0xFF5A5A5A),
    bar: Color(0xFF1E1E1E),
    barSelected: Color(0xFF6FA0E8),
    barUnselected: Color(0xFF999999),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AppColorsOfContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

ThemeData appTheme(Brightness brightness) {
  final AppColors colors =
      brightness == Brightness.dark ? AppColors.dark : AppColors.light;
  return ThemeData(
    useMaterial3: false,
    brightness: brightness,
    primarySwatch: Colors.blue,
    scaffoldBackgroundColor: colors.background,
    visualDensity: VisualDensity.adaptivePlatformDensity,
    extensions: [colors],
  );
}
