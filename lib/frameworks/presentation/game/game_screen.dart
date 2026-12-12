import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/error_texts.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/keyed_texts.dart';
import '../../platform/phone_buzz.dart';
import '../../platform/view_model_notifier.dart';
import '../../rendering/ending_board_painter.dart';
import '../../theme/hexa_theme.dart';
import '../widgets/alert_layer.dart';
import '../widgets/async_states.dart';
import '../widgets/hexa_app_bar.dart';
import '../widgets/observed_builder.dart';
import 'carried_piece.dart';
import 'carried_piece_layer.dart';
import 'end_moment.dart';
import 'game_hud.dart';
import 'game_launch.dart';
import 'game_tray.dart';
import 'hex_board_view.dart';
import 'idle_hint_layer.dart';
import 'pause_menu_screen.dart';
import 'piece_drag.dart';

/// The one game screen, the same for every variant. Everything that belongs to
/// a variant arrives as data in the view model's [GameScreenState]: this
/// widget never asks which variant it shows.
///
/// The game pauses when the app goes to the background or the screen closes.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.viewModel,
    required this.launch,
    required this.onFinished,
    required this.onExit,
    this.playSound = _silent,
    this.onProgressChanged = _noProgressChange,
    this.now = DateTime.now,
  });

  static void _silent(String sound) {}

  static void _noProgressChange(GameId gameId, int score) {}

  /// The sounds of a move that the game would refuse and of picking a piece
  /// up.
  static const String refusedSound = 'rejected';
  static const String pickedSound = 'pick';

  final IGameViewModel viewModel;

  /// Where the game comes from.
  final GameLaunch launch;

  /// Called once when the game ends, with how it ended, after the player saw
  /// the last move.
  final void Function(GameResult result) onFinished;

  /// Called when the player leaves from the pause menu.
  final VoidCallback onExit;

  /// Plays a sound effect by id.
  final void Function(String sound) playSound;

  /// Called when gameplay updates the score or completes the game, so theme
  /// unlocks can be evaluated immediately.
  final void Function(GameId gameId, int score) onProgressChanged;

  /// The current time, for the stopwatch.
  final DateTime Function() now;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late final ViewModelNotifier _notifier;
  late final AppLifecycleListener _lifecycle;

  /// Keeps the board, and the animation on it, when the phone turns.
  final _board = GlobalKey<HexBoardViewState>();

  /// Whether the game was loaded. The first load fills it.
  bool _ready = false;

  /// Why the game could not be loaded, if it could not.
  AppError? _loadError;

  /// What happens between the last move and the result.
  late final EndMoment _end;

  /// The tray item that the player carries over the board.
  late final PieceDrag _drag;

  /// When the idle hint shows.
  late final IdleHintController _hint;

  /// Whether the app was hidden before the game was loaded: it is paused as
  /// soon as it is.
  bool _pauseWhenLoaded = false;

  /// Whether a pause started by the screen is still running. The app can
  /// hide and pause one after the other, and the game is paused only once.
  bool _pausing = false;
  int _lastUnlockCheckScore = 0;
  bool _checkedFinishedUnlock = false;

  IGameViewModel get _game => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _end = EndMoment(vsync: this, onStart: _sayHowItEnded, onOver: _openResult);
    _drag = PieceDrag(
      vsync: this,
      board: _boardSpot,
      onLift: _pickedUp,
      lessMotion: () => MediaQuery.disableAnimationsOf(context),
    );
    _hint = IdleHintController(
      vsync: this,
      hint: _game.idleHint,
      canShow: _hintMayShow,
      unannounced: _hintWaitsForTheBoard,
    )..gameChanged(_game.state.moves);
    _notifier = ViewModelNotifier(_game)
      ..addListener(_watchEnd)
      ..addListener(_watchDrag)
      ..addListener(_watchThemeUnlocks)
      ..addListener(() => _hint.gameChanged(_game.state.moves));
    _lifecycle = AppLifecycleListener(
      onHide: _leaveApp,
      onPause: _pauseIfPlaying,
      onResume: _appResumed,
    );
    _begin();
  }

  /// When the phone turns, the carried piece is held over the board in its
  /// new place.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.sizeOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _drag.refresh();
      }
    });
  }

  @override
  void dispose() {
    // Leaving the screen stops the clock, so the saved play time is right.
    _pauseIfPlaying();
    _lifecycle.dispose();
    _notifier.dispose();
    _hint.dispose();
    _drag.dispose();
    _end.dispose();
    super.dispose();
  }

  bool get _isPlaying => _ready && !_game.state.finished && !_game.state.paused;

  /// Whether the player may play, undo and redo: not while loading, busy,
  /// paused (the board is hidden) or finished.
  bool _canPlay(GameScreenState state) =>
      _ready && !state.busy && !state.paused && !state.finished;

  /// Whether nothing is going on that the idle hint would get in the way of:
  /// the game is loaded and being played, no piece is chosen or carried, and
  /// the board shows no turn.
  bool _hintMayShow() {
    final state = _game.state;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return _ready &&
        _canPlay(state) &&
        !state.selectedTray.isPresent &&
        !_drag.piece.isPresent &&
        !(_board.currentState?.isAnimating ?? false) &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed);
  }

  /// Whether the hint is held back by a turn on the board or a carried piece:
  /// neither tells when it ends.
  bool _hintWaitsForTheBoard() =>
      _drag.piece.isPresent || (_board.currentState?.isAnimating ?? false);

  void _appResumed() {
    _end.appResumed();
    _hint.restart();
  }

  /// The board hears that the app is hidden after this, and then it ends the
  /// animation of the last move.
  void _leaveApp() {
    _end.appHidden();
    _pauseIfPlaying();
  }

  void _pauseIfPlaying() {
    if (!_ready) {
      _pauseWhenLoaded = true;
      return;
    }
    if (_isPlaying && !_pausing) {
      _pausing = true;
      unawaited(_pauseQuietly());
    }
  }

  /// Nobody waits for this pause, so a failure has nobody to tell: the game
  /// simply stays as it was.
  Future<void> _pauseQuietly() async {
    try {
      final _ = await _game.pause();
    } on Object {
      // Nothing to do: see above.
    } finally {
      _pausing = false;
    }
  }

  Future<void> _begin() async {
    setState(() {
      _ready = false;
      _loadError = null;
    });
    final Result<GameScreenState, AppError> answer = switch (widget.launch) {
      StartNewGame(:final level) => await _game.start(level),
      ContinueSavedGame() => await _game.continueGame(),
      ShowRunningGame() => Success(_game.state),
    };
    if (!mounted) {
      return;
    }
    setState(() {
      switch (answer) {
        case Success():
          _ready = true;
        case Failure(:final error):
          _loadError = error;
      }
    });
    if (_ready) {
      _hint.restart();
      _lastUnlockCheckScore = 0;
      _checkedFinishedUnlock = false;
      _watchThemeUnlocks();
    }
    if (_ready && _game.state.finished) {
      _end.openedFinished();
    }
    if (_ready && _pauseWhenLoaded) {
      _pauseWhenLoaded = false;
      _pauseIfPlaying();
    }
  }

  void _watchThemeUnlocks() {
    final state = _game.state;
    if (!_ready || state.busy) {
      return;
    }
    if (state.moves == 0 && state.score == 0 && !state.finished) {
      _lastUnlockCheckScore = 0;
      _checkedFinishedUnlock = false;
      return;
    }
    final scoreIncreased = state.score > _lastUnlockCheckScore;
    final finishedNow = state.finished && !_checkedFinishedUnlock;
    if (!scoreIncreased && !finishedNow) {
      return;
    }
    if (scoreIncreased) {
      _lastUnlockCheckScore = state.score;
    }
    if (finishedNow) {
      _checkedFinishedUnlock = true;
    }
    widget.onProgressChanged(state.gameId, state.score);
  }

  void _watchEnd() {
    final state = _game.state;
    if (!state.finished) {
      _end.reset();
    } else if (_ready) {
      _end.gameEnded(turnShows: state.animation.isPresent);
    }
  }

  bool get _won => _game.state.outcome == GameOutcome.victory;

  void _sayHowItEnded() {
    widget.playSound(_won ? EndMoment.winSound : EndMoment.loseSound);
    unawaited(buzzPhone(_won ? Buzz.medium : Buzz.heavy));
  }

  /// Opens the result in the next frame: the screen may be building now.
  void _openResult() {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        if (_game.state.result case Present(value: final result)) {
          widget.onFinished(result);
        }
      })
      ..ensureVisualUpdate();
  }

  /// Shows why a request failed, unless the player did nothing wrong: a
  /// gesture that is not a move and a request made while another runs are
  /// ignored.
  void _showFailure(AppError error) {
    final ignored =
        error == PresentationErrors.gestureIgnored ||
        error == PresentationErrors.busy;
    if (ignored || !mounted) {
      return;
    }
    _showText(_reasonOf(error));
  }

  String _reasonOf(AppError error) {
    final l10n = AppLocalizations.of(context);
    return errorTextOrNull(l10n, error) ?? l10n.gameMoveRejected;
  }

  void _showText(String text) {
    AlertLayer.of(context).show(text);
  }

  /// Plays a gesture of the player.
  Future<void> _play(BoardGesture gesture) =>
      _playIfAllowed(gesture, _game.state.allowed.answerTo(gesture));

  /// Plays [gesture] unless the game already said no.
  Future<void> _playIfAllowed(
    BoardGesture gesture,
    GestureAnswer answer,
  ) async {
    _board.currentState?.finishTurn();
    if (answer == GestureAnswer.refused) {
      widget.playSound(GameScreen.refusedSound);
      _showRefusal(gesture, AppLocalizations.of(context).gameMoveRejected);
    } else {
      await _run(
        _game.play(gesture),
        onRefused: (why) => _showRefusal(gesture, why),
      );
    }
  }

  /// The tray item [index] was let go over the game.
  Future<void> _drop(int index) async {
    if (_drag.piece case Present(value: final piece) when _drag.holds(index)) {
      if (_canPlay(_game.state)) {
        _drag.wait();
        await _playIfAllowed(piece.landing.gesture, piece.landing.answer);
        _drag.answered();
      } else {
        _drag.clear();
      }
    }
  }

  void _pickedUp() {
    widget.playSound(GameScreen.pickedSound);
    unawaited(buzzPhone(Buzz.light));
  }

  /// The carried piece goes away when the tray or the game no longer has it.
  void _watchDrag() {
    if (_drag.piece case Present(value: final piece)) {
      final state = _game.state;
      final items = state.panel.tray.items;
      final isThere =
          piece.index < items.length && items[piece.index].shape == piece.shape;
      if (isThere && !state.paused && !state.finished) {
        _drag.refresh();
      } else {
        _drag.clear();
      }
    }
  }

  Optional<BoardSpot> _boardSpot() =>
      switch (_board.currentState?.layoutOnScreen) {
        Present(value: final layout) => Optional.of(
          BoardSpot(
            board: _game.state.board,
            layout: layout,
            allowed: _game.state.allowed,
            screenHeight: MediaQuery.sizeOf(context).height,
          ),
        ),
        _ => const Optional.empty(),
      };

  /// Tells that a [gesture] was refused, without a card: the board or the
  /// tray shows it, the phone buzzes and a screen reader says [why]. When the
  /// game itself refused, the sound was already heard.
  void _showRefusal(BoardGesture gesture, String why) {
    switch (gesture) {
      case Swipe():
        _board.currentState?.nudge(gesture);
      case PlaceTrayItem():
        _drag.goBack();
      case TapCell():
        if (_game.state.selectedTray case Present(value: final index)) {
          _drag.shake(index);
        }
      case RotateTrayItem():
        break;
    }
    unawaited(buzzPhone(Buzz.medium));
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        why,
        Directionality.of(context),
      ),
    );
  }

  /// Shows why [action] fails, if it does. When the rules refuse it, that is
  /// told with [onRefused] instead, if given.
  Future<void> _run(
    Future<Result<GameScreenState, AppError>> action, {
    void Function(String why)? onRefused,
  }) async {
    try {
      if (await action case Failure(:final error)) {
        if (mounted && onRefused != null && error.isRefusal) {
          onRefused(_reasonOf(error));
        } else {
          _showFailure(error);
        }
      }
    } on Object {
      // The game threw instead of answering: tell the player, do not crash.
      if (mounted) {
        _showText(AppLocalizations.of(context).errorGeneric);
      }
    }
  }

  void _playCue(SoundCue cue) {
    widget.playSound(cue.sound);
    unawaited(buzzPhone(cue.buzz));
  }

  void _restart() => _run(_game.start(_game.state.levelId));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IdleHintLayer(
      controller: _hint,
      child: ObservedBuilder(
        viewModel: _game,
        builder: (context) {
          final state = _game.state;
          return Stack(
            fit: StackFit.expand,
            children: [
              Scaffold(
                appBar: _bar(l10n, state),
                body: _body(context, l10n, state),
              ),
              CarriedPieceLayer(drag: _drag),
            ],
          );
        },
      ),
    );
  }

  HexaAppBar _bar(AppLocalizations l10n, GameScreenState state) => HexaAppBar(
    title: variantTitle(l10n, state.gameId),
    actions: [
      if (state.showUndo)
        _BarButton(
          tooltip: l10n.gameUndo,
          icon: Icons.undo_rounded,
          onPressed: _canPlay(state) && state.canUndo
              ? () => _run(_game.undo())
              : null,
        ),
      if (state.showRedo)
        _BarButton(
          tooltip: l10n.gameRedo,
          icon: Icons.redo_rounded,
          onPressed: _canPlay(state) && state.canRedo
              ? () => _run(_game.redo())
              : null,
        ),
      _BarButton(
        tooltip: l10n.gamePause,
        icon: Icons.pause_rounded,
        onPressed: _isPlaying ? () => _run(_game.pause()) : null,
      ),
    ],
  );

  /// A saved game that is damaged or gone gives the same answer again, so
  /// there is nothing to retry.
  bool _canRetry(AppError error) {
    final saved = widget.launch is ContinueSavedGame;
    final hopeless =
        error.code == AdapterErrors.unreadableData.code ||
        error.code == const AppError.noActiveGame().code;
    return !(saved && hopeless);
  }

  Widget _body(BuildContext context, AppLocalizations l10n, GameScreenState s) {
    if (_loadError case final error?) {
      return ErrorView(
        message: errorTextOrNull(l10n, error) ?? l10n.gameLoadError,
        onRetry: _canRetry(error) ? _begin : null,
      );
    }
    if (!_ready) {
      return const LoadingView();
    }
    return Stack(
      children: [
        DragTarget<int>(
          onAcceptWithDetails: (details) => _drop(details.data),
          builder: (context, _, _) => SafeArea(
            top: false,
            child: _GameBody(
              state: s,
              boardKey: _board,
              drag: _drag,
              now: widget.now,
              onCue: _playCue,
              onTurnShown: _end.turnShown,
              ending: s.finished
                  ? Optional.of(BoardEnding(won: _won, time: _end.time))
                  : const Optional.empty(),
              onGesture: _play,
              onSelect: _game.selectTrayItem,
            ),
          ),
        ),
        if (s.finished)
          Positioned.fill(
            child: EndMomentLayer(moment: _end, won: _won),
          ),
        if (s.paused && !s.finished)
          Positioned.fill(
            child: PauseMenuScreen(
              hint: variantHint(l10n, s.gameId),
              onResume: () => _run(_game.resume()),
              onRestart: _restart,
              onExit: widget.onExit,
            ),
          ),
      ],
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    icon: Icon(icon),
    style: IconButton.styleFrom(minimumSize: const Size.square(48)),
    onPressed: onPressed,
  );
}

