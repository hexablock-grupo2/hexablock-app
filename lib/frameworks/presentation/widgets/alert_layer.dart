import 'dart:async';
import 'dart:math' as math;

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:material_ui/material_ui.dart';

import '../../platform/phone_buzz.dart';
import '../../rendering/confetti_painter.dart';
import '../../theme/hexa_theme.dart';

/// What an alert card tells: that something went wrong, or good news.
enum AlertKind { warning, information }

/// Shows alert cards and unlock celebrations above every screen. It sits above
/// the navigator, so overlays survive screen transitions and nothing covers
/// them. Touches pass through so gameplay is never interrupted.
class AlertLayer extends StatefulWidget {
  const AlertLayer({super.key, required this.child, this.playSound = _silent});

  static void _silent(String sound) {}

  /// Key of the standard alert card, for tests.
  static const Key cardKey = ValueKey('alert-card');

  /// Key of the animated unlock celebration banner, for tests.
  static const Key celebrationKey = ValueKey('unlock-celebration');

  /// The sound of a warning. Good news is silent.
  static const String warningSound = 'warn';

  /// The sound of an unlock celebration.
  static const String celebrationSound = 'win';

  /// The app below the card.
  final Widget child;

  /// Plays a sound effect by id.
  final void Function(String sound) playSound;

  /// The layer above [context], like `ScaffoldMessenger.of`.
  static AlertLayerState of(BuildContext context) {
    final state = context.findAncestorStateOfType<AlertLayerState>();
    assert(state != null, 'No AlertLayer above this context.');
    return state!;
  }

  @override
  State<AlertLayer> createState() => AlertLayerState();
}

class AlertLayerState extends State<AlertLayer> with TickerProviderStateMixin {
  static const Duration _stay = Duration(milliseconds: 3500);
  static const Duration _celebrationStay = Duration(milliseconds: 4200);
  static const Duration _fadeTime = Duration(milliseconds: 200);
  static const Duration _celebrationMotionTime = Duration(milliseconds: 1800);
  static const double _maxWidth = 398;
  static const double _margin = 16;
  static const double _gapBelowBar = 8;

  late final AnimationController _fade;
  late final AnimationController _celebrationFade;
  late final AnimationController _celebrationMotion;
  Timer? _timer;
  Timer? _celebrationTimer;

  /// What the standard card says; empty while no card is shown.
  String _text = '';
  AlertKind _kind = AlertKind.warning;

  /// What the celebration banner says; empty while no celebration is shown.
  String _celebrationText = '';
  List<Color> _celebrationColors = const [];

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(vsync: this, duration: _fadeTime)
      ..addStatusListener((status) {
        if (status == AnimationStatus.dismissed && mounted) {
          setState(() => _text = '');
        }
      });
    _celebrationFade = AnimationController(vsync: this, duration: _fadeTime)
      ..addStatusListener((status) {
        if (status == AnimationStatus.dismissed && mounted) {
          setState(() {
            _celebrationText = '';
            _celebrationColors = const [];
          });
        }
      });
    _celebrationMotion = AnimationController(
      vsync: this,
      duration: _celebrationMotionTime,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _celebrationTimer?.cancel();
    _fade.dispose();
    _celebrationFade.dispose();
    _celebrationMotion.dispose();
    super.dispose();
  }

  /// Shows [text] in the card. A card already shown is replaced.
  void show(String text, {AlertKind kind = AlertKind.warning}) {
    if (kind == AlertKind.warning) {
      widget.playSound(AlertLayer.warningSound);
    }
    _timer?.cancel();
    setState(() {
      _text = text;
      _kind = kind;
    });
    unawaited(_fade.forward());
    _timer = Timer(_stay, _hide);
  }

  /// Shows an animated unlock celebration with confetti, a springing padlock
  /// icon, sound, and light haptic feedback.
  void celebrate(String text, {List<Color> colors = const []}) {
    widget.playSound(AlertLayer.celebrationSound);
    unawaited(buzzPhone(Buzz.medium));
    _celebrationTimer?.cancel();
    setState(() {
      _celebrationText = text;
      _celebrationColors = List.unmodifiable(colors);
    });
    unawaited(_celebrationFade.forward());
    unawaited(_celebrationMotion.forward(from: 0));
    _celebrationTimer = Timer(_celebrationStay, _hideCelebration);
  }

  void _hide() {
    unawaited(_fade.reverse());
  }

