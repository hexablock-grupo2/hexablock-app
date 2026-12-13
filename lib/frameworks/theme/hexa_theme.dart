import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'board_cues.dart';
import 'cell_finish.dart';
import 'surface_texture.dart';

/// Everything that makes a theme look the way it does, as data: screens and
/// painters read these values and never ask which theme is on.
@immutable
class HexaTheme extends ThemeExtension<HexaTheme> {
  const HexaTheme({
    required this.id,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceBorder,
    required this.emptyCell,
    required this.emptyCellBorder,
    required this.text,
    required this.hudLabel,
    required this.hintText,
    required this.accent,
    required this.onAccent,
    required this.accentText,
    required this.warningText,
    required this.errorText,
    required this.pieceColors,
    required this.extraPieceColors,
    required this.tileColors,
    required this.lostCell,
    required this.lostCellBorder,
    required this.cellFinish,
    required this.emptyCellFinish,
    required this.cues,
    this.texture = SurfaceTexture.none,
    required this.cardRadius,
    required this.buttonRadius,
    this.fontFamily,
  });

  /// The default look, taken from the statement mockups (§1.1–§1.4): dark navy
  /// background, slate empty cells, vivid piece colours and a yellow accent.
  /// Colour values are approximations of the mockups.
  static const HexaTheme dark = HexaTheme(
    id: 'default',
    brightness: Brightness.dark,
    background: Color(0xFF1B1D33),
    surface: Color(0xFF262944),
    surfaceBorder: Color(0xFF3A3E66),
    emptyCell: Color(0xFF2E3150),
    emptyCellBorder: Color(0xFF7479AD),
    text: Color(0xFFFFFFFF),
    hudLabel: Color(0xFFA9ADC8),
    hintText: Color(0xFFC9CCE0),
    accent: Color(0xFFFFD23F),
    onAccent: Color(0xFF1B1D33),
    accentText: Color(0xFFFFD23F),
    warningText: Color(0xFFFFB547),
    errorText: Color(0xFFFF5C7A),
    pieceColors: {
      'red': Color(0xFFFF5C7A),
      'orange': Color(0xFFFFB547),
      'yellow': Color(0xFFFFE066),
      'green': Color(0xFF3DDC97),
      'blue': Color(0xFF4AA8FF),
      'purple': Color(0xFFB36BFF),
    },
    extraPieceColors: [Color(0xFFFF8FD6), Color(0xFF2EE6D6)],
    tileColors: {
      'tile-2': Color(0xFF9AD1FF),
      'tile-4': Color(0xFF6FB8FF),
      'tile-8': Color(0xFFFFB547),
      'tile-16': Color(0xFFFF8A47),
      'tile-32': Color(0xFFFF5C7A),
      'tile-64': Color(0xFFE23E6B),
      'tile-128': Color(0xFFFFE066),
      'tile-256': Color(0xFFF7D13A),
      'tile-512': Color(0xFF3DDC97),
      'tile-1024': Color(0xFF2FBF86),
      'tile-2048': Color(0xFFB36BFF),
    },
    lostCell: Color(0xFF3A3E66),
    lostCellBorder: Color(0xFF3A3E66),
    cellFinish: CellFinish(
      edgeWidth: 0.06,
      stackedEdgeWidth: 0.035,
      edgeTint: Tint(Color(0xFFFFFFFF), 0.35),
      cornerRadius: 0.14,
      relief: CellRelief(
        depth: 0.14,
        top: Tint(Color(0xFFFFFFFF), 0.24),
        bottom: Tint(Color(0xFF1B1D33), 0.26),
      ),
      markInk: Color(0xCC1B1D33),
      labelInk: Color(0xFF1B1D33),
    ),
    emptyCellFinish: CellFinish(edgeWidth: 0.06, cornerRadius: 0.14),
    cues: BoardCues(
      fits: Color(0xFF00E676),
      fitsFill: Color(0xFF3DDC97),
      refused: Color(0xFFFF4D5E),
      refusedFill: Color(0xFFFF4D5E),
      outlineEdge: Color(0xFF1B1D33),
      hint: Color(0xFFFFD23F),
      hintFill: Color(0x29FFD23F),
      hintEdge: Color(0x001B1D33),
      points: Color(0xFFFFD23F),
      pointsEdge: Color(0xFF1B1D33),
    ),
    cardRadius: 16,
    buttonRadius: 12,
  );

