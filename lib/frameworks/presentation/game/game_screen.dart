import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/common/app_error.dart';
import '../../../adapters/presentation/common/result.dart';
import '../../../adapters/presentation/game/game_screen_state.dart';
import '../../../adapters/presentation/game/game_view_model.dart';
import '../../../adapters/presentation/result/game_result_view.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rendering/hex_board_painter.dart';
import '../../theme/hexa_theme.dart';
import '../variant_hint.dart';
import '../view_model_notifier.dart';
import '../widgets/hexa_app_bar.dart';
import 'game_texts.dart';
import 'hex_board_view.dart';

/// The single game screen for every variant (statement §2: one engine, one
/// set of screens). Everything variant-specific arrives as data in
/// [GameScreenState]; this widget never asks which variant it shows.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.viewModel,
    required this.title,
    required this.onFinished,
    required this.onExit,
    this.levelId,
    this.hint,
  });

  final IGameViewModel viewModel;

  /// Level to start; null for endless variants.
  final String? levelId;

  /// Variant name, for example `HEXA LINES`.
  final String title;
  final VariantHint? hint;
  final void Function(GameResultView result) onFinished;
  final VoidCallback onExit;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  /// Only for changes that no player action causes (the timer).
  late final ViewModelNotifier _notifier;
  late GameScreenState _state;
  bool _finishReported = false;

  @override
  void initState() {
    super.initState();
    _state = widget.viewModel.state;
    _notifier = ViewModelNotifier(widget.viewModel)
      ..addListener(() => _show(widget.viewModel.state));
    _run(widget.viewModel.start(widget.levelId));
  }

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  /// Runs a view model action and shows the state it returns. A failure
  /// (for example a rejected move) leaves the screen as it was.
  Future<void> _run(Future<Result<GameScreenState, AppError>> action) async {
    final result = await action;
    if (!mounted) return;
    if (result case Success(:final value)) _show(value);
  }

  void _show(GameScreenState state) {
    setState(() => _state = state);
    if (!state.finished) {
      _finishReported = false;
      return;
    }
    final result = state.result;
    if (_finishReported || result == null) return;
    _finishReported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onFinished(result);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = widget.viewModel;
    final state = _state;
    return Scaffold(
      appBar: HexaAppBar(
        title: widget.title,
        actions: [
          IconButton(
            tooltip: l10n.gamePause,
            icon: const Icon(Icons.pause_rounded),
            onPressed: state.paused ? null : () => _run(viewModel.pause()),
          ),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            top: false,
            child: _GameBody(
              state: state,
              hint: widget.hint?.call(l10n),
              onGesture: (gesture) => _run(viewModel.play(gesture)),
              onUndo: () => _run(viewModel.undo()),
              onRedo: () => _run(viewModel.redo()),
            ),
          ),
          if (state.paused)
            _PauseMenu(
              onResume: () => _run(viewModel.resume()),
              onRestart: () => _run(viewModel.start(widget.levelId)),
              onExit: widget.onExit,
            ),
        ],
      ),
    );
  }
}

class _GameBody extends StatelessWidget {
  const _GameBody({
    required this.state,
    required this.hint,
    required this.onGesture,
    required this.onUndo,
    required this.onRedo,
  });

  final GameScreenState state;
  final String? hint;
  final void Function(BoardGesture gesture) onGesture;
  final VoidCallback onUndo;
  final VoidCallback onRedo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final message = state.message;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Hud(stats: state.hud),
          SizedBox(
            height: 28,
            child: Center(
              child: Text(
                message == null ? '' : gameMessageText(l10n, message),
                style: TextStyle(
                  color: tokens.accent,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
          Expanded(
            child: HexBoardView(
              board: state.board,
              onTapCell: (q, r) => onGesture(TapCell(q, r)),
              onSwipe: (direction) => onGesture(Swipe(direction)),
            ),
          ),
          const SizedBox(height: 12),
          // No panel when the variant offers nothing to place (Hexa Merge).
          if (state.tray.isNotEmpty)
            _Tray(state: state, onSelect: (i) => onGesture(SelectTrayItem(i))),
          if (hint != null) ...[
            const SizedBox(height: 8),
            Text(
              hint!,
              textAlign: TextAlign.center,
              style: TextStyle(color: tokens.hintText, fontSize: 12),
            ),
          ],
          if (state.showUndo || state.showRedo) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (state.showUndo)
                  TextButton.icon(
                    onPressed: state.canUndo ? onUndo : null,
                    icon: const Icon(Icons.undo_rounded),
                    label: Text(l10n.gameUndo),
                  ),
                if (state.showRedo)
                  TextButton.icon(
                    onPressed: state.canRedo ? onRedo : null,
                    icon: const Icon(Icons.redo_rounded),
                    label: Text(l10n.gameRedo),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  const _Hud({required this.stats});

  final List<HudStat> stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final number = NumberFormat.decimalPattern(l10n.localeName);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final stat in stats)
          Column(
            children: [
              Text(
                hudLabel(l10n, stat.kind),
                style: TextStyle(
                  color: tokens.hudLabel,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                stat.total == null
                    ? number.format(stat.value)
                    : '${stat.value}/${stat.total}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _Tray extends StatelessWidget {
  const _Tray({required this.state, required this.onSelect});

  final GameScreenState state;
  final void Function(int index) onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              trayTitle(l10n, state.trayKind),
              style: TextStyle(
                color: tokens.hudLabel,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var i = 0; i < state.tray.length; i++)
                  _TrayItem(
                    key: ValueKey('tray-$i'),
                    item: state.tray[i],
                    onTap: () => onSelect(i),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TrayItem extends StatelessWidget {
  const _TrayItem({super.key, required this.item, required this.onTap});

  final TrayItemView item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        height: 56,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(tokens.buttonRadius),
          border: Border.all(
            color: item.selected ? tokens.accent : Colors.transparent,
            width: 2,
          ),
        ),
        child: CustomPaint(
          painter: HexBoardPainter(board: item.shape, theme: tokens),
        ),
      ),
    );
  }
}

class _PauseMenu extends StatelessWidget {
  const _PauseMenu({
    required this.onResume,
    required this.onRestart,
    required this.onExit,
  });

  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Positioned.fill(
      child: ColoredBox(
        color: tokens.background.withValues(alpha: 0.92),
        child: Center(
          child: SizedBox(
            width: 240,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.pauseTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: tokens.accent,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: onResume,
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.accent,
                    foregroundColor: tokens.onAccent,
                  ),
                  child: Text(l10n.pauseResume),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: onRestart,
                  child: Text(l10n.pauseRestart),
                ),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: onExit, child: Text(l10n.pauseExit)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
