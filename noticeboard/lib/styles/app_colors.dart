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
  final Color divider;
  final Color field;
  final Color menu;
  final Color shimmerBase;
  final Color shimmerHighlight;
  final Color disabledButton;
  final Color disabledButtonText;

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
    required this.divider,
    required this.field,
    required this.menu,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.disabledButton,
    required this.disabledButtonText,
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
    divider: Color(0xFF000000),
    field: Color(0xFFEEEEEE),
    menu: Color(0xFFFFFFFF),
    shimmerBase: Color(0xFFE0E0E0),
    shimmerHighlight: Color(0xFFEEEEEE),
    disabledButton: Color(0xFFD5E1F4),
    disabledButtonText: Color(0xFF797F89),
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
    divider: Color(0xFFFFFFFF),
    field: Color(0xFF2A2A2A),
    menu: Color(0xFF2A2A2A),
    shimmerBase: Color(0xFF2A2A2A),
    shimmerHighlight: Color(0xFF3A3A3A),
    disabledButton: Color(0xFF26303F),
    disabledButtonText: Color(0xFF8A919B),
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