  /// Light mode counterpart of the default theme, available from the start.
  static const HexaTheme light = HexaTheme(
    id: 'light',
    brightness: Brightness.light,
    background: Color(0xFFF2F4F8),
    surface: Color(0xFFFFFFFF),
    surfaceBorder: Color(0xFFC8D1DE),
    emptyCell: Color(0xFFE3E8F0),
    emptyCellBorder: Color(0xFF667387),
    text: Color(0xFF1B1D33),
    hudLabel: Color(0xFF474E6B),
    hintText: Color(0xFF393F59),
    accent: Color(0xFFFFD23F),
    onAccent: Color(0xFF1B1D33),
    accentText: Color(0xFF2042A8),
    warningText: Color(0xFF9A4A00),
    errorText: Color(0xFFB51B36),
    pieceColors: {
      'red': Color(0xFFFF5C7A),
      'orange': Color(0xFFFFB547),
      'yellow': Color(0xFFFFE066),
      'green': Color(0xFF3DDC97),
      'blue': Color(0xFF4AA8FF),
      'purple': Color(0xFFB36BFF),
    },
    extraPieceColors: [Color(0xFFFF8FD6), Color(0xFF2EE6D6)],
    tileColors: {
      'tile-2': Color(0xFF9AD1FF),
      'tile-4': Color(0xFF6FB8FF),
      'tile-8': Color(0xFFFFB547),
      'tile-16': Color(0xFFFF8A47),
      'tile-32': Color(0xFFFF5C7A),
      'tile-64': Color(0xFFE23E6B),
      'tile-128': Color(0xFFFFE066),
      'tile-256': Color(0xFFF7D13A),
      'tile-512': Color(0xFF3DDC97),
      'tile-1024': Color(0xFF2FBF86),
      'tile-2048': Color(0xFFB36BFF),
    },
    lostCell: Color(0xFFBAC2D0),
    lostCellBorder: Color(0xFF8C96A8),
    cellFinish: CellFinish(
      edgeWidth: 0.06,
      stackedEdgeWidth: 0.035,
      edgeTint: Tint(Color(0xFF1B1D33), 0.25),
      cornerRadius: 0.14,
      relief: CellRelief(
        depth: 0.14,
        top: Tint(Color(0xFFFFFFFF), 0.34),
        bottom: Tint(Color(0xFF1B1D33), 0.22),
      ),
      markInk: Color(0xD91B1D33),
      labelInk: Color(0xFF1B1D33),
    ),
    emptyCellFinish: CellFinish(edgeWidth: 0.06, cornerRadius: 0.14),
    cues: BoardCues(
      fits: Color(0xFF007A3D),
      fitsFill: Color(0xFF008F47),
      refused: Color(0xFFB8142C),
      refusedFill: Color(0xFFD3162F),
      outlineEdge: Color(0xFF1B1D33),
      hint: Color(0xFF2042A8),
      hintFill: Color(0x2E2042A8),
      hintEdge: Color(0xFFFFFFFF),
      points: Color(0xFF2042A8),
      pointsEdge: Color(0xFFFFFFFF),
    ),
    cardRadius: 16,
    buttonRadius: 12,
  );

  /// Names the theme in the settings and in the translations. Nothing else
  /// may read it.
  final String id;

  /// Whether the theme is light or dark.
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceBorder;
  final Color emptyCell;
  final Color emptyCellBorder;

  /// Main text, on [background] and [surface].
  final Color text;
  final Color hudLabel;
  final Color hintText;

  /// Fill of buttons and chips, under [onAccent].
  final Color accent;
  final Color onAccent;

  /// Accent-coloured text and icons, on [background] and [surface].
  final Color accentText;
  final Color warningText;
  final Color errorText;

  /// Colour for each piece token, the colour token of a cell.
  final Map<String, Color> pieceColors;

  /// More piece colours, for a game that needs more than [pieceColors] has.
  final List<Color> extraPieceColors;

  /// Colour for each numbered tile token.
  final Map<String, Color> tileColors;

  /// What a filled cell turns into when the game is lost.
  final Color lostCell;
  final Color lostCellBorder;

  final CellFinish cellFinish;
  final CellFinish emptyCellFinish;
  final BoardCues cues;
  final SurfaceTexture texture;
  final double cardRadius;
  final double buttonRadius;

  /// Null uses the font of the system.
  final String? fontFamily;

