import 'package:material_ui/material_ui.dart';

import '../theme/hexa_theme.dart';
import 'cell_marks.dart';

/// Turns the colour token of a cell (`red`, `tile-64`, `piece-3`) into a
/// colour.
///
/// A token that is not named falls back to the last number it ends with, which
/// picks a colour of a repeating scale, so a new variant never needs a new
/// branch here. A token without a number is drawn like an empty cell.
class CellPalette {
  CellPalette(this._theme)
    : _named = {..._theme.pieceColors, ..._tileColors},
      _scale = [..._theme.pieceColors.values, ..._extraScale],
      _pieceTokens = _theme.pieceColors.keys.toList();

  static const Map<String, Color> _tileColors = {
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
  };

  static const List<Color> _extraScale = [Color(0xFFFF8FD6), Color(0xFF2EE6D6)];

  static final RegExp _trailingNumber = RegExp(r'(\d+)$');

  final HexaTheme _theme;
  final Map<String, Color> _named;
  final List<Color> _scale;
  final List<String> _pieceTokens;

  /// The colour of [token], or the empty cell colour when there is none.
  Color colorFor(String? token) {
    if (token == null) {
      return _theme.emptyCell;
    }
    final named = _named[token];
    if (named != null) {
      return named;
    }
    final number = _trailingNumber.firstMatch(token)?.group(1);
    if (number == null) {
      return _theme.emptyCell;
    }
    return _scale[int.parse(number) % _scale.length];
  }

  /// The mark that goes with the colour of [token], or null when the token
  /// needs none: it has no colour, or it is a numbered tile, which already
  /// carries its number.
  ///
  /// Each colour of the scale has its own mark, so two colours differ by more
  /// than their hue.
  CellMark? markFor(String? token) {
    if (token == null) {
      return null;
    }
    final index = _pieceTokens.indexOf(token);
    if (index >= 0) {
      return CellMark.values[index % CellMark.values.length];
    }
    if (_tileColors.containsKey(token)) {
      return null;
    }
    final number = _trailingNumber.firstMatch(token)?.group(1);
    if (number == null) {
      return null;
    }
    return CellMark.values[int.parse(number) %
        _scale.length %
        CellMark.values.length];
  }
}
