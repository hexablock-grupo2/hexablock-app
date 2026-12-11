import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/rendering/block_digits.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/paint_to_pixels.dart';

const double _block = 4;
const Size _box = Size(200, 80);

/// Paints a number in the middle of the box.
class _Number extends CustomPainter {
  const _Number(this.text);

  final String text;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    BlockDigits.paint(canvas, text, _block, Colors.black);
  }

  @override
  bool shouldRepaint(_Number oldDelegate) => true;
}

/// The blocks of the box that are drawn, by column and row from the middle.
Future<Set<(int, int)>> _blocks(WidgetTester tester, String text) async {
  final pixels = await paintToPixels(tester, _Number(text), _box);
  const side = _block ~/ 1;
  return {
    for (var y = 0; y < pixels.height; y += side)
      for (var x = 0; x < pixels.width; x += side)
        if (pixels.isDrawn(x + side ~/ 2, y + side ~/ 2))
          ((x - pixels.width ~/ 2) ~/ side, (y - pixels.height ~/ 2) ~/ side),
  };
}

void main() {
  testWidgets('should_draw_ten_different_shapes_when_digits_differ', (
    tester,
  ) async {
    // Arrange
    final shapes = <String>{};

    // Act
    for (var digit = 0; digit < 10; digit++) {
      shapes.add('${(await _blocks(tester, '$digit')).toList()}');
    }

    // Assert
    expect(shapes, hasLength(10));
  });

  testWidgets('should_draw_a_seven_when_the_number_is_777', (tester) async {
    // Arrange
    const seven = {(-1, -2), (0, -2), (1, -2), (1, -1), (0, 0), (0, 1), (0, 2)};

    // Act
    final blocks = await _blocks(tester, '777');

    // Assert
    final middle = blocks.where((block) => block.$1 >= -1 && block.$1 <= 1);
    expect(middle.toSet(), seven);
    expect(blocks, hasLength(3 * seven.length));
  });

  testWidgets('should_be_twice_as_thick_when_the_number_is_short', (
    tester,
  ) async {
    // Arrange
    const blocksOfAOne = 8;

    // Act
    final short = await _blocks(tester, '11');
    final long = await _blocks(tester, '1111');

    // Assert
    expect(short, hasLength(2 * 4 * blocksOfAOne));
    expect(long, hasLength(4 * blocksOfAOne));
  });

  testWidgets('should_be_in_the_middle_when_the_number_has_any_length', (
    tester,
  ) async {
    // Arrange
    const numbers = ['8', '88', '888', '8888'];

    for (final number in numbers) {
      // Act
      final blocks = await _blocks(tester, number);

      // Assert
      final columns = blocks.map((block) => block.$1).toList()..sort();
      final rows = blocks.map((block) => block.$2).toList()..sort();
      expect((columns.first + columns.last + 1).abs(), lessThanOrEqualTo(1));
      expect((rows.first + rows.last + 1).abs(), lessThanOrEqualTo(1));
    }
  });

  test('should_draw_only_numbers_when_a_text_is_given', () {
    // Arrange
    const texts = ['8', '2048', '', 'x2', '-1'];

    // Act
    final drawn = [for (final text in texts) BlockDigits.canDraw(text)];

    // Assert
    expect(drawn, [true, true, false, false, false]);
  });
}
