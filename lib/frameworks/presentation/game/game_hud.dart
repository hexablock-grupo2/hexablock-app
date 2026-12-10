import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../l10n/keyed_texts.dart';
import '../../theme/hexa_theme.dart';

/// The values above the board: the score and the moves that every game has,
/// then the values of the variant's panel, then the time when the variant has
/// a stopwatch. Labels come from the keys the variant gives, so a new value
/// needs only a translation.
class GameHud extends StatelessWidget {
  const GameHud({super.key, required this.state, required this.now});

  final GameScreenState state;

  /// The current time, to advance the stopwatch between states.
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final number = NumberFormat.decimalPattern(l10n.localeName);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 20,
      runSpacing: 4,
      children: [
        _HudValue(
          label: keyedText(l10n, 'stat.score'),
          value: number.format(state.score),
        ),
        _HudValue(
          label: keyedText(l10n, 'stat.moves'),
          value: number.format(state.moves),
        ),
        for (final stat in state.panel.stats)
          _HudValue(
            label: keyedText(l10n, stat.key),
            value: switch (stat.total) {
              Present(value: final total) => '${stat.value}/$total',
              Empty() => number.format(stat.value),
            },
          ),
        if (state.playedTime case Present(value: final played))
          _ElapsedTime(
            label: keyedText(l10n, 'stat.time'),
            played: played,
            capturedAt: state.capturedAt,
            running: state.timerRunning,
            now: now,
          ),
      ],
    );
  }
}

class _HudValue extends StatelessWidget {
  const _HudValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: tokens.hudLabel,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

/// The stopwatch: the time played when the state was taken, plus the time
/// since then while the timer runs. The view model has no timer of its own, so
/// this widget ticks once a second.
class _ElapsedTime extends StatefulWidget {
  const _ElapsedTime({
    required this.label,
    required this.played,
    required this.capturedAt,
    required this.running,
    required this.now,
  });

  final String label;
  final Duration played;
  final DateTime capturedAt;
  final bool running;
  final DateTime Function() now;

  @override
  State<_ElapsedTime> createState() => _ElapsedTimeState();
}

class _ElapsedTimeState extends State<_ElapsedTime> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void didUpdateWidget(_ElapsedTime oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _syncTicker() {
    if (widget.running && _ticker == null) {
      _ticker = Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
    } else if (!widget.running) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sinceCapture = widget.running
        ? widget.now().difference(widget.capturedAt)
        : Duration.zero;
    final elapsed = widget.played + sinceCapture;
    return _HudValue(label: widget.label, value: formatElapsed(elapsed));
  }
}

/// [elapsed] as minutes and seconds, such as `3:07`. A negative duration (the
/// clock went back) shows as zero.
String formatElapsed(Duration elapsed) {
  final total = elapsed.isNegative ? Duration.zero : elapsed;
  final minutes = total.inMinutes;
  final seconds = total.inSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}
