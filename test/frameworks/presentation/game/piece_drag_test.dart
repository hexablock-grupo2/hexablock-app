import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_launch.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_screen.dart';
import 'package:hexablock_app/frameworks/presentation/widgets/alert_layer.dart';

import '../../../support/board_tap.dart';
import '../../../support/carry.dart';
import '../../../support/game_fakes.dart';
import '../../../support/pump_screen.dart';

/// Two rows of three cells, with nothing on them.
const _board = BoardView([
  CellView(q: 0, r: 0),
  CellView(q: 1, r: 0),
  CellView(q: 2, r: 0),
  CellView(q: 0, r: 1),
  CellView(q: 1, r: 1),
  CellView(q: 2, r: 1),
]);

/// A piece of two cells side by side.
const _pair = TrayItemView(
  shape: BoardView([
    CellView(q: 0, r: 0, color: Optional.of('red')),
    CellView(q: 1, r: 0, color: Optional.of('red')),
  ]),
  selected: false,
);

/// A piece with no cell on its anchor.
const _offAnchor = TrayItemView(
  shape: BoardView([
    CellView(q: 0, r: 1, color: Optional.of('blue')),
    CellView(q: 1, r: 1, color: Optional.of('blue')),
  ]),
  selected: false,
);

PanelView _tray(List<TrayItemView> items) =>
    PanelView(tray: TrayView('tray.pieces', items), stats: const []);

/// In this game a pair fits in the top row and nowhere else.
final _allowed = AllowedGestures(
  allowed: {
    for (final q in const [0, 1]) PlaceTrayItem(0, q, 0),
  },
  refused: {
    for (final q in const [-1, 2]) PlaceTrayItem(0, q, 0),
    for (final q in const [-1, 0, 1, 2]) PlaceTrayItem(0, q, 1),
  },
);

GameScreenState _state({
  List<TrayItemView> items = const [_pair],
  AllowedGestures? allowed,
  Optional<int> selectedTray = const Optional.empty(),
  bool paused = false,
}) => buildState(
  board: _board,
  panel: _tray(items),
  allowed: allowed ?? _allowed,
  selectedTray: selectedTray,
  paused: paused,
  showUndo: true,
  canUndo: true,
);

/// A [GameScreen], what was heard and how the phone buzzed.
class _Stage {
  _Stage(this.tester);

  final WidgetTester tester;
  final List<String> heard = [];
  final List<Object?> buzzes = [];
  late FakeGameViewModel game;

  Future<void> open({GameScreenState? state, Size size = smallPhone}) async {
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          buzzes.add(call.arguments);
        }
        return null;
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    game = FakeGameViewModel(state ?? _state());
    await pumpScreen(
      tester,
      GameScreen(
        viewModel: game,
        launch: const ShowRunningGame(),
        onFinished: (_) {},
        onExit: () {},
        playSound: heard.add,
      ),
      size: size,
    );
  }

  /// What screen readers were told since the last time.
  List<String> announced() => [
    for (final said in tester.takeAnnouncements()) said.message,
  ];
}

