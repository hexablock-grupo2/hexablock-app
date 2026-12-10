import 'package:hexa_application/hexa_application.dart';

import 'generated/app_localizations.dart';

/// The text for the failure [error], chosen by its code, or null when the code
/// has no text of its own. A screen never shows the error's message: it is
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
      _ => null,
    };

/// The text for the failure [error], or the generic one when its code has no
/// text of its own.
String errorText(AppLocalizations l10n, AppError error) =>
    errorTextOrNull(l10n, error) ?? l10n.errorGeneric;