class _GameBody extends StatelessWidget {
  const _GameBody({
    required this.state,
    required this.boardKey,
    required this.drag,
    required this.now,
    required this.onCue,
    required this.onTurnShown,
    required this.ending,
    required this.onGesture,
    required this.onSelect,
  });

  /// In portrait, the most of the height that the values above the board and
  /// the tray may take (each scrolls when it needs more), so the board always
  /// keeps the rest.
  static const double _topShare = 0.28;
  static const double _trayShare = 0.32;

  /// In landscape, the share of the width taken by the side panel, and its
  /// limits.
  static const double _panelShare = 0.4;
  static const double _panelMin = 220;
  static const double _panelMax = 340;

  final GameScreenState state;
  final GlobalKey boardKey;
  final PieceDrag drag;
  final DateTime Function() now;
  final void Function(SoundCue cue) onCue;
  final VoidCallback onTurnShown;
  final Optional<BoardEnding> ending;
  final void Function(BoardGesture gesture) onGesture;
  final void Function(Optional<int> index) onSelect;

  bool get _acting => !state.busy && !state.paused && !state.finished;

  /// Whether the points of the last turn appear over the board.
  bool get _pointsOnBoard => switch (state.animation) {
    Present(value: final turn) => turn.pointsAt.isPresent,
    Empty() => false,
  };