void main() {
  group('the outline', () {
    testWidgets('should_be_solid_when_the_piece_fits', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();

      // Act
      final gesture = await carryPiece(tester, q: 1, r: 0);

      // Assert
      final outline = outlineOf(tester);
      final board = boardTopLeft(tester);
      expect(outline.fits, isTrue);
      expect(outline.filled, isTrue);
      expect(
        [for (final center in outline.centers) board + center],
        [boardCellCenter(tester, 1, 0), boardCellCenter(tester, 2, 0)],
      );
      await gesture.cancel();
      await tester.pumpAndSettle();
    });

    testWidgets('should_be_dashed_when_the_piece_does_not_fit', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();

      // Act
      final gesture = await carryPiece(tester, q: 1, r: 1);

      // Assert
      expect(outlineOf(tester).fits, isFalse);
      await gesture.cancel();
      await tester.pumpAndSettle();
    });

    testWidgets('should_move_when_the_piece_moves', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      final gesture = await carryPiece(tester, q: 1, r: 1);

      // Act
      await carryTo(tester, gesture, q: 0, r: 0);

      // Assert
      expect(outlineOf(tester).fits, isTrue);
      expect(
        boardTopLeft(tester) + outlineOf(tester).centers.first,
        boardCellCenter(tester, 0, 0),
      );
      await gesture.cancel();
      await tester.pumpAndSettle();
    });

    testWidgets('should_hide_when_the_piece_is_over_nothing', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Act
      await carryTo(tester, gesture, q: 1, r: -1);

      // Assert
      expect(findOutline(), findsNothing);
      await gesture.cancel();
      await tester.pumpAndSettle();
    });

    testWidgets('should_hide_when_the_game_was_not_asked', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open(state: _state(allowed: const AllowedGestures()));

      // Act
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Assert
      expect(findOutline(), findsNothing);
      await gesture.cancel();
      await tester.pumpAndSettle();
    });

    testWidgets('should_hide_when_the_piece_is_dropped', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(findOutline(), findsNothing);
    });

    testWidgets('should_cover_the_cells_when_none_is_on_the_anchor', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open(
        state: _state(
          items: const [_offAnchor],
          allowed: AllowedGestures(
            // ignore: prefer_const_constructors
            allowed: {PlaceTrayItem(0, 1, -1)},
          ),
        ),
      );

      // Act
      final gesture = await carryPiece(tester, q: 1, r: -1);

      // Assert
      expect(outlineOf(tester).fits, isTrue);
      expect(
        boardTopLeft(tester) + outlineOf(tester).centers.first,
        boardCellCenter(tester, 1, 0),
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(stage.game.played, [const PlaceTrayItem(0, 1, -1)]);
    });
  });

  group('a drop', () {
    testWidgets('should_place_the_piece_when_it_fits', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      final gesture = await carryPiece(tester, q: 1, r: 0);

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.played, [const PlaceTrayItem(0, 1, 0)]);
      expect(stage.heard, isNot(contains('rejected')));
    });

    testWidgets('should_take_the_nearest_fitting_cell_when_slightly_off', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      final gesture = await carryPiece(tester, q: 1, r: 1);
      final size = outlineOf(tester).cellSize;

      // Act
      // From a cell of the bottom row, where it does not fit, up and left.
      await gesture.moveBy(Offset(-0.35, -0.65) * size);
      await tester.pump();
      final fits = outlineOf(tester).fits;
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(fits, isTrue);
      expect(stage.game.played, [const PlaceTrayItem(0, 1, 0)]);
    });

    testWidgets('should_not_ask_the_game_when_the_drop_is_refused', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      final gesture = await carryPiece(tester, q: 1, r: 1);
      stage
        ..heard.clear()
        ..buzzes.clear();

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.played, isEmpty);
      expect(stage.heard, ['rejected']);
      expect(stage.buzzes, ['HapticFeedbackType.mediumImpact']);
    });

    testWidgets('should_not_ask_the_game_when_it_is_over_nothing', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      final gesture = await carryPiece(tester, q: 1, r: -1);
      stage.heard.clear();

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.played, isEmpty);
      expect(stage.heard, ['rejected']);
    });

    testWidgets('should_tell_the_screen_reader_when_a_move_is_refused', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      final gesture = await carryPiece(tester, q: 1, r: 1);

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.announced(), ['That move is not allowed.']);
      expect(find.byKey(AlertLayer.cardKey), findsNothing);
    });

    testWidgets(
      'should_leave_the_sound_to_the_game_when_it_refuses_an_unknown_drop',
      (tester) async {
        // Arrange
        final stage = _Stage(tester);
        await stage.open(state: _state(allowed: const AllowedGestures()));
        stage.game.playFailure = AppError.rejected(
          const RejectionReason('piece-does-not-fit'),
        );
        final gesture = await carryPiece(tester, q: 0, r: 0);
        stage
          ..heard.clear()
          ..buzzes.clear();

        // Act
        await gesture.up();
        await tester.pumpAndSettle();

        // Assert
        expect(stage.game.played, [const PlaceTrayItem(0, 0, 0)]);
        expect(stage.heard, isEmpty);
        expect(stage.buzzes, ['HapticFeedbackType.mediumImpact']);
        expect(stage.announced(), ['That piece does not fit there.']);
        expect(find.byKey(AlertLayer.cardKey), findsNothing);
      },
    );

    testWidgets('should_show_a_card_when_saving_fails', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      stage.game.playFailure = const AppError.storageUnavailable();
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byKey(AlertLayer.cardKey), findsOneWidget);
      expect(stage.announced(), isEmpty);
    });
  });
}
