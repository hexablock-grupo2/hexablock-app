// FAKE DATA: deterministic top 10 per game and level, so the same filter
// always shows the same table. Replace with the HTTP gateway to the backend.

import '../leaderboard/leaderboard_view_model.dart';

class FakeLeaderboardGateway implements ILeaderboardGateway {
  const FakeLeaderboardGateway();

  static const List<String> _players = [
    'hexa_master',
    'ana_p',
    'lucas99',
    'mari_d',
    'pixelhex',
    'sortqueen',
    'merge2048',
    'fitpro',
    'linehunter',
    'beehive',
  ];

  @override
  Future<List<LeaderboardEntryView>> top(
    String variantId, {
    String? levelId,
  }) async {
    final seed = '$variantId/${levelId ?? ''}'.codeUnits.fold(
      0,
      (sum, unit) => sum + unit,
    );
    final top = 9000 + (seed * 37) % 3000;
    return [
      for (var i = 0; i < _players.length; i++)
        LeaderboardEntryView(
          rank: i + 1,
          player: _players[(i + seed) % _players.length],
          score: top - i * (311 + seed % 97),
        ),
    ];
  }
}
