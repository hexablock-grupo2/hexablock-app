import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_theme.dart';
import '../../theme/surface_texture.dart';

/// Lays the texture of the theme over every screen. Touches go through it,
/// and it is painted only when the theme or the size of the screen changes.
class TextureLayer extends StatelessWidget {
  const TextureLayer({super.key, required this.child});

  /// Key of the texture, for tests.
  static const Key textureKey = ValueKey('surface-texture');

  /// The app below the texture.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final texture = Theme.of(context).extension<HexaTheme>()!.texture;
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        if (!texture.isEmpty)
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                key: textureKey,
                painter: _TexturePainter(
                  texture,
                  MediaQuery.devicePixelRatioOf(context),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Draws one tile of the texture as a small picture and repeats it, so a
/// screen with thousands of specks costs a single drawing.
class _TexturePainter extends CustomPainter {
  const _TexturePainter(this._texture, this._pixelRatio);

  /// The marks fall in the same places every time.
  static const int _seed = 7;

  final SurfaceTexture _texture;
  final double _pixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final tile = _drawTile();
    final shader = ui.ImageShader(
      tile,
      TileMode.repeated,
      TileMode.repeated,
      // One pixel of the tile is one pixel of the screen.
      Matrix4.diagonal3Values(1 / _pixelRatio, 1 / _pixelRatio, 1).storage,
      filterQuality: FilterQuality.none,
    );
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    shader.dispose();
    tile.dispose();
  }

  ui.Image _drawTile() {
    final pixels = math.max(1, (_texture.tileSize * _pixelRatio).round());
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(pixels / _texture.tileSize);
    for (final layer in _texture.lines) {
      _drawLines(canvas, layer);
    }
    final random = math.Random(_seed);
    for (final layer in _texture.marks) {
      _drawMarks(canvas, layer, random);
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(pixels, pixels);
    picture.dispose();
    return image;
  }

  /// How many steps of a layer fit along one side of the tile.
  int _count(double step) => (_texture.tileSize / step).round();

  void _drawLines(Canvas canvas, TextureLines layer) {
    final paint = Paint()..color = layer.color;
    for (var i = 0; i < _count(layer.step); i++) {
      final at = i * layer.step;
      if (layer.horizontal) {
        canvas.drawRect(Rect.fromLTWH(0, at, _texture.tileSize, 1), paint);
      }
      if (layer.vertical) {
        canvas.drawRect(Rect.fromLTWH(at, 0, 1, _texture.tileSize), paint);
      }
    }
  }

  void _drawMarks(Canvas canvas, TextureMarks layer, math.Random random) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = layer.width
      ..strokeCap = StrokeCap.round;
    final count = _count(layer.step);
    for (var i = 0; i < count * count; i++) {
      final length =
          layer.minLength +
          random.nextDouble() * (layer.maxLength - layer.minLength);
      // How far from the edge of its square the middle of the mark stays.
      final margin = (length + layer.width) / 2;
      final room = layer.step - 2 * margin;
      final middle = Offset(
        (i % count) * layer.step + margin + random.nextDouble() * room,
        (i ~/ count) * layer.step + margin + random.nextDouble() * room,
      );
      final half = Offset.fromDirection(
        random.nextDouble() * math.pi,
        length / 2,
      );
      paint.color = layer.colors[random.nextInt(layer.colors.length)];
      canvas.drawLine(middle - half, middle + half, paint);
    }
  }

  @override
  bool shouldRepaint(_TexturePainter oldDelegate) =>
      oldDelegate._texture != _texture ||
      oldDelegate._pixelRatio != _pixelRatio;
}
