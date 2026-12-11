import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The pixels of what [painter] draws on a canvas of [size], with a
/// transparent [margin] around it, so a test can see what is drawn outside
/// the canvas. Nothing is saved to a file.
Future<RenderedPixels> paintToPixels(
  WidgetTester tester,
  CustomPainter painter,
  Size size, {
  int margin = 0,
}) async {
  final data = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..translate(margin.toDouble(), margin.toDouble());
    painter.paint(canvas, size);
    final width = size.width.ceil() + 2 * margin;
    final height = size.height.ceil() + 2 * margin;
    final image = await recorder.endRecording().toImage(width, height);
    final bytes = await image.toByteData();
    image.dispose();
    return RenderedPixels(width, height, bytes!);
  });
  return data!;
}

/// RGBA pixels of a rendered picture.
class RenderedPixels {
  const RenderedPixels(this.width, this.height, this.bytes);

  final int width;
  final int height;
  final ByteData bytes;

  Uint8List get list => bytes.buffer.asUint8List();

  /// Whether the pixel at ([x], [y]) is not fully transparent.
  bool isDrawn(int x, int y) => list[(y * width + x) * 4 + 3] != 0;

  /// The colour of the pixel at ([x], [y]), as alpha, red, green and blue.
  int colorAt(int x, int y) {
    final rgba = bytes.getUint32((y * width + x) * 4);
    return (rgba & 0xFF) << 24 | rgba >> 8;
  }

  /// Whether every pixel outside the central part (the canvas, [margin] away
  /// from each edge) is transparent.
  bool marginIsEmpty(int margin) {
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final inside =
            x >= margin &&
            x < width - margin &&
            y >= margin &&
            y < height - margin;
        if (!inside && isDrawn(x, y)) {
          return false;
        }
      }
    }
    return true;
  }

  /// Whether the two pictures have exactly the same pixels.
  bool sameAs(RenderedPixels other) {
    final a = list;
    final b = other.list;
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}
