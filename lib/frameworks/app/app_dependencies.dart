import '../../adapters/presentation/auth/auth_view_model.dart';
import '../../adapters/presentation/game/game_view_model.dart';
import '../../adapters/presentation/home/variant_catalog.dart';
import '../../adapters/presentation/leaderboard/leaderboard_view_model.dart';
import '../../adapters/presentation/levels/level_select_view_model.dart';
import '../../adapters/presentation/settings/settings_view_model.dart';
import '../presentation/variant_hint.dart';

/// Everything the screens need, chosen by the composition root
/// (lib/main.dart). Screens and navigation only see these abstractions, so
/// swapping a fake for a real adapter changes main.dart only.
final class AppDependencies {
  const AppDependencies({
    required this.variants,
    required this.levels,
    required this.games,
    required this.settings,
    required this.auth,
    required this.leaderboard,
    required this.variantHints,
  });

  final IVariantCatalog variants;
  final ILevelCatalog levels;
  final GameViewModelFactory games;

  /// One instance for the whole app: the root listens to it for the language.
  final SettingsViewModel settings;
  final IAuthGateway auth;
  final ILeaderboardGateway leaderboard;

  /// Translated hint per variant id.
  final Map<String, VariantHint> variantHints;
}
