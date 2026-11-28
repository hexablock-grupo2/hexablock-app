// FAKE DATA: level progress until the level files and the progress
// repository exist. Statement §5.1.5: 15 Hexa Fit levels, 10 Hexa Sort.

import '../levels/level_select_view_model.dart';

class FakeLevelCatalog implements ILevelCatalog {
  const FakeLevelCatalog();

  /// Level count and stars of the completed levels, per variant id.
  static const Map<String, (int, List<int>)> _progress = {
    'hexa-fit': (15, [3, 2, 1]),
    'hexa-sort': (10, [3, 2]),
  };

  @override
  Future<List<LevelSlotView>> levelsOf(String variantId) async {
    final (count, stars) = _progress[variantId] ?? (0, const <int>[]);
    return [
      for (var number = 1; number <= count; number++)
        LevelSlotView(
          levelId: levelIdOf(variantId, number),
          number: number,
          unlocked: number <= stars.length + 1,
          completed: number <= stars.length,
          stars: number <= stars.length ? stars[number - 1] : 0,
        ),
    ];
  }

  /// `hexa-fit-01`, `hexa-sort-10`, ...
  static String levelIdOf(String variantId, int number) =>
      '$variantId-${number.toString().padLeft(2, '0')}';
}
