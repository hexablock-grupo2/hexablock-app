import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/presentation/result/result_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/game_fakes.dart';
import '../../../support/pump_screen.dart';
import '../../../support/stub_services.dart';

const _fit = 'hexa-fit';

List<LevelSlot> _levels({int unlocked = 3}) => [
  for (var order = 1; order <= 3; order++)
    LevelSlot(
      levelId: LevelId('hexa-fit-0$order'),
      order: order,
      unlocked: order <= unlocked,
      completed: false,
      stars: 0,
    ),
];

class _Setup {
  _Setup({
    GameResult? result,
    StubQuery<GetLevelSelection, List<LevelSlot>>? levels,
    StubCommand<SyncLeaderboard, void>? publish,
  }) : game = FakeGameViewModel(buildState(gameId: _fit)),
       levels = levels ?? StubQuery.success(_levels()),
       publish = publish ?? StubCommand<SyncLeaderboard, void>.success(null) {
    viewModel = ResultViewModel(
      game: game,
      result: result ?? _levelResult(),
      levels: this.levels,
      publish: Optional.of(this.publish),
    );
  }

  final FakeGameViewModel game;
  final StubQuery<GetLevelSelection, List<LevelSlot>> levels;
  final StubCommand<SyncLeaderboard, void> publish;
  late final ResultViewModel viewModel;
}

GameResult _levelResult({
  GameOutcome outcome = GameOutcome.victory,
  int level = 1,
  Optional<int> stars = const Optional.of(2),
}) => buildResult(
  gameId: _fit,
  levelId: Optional.of(LevelId('hexa-fit-0$level')),
  outcome: outcome,
  stars: stars,
);

Widget _screen(_Setup setup, {VoidCallback? onStarted, VoidCallback? onHome}) =>
    ResultScreen(
      viewModel: setup.viewModel,
      maxStars: 3,
      onStarted: onStarted ?? () {},
      onHome: onHome ?? () {},
    );

