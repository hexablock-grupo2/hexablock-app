import 'dart:math';

import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

/// The moment every game of the tests starts: a fixed clock.
final DateTime gameStart = DateTime.utc(2026, 12, 10, 12);

/// A moment [seconds] after [gameStart].
DateTime afterStart(int seconds) => gameStart.add(Duration(seconds: seconds));

/// A random source that always picks the first option: the first empty cell,
/// the first colour. Deterministic without any seed.
final class FirstChoiceRandom implements IRandomSource {
  const FirstChoiceRandom();

  @override
  int nextInt(int maxExclusive) => 0;
}

/// Random numbers from a fixed seed, so a test run is always the same.
final class FixedSeedRandom implements IRandomSource {
  FixedSeedRandom(int seed) : _random = Random(seed);

  final Random _random;

  @override
  int nextInt(int maxExclusive) => _random.nextInt(maxExclusive);
}

/// What a board holds, cell by cell: the way tests compare boards.
Map<HexCoord, T> cellsOf<T extends Object>(HexBoard<T> board) {
  final cells = <HexCoord, T>{};
  final walk = board.cells();
  for (var next = walk.next(); next is Present<HexCoord>; next = walk.next()) {
    if (board.cellAt(next.value) case Present(:final value)) {
      cells[next.value] = value;
    }
  }
  return cells;
}

/// How many cells the board has, empty or not.
int cellCount<T extends Object>(HexBoard<T> board) {
  var count = 0;
  final walk = board.cells();
  for (var next = walk.next(); next is Present<HexCoord>; next = walk.next()) {
    count++;
  }
  return count;
}

/// A board of [shape] holding [cells].
HexBoard<T> boardWith<T extends Object>(
  IBoardShape shape,
  Map<HexCoord, T> cells,
) {
  var board = HexBoard<T>.empty(shape);
  cells.forEach((at, cell) => board = board.put(at, cell));
  return board;
}

/// A snapshot of a game in progress, to play a move on.
GameSnapshot<S> inProgress<S>(S state, {int moves = 0, int undos = 0}) =>
    GameSnapshot(
      state: state,
      score: Score.zero,
      outcome: GameOutcome.inProgress,
      moves: moves,
      undos: undos,
    );

/// The turn the rules resolved, or a test failure when they rejected it.
ResolvedTurn<S> accepted<S>(Result<ResolvedTurn<S>, RejectionReason> result) =>
    switch (result) {
      Success(:final value) => value,
      Failure(:final error) => fail('The move was rejected: ${error.code}'),
    };

/// The reason the rules gave, or a test failure when they accepted the move.
RejectionReason rejectedBy<S>(
  Result<ResolvedTurn<S>, RejectionReason> result,
) => switch (result) {
  Success() => fail('The move was accepted, but it should be rejected'),
  Failure(:final error) => error,
};

/// The turn the engine played, or a test failure when it was rejected.
PlayedTurn<S> played<S>(Result<PlayedTurn<S>, RejectionReason> result) =>
    switch (result) {
      Success(:final value) => value,
      Failure(:final error) => fail('The move was rejected: ${error.code}'),
    };

/// The reason a session or an engine refused, or a test failure when not.
RejectionReason refusedWith<T>(Result<T, RejectionReason> result) =>
    switch (result) {
      Success() => fail('It was accepted, but it should be refused'),
      Failure(:final error) => error,
    };

/// Plays [move] on [session] at [at] and answers the turn, failing the test
/// when it is rejected.
PlayedTurn<S> playOn<C extends Object, M, S extends IGameState<C>>(
  GameSession<C, M, S> session,
  M move,
  DateTime at,
) => played(session.play(move, at));

/// Resumes a paused session (a restored game starts paused) at [at].
void resumeAt<C extends Object, M, S extends IGameState<C>>(
  GameSession<C, M, S> session,
  DateTime at,
) {
  requireSuccess(session.resume(at));
}

/// Stops the test when a step of the setup was refused: the setup of a test
/// is not what the test checks.
void requireSuccess(Result<void, RejectionReason> result) {
  if (result case Failure(:final error)) {
    fail('A step of the setup was refused: ${error.code}');
  }
}

/// What an optional holds, or a test failure when it is empty.
T valueOf<T extends Object>(Optional<T> optional) => switch (optional) {
  Present(:final value) => value,
  Empty() => fail('The optional is empty'),
};

/// Names of the events of a turn, in order.
List<String> namesOf(List<GameEvent> events) => [
  for (final event in events) event.name(),
];

/// The number of chips of a stack. `ColorStack` offers no length, so it is
/// found by asking when removing chips leaves nothing.
int chipCount(ColorStack stack) {
  var count = 1;
  while (stack.withoutTop(count).isPresent) {
    count++;
  }
  return count;
}

/// The chips of a stack, bottom first.
List<TileColor> chipsOf(ColorStack stack) {
  final count = chipCount(stack);
  return [
    for (var i = 0; i < count; i++)
      switch (stack.withoutTop(count - 1 - i)) {
        Present(:final value) => value.topColor(),
        Empty() => fail('A stack of $count chips has no chip at $i'),
      },
  ];
}
