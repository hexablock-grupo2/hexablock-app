import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/presentation/game/carried_piece.dart';
import 'package:hexablock_app/frameworks/presentation/game/carried_piece_layer.dart';
import 'package:hexablock_app/frameworks/presentation/game/hex_board_view.dart';
import 'package:hexablock_app/frameworks/rendering/hex_board_painter.dart';
import 'package:hexablock_app/frameworks/rendering/hex_layout.dart';
import 'package:hexablock_app/frameworks/rendering/outline_painter.dart';
import 'package:material_ui/material_ui.dart';

import 'board_tap.dart';

/// Picks the tray item [index] up and takes it over the cell ([q], [r]) of
/// the board, whose middle the anchor of the item is moved to. The finger
/// stays down.
Future<TestGesture> carryPiece(
  WidgetTester tester, {
  int index = 0,
  required int q,
  required int r,
}) async {
  final gesture = await pickPiece(tester, index: index);
  await carryTo(tester, gesture, q: q, r: r);
  return gesture;
}

/// Picks the tray item [index] up, towards the board.
Future<TestGesture> pickPiece(WidgetTester tester, {int index = 0}) async {
  final from = tester.getCenter(find.byType(Draggable<int>).at(index));
  final size = tester.view.physicalSize;
  final gesture = await tester.startGesture(from);
  await gesture.moveBy(
    size.width > size.height ? const Offset(-30, 0) : const Offset(0, -30),
  );
  await tester.pump();
  return gesture;
}

/// Takes the piece of [gesture] over another cell. The piece is not under the
/// finger, and how far it is depends on where the finger is.
Future<void> carryTo(
  WidgetTester tester,
  TestGesture gesture, {
  required int q,
  required int r,
}) async {
  final cell = boardCellCenter(tester, q, r);
  for (var i = 0; i < 5; i++) {
    await gesture.moveBy(cell - carriedPiece(tester)!.place.origin);
  }
  await tester.pump();
}

/// The piece in the hand of the player.
CarriedPiece? carriedPiece(WidgetTester tester) =>
    switch (tester.widget<HexBoardView>(find.byType(HexBoardView)).drag.piece) {
      Present(:final value) => value,
      Empty() => null,
    };

/// Where the carried piece is drawn.
HexLayout drawnPiece(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.descendant(
        of: find.byType(CarriedPieceLayer),
        matching: find.byType(CustomPaint),
      ),
    )
    .map((paint) => paint.painter)
    .whereType<HexBoardPainter>()
    .single
    .layout!;

/// The outline on the board.
Finder findOutline() => find.descendant(
  of: find.byType(HexBoardView),
  matching: find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is OutlinePainter,
  ),
);

OutlinePainter outlineOf(WidgetTester tester) =>
    tester.widget<CustomPaint>(findOutline()).painter! as OutlinePainter;
