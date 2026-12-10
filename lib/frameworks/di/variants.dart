import 'package:hexa_adapters/hexa_adapters.dart';

import 'variant_wiring.dart';

/// The games of the app, in the order of the home screen.
///
/// A new game is its own new files, one line here, and:
/// - its title and hint in both ARB files, and their two lines in
///   `keyed_texts.dart`;
/// - if it has levels, their folder in the assets of `pubspec.yaml`;
/// - its sound files, if they are new.
void registerVariants(VariantWiring wiring) {
  wiring.register(const HexaLinesModule());
  wiring.register(const HexaFitModule());
  wiring.register(const HexaSortModule());
  wiring.register(const HexaMergeModule());
}
