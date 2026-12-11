import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'fake_game_ports.dart';
import 'fake_variants.dart';

/// Every game use case of the Pebble variant, wired to in-memory ports and a
/// fixed clock, so a test only says what it plays.
final class PebbleRig {
  PebbleRig({
    this.factory = const PebbleFactory(),
    this.model = const HighScoreProgressModel(),
  }) {
    sessions = InMemoryGameSessionRepository<Pebble, PebbleMove, PebbleState>(
      journal: journal,
    );
    progress = InMemoryProgressRepository(journal: journal);
    recorder = FinishedGameRecorder(sessions, progress, model);
  }

  /// Three cells of the 7-cell board, enough to play a short game.
  static const PebbleMove first = PebbleMove(HexCoord(0, 0));
  static const PebbleMove second = PebbleMove(HexCoord(1, 0));
  static const PebbleMove third = PebbleMove(HexCoord(0, 1));

  final PebbleFactory factory;
  final IProgressModel model;

  final DateTime start = DateTime.utc(2026, 12, 10, 12);
  late final FixedClock clock = FixedClock(start);
  final List<String> journal = [];
  late final InMemoryGameSessionRepository<Pebble, PebbleMove, PebbleState>
  sessions;
  late final InMemoryProgressRepository progress;
  late final FinishedGameRecorder<Pebble, PebbleMove, PebbleState> recorder;
  late final StubFactoryProvider<Pebble, PebbleMove, PebbleState, int>
  factories = StubFactoryProvider(factory);

  StartGameUseCase<Pebble, PebbleMove, PebbleState, int> get startGame =>
      StartGameUseCase(factories, sessions, clock);

  ApplyMoveUseCase<Pebble, PebbleMove, PebbleState> get applyMove =>
      ApplyMoveUseCase(sessions, recorder, clock);

  UndoMoveUseCase<Pebble, PebbleMove, PebbleState> get undoMove =>
      UndoMoveUseCase(sessions, clock);

  RedoMoveUseCase<Pebble, PebbleMove, PebbleState> get redoMove =>
      RedoMoveUseCase(sessions, clock);

  SetPausedUseCase<Pebble, PebbleMove, PebbleState> get setPaused =>
      SetPausedUseCase(sessions, clock);

  GetActiveGameUseCase<Pebble, PebbleMove, PebbleState> get getActiveGame =>
      GetActiveGameUseCase(sessions, clock);

  CheckMovesUseCase<Pebble, PebbleMove, PebbleState> get checkMoves =>
      CheckMovesUseCase(sessions);

  /// Puts a new game (seed 42) in the repository, as if it was started
  /// before the test, and forgets the journal of doing so.
  void withSavedGame() {
    sessions.active = Optional.of(factory.createSession(42, clock.now()));
    journal.clear();
  }

  /// Plays [moves] straight on the saved session, without the use cases.
  void play(List<PebbleMove> moves) {
    for (final move in moves) {
      final played = sessions.session.play(move, clock.now());
      if (!played.isSuccess) {
        throw StateError('The test setup played a rejected move.');
      }
    }
    journal.clear();
  }
}

/// The error a stub gives when the device cannot save.
const AppError storageDown = AppError.storageUnavailable();
