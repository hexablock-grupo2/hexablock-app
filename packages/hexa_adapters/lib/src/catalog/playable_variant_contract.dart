import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

import '../presentation/game/game_view_model_contract.dart';
import 'variant_descriptor.dart';

/// One variant ready to be played from the screens, whatever its cell, move
/// or state types are.
abstract interface class IPlayableVariant {
  VariantDescriptor descriptor();

  /// Whether there is a saved game to continue. It fails with
  /// `unreadable-data` when a game is saved but cannot be read, so the
  /// screen can offer a new game instead.
  Future<Result<bool, AppError>> hasSavedGame();

  /// A new view model for the game screen of this variant.
  IGameViewModel createGameViewModel();
}
