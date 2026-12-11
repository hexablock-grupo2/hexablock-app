import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_launch.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_screen.dart';
import 'package:hexablock_app/frameworks/presentation/game/turn_animator.dart';
import 'package:hexablock_app/frameworks/rendering/confetti_painter.dart';
import 'package:hexablock_app/frameworks/rendering/ending_board_painter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/game_fakes.dart';
import '../../../support/pump_screen.dart';

const Offset _middle = Offset(180, 320);

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

final _result = buildResult();

/// A turn of 400 ms with a sound at 100.
Optional<TurnAnimation> _turn() => Optional.of(
  TurnAnimation(
    length: _ms(400),
    cues: [SoundCue(at: _ms(100), sound: 'place')],
  ),
);

GameScreenState _ended({
  GameOutcome outcome = GameOutcome.victory,
  Optional<TurnAnimation> animation = const Optional.empty(),
}) => buildState(
  outcome: outcome,
  result: Optional.of(_result),
  animation: animation,
);

/// A [GameScreen] with a game that goes on, and what it did.
class _Stage {
  _Stage(this.tester);

  final WidgetTester tester;
  final List<GameResult> results = [];
  final List<String> heard = [];
  late FakeGameViewModel game;

  Future<void> open([GameScreenState? state]) async {
    game = FakeGameViewModel(state ?? buildState());
    await pumpScreen(
      tester,
      GameScreen(
        viewModel: game,
        launch: const ShowRunningGame(),
        onFinished: results.add,
        onExit: () {},
        playSound: heard.add,
      ),
    );
  }

  /// Ends the game, [ms] ago.
  Future<void> end(GameScreenState state, {int ms = 0}) async {
    game.emit(state);
    await tester.pump();
    await tester.pump(_ms(ms));
  }

  /// Goes into the moment after the last move, [ms] after it started.
  Future<void> openMoment({
    GameOutcome outcome = GameOutcome.victory,
    int ms = 500,
  }) => end(_ended(outcome: outcome), ms: ms);

  bool get showsConfetti => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .any((paint) => paint.painter is ConfettiPainter);

  CustomPainter get boardPainter => tester
      .widget<CustomPaint>(
        find
            .descendant(
              of: find.byType(TurnAnimator),
              matching: find.byType(CustomPaint),
            )
            .first,
      )
      .painter!;
}

