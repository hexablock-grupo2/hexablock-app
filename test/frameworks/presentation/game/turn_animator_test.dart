import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/presentation/game/floating_points.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_launch.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_screen.dart';
import 'package:hexablock_app/frameworks/presentation/game/turn_animator.dart';
import 'package:hexablock_app/frameworks/rendering/animated_board_painter.dart';
import 'package:hexablock_app/frameworks/rendering/hex_board_painter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/board_tap.dart';
import '../../../support/game_fakes.dart';
import '../../../support/pump_screen.dart';

const _old = threeCells;
const _newCells = [
  CellView(q: 0, r: 0),
  CellView(q: 1, r: 0, color: Optional.of('red')),
  CellView(q: 0, r: 1),
];
const _new = BoardView(_newCells);

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

/// A turn of 400 ms that takes the red piece from one cell to the next one,
/// with a sound at 50, 200 and 350.
Optional<TurnAnimation> _turn() => Optional.of(
  TurnAnimation(
    length: _ms(400),
    looks: [
      LookChange(at: Duration.zero, look: const CellView(q: 0, r: 0)),
      LookChange(
        at: _ms(300),
        look: const CellView(q: 1, r: 0, color: Optional.of('red')),
      ),
    ],
    flights: [
      Flight(
        look: const CellView(q: 0, r: 0, color: Optional.of('red')),
        toQ: 1,
        toR: 0,
        path: FlightPath.hop,
        start: Duration.zero,
        length: _ms(300),
      ),
    ],
    cues: [
      SoundCue(at: _ms(350), sound: 'complete', buzz: Buzz.heavy),
      SoundCue(at: _ms(50), sound: 'place', buzz: Buzz.light),
      SoundCue(at: _ms(200), sound: 'step-1'),
    ],
    pointsAt: Optional.of(PointsSpot(at: _ms(300), q: 1, r: 0)),
  ),
);

// Never const: each turn is a different object, as in the game.
Optional<TurnAnimation> _nothing() =>
    // ignore: prefer_const_constructors
    Optional.of(TurnAnimation.none);

/// The painter of the board on screen.
CustomPainter _painter(WidgetTester tester) => tester
    .widget<CustomPaint>(
      find
          .descendant(
            of: find.byType(TurnAnimator),
            matching: find.byType(CustomPaint),
          )
          .first,
    )
    .painter!;

/// The board at rest on screen.
BoardView _boardAtRest(WidgetTester tester) =>
    (_painter(tester) as HexBoardPainter).board;

bool _isPlaying(WidgetTester tester) =>
    _painter(tester) is AnimatedBoardPainter;

/// A [TurnAnimator] on screen, and what it told.
class _Stage {
  _Stage(this.tester);

  final WidgetTester tester;

  /// The new object makes every value different, so an equal turn is told too.
  final _shown = ValueNotifier((
    _old,
    const Optional<TurnAnimation>.empty(),
    Object(),
  ));
  final _animator = GlobalKey<TurnAnimatorState>();
  final List<String> heard = [];
  int ends = 0;
  int points = 12;

