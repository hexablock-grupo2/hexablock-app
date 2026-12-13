import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// Everything the screens need, given once by the composition root.
class AppDependencies {
  const AppDependencies({
    required this.catalog,
    required this.home,
    required this.settings,
    required this.login,
    required this.leaderboard,
    required this.levels,
    required this.createResult,
    this.checkThemeUnlocks = _noThemeUnlocks,
    this.online = true,
    this.playSound = _silent,
    this.prepareSounds = _unprepared,
  });

  static Future<Result<List<String>, AppError>> _noThemeUnlocks(
    CheckThemeUnlocks _,
  ) async => const Success(<String>[]);

  static void _silent(String sound) {}

  static void _unprepared(GameId game) {}

  /// The games of the suite.
  final VariantCatalog catalog;

  final HomeViewModel home;
  final SettingsViewModel settings;
  final LoginViewModel login;
  final LeaderboardViewModel leaderboard;
  final LevelSelectViewModel levels;

  /// Makes the result view model of a game that just ended.
  final ResultViewModel Function(IGameViewModel game, GameResult result)
  createResult;

  /// Evaluates and persists theme unlocks when gameplay progress updates.
  final Future<Result<List<String>, AppError>> Function(CheckThemeUnlocks)
  checkThemeUnlocks;

  /// Whether this build talks to a server. When it does not, the
  /// leaderboard and the account are not offered.
  final bool online;

  /// Plays a sound effect by id. It plays nothing while the effects are
  /// muted.
  final void Function(String sound) playSound;

  /// Loads the sound effects of a game that opens, so the first one is not
  /// late.
  final void Function(GameId game) prepareSounds;
}
