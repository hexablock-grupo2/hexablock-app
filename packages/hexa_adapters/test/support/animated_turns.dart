import 'dart:math';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'variant_fixtures.dart';

/// One turn of a real game and how it is shown.
typedef AnimatedTurn = ({
  BoardView before,
  List<GameEvent> events,
  TurnAnimation animation,
  BoardView after,
});

/// Plays [count] turns of [fixture] and animates each one with [animations].
/// The moves are random but always the same ones, and a new game starts when
/// one ends.
List<AnimatedTurn> animatedTurns<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>,
  TPiece extends Object
>(
  VariantFixture<TCell, TMove, TState, TPiece> fixture, {
  required ICellViewMapper<TCell> cells,
  required ITurnAnimationMapper<TState> animations,
  int count = 200,
}) {
  final at = DateTime.utc(2026, 12, 10);
  final random = Random(1);
  final board = BoardViewMapper<TCell>(cells);
  final turns = <AnimatedTurn>[];
  for (var seed = 1; turns.length < count; seed++) {
    final session = fixture.newGame(seed, at);
    while (turns.length < count && !session.result().isPresent) {
      final before = session.current().state;
      final turn = _playAny(session, fixture.candidates(before), random, at);
      final after = turn.snapshot.state;
      turns.add((
        before: board.map(before.board()),
        events: turn.events,
        animation: animations.toAnimation(before, turn.events, after),
        after: board.map(after.board()),
      ));
    }
  }
  return turns;
}

/// Plays the first of [moves], in a random order, that the rules accept.
PlayedTurn<TState>
_playAny<TCell extends Object, TMove, TState extends IGameState<TCell>>(
  GameSession<TCell, TMove, TState> session,
  List<TMove> moves,
  Random random,
  DateTime at,
) {
  for (final move in [...moves]..shuffle(random)) {
    if (session.play(move, at) case Success(value: final turn)) {
      return turn;
    }
  }
  throw StateError('The fixture has no move to play.');
}

/// What is wrong in the animations of [turns], or nothing: one that does not
/// end on the real board, looks of one cell out of order, a step after the
/// end, or a sound that is not one of [sounds].
List<String> problemsIn(
  List<AnimatedTurn> turns, {
  required Set<String> sounds,
}) => [
  for (final (index, turn) in turns.indexed)
    for (final problem in _problemsOf(turn, sounds))
      'turn $index ${[for (final event in turn.events) event.name()]}: '
          '$problem',
];

/// The names of everything that happened in [turns]: a test asks for what
/// it needs to have seen, so it cannot pass without seeing it.
Set<String> eventNamesOf(List<AnimatedTurn> turns) => {
  for (final turn in turns)
    for (final event in turn.events) event.name(),
};

List<String> _problemsOf(AnimatedTurn turn, Set<String> sounds) {
  final animation = turn.animation;
  return [
    if (_boardAfter(turn.before, animation) != turn.after)
      'does not end on the real board',
    if (!_looksAreInOrder(animation.looks)) 'looks of a cell out of order',
    for (final end in _endsOf(animation))
      if (end > animation.length) 'a step ends at $end, after the animation',
    for (final cue in animation.cues)
      if (!sounds.contains(cue.sound)) 'the sound ${cue.sound} is not listed',
  ];
}

/// [before] with every look of [animation] applied.
BoardView _boardAfter(BoardView before, TurnAnimation animation) {
  final cells = {for (final cell in before.cells) (cell.q, cell.r): cell};
  for (final change in animation.looks) {
    cells[(change.look.q, change.look.r)] = change.look;
  }
  return BoardView(cells.values.toList(), cellsCanStack: before.cellsCanStack);
}

bool _looksAreInOrder(List<LookChange> looks) {
  final last = <(int, int), Duration>{};
  for (final change in looks) {
    final cell = (change.look.q, change.look.r);
    if (change.at < (last[cell] ?? Duration.zero)) {
      return false;
    }
    last[cell] = change.at;
  }
  return true;
}

/// When each step of [animation] ends.
Iterable<Duration> _endsOf(TurnAnimation animation) => [
  for (final change in animation.looks) change.at,
  for (final flight in animation.flights) flight.start + flight.length,
  for (final effect in animation.effects) effect.start + effect.length,
  for (final cue in animation.cues) cue.at,
  if (animation.pointsAt case Present(value: final spot)) spot.at,
];