  @override
  HexaTheme copyWith({
    String? id,
    Brightness? brightness,
    Color? background,
    Color? surface,
    Color? surfaceBorder,
    Color? emptyCell,
    Color? emptyCellBorder,
    Color? text,
    Color? hudLabel,
    Color? hintText,
    Color? accent,
    Color? onAccent,
    Color? accentText,
    Color? warningText,
    Color? errorText,
    Map<String, Color>? pieceColors,
    List<Color>? extraPieceColors,
    Map<String, Color>? tileColors,
    Color? lostCell,
    Color? lostCellBorder,
    CellFinish? cellFinish,
    CellFinish? emptyCellFinish,
    BoardCues? cues,
    SurfaceTexture? texture,
    double? cardRadius,
    double? buttonRadius,
    String? fontFamily,
  }) {
    return HexaTheme(
      id: id ?? this.id,
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceBorder: surfaceBorder ?? this.surfaceBorder,
      emptyCell: emptyCell ?? this.emptyCell,
      emptyCellBorder: emptyCellBorder ?? this.emptyCellBorder,
      text: text ?? this.text,
      hudLabel: hudLabel ?? this.hudLabel,
      hintText: hintText ?? this.hintText,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentText: accentText ?? this.accentText,
      warningText: warningText ?? this.warningText,
      errorText: errorText ?? this.errorText,
      pieceColors: pieceColors ?? this.pieceColors,
      extraPieceColors: extraPieceColors ?? this.extraPieceColors,
      tileColors: tileColors ?? this.tileColors,
      lostCell: lostCell ?? this.lostCell,
      lostCellBorder: lostCellBorder ?? this.lostCellBorder,
      cellFinish: cellFinish ?? this.cellFinish,
      emptyCellFinish: emptyCellFinish ?? this.emptyCellFinish,
      cues: cues ?? this.cues,
      texture: texture ?? this.texture,
      cardRadius: cardRadius ?? this.cardRadius,
      buttonRadius: buttonRadius ?? this.buttonRadius,
      fontFamily: fontFamily ?? this.fontFamily,
    );
  }

  /// Fades the colours and sizes of the screens from this theme to [other].
  /// What has no halfway value, like the finish of a cell, changes at once in
  /// the middle.
  @override
  HexaTheme lerp(covariant HexaTheme? other, double t) {
    if (other == null) return this;
    final nearest = t < 0.5 ? this : other;
    return nearest.copyWith(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceBorder: Color.lerp(surfaceBorder, other.surfaceBorder, t)!,
      emptyCell: Color.lerp(emptyCell, other.emptyCell, t)!,
      emptyCellBorder: Color.lerp(emptyCellBorder, other.emptyCellBorder, t)!,
      text: Color.lerp(text, other.text, t)!,
      hudLabel: Color.lerp(hudLabel, other.hudLabel, t)!,
      hintText: Color.lerp(hintText, other.hintText, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      errorText: Color.lerp(errorText, other.errorText, t)!,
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

/// App-wide [ThemeData] built from a [HexaTheme].
ThemeData buildHexaThemeData([HexaTheme tokens = HexaTheme.dark]) {
  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: tokens.accent,
        brightness: tokens.brightness,
      ).copyWith(
        // The primary colour is also the text of plain buttons, so it has to
        // be readable on the background.
        primary: tokens.accentText,
        onPrimary: tokens.background,
        surface: tokens.background,
        onSurface: tokens.text,
        outline: tokens.surfaceBorder,
      );
  return ThemeData(
    colorScheme: colorScheme,
    scaffoldBackgroundColor: tokens.background,
    fontFamily: tokens.fontFamily,
    dialogTheme: DialogThemeData(
      backgroundColor: tokens.surface,
      titleTextStyle: TextStyle(
        color: tokens.text,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        fontFamily: tokens.fontFamily,
      ),
      contentTextStyle: TextStyle(
        color: tokens.hintText,
        fontSize: 14,
        fontFamily: tokens.fontFamily,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: tokens.text,
        side: BorderSide(color: tokens.surfaceBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.buttonRadius),
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.accent;
          }
          return Colors.transparent;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.onAccent;
          }
          return tokens.text;
        }),
        side: WidgetStatePropertyAll(BorderSide(color: tokens.surfaceBorder)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      labelStyle: TextStyle(color: tokens.hudLabel),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(tokens.buttonRadius),
        borderSide: BorderSide(color: tokens.surfaceBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(tokens.buttonRadius),
        borderSide: BorderSide(color: tokens.accentText, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(tokens.buttonRadius),
        borderSide: BorderSide(color: tokens.errorText),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(tokens.buttonRadius),
        borderSide: BorderSide(color: tokens.errorText, width: 2),
      ),
    ),
    extensions: [tokens],
  );
}
