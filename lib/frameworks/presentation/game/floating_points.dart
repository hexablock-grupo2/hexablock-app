import 'dart:async';
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';

/// The "+N" of a turn: it rises over the board and fades away. It must be a
/// child of a [Stack]. Screen readers do not read it, because the message
/// above the board already says it.
class FloatingPoints extends StatefulWidget {
  const FloatingPoints({
    super.key,
    required this.points,
    required this.at,
    required this.width,
  });

  final int points;

  /// Where it starts.
  final Offset at;

  /// The width of the stack, so it is never cut at the sides.
  final double width;

  @override
  State<FloatingPoints> createState() => _FloatingPointsState();
}

class _FloatingPointsState extends State<FloatingPoints>
    with SingleTickerProviderStateMixin {
  static const Duration _stay = Duration(milliseconds: 1000);

  /// Free room on each side and above, and how far it rises, in pixels.
  static const double _sideRoom = 34;
  static const double _topRoom = 16;
  static const double _rise = 34;

  late final AnimationController _clock;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(
      vsync: this,
      duration: _stay,
      animationBehavior: AnimationBehavior.preserve,
    );
    unawaited(_clock.forward());
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final number = NumberFormat.decimalPattern(
      AppLocalizations.of(context).localeName,
    );
    final text = _OutlinedText('+${number.format(widget.points)}');
    final rise = MediaQuery.disableAnimationsOf(context) ? 0.0 : _rise;
    return AnimatedBuilder(
      animation: _clock,
      child: text,
      builder: (context, child) {
        final p = _clock.value;
        return Positioned(
          left: widget.at.dx.clamp(
            _sideRoom,
            math.max(_sideRoom, widget.width - _sideRoom),
          ),
          top: math.max(_topRoom, widget.at.dy - 10 - rise * p),
          child: FractionalTranslation(
            translation: const Offset(-0.5, -0.5),
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Opacity(
                  opacity: math.min(1, (1 - p) / 0.3),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Text that can be read over any colour: a dark line goes around it.
class _OutlinedText extends StatelessWidget {
  const _OutlinedText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final cues = Theme.of(context).extension<HexaTheme>()!.cues;
    const style = TextStyle(fontSize: 24, fontWeight: FontWeight.w900);
    return Stack(
      children: [
        Text(
          text,
          style: style.copyWith(
            foreground: Paint()
              ..color = cues.pointsEdge
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..strokeJoin = StrokeJoin.round,
          ),
        ),
        Text(text, style: style.copyWith(color: cues.points)),
      ],
    );
  }
}
