import '../../../adapters/presentation/game/game_screen_state.dart';
import '../../l10n/generated/app_localizations.dart';

// Translation of game data by its kind. These switches are over the kind of
// a value (a closed set of HUD labels and messages), never over the variant,
// so adding a variant does not touch this file.

String hudLabel(AppLocalizations l10n, HudStatKind kind) => switch (kind) {
  HudStatKind.score => l10n.hudScore,
  HudStatKind.best => l10n.hudBest,
  HudStatKind.level => l10n.hudLevel,
  HudStatKind.pieces => l10n.hudPieces,
  HudStatKind.goals => l10n.hudGoals,
  HudStatKind.moves => l10n.hudMoves,
};

String trayTitle(AppLocalizations l10n, TrayKind kind) => switch (kind) {
  TrayKind.pieces => l10n.gameTrayPieces,
  TrayKind.nextStack => l10n.gameTrayNextStack,
  TrayKind.nextTiles => l10n.gameTrayNextTiles,
};

String gameMessageText(AppLocalizations l10n, GameMessage message) =>
    switch (message.kind) {
      GameMessageKind.pointsGained => l10n.gameMessagePoints(message.amount),
      GameMessageKind.merged => message.detail,
      GameMessageKind.goalReached => l10n.gameMessageGoal,
    };
