import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../theme/hexa_themes.dart';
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

/// Associates each unlockable theme with the progress or score milestone of one
/// variant (roughly half the levels for level-based games, and a target score
/// for endless games).
List<ThemeUnlockRule> themeUnlockRules() => const [
  ThemeUnlockRule(
    themeId: HexaThemeIds.paper,
    gameId: HexaFitFactory.id,
    requirement: ThemeUnlockRequirement.levelsCompleted(8),
  ),
  ThemeUnlockRule(
    themeId: HexaThemeIds.candy,
    gameId: HexaSortFactory.id,
    requirement: ThemeUnlockRequirement.levelsCompleted(5),
  ),
  ThemeUnlockRule(
    themeId: HexaThemeIds.neon,
    gameId: HexaLinesFactory.id,
    requirement: ThemeUnlockRequirement.bestScore(500),
  ),
  ThemeUnlockRule(
    themeId: HexaThemeIds.pixel,
    gameId: HexaMergeFactory.id,
    requirement: ThemeUnlockRequirement.bestScore(1000),
  ),
];