  Widget _board() => HexBoardView(
    key: boardKey,
    board: state.board,
    drag: drag,
    animation: state.animation,
    points: state.scoreGained,
    onCue: onCue,
    onTurnShown: onTurnShown,
    ending: ending,
    enabled: _acting,
    onGesture: onGesture,
  );

  Widget _values(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameHud(state: state, now: now),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 28),
          child: Center(
            child: Semantics(
              liveRegion: true,
              // Points that float over the board are only read aloud here.
              child: Opacity(
                opacity: _pointsOnBoard ? 0 : 1,
                alwaysIncludeSemantics: true,
                child: Text(
                  switch (state.message) {
                    Present(value: final message) => keyedText(
                      l10n,
                      message.key,
                      args: message.args,
                    ),
                    Empty() => '',
                  },
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: tokens.accentText,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _tray(Axis direction, {required bool scrolls}) => GameTray(
    tray: state.panel.tray,
    drag: drag,
    enabled: _acting,
    direction: direction,
    scrolls: scrolls,
    onSelect: onSelect,
    onRotate: (index, {required clockwise}) =>
        onGesture(RotateTrayItem(index, clockwise: clockwise)),
  );

  bool get _hasTray => state.panel.tray.items.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: LayoutBuilder(
        builder: (context, constraints) =>
            constraints.maxWidth > constraints.maxHeight
            ? _landscape(context, constraints)
            : _portrait(context, constraints),
      ),
    );
  }

  /// Values on top, the board in the middle, the tray below.
  Widget _portrait(BuildContext context, BoxConstraints constraints) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: constraints.maxHeight * _topShare,
          ),
          child: SingleChildScrollView(child: _values(context)),
        ),
        Expanded(child: _board()),
        if (_hasTray) ...[
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: constraints.maxHeight * _trayShare,
            ),
            child: _ScrollWatcher(
              builder: ({required scrolls}) => SingleChildScrollView(
                child: _tray(Axis.horizontal, scrolls: scrolls),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// The board on the left, using the whole height, and the values and the
  /// tray in a panel on the right that scrolls.
  Widget _landscape(BuildContext context, BoxConstraints constraints) {
    final panelWidth = (constraints.maxWidth * _panelShare).clamp(
      _panelMin,
      _panelMax,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _board()),
        const SizedBox(width: 12),
        SizedBox(
          width: panelWidth,
          child: _ScrollWatcher(
            builder: ({required scrolls}) => SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _values(context),
                  if (_hasTray) ...[
                    const SizedBox(height: 8),
                    _tray(Axis.vertical, scrolls: scrolls),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Builds something that needs to know whether it has anything to scroll.
class _ScrollWatcher extends StatefulWidget {
  const _ScrollWatcher({required this.builder});

  final Widget Function({required bool scrolls}) builder;

  @override
  State<_ScrollWatcher> createState() => _ScrollWatcherState();
}

class _ScrollWatcherState extends State<_ScrollWatcher> {
  /// The ways it scrolls.
  final Set<Axis> _axes = {};

  bool _look(ScrollMetricsNotification notification) {
    final metrics = notification.metrics;
    final scrolls = metrics.maxScrollExtent > 0;
    if (scrolls != _axes.contains(metrics.axis)) {
      setState(
        () => scrolls ? _axes.add(metrics.axis) : _axes.remove(metrics.axis),
      );
    }
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: _look,
        child: widget.builder(scrolls: _axes.isNotEmpty),
      );
}
