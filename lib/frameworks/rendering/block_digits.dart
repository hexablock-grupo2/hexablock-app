import 'dart:ui';

/// Numbers made of square blocks: each digit is 3 blocks wide and 5 high.
abstract final class BlockDigits {
  static const int _width = 3;
  static const int _height = 5;

  /// Numbers up to this long are drawn twice as large.
  static const int _shortNumber = 2;

  /// The blocks of each digit, row by row.
  static const List<String> _digits = [
    '111101101101111',
    '010110010010111',
    '111001111100111',
    '111001111001111',
    '101101111001001',
    '111100111001111',
    '111100111101111',
    '111001010010010',
    '111101111101111',
    '111101111001111',
  ];

  static final RegExp _number = RegExp(r'^\d+$');

  /// Whether [text] has only digits.
  static bool canDraw(String text) => _number.hasMatch(text);

  /// Draws the number [text] around the origin, with blocks of [block] pixels.
  static void paint(Canvas canvas, String text, double block, Color color) {
    final scale = text.length > _shortNumber ? 1 : 2;
    final columns = (text.length * (_width + 1) - 1) * scale;
    // Whole blocks, so the number is in line with the blocks of its cell.
    final left = -(columns ~/ 2);
    final top = -(_height * scale ~/ 2);
    final path = Path();
    for (var i = 0; i < text.length; i++) {
      final digit = _digits[int.parse(text[i])];
      for (var j = 0; j < digit.length; j++) {
        if (digit[j] == '1') {
          final column = i * (_width + 1) + j % _width;
          final row = j ~/ _width;
          path.addRect(
            Rect.fromLTWH(
              (left + column * scale) * block,
              (top + row * scale) * block,
              scale * block,
              scale * block,
            ),
          );
        }
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..isAntiAlias = false,
    );
  }
}
