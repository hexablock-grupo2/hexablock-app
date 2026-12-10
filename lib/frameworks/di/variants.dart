import 'package:hexa_adapters/hexa_adapters.dart';

import 'variant_wiring.dart';

/// The games of the app, in the order of the home screen. A new game is its
/// own new files and one line here.
void registerVariants(VariantWiring wiring) {
  wiring.register(const HexaLinesModule());
  wiring.register(const HexaFitModule());
  wiring.register(const HexaSortModule());
  wiring.register(const HexaMergeModule());
}
