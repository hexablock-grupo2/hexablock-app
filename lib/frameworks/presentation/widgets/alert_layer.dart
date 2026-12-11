import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_theme.dart';

/// What an alert card tells: that something went wrong, or good news.
enum AlertKind { warning, information }

/// Shows one small alert card above every screen, under the top bar. It sits
/// above the navigator, so a card survives a change of screen and nothing can
/// cover it. Touches go through it.
class AlertLayer extends StatefulWidget {
  const AlertLayer({super.key, required this.child, this.playSound = _silent});

  static void _silent(String sound) {}

  /// Key of the card, for tests.
  static const Key cardKey = ValueKey('alert-card');

  /// The sound of a warning. Good news is silent.
  static const String warningSound = 'warn';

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

class AlertLayerState extends State<AlertLayer>
    with SingleTickerProviderStateMixin {
  static const Duration _stay = Duration(milliseconds: 3500);
  static const Duration _fadeTime = Duration(milliseconds: 200);
  static const double _maxWidth = 398;
  static const double _margin = 16;
  static const double _gapBelowBar = 8;

  late final AnimationController _fade;
  Timer? _timer;

  /// What the card says; empty while no card is shown.
  String _text = '';
  AlertKind _kind = AlertKind.warning;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(vsync: this, duration: _fadeTime)
      ..addStatusListener((status) {
        if (status == AnimationStatus.dismissed && mounted) {
          setState(() => _text = '');
        }
      });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fade.dispose();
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

  void _hide() {
    unawaited(_fade.reverse());
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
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
