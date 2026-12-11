import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/presentation/game/hex_board_view.dart';
import 'package:material_ui/material_ui.dart';

import 'app_rig.dart';

/// How a test plays a game on the screen: two moves and the sound of each.
class GameScript {
  const GameScript({
    required this.title,
    required this.hasLevels,
    required this.firstMove,
    required this.firstSound,
    required this.secondMove,
    required this.secondSound,
  });

  final String title;
  final bool hasLevels;
  final Future<void> Function(AppRig rig) firstMove;
  final String firstSound;
  final Future<void> Function(AppRig rig) secondMove;
  final String secondSound;

  /// Starts a new game from the home screen: the first level, if it has any.
  Future<void> start(AppRig rig) async {
    await rig.tap(rig.cardButton(title, 'Play'));
    if (hasLevels) {
      await rig.tap(find.text('1'));
    }
  }

  /// Goes from the game to the home screen.
  Future<void> leave(AppRig rig) async {
    await rig.tap(find.byTooltip('Pause'));
    await rig.tap(find.text('Exit to menu'));
    if (hasLevels) {
      await rig.goBack();
    }
  }

  /// Opens the saved game from the home screen and resumes it.
  Future<void> goOn(AppRig rig) async {
    await rig.tap(rig.cardButton(title, 'Continue'));
    await rig.tap(find.text('Resume'));
  }
}

final GameScript hexaLines = GameScript(
  title: 'HEXA LINES',
  hasLevels: false,
  firstMove: (rig) => rig.placeFirstPiece(0, 0),
  firstSound: 'place.wav',
  secondMove: (rig) => rig.placeFirstPiece(0, -4),
  secondSound: 'place.wav',
);

final GameScript hexaFit = GameScript(
  title: 'HEXA FIT',
  hasLevels: true,
  firstMove: (rig) => rig.placeFirstPiece(0, 0),
  firstSound: 'fit-place.wav',
  secondMove: (rig) => rig.tapCell(0, 0),
  secondSound: 'fit-remove.wav',
);

final GameScript hexaSort = GameScript(
  title: 'HEXA SORT',
  hasLevels: true,
  firstMove: (rig) => rig.tapCell(0, 0),
  firstSound: 'place.wav',
  secondMove: (rig) => rig.tapCell(2, 0),
  secondSound: 'place.wav',
);

final GameScript hexaMerge = GameScript(
  title: 'HEXA MERGE',
  hasLevels: false,
  firstMove: (rig) => _swipe(rig, const Offset(200, 0)),
  firstSound: 'spawn.wav',
  secondMove: (rig) => _swipe(rig, const Offset(-200, 0)),
  secondSound: 'spawn.wav',
);

/// The four games, in the order of the home screen.
final List<GameScript> allGames = [hexaLines, hexaFit, hexaSort, hexaMerge];

Future<void> _swipe(AppRig rig, Offset offset) async {
  await rig.tester.fling(find.byType(HexBoardView), offset, 1000);
  await rig.settle();
}

/// Finishes the first level of Hexa Fit, which is already on the screen, and
/// waits for its result.
Future<void> finishFirstFitLevel(AppRig rig) async {
  await rig.placeFirstPiece(0, 0);
  await rig.placeFirstPiece(2, 0);
  await rig.waitForResult();
}

/// Wins the first level of Hexa Fit and comes back to the home screen.
Future<void> winFirstFitLevel(AppRig rig) async {
  await hexaFit.start(rig);
  await finishFirstFitLevel(rig);
  await rig.tap(find.text('Back to home'));
}

/// How many levels of a game are locked, seen from the home screen.
Future<int> lockedLevels(AppRig rig, String title) async {
  await rig.tap(rig.cardButton(title, 'Play'));
  final locked = find.byIcon(Icons.lock_rounded).evaluate().length;
  await rig.goBack();
  return locked;
}