  void _hideCelebration() {
    unawaited(_celebrationFade.reverse());
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final confettiColors = _celebrationColors.isEmpty
        ? [tokens.accent, ...tokens.pieceColors.values]
        : _celebrationColors;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_celebrationText.isNotEmpty) ...[
          if (!reducedMotion)
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: _celebrationMotion,
                    builder: (context, _) => CustomPaint(
                      painter: ConfettiPainter(
                        elapsed: Duration(
                          microseconds:
                              (_celebrationMotion.value *
                                      _celebrationMotionTime.inMicroseconds)
                                  .round(),
                        ),
                        colors: confettiColors,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            top: padding.top + kToolbarHeight + _gapBelowBar + 10,
            left: padding.left + _margin,
            right: padding.right + _margin,
            child: IgnorePointer(
              child: Align(
                alignment: Alignment.topCenter,
                child: FadeTransition(
                  opacity: _celebrationFade,
                  child: AnimatedBuilder(
                    animation: _celebrationMotion,
                    builder: (context, _) {
                      final progress = reducedMotion
                          ? 1.0
                          : _celebrationMotion.value;
                      final entrance = reducedMotion
                          ? 1.0
                          : Curves.easeOutBack.transform(
                              (progress / 0.22).clamp(0.0, 1.0),
                            );
                      return Transform.scale(
                        scale: 0.86 + 0.14 * entrance,
                        child: _UnlockCelebrationCard(
                          text: _celebrationText,
                          progress: progress,
                          accentColors: confettiColors,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
        if (_text.isNotEmpty)
          Positioned(
            top: padding.top + kToolbarHeight + _gapBelowBar,
            left: padding.left + _margin,
            right: padding.right + _margin,
            child: IgnorePointer(
              child: Align(
                alignment: Alignment.topCenter,
                child: FadeTransition(
                  opacity: _fade,
                  child: _AlertCard(text: _text, kind: _kind),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The round mark of a card: "!" for a warning, a green check for good news.
class _AlertBadge extends StatelessWidget {
  const _AlertBadge(this.kind);

  final AlertKind kind;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final (color, mark) = switch (kind) {
      AlertKind.warning => (
        tokens.accent,
        Text(
          '!',
          style: TextStyle(
            color: tokens.onAccent,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            decoration: TextDecoration.none,
          ),
        ),
      ),
      AlertKind.information => (
        tokens.cues.fits,
        Icon(Icons.check_rounded, color: tokens.surface, size: 16),
      ),
    };
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      child: mark,
    );
  }
}

/// The card: its mark and the text, as wide as the text needs.
class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.text, required this.kind});

  final String text;
  final AlertKind kind;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AlertLayerState._maxWidth,
        minHeight: 36,
      ),
      child: Semantics(
        liveRegion: true,
        child: DecoratedBox(
          key: AlertLayer.cardKey,
          decoration: BoxDecoration(
            color: tokens.surface,
            border: Border.all(color: tokens.surfaceBorder),
            borderRadius: BorderRadius.circular(tokens.buttonRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(child: _AlertBadge(kind)),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    text,
                    style: TextStyle(
                      color: tokens.hintText,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Prominent celebration card with an animated unlocking padlock medallion.
class _UnlockCelebrationCard extends StatelessWidget {
  const _UnlockCelebrationCard({
    required this.text,
    required this.progress,
    required this.accentColors,
  });

  final String text;
  final double progress;
  final List<Color> accentColors;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final highlight = accentColors.isEmpty ? tokens.accent : accentColors.first;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AlertLayerState._maxWidth,
        minHeight: 68,
      ),
      child: Semantics(
        liveRegion: true,
        child: DecoratedBox(
          key: AlertLayer.celebrationKey,
          decoration: BoxDecoration(
            color: tokens.surface,
            border: Border.all(color: tokens.accent, width: 2.2),
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            boxShadow: [
              BoxShadow(
                color: tokens.accent.withValues(alpha: 0.34),
                blurRadius: 20,
                spreadRadius: 2,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 52,
                    child: CustomPaint(
                      painter: _UnlockPadlockPainter(
                        progress: progress,
                        accent: tokens.accent,
                        onAccent: tokens.onAccent,
                        spark: highlight,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Flexible(
                  child: Text(
                    text,
                    style: TextStyle(
                      color: tokens.text,
                      fontSize: 15,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints a padlock that briefly rattles while closed, springs its shackle
/// open, and radiates a celebratory glow ring and sparkle rays.
class _UnlockPadlockPainter extends CustomPainter {
  const _UnlockPadlockPainter({
    required this.progress,
    required this.accent,
    required this.onAccent,
    required this.spark,
  });

  final double progress;
  final Color accent;
  final Color onAccent;
  final Color spark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;

    // Soft glowing medallion background.
    canvas.drawCircle(
      center,
      radius * 0.92,
      Paint()..color = accent.withValues(alpha: 0.16),
    );

    // Expanding burst halo & sparkle rays as the lock springs open (0.24..0.76).
    final burst = ((progress - 0.24) / 0.52).clamp(0.0, 1.0);
    if (burst > 0 && burst < 1) {
      final fade = (1 - burst) * (1 - burst);
      final ringRadius =
          radius * (0.45 + 0.62 * Curves.easeOut.transform(burst));
      canvas.drawCircle(
        center,
        ringRadius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * (1 - burst * 0.6)
          ..color = spark.withValues(alpha: 0.85 * fade),
      );
      final rayPaint = Paint()
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = accent.withValues(alpha: 0.9 * fade);
      const rays = 8;
      for (var i = 0; i < rays; i++) {
        final angle = (i * 2 * math.pi) / rays - math.pi / 2;
        final inner = radius * (0.58 + 0.22 * burst);
        final outer = radius * (0.76 + 0.34 * burst);
        canvas.drawLine(
          Offset(
            center.dx + math.cos(angle) * inner,
            center.dy + math.sin(angle) * inner,
          ),
          Offset(
            center.dx + math.cos(angle) * outer,
            center.dy + math.sin(angle) * outer,
          ),
          rayPaint,
        );
      }
    }

    // Brief locked rattle (0.0..0.24), then pop open (0.24..0.54).
    final rattle = progress < 0.24
        ? math.sin((progress / 0.24) * 3 * math.pi) * 0.14
        : 0.0;
    final openRaw = ((progress - 0.24) / 0.30).clamp(0.0, 1.0);
    final open = Curves.easeOutBack.transform(openRaw);

    canvas
      ..save()
      ..translate(center.dx, center.dy + radius * 0.08)
      ..rotate(rattle);

    final bodyWidth = radius * 0.94;
    final bodyHeight = radius * 0.72;
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(0, bodyHeight * 0.18),
        width: bodyWidth,
        height: bodyHeight,
      ),
      Radius.circular(radius * 0.18),
    );

    // Shackle: lifts and pivots open around its right anchor.
    final shackleRadius = bodyWidth * 0.28;
    final shackleTopY = bodyRect.top;
    final shacklePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.14
      ..strokeCap = StrokeCap.round
      ..color = accent;

    canvas
      ..save()
      ..translate(shackleRadius, shackleTopY - open * radius * 0.18)
      ..rotate(open * 0.38)
      ..translate(-shackleRadius, -shackleTopY);

    final shacklePath = Path()
      ..moveTo(-shackleRadius, shackleTopY + radius * 0.04)
      ..lineTo(-shackleRadius, shackleTopY - shackleRadius * 0.75)
      ..arcToPoint(
        Offset(shackleRadius, shackleTopY - shackleRadius * 0.75),
        radius: Radius.circular(shackleRadius),
      )
      ..lineTo(shackleRadius, shackleTopY + radius * 0.04);
    canvas
      ..drawPath(shacklePath, shacklePaint)
      ..restore();

    // Solid padlock body.
    canvas.drawRRect(bodyRect, Paint()..color = accent);

    // Keyhole cutout.
    final keyholePaint = Paint()..color = onAccent;
    final keyholeCenter = Offset(0, bodyRect.center.dy - bodyHeight * 0.06);
    canvas.drawCircle(keyholeCenter, radius * 0.10, keyholePaint);
    final slotPath = Path()
      ..moveTo(
        keyholeCenter.dx - radius * 0.05,
        keyholeCenter.dy + radius * 0.02,
      )
      ..lineTo(
        keyholeCenter.dx + radius * 0.05,
        keyholeCenter.dy + radius * 0.02,
      )
      ..lineTo(
        keyholeCenter.dx + radius * 0.08,
        keyholeCenter.dy + radius * 0.24,
      )
      ..lineTo(
        keyholeCenter.dx - radius * 0.08,
        keyholeCenter.dy + radius * 0.24,
      )
      ..close();
    canvas
      ..drawPath(slotPath, keyholePaint)
      ..restore();
  }

  @override
  bool shouldRepaint(_UnlockPadlockPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accent != accent ||
      oldDelegate.onAccent != onAccent ||
      oldDelegate.spark != spark;
}