  Future<void> open([
    Optional<TurnAnimation> first = const Optional.empty(),
  ]) async {
    _shown.value = (_old, first, Object());
    await pumpScreen(
      tester,
      Scaffold(
        body: Center(
          child: SizedBox(
            width: 200,
            height: 200,
            child: ValueListenableBuilder(
              valueListenable: _shown,
              builder: (context, shown, _) => TurnAnimator(
                key: _animator,
                board: shown.$1,
                size: const Size(200, 200),
                animation: shown.$2,
                points: points,
                onCue: (cue) => heard.add(cue.sound),
                onEnd: () => ends++,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Shows [board] after [turn], for [ms].
  Future<void> show(
    BoardView board,
    Optional<TurnAnimation> turn, {
    int ms = 0,
  }) async {
    _shown.value = (board, turn, Object());
    await tester.pump();
    await tester.pump(_ms(ms));
  }

  void finish() => _animator.currentState!.finish();
}

void main() {
  group('the board', () {
    testWidgets('should_start_from_the_board_before_when_a_turn_is_played', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();

      // Act
      await stage.show(_new, _turn(), ms: 100);

      // Assert
      final painter = _painter(tester) as AnimatedBoardPainter;
      expect(painter.before, _old);
      expect(painter.after, _new);
      expect(painter.time.value, _ms(100));
    });

    testWidgets('should_show_the_real_board_when_the_animation_ends', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();

      // Act
      await stage.show(_new, _turn(), ms: 401);
      await tester.pump();

      // Assert
      expect(_boardAtRest(tester), _new);
      expect(stage.ends, 1);
    });

    testWidgets('should_end_when_settled', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();

      // Act
      await stage.show(_new, _turn());
      await tester.pumpAndSettle();

      // Assert
      expect(_boardAtRest(tester), _new);
      expect(stage.ends, 1);
    });

    testWidgets('should_show_the_real_board_when_it_is_finished_midway', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.show(_new, _turn(), ms: 100);

      // Act
      stage.finish();
      await tester.pump();
      await tester.pump(_ms(1000));

      // Assert
      expect(_boardAtRest(tester), _new);
      expect(stage.heard, ['place']);
      expect(stage.ends, 1);
    });

    testWidgets('should_play_the_new_turn_when_one_comes_midway', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.show(_new, _turn(), ms: 100);

      // Act
      await stage.show(_old, _turn(), ms: 20);

      // Assert
      final painter = _painter(tester) as AnimatedBoardPainter;
      expect(painter.before, _new);
      expect(painter.after, _old);
      expect(painter.time.value, _ms(20));
      await tester.pumpAndSettle();
      expect(stage.heard, ['place', 'place', 'step-1', 'complete']);
    });

    testWidgets('should_not_play_it_when_the_screen_opens', (tester) async {
      // Arrange
      final stage = _Stage(tester);

      // Act
      await stage.open(_turn());

      // Assert
      expect(_boardAtRest(tester), _old);
      expect(stage.heard, isEmpty);
    });

    testWidgets('should_play_it_once_when_the_state_is_repeated', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      final turn = _turn();
      await stage.show(_new, turn, ms: 100);

      // Act
      await stage.show(const BoardView([..._newCells]), turn);
      await tester.pumpAndSettle();

      // Assert
      expect(stage.heard, ['place', 'step-1', 'complete']);
      expect(stage.ends, 1);
    });

    testWidgets('should_play_it_again_when_the_same_turn_is_played_again', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.show(_new, _turn());
      await tester.pumpAndSettle();

      // Act
      await stage.show(_new, _turn());
      await tester.pumpAndSettle();

      // Assert
      expect(stage.heard, hasLength(6));
      expect(stage.ends, 2);
    });

    testWidgets('should_jump_when_the_next_state_has_no_animation', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.show(_new, _turn(), ms: 320);

      // Act
      await stage.show(_old, const Optional.empty(), ms: 1000);

      // Assert
      expect(_boardAtRest(tester), _old);
      expect(stage.heard, ['place', 'step-1']);
      expect(find.byType(FloatingPoints), findsNothing);
    });

    testWidgets('should_end_at_once_when_the_animation_has_no_length', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();

      // Act
      await stage.show(_new, _nothing());
      final first = stage.ends;
      await stage.show(_old, _nothing());
      await tester.pumpAndSettle();

      // Assert
      expect(first, 1);
      expect(stage.ends, 2);
      expect(_boardAtRest(tester), _old);
      expect(tester.takeException(), isNull);
    });

