import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/json_support.dart';
import '../storage/key_value_store.dart';

/// What was already sent to the leaderboards: the best value sent for each
/// game and level, saved under `submitted.<game id>`.
///
/// The API keeps every result it receives, so without this every sync would
/// send them all again. A result is sent only when its value beats the one
/// recorded here, and it is recorded only after the server accepted it.
///
/// "Reset progress" does not clear it: the leaderboard still has those
/// results, and the next sync would only send them again.
final class SentResultsLedger {
  SentResultsLedger(this._store);

  final IKeyValueStore _store;

  /// The key of the endless game's result, which has no level.
  static const String endlessKey = '*';

  /// The best value sent for [gameId], by level id (or [endlessKey]).
  ///
  /// A ledger that cannot be read counts as empty: sending a result again is
  /// safe, because a leaderboard keeps each player's best, and losing a
  /// result is not.
  Future<Map<String, int>> read(GameId gameId) async {
    final text = await _store.read(_keyOf(gameId));
    if (text case Success(value: Present(value: final saved))) {
      if (readJsonObject(saved) case Present(value: final json)) {
        return {
          for (final MapEntry(:key, :value) in json.entries)
            if (value is int) key: value,
        };
      }
    }
    return {};
  }

  /// Saves [sent] as the ledger of [gameId]. It fails with the store's error
  /// when the device cannot write.
  @useResult
  Future<Result<void, AppError>> write(GameId gameId, Map<String, int> sent) =>
      _store.write(_keyOf(gameId), jsonEncode(sent));

  static String _keyOf(GameId gameId) => 'submitted.${gameId.value}';
}
