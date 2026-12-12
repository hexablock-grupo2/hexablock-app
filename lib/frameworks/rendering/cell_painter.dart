import 'dart:math' as math;

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/cell_finish.dart';
import '../theme/hexa_theme.dart';
import 'block_digits.dart';
import 'cell_images.dart';
import 'cell_marks.dart';
import 'cell_palette.dart';
import 'hexagon_painter.dart';

/// How a cell looks at one moment of an animation.
@immutable
class CellPose {
  const CellPose({
    this.scale = 1,
    this.opacity = 1,
    this.flash = 0,
    this.lost = 0,
    this.offset = Offset.zero,
  });

  /// A cell that does not move.
  static const CellPose still = CellPose();

  /// Size of the cell, where 1 is its real size.
  final double scale;

  /// From 0 (not seen) to 1.
  final double opacity;

  /// How white the cell is, from 0 (its own colour) to 1.
  final double flash;

  /// How much it has the colour of a lost game, from 0 to 1.
  final double lost;

  /// How far the cell is from its place, in hexagon sizes.
  final Offset offset;
}

/// The pictures kept for a cell with a finish: its own look, and the two it
/// fades into. A small enum is the key, because poses have no equality.
enum _Picture {
  normal(CellPose.still),
  lost(CellPose(lost: 1)),
  white(CellPose(flash: 1));

  const _Picture(this.pose);

  final CellPose pose;
}

/// Draws one [CellView]: an empty cell, a coloured one or a pile of chips,
/// with its mark or its label, in the finish of the theme. Boards, trays and
/// animations all use it.
class CellPainter {
  CellPainter(this._theme) : _palette = CellPalette(_theme);

  /// How far one chip of a pile rises above the one below, in hexagon sizes.
  static const double chipStep = 0.14;

  /// The most a whole pile may rise above its cell, in hexagon sizes. A tall
  /// pile gets closer chips, so it never leaves the board.
  static const double maxRise = 0.7;

  final HexaTheme _theme;
  final CellPalette _palette;

  /// How far one chip rises above the one below in a pile of [count] chips,
  /// in hexagon sizes.
  static double riseOf(int count) =>
      math.min(chipStep, maxRise / math.max(1, count - 1));

  /// How high a chip is over its cell when [under] chips are below it, in
  /// hexagon sizes.
  static double heightOver(int under) => under * riseOf(under + 1);

  /// How high the top chip of [cell] is over it, in hexagon sizes.
  static double topOf(CellView cell) =>
      cell.layers.isEmpty ? 0 : heightOver(cell.layers.length - 1);

  /// Draws [cell] around [center], with hexagons of [size] pixels. The
  /// coordinates of the cell are not used, so it can be drawn between cells.
  void paint(
    Canvas canvas,
    CellView cell, {
    required Offset center,
    required double size,
    CellPose pose = CellPose.still,
  }) {
    if (size <= 0 || pose.scale <= 0 || pose.opacity <= 0) {
      return;
    }
    final place = center + pose.offset * size;
    canvas
      ..save()
      ..translate(place.dx, place.dy)
      ..scale(pose.scale);
    final token = switch (cell.color) {
      Present(:final value) => value,
      Empty() => null,
    };
    if (cell.layers.isEmpty) {
      _drawHex(canvas, size, token, pose, marked: !cell.label.isPresent);
    } else {
      _drawPile(canvas, size, cell, pose);
    }
    if (cell.label case Present(:final value)) {
      _drawLabel(canvas, size, value, token, pose);
    }
    canvas.restore();
  }

  /// Layers bottom to top, each one shifted up so the pile looks 3D. Only the
  /// top chip is fully visible, so it alone carries the mark of its colour,
  /// unless the cell has a label.
  void _drawPile(Canvas canvas, double size, CellView cell, CellPose pose) {
    final count = cell.layers.length;
    final step = size * riseOf(count);
    for (var i = 0; i < count; i++) {
      canvas
        ..save()
        ..translate(0, -step * i);
      _drawHex(
        canvas,
        size,
        cell.layers[i],
        pose,
        marked: i == count - 1 && !cell.label.isPresent,
        inside: i > 0 && i < count - 1,
      );
      canvas.restore();
    }
  }

  void _drawHex(
    Canvas canvas,
    double size,
    String? token,
    CellPose pose, {
    required bool marked,
    bool inside = false,
  }) {
    final finish = _finishOf(token);
    if (finish.isPlain) {
      _paintHex(canvas, size, token, pose, marked: marked, inside: inside);
      return;
    }
    // A cell that turns white or grey changes in every frame, so only its
    // first and last looks have a picture and one fades over the other.
    void draw(_Picture picture, double opacity) => CellImages.draw(
      canvas,
      theme: _theme,
      kind: (token, picture, marked, inside),
      size: size,
      reach: inside ? 1 : finish.reach,
      blocks: finish.pixelBlocks,
      opacity: opacity * pose.opacity,
      paint: (canvas, size) => _paintHex(
        canvas,
        size,
        token,
        picture.pose,
        marked: marked,
        inside: inside,
      ),
    );
    draw(_Picture.normal, 1);
    if (pose.lost > 0) {
      draw(_Picture.lost, pose.lost);
    }
    if (pose.flash > 0) {
      draw(_Picture.white, pose.flash);
    }
  }

  void _paintHex(
    Canvas canvas,
    double size,
    String? token,
    CellPose pose, {
    required bool marked,
    required bool inside,
  }) {
    final finish = _finishOf(token);
    final own = _palette.colorFor(token);
    final ownEdge = token == null ? _theme.emptyCellBorder : finish.edgeOf(own);
    final face = Color.lerp(finish.faceOf(own), _theme.lostCell, pose.lost)!;
    final edge = Color.lerp(ownEdge, _theme.lostCellBorder, pose.lost)!;
    HexagonPainter(finish).paint(
      canvas,
      size,
      face: _seen(Color.lerp(face, Colors.white, pose.flash)!, pose),
      edge: _seen(edge, pose),
      inside: inside,
    );
    final mark = marked && finish.showMarks ? _palette.markFor(token) : null;
    if (mark != null) {
      final ink = finish.markOn(own);
      paintMark(
        canvas,
        mark,
        Offset.zero,
        size * finish.markSize,
        _seen(
          finish.inkFollowsEdge
              ? Color.lerp(ink, _theme.lostCellBorder, pose.lost)!
              : ink,
          pose,
        ),
      );
    }
  }

  CellFinish _finishOf(String? token) =>
      token == null ? _theme.emptyCellFinish : _theme.cellFinish;

  void _drawLabel(
    Canvas canvas,
    double size,
    String text,
    String? token,
    CellPose pose,
  ) {
    final finish = _theme.cellFinish;
    final own = finish.labelOn(_palette.colorFor(token));
    final color = _seen(
      finish.inkFollowsEdge
          ? Color.lerp(own, _theme.lostCellBorder, pose.lost)!
          : own,
      pose,
    );
    if (finish.blockDigits && BlockDigits.canDraw(text)) {
      BlockDigits.paint(canvas, text, size / finish.pixelBlocks, color);
      return;
    }
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size * (text.length > 2 ? 0.5 : 0.7),
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter
      ..paint(canvas, Offset(-painter.width / 2, -painter.height / 2))
      ..dispose();
  }

  Color _seen(Color color, CellPose pose) =>
      color.withValues(alpha: color.a * pose.opacity);
}
