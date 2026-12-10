import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_variants/hexa_variants.dart';

// Not exported: the Sort serializer and the Sort cell mapper share it.

/// The colours of [stack], from the bottom up. A stack only shows its top,
/// so the chips are taken off one by one.
List<TileColor> stackChips(ColorStack stack) {
  final fromTheTop = <TileColor>[];
  for (
    var rest = Optional.of(stack);
    rest is Present<ColorStack>;
    rest = rest.value.withoutTop(1)
  ) {
    fromTheTop.add(rest.value.topColor());
  }
  return fromTheTop.reversed.toList();
}
