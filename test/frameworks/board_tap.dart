import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/presentation/game/hex_board_view.dart';
import 'package:hexablock_app/frameworks/rendering/hex_layout.dart';

/// Taps the centre of cell (q, r) of the only [HexBoardView] on screen.
Future<void> tapBoardCell(WidgetTester tester, int q, int r) async {
  final finder = find.byType(HexBoardView);
  final board = tester.widget<HexBoardView>(finder).board;
  final rect = tester.getRect(finder);
  final layout = HexLayout.fitting([
    for (final cell in board.cells) (cell.q, cell.r),
  ], rect.size);
  await tester.tapAt(rect.topLeft + layout.centerOf(q, r));
  await tester.pumpAndSettle();
}
