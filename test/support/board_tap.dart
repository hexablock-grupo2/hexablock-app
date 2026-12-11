import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/presentation/game/hex_board_view.dart';
import 'package:hexablock_app/frameworks/rendering/hex_board_painter.dart';

/// The screen position of the centre of cell ([q], [r]) of the only
/// [HexBoardView] on screen.
Offset boardCellCenter(WidgetTester tester, int q, int r) {
  final finder = find.byType(HexBoardView);
  final board = tester.widget<HexBoardView>(finder).board;
  final rect = tester.getRect(finder);
  final layout = HexBoardPainter.layoutFor(board, rect.size);
  return rect.topLeft + layout.centerOf(q, r);
}

/// Where the only [HexBoardView] on screen starts.
Offset boardTopLeft(WidgetTester tester) =>
    tester.getTopLeft(find.byType(HexBoardView));

/// Taps the centre of cell ([q], [r]) of the only [HexBoardView] on screen.
Future<void> tapBoardCell(WidgetTester tester, int q, int r) async {
  await tester.tapAt(boardCellCenter(tester, q, r));
  await tester.pumpAndSettle();
}
