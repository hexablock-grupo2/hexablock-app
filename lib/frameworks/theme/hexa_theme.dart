import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Visual tokens taken from the statement mockups (§1.1–§1.4): dark navy
/// background, slate empty cells, vivid piece colours and a yellow accent.
/// Colour values are approximations of the mockups.
@immutable
class HexaTheme extends ThemeExtension<HexaTheme> {
  const HexaTheme({
    required this.background,
    required this.surface,
    required this.surfaceBorder,
    required this.emptyCell,
    required this.emptyCellBorder,
    required this.textPrimary,
    required this.hudLabel,
    required this.hintText,
    required this.accent,
    required this.onAccent,
    required this.onPiece,
    required this.pieceColors,
    required this.cardRadius,
    required this.buttonRadius,
  });

  /// Default palette of the app.
  static const HexaTheme dark = HexaTheme(
    background: Color(0xFF1B1D33),
    surface: Color(0xFF262944),
    surfaceBorder: Color(0xFF3A3E66),
    emptyCell: Color(0xFF2E3150),
    emptyCellBorder: Color(0xFF464A78),
    textPrimary: Color(0xFFFFFFFF),
    hudLabel: Color(0xFFA9ADC8),
    hintText: Color(0xFFC9CCE0),
    accent: Color(0xFFFFD23F),
    onAccent: Color(0xFF1B1D33),
    onPiece: Color(0xFF1B1D33),
    pieceColors: {
      'red': Color(0xFFFF5C7A),
      'orange': Color(0xFFFFB547),
      'yellow': Color(0xFFFFE066),
      'green': Color(0xFF3DDC97),
      'blue': Color(0xFF4AA8FF),
      'purple': Color(0xFFB36BFF),
    },
    cardRadius: 16,
    buttonRadius: 12,
  );

  static const HexaTheme light = HexaTheme(
    background: Color(0xFFE6E9EE),
    surface: Color(0xFFF8F9FA),
    surfaceBorder: Color(0xFFC4CCD4),
    emptyCell: Color(0xFFD8DEE6),
    emptyCellBorder: Color(0xFF9AA5B1),
    textPrimary: Color(0xFF1F2937),
    hudLabel: Color(0xFF1F2937),
    hintText: Color(0xFF4B5563),
    accent: Color(0xFF2563EB),
    onAccent: Color(0xFFFFFFFF),
    onPiece: Color(0xFF1B1D33),
    pieceColors: {
      'red': Color(0xFFFF5C7A),
      'orange': Color(0xFFFFB547),
      'yellow': Color(0xFFFFE066),
      'green': Color(0xFF3DDC97),
      'blue': Color(0xFF4AA8FF),
      'purple': Color(0xFFB36BFF),
    },
    cardRadius: 16,
    buttonRadius: 12,
  );

  final Color background;
  final Color surface;
  final Color surfaceBorder;
  final Color emptyCell;
  final Color emptyCellBorder;
  final Color textPrimary;
  final Color hudLabel;
  final Color hintText;
  final Color accent;
  final Color onAccent;
  final Color onPiece;

  /// Colour token (as carried by `CellView.color`) to colour.
  final Map<String, Color> pieceColors;
  final double cardRadius;
  final double buttonRadius;

  /// Colour for a cell [token]; an unknown or missing token is drawn as an
  /// empty cell, so a new token never crashes the renderer.
  Color colorFor(String? token) => pieceColors[token] ?? emptyCell;

  @override
  HexaTheme copyWith({
    Color? background,
    Color? surface,
    Color? surfaceBorder,
    Color? emptyCell,
    Color? emptyCellBorder,
    Color? textPrimary,
    Color? hudLabel,
    Color? hintText,
    Color? accent,
    Color? onAccent,
    Color? onPiece,
    Map<String, Color>? pieceColors,
    double? cardRadius,
    double? buttonRadius,
  }) {
    return HexaTheme(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceBorder: surfaceBorder ?? this.surfaceBorder,
      emptyCell: emptyCell ?? this.emptyCell,
      emptyCellBorder: emptyCellBorder ?? this.emptyCellBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      hudLabel: hudLabel ?? this.hudLabel,
      hintText: hintText ?? this.hintText,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      onPiece: onPiece ?? this.onPiece,
      pieceColors: pieceColors ?? this.pieceColors,
      cardRadius: cardRadius ?? this.cardRadius,
      buttonRadius: buttonRadius ?? this.buttonRadius,
    );
  }

  @override
  HexaTheme lerp(covariant HexaTheme? other, double t) {
    if (other == null) return this;
    return HexaTheme(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceBorder: Color.lerp(surfaceBorder, other.surfaceBorder, t)!,
      emptyCell: Color.lerp(emptyCell, other.emptyCell, t)!,
      emptyCellBorder: Color.lerp(emptyCellBorder, other.emptyCellBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      hudLabel: Color.lerp(hudLabel, other.hudLabel, t)!,
      hintText: Color.lerp(hintText, other.hintText, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      onPiece: Color.lerp(onPiece, other.onPiece, t)!,
      pieceColors: {
        for (final entry in pieceColors.entries)
          entry.key: Color.lerp(
            entry.value,
            other.pieceColors[entry.key] ?? entry.value,
            t,
          )!,
      },
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t)!,
      buttonRadius: lerpDouble(buttonRadius, other.buttonRadius, t)!,
    );
  }
}

/// App-wide [ThemeData] built from [HexaTheme]. System font for now.
ThemeData buildHexaThemeData([
  HexaTheme tokens = HexaTheme.dark,
  Brightness brightness = Brightness.dark,
]) {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: tokens.accent,
    brightness: brightness,
  ).copyWith(
    primary: tokens.accent,
    onPrimary: tokens.onAccent,
    surface: tokens.background,
    onSurface: tokens.textPrimary,
    outline: tokens.surfaceBorder,
  );
  return ThemeData(
    colorScheme: colorScheme,
    scaffoldBackgroundColor: tokens.background,
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.accent;
          return Colors.transparent;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.onAccent;
          return tokens.textPrimary;
        }),
        side: WidgetStatePropertyAll(BorderSide(color: tokens.surfaceBorder)),
      ),
    ),
    extensions: [tokens],
  );
}