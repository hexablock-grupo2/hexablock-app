import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../../support/in_memory_key_value_store.dart';
import '../../support/result_reading.dart';
import '../../support/test_clocks.dart';
import '../../support/variant_fixtures.dart';

final class _NoSubmission implements ILeaderboardSubmission {
  @override
  List<ResultSubmissionDto> resultsOf(PlayerProgress progress) => const [];
}

typedef _FitViewModel = GameViewModel<PieceId, FitMove, FitState>;

/// A pause command that counts how many times the game is paused.
final class _CountingPause
    implements ICommandService<SetPaused, ActiveGameResponse<FitState>> {
  _CountingPause(this._inner);

  final ICommandService<SetPaused, ActiveGameResponse<FitState>> _inner;
  int pauses = 0;

  @override
  Future<Result<ActiveGameResponse<FitState>, AppError>> execute(
    SetPaused request,
  ) {
    if (request.paused) {
      pauses++;
    }
    return _inner.execute(request);
  }
}

/// The real game view model with the real Hexa Fit module, real use cases
/// and an in-memory device: no scripted answers. [pauseCounter], when given,
/// receives the counting wrapper of the pause use case.
_FitViewModel _realFit({void Function(_CountingPause counter)? pauseCounter}) {
  final store = InMemoryKeyValueStore();
  final clock = FixedClock(DateTime.utc(2026, 12, 10));
  final factories = FixedFactoryProvider(HexaFitFactory(fitLevel()));
  final module = HexaFitModule(
    submission: _NoSubmission(),
    factories: (_) => factories,
  );
  final sessions = LocalGameSessionRepository(
    store: store,
    gameId: HexaFitFactory.id,
    serializer: module.serializer(),
    factories: factories,
    clock: clock,
  );
  final recorder = FinishedGameRecorder(
    sessions,
    LocalProgressRepository(store),
    module.progressModel(),
  );
  final pause = _CountingPause(SetPausedUseCase(sessions, clock));
  pauseCounter?.call(pause);
  return GameViewModel(
    variant: module.descriptor(),
    useCases: GameUseCases(
      start: StartGameUseCase(factories, sessions, clock),
      applyMove: ApplyMoveUseCase(sessions, recorder, clock),
      undo: UndoMoveUseCase(sessions, clock),
      redo: RedoMoveUseCase(sessions, clock),
      setPaused: pause,
      getActive: GetActiveGameUseCase(sessions, clock),
      checkMoves: CheckMovesUseCase(sessions),
    ),
    board: BoardViewMapper<PieceId>(module.cells()),
    gestures: module.gestures(),
    panel: module.panel(),
    animations: module.animations(),
    hints: module.hints(),
    clock: clock,
  );
}

Set<HexCoord> _coloured(BoardView board) => {
  for (final cell in board.cells)
    if (cell.color.isPresent) HexCoord(cell.q, cell.r),
};

Set<HexCoord> _cells(BoardView shape) => {
  for (final cell in shape.cells) HexCoord(cell.q, cell.r),
};

void main() {
  group('GameViewModel with the real Hexa Fit module', () {
    test(
      'should_place_the_turned_piece_when_selected_turned_and_tapped',
      () async {
        // Arrange
        final viewModel = _realFit();
        await viewModel.start(const Optional.empty());
        final original = _cells(viewModel.state.panel.tray.items[0].shape);
        viewModel.selectTrayItem(const Optional.of(0));

        // Act
        final clockwise = valueOf(
          await viewModel.play(const RotateTrayItem(0, clockwise: true)),
        );
        final turnedClockwise = _cells(clockwise.panel.tray.items[0].shape);
        await viewModel.play(const RotateTrayItem(0, clockwise: false));
        final back = _cells(viewModel.state.panel.tray.items[0].shape);
        await viewModel.play(const RotateTrayItem(0, clockwise: false));
        final turnedCounter = _cells(viewModel.state.panel.tray.items[0].shape);
        final placed = valueOf(await viewModel.play(const TapCell(0, 0)));

        // Assert
        expect(turnedClockwise, isNot(original));
        expect(back, original);
        expect(turnedCounter, isNot(original));
        expect(turnedCounter, isNot(turnedClockwise));
        expect(_coloured(placed.board), turnedCounter);
        expect(placed.panel.tray.items, hasLength(3));
        expect(placed.selectedTray.isPresent, isFalse);
      },
    );

    test('should_keep_the_piece_selected_when_it_is_turned_each_way', () async {
      // Arrange
      final viewModel = _realFit();
      await viewModel.start(const Optional.empty());
      viewModel.selectTrayItem(const Optional.of(2));

      // Act
      await viewModel.play(const RotateTrayItem(2, clockwise: true));
      final afterClockwise = viewModel.state.selectedTray;
      await viewModel.play(const RotateTrayItem(2, clockwise: false));
      final afterCounter = viewModel.state.selectedTray;

      // Assert
      expect(afterClockwise, const Optional.of(2));
      expect(afterCounter, const Optional.of(2));
      expect(viewModel.state.panel.tray.items[2].selected, isTrue);
    });

    test(
      'should_pause_only_once_when_hide_and_pause_arrive_together',
      () async {
        // Arrange
        late _CountingPause counter;
        final viewModel = _realFit(pauseCounter: (c) => counter = c);
        await viewModel.start(const Optional.empty());

        // Act
        final first = viewModel.pause();
        final second = viewModel.pause();
        await Future.wait([first, second]);

        // Assert
        expect(counter.pauses, 1);
        expect(viewModel.state.paused, isTrue);
        expect(viewModel.state.busy, isFalse);
      },
    );

    test(
      'should_not_place_anything_when_tapping_an_empty_cell_unselected',
      () async {
        // Arrange
        final viewModel = _realFit();
        await viewModel.start(const Optional.empty());

        // Act
        final result = await viewModel.play(const TapCell(0, 0));

        // Assert
        expect(errorOf(result), PresentationErrors.gestureIgnored);
        expect(_coloured(viewModel.state.board), isEmpty);
      },
    );
  });
}
