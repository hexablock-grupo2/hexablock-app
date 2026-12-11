import 'package:hexa_engine/hexa_engine.dart';

import 'generated/app_localizations.dart';

typedef _Text = String Function(AppLocalizations l10n, Map<String, int> args);

/// The texts that layer 3 and the variants name by a key (`stat.pieces`,
/// `variant.hexa-fit.title`). A key is data, so a new variant or HUD value
/// adds its ARB entries and one line here; no screen changes.
final Map<String, _Text> _texts = {
  'variant.hexa-lines.title': (l10n, _) => l10n.variantHexaLinesTitle,
  'variant.hexa-lines.hint': (l10n, _) => l10n.variantHexaLinesHint,
  'variant.hexa-fit.title': (l10n, _) => l10n.variantHexaFitTitle,
  'variant.hexa-fit.hint': (l10n, _) => l10n.variantHexaFitHint,
  'variant.hexa-sort.title': (l10n, _) => l10n.variantHexaSortTitle,
  'variant.hexa-sort.hint': (l10n, _) => l10n.variantHexaSortHint,
  'variant.hexa-merge.title': (l10n, _) => l10n.variantHexaMergeTitle,
  'variant.hexa-merge.hint': (l10n, _) => l10n.variantHexaMergeHint,
  'stat.score': (l10n, _) => l10n.statScore,
  'stat.moves': (l10n, _) => l10n.statMoves,
  'stat.time': (l10n, _) => l10n.statTime,
  'stat.pieces': (l10n, _) => l10n.statPieces,
  'stat.goals': (l10n, _) => l10n.statGoals,
  'stat.streak': (l10n, _) => l10n.statStreak,
  'tray.pieces': (l10n, _) => l10n.trayPieces,
  'tray.nextStack': (l10n, _) => l10n.trayNextStack,
  'message.pointsGained': (l10n, args) =>
      l10n.messagePointsGained(args['points'] ?? 0),
  'language.es': (l10n, _) => l10n.languageEs,
  'language.en': (l10n, _) => l10n.languageEn,
  'music.guitar': (l10n, _) => l10n.musicTrackGuitar,
  'music.uke': (l10n, _) => l10n.musicTrackUkulele,
  'music.piano': (l10n, _) => l10n.musicTrackPiano,
};

/// The text of [key] in the current language, or the key itself when there is
/// none, so a missing translation is visible but never crashes a screen.
String keyedText(
  AppLocalizations l10n,
  String key, {
  Map<String, int> args = const {},
}) => _texts[key]?.call(l10n, args) ?? key;

/// The name of the game [id].
String variantTitle(AppLocalizations l10n, GameId id) =>
    keyedText(l10n, 'variant.${id.value}.title');

/// The one-line hint of the game [id].
String variantHint(AppLocalizations l10n, GameId id) =>
    keyedText(l10n, 'variant.${id.value}.hint');
