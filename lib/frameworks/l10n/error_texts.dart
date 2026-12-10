import 'package:hexa_application/hexa_application.dart';

import 'generated/app_localizations.dart';

/// The text for the failure [error], chosen by its code (a server code or a
/// reason the game gave for refusing a move), or null when the code has no
/// text of its own. A screen never shows the error's message: it is
/// for the log, and a server message is not translated.
String? errorTextOrNull(AppLocalizations l10n, AppError error) =>
    switch (error.code) {
      'invalid-credentials' => l10n.authInvalidCredentials,
      'email-taken' => l10n.authEmailTaken,
      'username-taken' => l10n.authUsernameTaken,
      'validation-failed' => l10n.authInvalidData,
      'network-unavailable' => l10n.errorNetwork,
      'offline' => l10n.errorOffline,
      'unauthenticated' => l10n.errorSessionExpired,
      'storage-unavailable' => l10n.errorStorage,
      'unreadable-data' => l10n.errorUnreadable,
      'no-active-game' => l10n.errorNoSavedGame,
      'piece-does-not-fit' => l10n.rejectPieceDoesNotFit,
      'unknown-piece' || 'no-such-piece' => l10n.rejectPieceUnavailable,
      'piece-already-placed' => l10n.rejectPieceAlreadyPlaced,
      'piece-not-placed' => l10n.rejectPieceNotPlaced,
      'cell-outside-board' => l10n.rejectCellOutsideBoard,
      'cell-not-empty' => l10n.rejectCellNotEmpty,
      'nothing-moves' => l10n.rejectNothingMoves,
      'nothing-to-undo' => l10n.rejectNothingToUndo,
      'nothing-to-redo' => l10n.rejectNothingToRedo,
      'no-undos-left' => l10n.rejectNoUndosLeft,
      'game-paused' => l10n.rejectGamePaused,
      'game-finished' => l10n.rejectGameFinished,
      _ => null,
    };

/// The text for the failure [error], or the generic one when its code has no
/// text of its own.
String errorText(AppLocalizations l10n, AppError error) =>
    errorTextOrNull(l10n, error) ?? l10n.errorGeneric;