void main() {
  group('the last move', () {
    testWidgets(
      'should_show_the_last_move_before_the_result_when_the_game_ends',
      (tester) async {
        // Arrange
        final stage = _Stage(tester);
        await stage.open();

        // Act
        await stage.end(_ended(animation: _turn()), ms: 390);
        final duringTheTurn = [...stage.heard];
        await tester.pump(_ms(20));
        final afterTheTurn = [...stage.heard];
        await tester.pump(_ms(1400));
        final beforeTheResult = stage.results.length;
        await tester.pumpAndSettle();

        // Assert
        expect(duringTheTurn, ['place']);
        expect(afterTheTurn, ['place', 'win']);
        expect(beforeTheResult, 0);
        expect(stage.results, [_result]);
      },
    );

    testWidgets('should_not_be_skipped_when_tapped', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.end(_ended(animation: _turn()), ms: 200);

      // Act
      await tester.tapAt(_middle);
      await tester.pump(_ms(100));

      // Assert
      expect(stage.heard, ['place']);
      expect(stage.results, isEmpty);
      await tester.pumpAndSettle();
    });

    testWidgets('should_report_once_when_the_phone_turns', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.end(_ended(animation: _turn()), ms: 200);

      // Act
      setScreenSize(tester, smallPhone.flipped);
      await tester.pumpAndSettle();

      // Assert
      expect(stage.heard, ['place', 'win']);
      expect(stage.results, [_result]);
    });

    testWidgets('should_report_once_when_the_app_is_hidden', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.end(_ended(animation: _turn()), ms: 200);

      // Act
      await _hideAndShow(tester);
      await tester.pumpAndSettle();

      // Assert
      expect(stage.heard, ['place', 'win']);
      expect(stage.results, [_result]);
    });

    testWidgets('should_wait_for_the_player_when_the_app_is_hidden', (
      tester,
    ) async {
      // Arrange
      final buzzes = _recordBuzzes(tester);
      final stage = _Stage(tester);
      await stage.open();
      await stage.end(_ended(animation: _turn()), ms: 200);
      buzzes.clear();

      // Act
      await _hide(tester);
      final heardHidden = [...stage.heard];
      final buzzedHidden = [...buzzes];
      _show(tester);
      await tester.pump();
      await tester.pump(_ms(1400));

      // Assert
      expect(heardHidden, ['place']);
      expect(buzzedHidden, isEmpty);
      expect(stage.heard, ['place', 'win']);
      expect(stage.showsConfetti, isTrue);
      expect(stage.results, isEmpty);
      await tester.pumpAndSettle();
      expect(stage.results, [_result]);
    });

    testWidgets('should_wait_for_the_player_when_the_game_ends_while_hidden', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await _hide(tester);

      // Act
      stage.game.emit(_ended());
      await tester.pump(_ms(1600));
      final heardHidden = [...stage.heard];
      _show(tester);
      await tester.pumpAndSettle();

      // Assert
      expect(heardHidden, isEmpty);
      expect(stage.heard, ['win']);
      expect(stage.results, [_result]);
    });

    testWidgets('should_report_when_the_final_move_has_no_events', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      // The turn before was seen; saving the final one failed and its retry
      // has nothing to show.
      await stage.end(buildState(animation: _turn()));
      await tester.pumpAndSettle();

      // Act
      await stage.end(_ended(outcome: GameOutcome.defeat), ms: 1400);
      final beforeTheResult = stage.results.length;
      await tester.pumpAndSettle();

      // Assert
      expect(beforeTheResult, 0);
      expect(stage.heard, ['place', 'lose']);
      expect(stage.results, [_result]);
    });
  });

  group('the moment', () {
    for (final (outcome, sound, buzz) in [
      (GameOutcome.victory, 'win', 'HapticFeedbackType.mediumImpact'),
      (GameOutcome.defeat, 'lose', 'HapticFeedbackType.heavyImpact'),
    ]) {
      testWidgets(
        'should_play_only_the_end_sound_when_it_is_a_${outcome.name}',
        (tester) async {
          // Arrange
          final buzzes = _recordBuzzes(tester);
          final stage = _Stage(tester);
          await stage.open();

          // Act
          await stage.openMoment(outcome: outcome);
          await tester.pumpAndSettle();

          // Assert
          expect(stage.heard, [sound]);
          expect(buzzes, [buzz]);
        },
      );
    }

    testWidgets('should_show_the_board_and_confetti_when_the_game_is_won', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();

      // Act
      await stage.openMoment();

      // Assert
      final painter = stage.boardPainter as EndingBoardPainter;
      expect(painter.ending.won, isTrue);
      expect(painter.ending.time.value, _ms(500));
      expect(stage.showsConfetti, isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets('should_show_no_confetti_when_the_game_is_lost', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();

      // Act
      await stage.openMoment(outcome: GameOutcome.defeat);

      // Assert
      final painter = stage.boardPainter as EndingBoardPainter;
      expect(painter.ending.won, isFalse);
      expect(stage.showsConfetti, isFalse);
      await tester.pumpAndSettle();
    });

    testWidgets(
      'should_take_as_long_but_not_move_when_animations_are_removed',
      (tester) async {
        // Arrange
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final stage = _Stage(tester);
        await stage.open();

        // Act
        await stage.openMoment(ms: 1400);

        // Assert
        expect((stage.boardPainter as EndingBoardPainter).lessMotion, isTrue);
        expect(stage.showsConfetti, isFalse);
        expect(stage.results, isEmpty);
        await tester.pumpAndSettle();
        expect(stage.results, [_result]);
      },
    );

    testWidgets('should_open_the_result_at_once_when_tapped', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.openMoment(ms: 100);

      // Act
      await tester.tapAt(_middle);
      await tester.pump();

      // Assert
      expect(stage.results, [_result]);
    });

    testWidgets('should_report_once_when_tapped_twice', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.openMoment(ms: 100);

      // Act
      await tester.tapAt(_middle);
      await tester.tapAt(_middle);
      await tester.pump();
      await tester.tapAt(_middle);
      await tester.pumpAndSettle();

      // Assert
      expect(stage.results, [_result]);
    });

    testWidgets('should_not_play_a_move_when_the_board_is_tapped', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.openMoment(ms: 100);

      // Act
      await tester.tapAt(_middle);
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.played, isEmpty);
    });

    testWidgets('should_report_once_when_the_app_is_hidden', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.openMoment();

      // Act
      await _hideAndShow(tester);
      await tester.pumpAndSettle();

      // Assert
      expect(stage.heard, ['win']);
      expect(stage.results, [_result]);
      expect(stage.game.paused, 0);
    });

    testWidgets('should_report_once_when_the_state_is_repeated', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.openMoment();

      // Act
      stage.game.emit(_ended());
      await tester.pumpAndSettle();
      stage.game.emit(_ended());
      await tester.pumpAndSettle();

      // Assert
      expect(stage.heard, ['win']);
      expect(stage.results, [_result]);
    });

    testWidgets('should_not_report_when_the_player_left', (tester) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.openMoment();

      // Act
      await tester.pumpWidget(const SizedBox());
      await tester.pump(_ms(3000));

      // Assert
      expect(stage.results, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('should_not_report_when_another_game_starts_midway', (
      tester,
    ) async {
      // Arrange
      final stage = _Stage(tester);
      await stage.open();
      await stage.openMoment();

      // Act
      stage.game.emit(buildState());
      await tester.pumpAndSettle();

      // Assert
      expect(stage.results, isEmpty);
    });

    testWidgets('should_report_at_once_when_opened_finished', (tester) async {
      // Arrange
      final stage = _Stage(tester);

      // Act
      await stage.open(_ended(animation: _turn()));

      // Assert
      expect(stage.results, [_result]);
      expect(stage.heard, isEmpty);
      expect(stage.showsConfetti, isFalse);
    });
  });
}

Future<void> _hideAndShow(WidgetTester tester) async {
  await _hide(tester);
  _show(tester);
}

Future<void> _hide(WidgetTester tester) async {
  tester.binding
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  await tester.pump(const Duration(seconds: 10));
}

void _show(WidgetTester tester) {
  tester.binding
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
}

/// Every buzz of the phone from now on.
List<Object?> _recordBuzzes(WidgetTester tester) {
  final buzzes = <Object?>[];
  final messenger = tester.binding.defaultBinaryMessenger
    ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        buzzes.add(call.arguments);
      }
      return null;
    });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return buzzes;
}