void main() {
  testWidgets('should_show_victory_score_and_stars_when_a_level_is_won', (
    tester,
  ) async {
    // Arrange
    final setup = _Setup(result: _levelResult());

    // Act
    await pumpScreen(tester, _screen(setup));

    // Assert
    expect(find.text('VICTORY!'), findsOneWidget);
    expect(find.text('HEXA FIT'), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(2));
    expect(find.byIcon(Icons.star_outline_rounded), findsOneWidget);
  });

  testWidgets('should_show_defeat_when_the_game_is_lost', (tester) async {
    // Arrange
    final setup = _Setup(result: _levelResult(outcome: GameOutcome.defeat));

    // Act
    await pumpScreen(tester, _screen(setup));

    // Assert
    expect(find.text('GAME OVER'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Next level'), findsNothing);
  });

  testWidgets('should_start_the_next_level_when_next_level_is_tapped', (
    tester,
  ) async {
    // Arrange
    var started = 0;
    final setup = _Setup();
    await pumpScreen(tester, _screen(setup, onStarted: () => started++));

    // Act
    await tester.tap(find.text('Next level'));
    await tester.pumpAndSettle();

    // Assert
    expect(setup.game.started, [const Optional.of(LevelId('hexa-fit-02'))]);
    expect(started, 1);
  });

  testWidgets('should_offer_retry_when_the_last_level_is_won', (tester) async {
    // Arrange
    final setup = _Setup(result: _levelResult(level: 3));

    // Act
    await pumpScreen(tester, _screen(setup));

    // Assert
    expect(find.text('Next level'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('should_offer_retry_when_the_next_level_is_locked', (
    tester,
  ) async {
    // Arrange
    final setup = _Setup(levels: StubQuery.success(_levels(unlocked: 1)));

    // Act
    await pumpScreen(tester, _screen(setup));

    // Assert
    expect(find.text('Next level'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('should_offer_new_game_when_an_endless_game_is_won', (
    tester,
  ) async {
    // Arrange
    final setup = _Setup(result: buildResult(gameId: 'hexa-lines'));

    // Act
    await pumpScreen(tester, _screen(setup));

    // Assert
    expect(find.text('New game'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
  });

  testWidgets('should_start_the_same_level_when_retry_is_tapped', (
    tester,
  ) async {
    // Arrange
    final setup = _Setup(
      result: _levelResult(outcome: GameOutcome.defeat, level: 2),
    );
    await pumpScreen(tester, _screen(setup));

    // Act
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    // Assert
    expect(setup.game.started, [const Optional.of(LevelId('hexa-fit-02'))]);
  });

  testWidgets('should_start_a_new_endless_game_when_new_game_is_tapped', (
    tester,
  ) async {
    // Arrange
    final setup = _Setup(result: buildResult(gameId: 'hexa-lines'));
    await pumpScreen(tester, _screen(setup));

    // Act
    await tester.tap(find.text('New game'));
    await tester.pumpAndSettle();

    // Assert
    expect(setup.game.started, [const Optional<LevelId>.empty()]);
  });

  testWidgets('should_disable_the_main_button_when_levels_are_loading', (
    tester,
  ) async {
    // Arrange
    final gate = Completer<Result<List<LevelSlot>, AppError>>();
    final setup = _Setup(levels: StubQuery((_) => gate.future));

    // Act
    await pumpScreen(tester, _screen(setup));

    // Assert
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    gate.complete(Success(_levels()));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    expect(find.text('Next level'), findsOneWidget);
  });

  testWidgets('should_offer_retry_when_the_levels_cannot_be_read', (
    tester,
  ) async {
    // Arrange
    final setup = _Setup(
      levels: StubQuery.failure(AdapterErrors.unreadableData),
    );

    // Act
    await pumpScreen(tester, _screen(setup));

    // Assert
    expect(find.text('Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('should_show_the_error_when_the_new_game_cannot_start', (
    tester,
  ) async {
    // Arrange
    var started = 0;
    final setup = _Setup();
    setup.game.startFailure = const AppError.storageUnavailable();
    await pumpScreen(tester, _screen(setup, onStarted: () => started++));

    // Act
    await tester.tap(find.text('Next level'));
    await tester.pumpAndSettle();

    // Assert
    expect(
      find.text(
        'The device could not save the data. Free some space and try again.',
      ),
      findsOneWidget,
    );
    expect(started, 0);
  });

  testWidgets('should_go_home_when_back_to_home_is_tapped', (tester) async {
    // Arrange
    var home = 0;
    final setup = _Setup();
    await pumpScreen(tester, _screen(setup, onHome: () => home++));

    // Act
    await tester.tap(find.text('Back to home'));

    // Assert
    expect(home, 1);
  });

  testWidgets('should_send_the_result_to_the_leaderboard_when_shown', (
    tester,
  ) async {
    // Arrange
    final setup = _Setup();

    // Act
    await pumpScreen(tester, _screen(setup));

    // Assert
    expect(setup.publish.calls, hasLength(1));
  });

  testWidgets('should_show_spanish_texts_when_the_language_is_spanish', (
    tester,
  ) async {
    // Arrange
    final setup = _Setup();

    // Act
    await pumpScreen(tester, _screen(setup), locale: const Locale('es'));

    // Assert
    expect(find.text('¡VICTORIA!'), findsOneWidget);
    expect(find.text('Siguiente nivel'), findsOneWidget);
    expect(find.text('Volver al inicio'), findsOneWidget);
    expect(find.text('PUNTOS'), findsOneWidget);
  });

  for (final locale in const [Locale('en'), Locale('es')]) {
    testWidgets(
      'should_not_overflow_when_a_result_is_shown_in_${locale.languageCode}',
      (tester) async {
        // Arrange
        final setup = _Setup(
          result: buildResult(
            gameId: _fit,
            levelId: const Optional.of(LevelId('hexa-fit-01')),
            points: 1234567,
            stars: const Optional.of(3),
          ),
        );

        // Act
        await pumpScreen(tester, _screen(setup), locale: locale);

        // Assert
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('should_meet_the_touch_target_size_when_a_result_is_shown', (
    tester,
  ) async {
    // Arrange
    final semantics = tester.ensureSemantics();
    final setup = _Setup();

    // Act
    await pumpScreen(tester, _screen(setup));

    // Assert
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('should_label_the_stars_when_stars_are_shown', (tester) async {
    // Arrange
    final semantics = tester.ensureSemantics();
    final setup = _Setup();

    // Act
    await pumpScreen(tester, _screen(setup));

    // Assert
    expect(find.bySemanticsLabel('2 stars'), findsOneWidget);
    semantics.dispose();
  });

  for (final size in const [Size(360, 640), Size(640, 360)]) {
    for (final scale in const [1.0, 2.0]) {
      final name = '${size.width.toInt()}x${size.height.toInt()}_text_$scale';

      testWidgets('should_reach_both_buttons_at_$name', (tester) async {
        // Arrange
        var home = 0;
        final setup = _Setup(
          result: buildResult(
            gameId: _fit,
            levelId: const Optional.of(LevelId('hexa-fit-01')),
            points: 1234567,
            stars: const Optional.of(3),
          ),
        );
        await pumpScreen(
          tester,
          _screen(setup, onHome: () => home++),
          size: size,
          textScale: scale,
          locale: const Locale('es'),
        );

        // Act
        await tester.ensureVisible(find.text('Volver al inicio'));
        await tester.pump();
        await tester.tap(find.text('Volver al inicio'));

        // Assert
        expect(home, 1);
        expect(find.text('Siguiente nivel'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  const starCases = {
    (0, 'en'): 'No stars',
    (1, 'en'): '1 star',
    (2, 'en'): '2 stars',
    (0, 'es'): 'Sin estrellas',
    (1, 'es'): '1 estrella',
    (3, 'es'): '3 estrellas',
  };
  for (final entry in starCases.entries) {
    testWidgets(
      'should_say_${entry.value}_when_${entry.key.$1}_stars_in_${entry.key.$2}',
      (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();
        final setup = _Setup(
          result: _levelResult(stars: Optional.of(entry.key.$1)),
        );

        // Act
        await pumpScreen(tester, _screen(setup), locale: Locale(entry.key.$2));

        // Assert
        expect(find.bySemanticsLabel(entry.value), findsOneWidget);
        semantics.dispose();
      },
    );
  }
}