    testWidgets('should_not_crash_when_the_screen_closes_midway', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.show(_new, _turn(), ms: 320);

      // Act
      await tester.pumpWidget(const SizedBox());
      await tester.pump(_ms(1000));

      // Assert
      expect(tester.takeException(), isNull);
      expect(stage.heard, ['place', 'step-1']);
    });

    testWidgets('should_drop_the_remaining_sounds_when_the_app_is_hidden', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.show(_new, _turn(), ms: 100);

      // Act
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump(const Duration(seconds: 10));
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      // Assert
      expect(_boardAtRest(tester), _new);
      expect(stage.heard, ['place']);
      expect(stage.ends, 1);
    });
  });

  group('sounds', () {
    testWidgets('should_fire_every_cue_in_order_when_it_plays', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();

      // Act
      final heard = <int>[];
      await stage.show(_new, _turn());
      for (var i = 0; i < 4; i++) {
        heard.add(stage.heard.length);
        await tester.pump(_ms(100));
      }

      // Assert
      expect(heard, [0, 1, 2, 2]);
      expect(stage.heard, ['place', 'step-1', 'complete']);
    });

    testWidgets('should_keep_their_rhythm_when_animations_are_removed', (
      tester,
    ) async {
      // Arrange
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final stage = _Stage(tester);
      await stage.open();

      // Act
      await stage.show(_new, _turn(), ms: 100);

      // Assert
      final painter = _painter(tester) as AnimatedBoardPainter;
      expect(painter.lessMotion, isTrue);
      expect(stage.heard, ['place']);
      await tester.pumpAndSettle();
      expect(stage.heard, ['place', 'step-1', 'complete']);
      expect(find.text('+12'), findsWidgets);
    });
  });

  group('points', () {
    testWidgets('should_float_over_their_cell_when_they_are_due', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();

      // Act
      await stage.show(_new, _turn(), ms: 290);
      final early = find.byType(FloatingPoints).evaluate().length;
      await tester.pump(_ms(20));
      await tester.pump();

      // Assert
      final board = tester.getRect(find.byType(TurnAnimator));
      final layout = HexBoardPainter.layoutFor(_new, board.size);
      final cell = board.topLeft + layout.centerOf(1, 0);
      final text = tester.getCenter(find.text('+12').last);
      expect(early, 0);
      expect(text.dx, closeTo(cell.dx, 1));
      expect(text.dy, closeTo(cell.dy - 10, 3));
      await tester.pumpAndSettle();
    });

    testWidgets('should_go_on_floating_when_the_player_moves', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.show(_new, _turn(), ms: 320);
      await tester.pump();

      // Act
      await stage.show(_old, _nothing(), ms: 100);

      // Assert
      expect(find.byType(FloatingPoints), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('should_not_float_when_the_turn_won_none', (tester) async {
      // Arrange
      final stage = _Stage(tester)..points = 0;
      await stage.open();

      // Act
      await stage.show(_new, _turn(), ms: 320);
      await tester.pump();

      // Assert
      expect(find.byType(FloatingPoints), findsNothing);
      await tester.pumpAndSettle();
    });
  });

  group('on the game screen', () {
    late FakeGameViewModel game;
    late List<String> heard;

    Future<void> open(WidgetTester tester, {Size size = smallPhone}) async {
      game = FakeGameViewModel(
        buildState(board: _old, showUndo: true, canUndo: true),
      );
      heard = [];
      await pumpScreen(
        tester,
        GameScreen(
          viewModel: game,
          launch: const ShowRunningGame(),
          onFinished: (_) {},
          onExit: () {},
          playSound: heard.add,
        ),
        size: size,
      );
    }

    /// The game after a turn that won 12 points, 100 ms later.
    Future<void> play(WidgetTester tester, {int ms = 100}) async {
      game.emit(
        buildState(
          board: _new,
          animation: _turn(),
          score: 12,
          scoreGained: 12,
          showUndo: true,
          canUndo: true,
          message: const Optional.of(
            GameMessageView('message.pointsGained', args: {'points': 12}),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(_ms(ms));
    }

    testWidgets('should_finish_at_once_when_the_player_moves', (tester) async {
      // Arrange
      await open(tester);
      await play(tester);

      // Act
      await tapBoardCell(tester, 0, 1);
      await tester.pump(_ms(1000));

      // Assert
      expect(game.played, [isA<TapCell>()]);
      expect(_boardAtRest(tester), _new);
      expect(heard, ['place']);
    });

    testWidgets('should_show_the_undone_board_when_undo_is_pressed_midway', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await play(tester);

      // Act
      await tester.tap(find.byTooltip('Undo'));
      game.emit(buildState(board: _old, showUndo: true));
      await tester.pump();
      await tester.pump(_ms(1000));

      // Assert
      expect(game.undone, 1);
      expect(_boardAtRest(tester), _old);
      expect(heard, ['place']);
    });

    testWidgets('should_keep_playing_when_the_phone_turns', (tester) async {
      // Arrange
      await open(tester);
      await play(tester);

      // Act
      setScreenSize(tester, smallPhone.flipped);
      await tester.pump();
      final playing = _isPlaying(tester);
      await tester.pumpAndSettle();

      // Assert
      expect(playing, isTrue);
      expect(heard, ['place', 'step-1', 'complete']);
      expect(_boardAtRest(tester), _new);
    });

    testWidgets('should_buzz_as_the_turn_says_when_a_sound_is_due', (
      tester,
    ) async {
      // Arrange
      final buzzes = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            buzzes.add(call.arguments);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await open(tester);

      // Act
      await play(tester);
      await tester.pumpAndSettle();

      // Assert
      expect(buzzes, [
        'HapticFeedbackType.lightImpact',
        'HapticFeedbackType.heavyImpact',
      ]);
    });

    testWidgets(
      'should_only_read_the_points_aloud_when_they_are_on_the_board',
      (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();
        await open(tester);

        // Act
        await play(tester, ms: 320);
        await tester.pump();

        // Assert
        final message = find.textContaining('+12 ');
        final seen = tester.widget<Opacity>(
          find.ancestor(of: message, matching: find.byType(Opacity)).first,
        );
        expect(seen.opacity, 0);
        expect(
          tester.getSemantics(message).getSemanticsData().label,
          contains('12'),
        );
        expect(find.byType(FloatingPoints), findsOneWidget);
        expect(find.bySemanticsLabel('+12'), findsNothing);
        await tester.pumpAndSettle();
        semantics.dispose();
      },
    );
  });
}
