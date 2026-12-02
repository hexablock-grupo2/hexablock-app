import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/board_view.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_boards.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_game_setups.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_game_view_model.dart';
import 'package:hexablock_app/adapters/presentation/game/game_screen_state.dart';
import 'package:hexablock_app/adapters/presentation/game/game_view_model.dart';
import 'package:hexablock_app/adapters/presentation/result/game_result_view.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_screen.dart';
import 'package:hexablock_app/frameworks/presentation/game/hex_board_view.dart';

import 'package:material_ui/material_ui.dart';

import '../../board_tap.dart';
import '../../pump_screen.dart';

Future<void> _pumpGame(
  WidgetTester tester,
  IGameViewModel viewModel, {
  String? levelId,
  void Function(GameResultView result)? onFinished,
}) async {
  await pumpScreen(
    tester,
    GameScreen(
      viewModel: viewModel,
      levelId: levelId,
      title: 'HEXA TEST',
      onFinished: onFinished ?? (_) {},
      onExit: () {},
    ),
  );
}

void main() {
  testWidgets(
    'should_show_level_hud_and_undo_redo_when_variant_supports_them',
    (tester) async {
      // Arrange
      final viewModel = FakeGameViewModel.forVariant('hexa-fit');

      // Act
      await _pumpGame(tester, viewModel, levelId: 'hexa-fit-04');

      // Assert
      expect(find.text('NIVEL'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('MOVIMIENTOS'), findsOneWidget);
      expect(find.text('Deshacer'), findsOneWidget);
      expect(find.text('Rehacer'), findsOneWidget);
    },
  );

  testWidgets('should_hide_undo_and_redo_when_variant_has_no_undo', (
    tester,
  ) async {
    // Arrange
    final viewModel = FakeGameViewModel.forVariant('hexa-lines');

    // Act
    await _pumpGame(tester, viewModel);

    // Assert
    expect(find.text('PUNTOS'), findsOneWidget);
    expect(find.text('Deshacer'), findsNothing);
    expect(find.text('Rehacer'), findsNothing);
  });

  testWidgets('should_hide_tray_panel_when_variant_has_no_tray', (
    tester,
  ) async {
    // Arrange
    final viewModel = FakeGameViewModel.forVariant('hexa-merge');

    // Act
    await _pumpGame(tester, viewModel);

    // Assert
    expect(find.byKey(const ValueKey('tray-0')), findsNothing);
    expect(find.text('PIEZAS'), findsNothing);
    expect(find.text('Deshacer'), findsOneWidget);
  });

  testWidgets('should_show_tray_panel_when_variant_offers_pieces', (
    tester,
  ) async {
    // Arrange
    final viewModel = FakeGameViewModel.forVariant('hexa-lines');

    // Act
    await _pumpGame(tester, viewModel);

    // Assert
    expect(find.byKey(const ValueKey('tray-0')), findsOneWidget);
  });

  testWidgets('should_play_the_tapped_cell_when_an_empty_cell_is_tapped', (
    tester,
  ) async {
    // Arrange
    final viewModel = FakeGameViewModel.forVariant('hexa-fit');
    await _pumpGame(tester, viewModel, levelId: 'hexa-fit-01');

    // Act
    await tapBoardCell(tester, 0, 0);

    // Assert
    expect(find.text('6/19'), findsOneWidget);
    expect(find.text('+10 PUNTOS'), findsOneWidget);
  });

  testWidgets('should_slide_when_the_board_is_swiped', (tester) async {
    // Arrange
    final viewModel = FakeGameViewModel.forVariant('hexa-merge');
    await _pumpGame(tester, viewModel);

    // Act
    await tester.fling(find.byType(HexBoardView), const Offset(-200, 0), 1500);
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('2 + 2 = 4'), findsOneWidget);
  });

  testWidgets('should_show_and_close_pause_menu_when_pausing_and_resuming', (
    tester,
  ) async {
    // Arrange
    final viewModel = FakeGameViewModel.forVariant('hexa-sort');
    await _pumpGame(tester, viewModel, levelId: 'hexa-sort-01');

    // Act
    await tester.tap(find.byTooltip('Pausa'));
    await tester.pumpAndSettle();
    final menuShown = find.text('PAUSA').evaluate().isNotEmpty;
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Assert
    expect(menuShown, isTrue);
    expect(find.text('PAUSA'), findsNothing);
    expect(viewModel.state.paused, isFalse);
  });

  testWidgets('should_start_level_again_when_restart_is_chosen', (
    tester,
  ) async {
    // Arrange
    final viewModel = FakeGameViewModel.forVariant('hexa-fit');
    await _pumpGame(tester, viewModel, levelId: 'hexa-fit-01');
    await tapBoardCell(tester, 0, 0);
    await tester.tap(find.byTooltip('Pausa'));
    await tester.pumpAndSettle();

    // Act
    await tester.tap(find.text('Reiniciar'));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('PAUSA'), findsNothing);
    expect(find.text('5/19'), findsOneWidget);
    expect(find.text('0/20'), findsOneWidget);
  });

  testWidgets('should_report_result_when_the_game_is_won', (tester) async {
    // Arrange
    final viewModel = FakeGameViewModel(
      variantId: 'hexa-fit',
      setup: FakeGameSetup(
        board: const BoardView([
          CellView(q: 0, r: 0),
          CellView(q: 1, r: 0, color: 'red'),
        ]),
        tray: [
          fakePiece([(0, 0)], 'blue'),
        ],
        trayKind: TrayKind.pieces,
        hud: const [HudStatKind.level],
        levelCount: 15,
      ),
    );
    GameResultView? finished;
    await _pumpGame(
      tester,
      viewModel,
      levelId: 'hexa-fit-01',
      onFinished: (r) => finished = r,
    );

    // Act
    await tapBoardCell(tester, 0, 0);

    // Assert
    expect(finished?.victory, isTrue);
    expect(finished?.nextLevelId, 'hexa-fit-02');
  });
}
