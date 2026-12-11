import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/hexa_theme.dart';

/// Pictures of finished hexagons. Blurs, shadows and blocks are slow to draw
/// and an animation draws the whole board 60 times a second, so each kind of
/// hexagon is drawn once and its picture is used for every cell like it.
abstract final class CellImages {
  /// Image pixels for each logical one, as on the screens of most phones.
  static const double _density = 3;

  /// Sizes are rounded up to a multiple of this, so that boards of nearly the
  /// same size share their pictures. No picture is larger than the limit.
  static const int _step = 16;
  static const int _largest = 96;

  /// The most pictures that are kept.
  static const int _most = 120;

  /// How many image pixels become one block. It is odd, so that a block takes
  /// the colour of the pixel in its middle.
  static const int _blockSamples = 9;

  static final Map<Object, ui.Image> _images = {};

  /// The theme of the pictures. Those of another one are thrown away.
  static HexaTheme _theme = HexaTheme.dark;

  /// Draws a hexagon of [size] pixels around the origin. The first time,
  /// [paint] draws it at the size it is given; after that, its picture is
  /// used. [kind] is what makes it different from the other hexagons of
  /// [theme], and [reach] how far it is drawn from its middle, in hexagon
  /// sizes. With [blocks] over 0 it is made of square blocks: that many from
  /// the middle to a corner.
  static void draw(
    Canvas canvas, {
    required HexaTheme theme,
    required Object kind,
    required double size,
    required double reach,
    required int blocks,
    required double opacity,
    required void Function(Canvas canvas, double size) paint,
  }) {
    if (!identical(theme, _theme) || _images.length >= _most) {
      clear();
      _theme = theme;
    }
    final pixels = blocks > 0 ? blocks : _pixelsFor(size);
    final radius = (pixels * reach).ceil();
    final image = _images.putIfAbsent(
      (kind, pixels),
      () => blocks > 0
          ? _inBlocks(radius, pixels, paint)
          : _picture(radius, pixels, paint),
    );
    canvas.drawImageRect(
      image,
      Offset.zero & Size.square(2.0 * radius),
      Rect.fromCircle(center: Offset.zero, radius: radius * size / pixels),
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, opacity)
        ..filterQuality = blocks > 0 ? FilterQuality.none : FilterQuality.low,
    );
  }

  static int _pixelsFor(double size) =>
      math.min(_largest, (size * _density / _step).ceil() * _step);

  /// A hexagon of [size] pixels in the middle of a square that goes [radius]
  /// pixels from it.
  static ui.Image _picture(
    int radius,
    int size,
    void Function(Canvas canvas, double size) paint,
  ) => _record(2 * radius, (canvas) {
    canvas.translate(radius.toDouble(), radius.toDouble());
    paint(canvas, size.toDouble());
  });

  /// The same with one pixel for each block.
  static ui.Image _inBlocks(
    int radius,
    int size,
    void Function(Canvas canvas, double size) paint,
  ) {
    final large = _picture(radius * _blockSamples, size * _blockSamples, paint);
    final small = _record(
      2 * radius,
      (canvas) => canvas.drawImageRect(
        large,
        Offset.zero & Size.square(large.width.toDouble()),
        Offset.zero & Size.square(2.0 * radius),
        Paint()..filterQuality = FilterQuality.none,
      ),
    );
    large.dispose();
    return small;
  }

  static ui.Image _record(int side, void Function(Canvas canvas) paint) {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(side, side);
    picture.dispose();
    return image;
  }

  /// Throws every picture away. They are made again when they are needed.
  static void clear() {
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
  }
}
