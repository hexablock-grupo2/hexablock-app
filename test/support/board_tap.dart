import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/presentation/game/hex_board_view.dart';
import 'package:hexablock_app/frameworks/rendering/hex_layout.dart';

/// The screen position of the centre of cell ([q], [r]) of the only
/// [HexBoardView] on screen.
Offset boardCellCenter(WidgetTester tester, int q, int r) {
  final finder = find.byType(HexBoardView);
  final board = tester.widget<HexBoardView>(finder).board;
  final rect = tester.getRect(finder);
  final layout = HexLayout.fitting([
    for (final cell in board.cells) (cell.q, cell.r),
  ], rect.size);
  return rect.topLeft + layout.centerOf(q, r);
}

/// Taps the centre of cell ([q], [r]) of the only [HexBoardView] on screen.
Future<void> tapBoardCell(WidgetTester tester, int q, int r) async {
  await tester.tapAt(boardCellCenter(tester, q, r));
  await tester.pumpAndSettle();
}
