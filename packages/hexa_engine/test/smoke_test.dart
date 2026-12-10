import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

void main() {
  test('should_count_steps_between_cells_when_measuring_distance', () {
    // Arrange
    const far = HexCoord(2, -3);

    // Act
    final distance = far.distanceTo(HexCoord.origin);

    // Assert
    expect(distance, 3);
  });
}
