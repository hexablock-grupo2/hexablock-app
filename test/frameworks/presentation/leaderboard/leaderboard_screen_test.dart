import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/presentation/leaderboard/leaderboard_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/game_fakes.dart';
import '../../../support/pump_screen.dart';
import '../../../support/stub_services.dart';

const _entries = [
  LeaderboardEntry(rank: 1, player: 'ana', score: 1200),
  LeaderboardEntry(rank: 2, player: 'luis', score: 950),
  LeaderboardEntry(rank: 3, player: 'marta', score: 40),
];

class _Setup {
  _Setup({List<LevelSlot>? levels, List<LeaderboardEntry> entries = _entries})
    : board = StubQuery.success(entries),
      levels = StubQuery.success(levels ?? _levelSlots()) {
    viewModel = LeaderboardViewModel(
      leaderboard: board,
      levels: this.levels,
      catalog: catalog,
    );
  }

  final StubQuery<GetLeaderboard, List<LeaderboardEntry>> board;
  final StubQuery<GetLevelSelection, List<LevelSlot>> levels;
  final VariantCatalog catalog = catalogOf([
    FakeVariant('hexa-lines'),
    FakeVariant('hexa-fit', hasLevels: true, unit: LeaderboardUnit.stars),
  ]);
  late final LeaderboardViewModel viewModel;

  Widget screen() => LeaderboardScreen(viewModel: viewModel, catalog: catalog);
}

List<LevelSlot> _levelSlots() => [
  for (var order = 1; order <= 3; order++)
    LevelSlot(
      levelId: LevelId('hexa-fit-0$order'),
      order: order,
      unlocked: true,
      completed: false,
      stars: 0,
    ),
];

void main() {
  testWidgets('should_keep_the_last_player_free_when_android_shows_its_bar', (
    tester,
  ) async {
    // Arrange
    showSystemBar(tester);
    final setup = _Setup(
      entries: [
        for (var rank = 1; rank <= 30; rank++)
          LeaderboardEntry(rank: rank, player: 'player $rank', score: 1),
      ],
    );
    await pumpScreen(tester, setup.screen());

    // Act
    await tester.drag(find.byType(ListView), const Offset(0, -5000));
    await tester.pumpAndSettle();

    // Assert
    final bottom = tester.getRect(find.text('player 30')).bottom;
    expect(bottom, lessThanOrEqualTo(smallPhone.height - systemBarHeight));
  });

  group('rows', () {
    testWidgets('should_show_the_rank_player_and_points_when_the_board_loads', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(find.text('ana'), findsOneWidget);
      expect(find.text('1,200 pts'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('marta'), findsOneWidget);
    });

    testWidgets('should_ask_the_first_game_overall_when_the_screen_opens', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      final query = setup.board.calls.single;
      expect(query.gameId, const GameId('hexa-lines'));
      expect(query.level, const Optional<LevelId>.empty());
      expect(find.text('Overall'), findsOneWidget);
    });

    testWidgets('should_show_stars_when_the_variant_counts_stars', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());

      // Act
      await tester.tap(find.widgetWithText(ChoiceChip, 'HEXA FIT'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('1,200 ★'), findsOneWidget);
      expect(find.textContaining('pts'), findsNothing);
    });

    testWidgets('should_show_the_empty_text_when_there_are_no_scores', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      setup.board.handler = (_) async => const Success([]);

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(find.text('No scores yet.'), findsOneWidget);
    });

    testWidgets('should_cut_a_long_name_when_it_does_not_fit', (tester) async {
      // Arrange
      final setup = _Setup();
      setup.board.handler = (_) async => Success([
        LeaderboardEntry(rank: 1, player: 'x' * 80, score: 1234567),
      ]);

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(tester.takeException(), isNull);
    });
  });

  group('choices', () {
    testWidgets('should_offer_a_chip_for_each_game_of_the_catalog', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(find.widgetWithText(ChoiceChip, 'HEXA LINES'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'HEXA FIT'), findsOneWidget);
    });

    testWidgets(
      'should_offer_levels_and_ask_the_first_when_a_game_has_levels',
      (tester) async {
        // Arrange
        final setup = _Setup();
        await pumpScreen(tester, setup.screen());

        // Act
        await tester.tap(find.widgetWithText(ChoiceChip, 'HEXA FIT'));
        await tester.pumpAndSettle();

        // Assert
        expect(find.widgetWithText(ChoiceChip, 'Level 3'), findsOneWidget);
        final query = setup.board.calls.last;
        expect(query.gameId, const GameId('hexa-fit'));
        expect(query.level, const Optional.of(LevelId('hexa-fit-01')));
        expect(find.text('Overall'), findsNothing);
      },
    );

    testWidgets('should_ask_that_level_when_a_level_is_chosen', (tester) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());
      await tester.tap(find.widgetWithText(ChoiceChip, 'HEXA FIT'));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.widgetWithText(ChoiceChip, 'Level 3'));
      await tester.pumpAndSettle();

      // Assert
      expect(
        setup.board.calls.last.level,
        const Optional.of(LevelId('hexa-fit-03')),
      );
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Level 3'))
            .selected,
        isTrue,
      );
    });

    testWidgets('should_hide_the_levels_when_going_back_to_an_endless_game', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());
      await tester.tap(find.widgetWithText(ChoiceChip, 'HEXA FIT'));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.widgetWithText(ChoiceChip, 'HEXA LINES'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.widgetWithText(ChoiceChip, 'Level 3'), findsNothing);
      expect(setup.board.calls.last.level, const Optional<LevelId>.empty());
    });

    testWidgets('should_show_the_empty_text_when_the_catalog_is_empty', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      final screen = LeaderboardScreen(
        viewModel: setup.viewModel,
        catalog: VariantCatalog(),
      );

      // Act
      await pumpScreen(tester, screen);

      // Assert
      expect(find.text('No scores yet.'), findsOneWidget);
    });
  });

  group('states', () {
    testWidgets('should_show_a_spinner_when_the_board_is_loading', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      final gate = Completer<Result<List<LeaderboardEntry>, AppError>>();
      setup.board.handler = (_) => gate.future;

      // Act
      await pumpScreen(tester, setup.screen(), settle: false);

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      gate.complete(const Success(_entries));
      await tester.pumpAndSettle();
      expect(find.text('ana'), findsOneWidget);
    });

    testWidgets('should_show_the_error_and_retry_when_the_board_fails', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      setup.board.handler = (_) async =>
          const Failure(AppError('network-unavailable', 'x'));
      await pumpScreen(tester, setup.screen());
      final shown = find.text('No connection. Try again.').evaluate().length;
      setup.board.handler = (_) async => const Success(_entries);

      // Act
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      // Assert
      expect(shown, 1);
      expect(find.text('ana'), findsOneWidget);
    });

    testWidgets('should_show_the_generic_text_when_the_error_has_no_text', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      setup.board.handler = (_) async =>
          const Failure(AppError('weird', 'Raw server text'));

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(find.text('The leaderboard could not be loaded.'), findsOneWidget);
      expect(find.textContaining('Raw'), findsNothing);
    });

    testWidgets('should_show_the_error_when_the_levels_cannot_be_read', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());
      setup.levels.handler = (_) async =>
          const Failure(AdapterErrors.unreadableData);

      // Act
      await tester.tap(find.widgetWithText(ChoiceChip, 'HEXA FIT'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('The saved data could not be read.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('should_keep_the_last_choice_when_an_old_answer_comes_late', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      final slow = Completer<Result<List<LeaderboardEntry>, AppError>>();
      await pumpScreen(tester, setup.screen());
      setup.board.handler = (query) => query.gameId == const GameId('hexa-fit')
          ? slow.future
          : Future.value(
              const Success([
                LeaderboardEntry(rank: 1, player: 'zoe', score: 5),
              ]),
            );
      await tester.tap(find.widgetWithText(ChoiceChip, 'HEXA FIT'));
      await tester.pump();
      await tester.pump();

      // Act
      await tester.tap(find.widgetWithText(ChoiceChip, 'HEXA LINES'));
      await tester.pump();
      slow.complete(const Success(_entries));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('zoe'), findsOneWidget);
      expect(find.text('ana'), findsNothing);
    });
  });

  group('languages and layout', () {
    testWidgets('should_show_spanish_texts_when_the_language_is_spanish', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen(), locale: const Locale('es'));

      // Assert
      expect(find.text('Clasificación'), findsOneWidget);
      expect(find.text('General'), findsOneWidget);
      expect(find.text('1.200 pts'), findsOneWidget);
    });

    testWidgets('should_say_level_in_spanish_when_a_game_has_levels', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen(), locale: const Locale('es'));

      // Act
      await tester.tap(find.widgetWithText(ChoiceChip, 'HEXA FIT'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.widgetWithText(ChoiceChip, 'Nivel 2'), findsOneWidget);
    });

    for (final locale in const [Locale('en'), Locale('es')]) {
      testWidgets(
        'should_not_overflow_when_the_levels_are_shown_in_${locale.languageCode}',
        (tester) async {
          // Arrange
          final setup = _Setup(
            levels: [
              for (var order = 1; order <= 12; order++)
                LevelSlot(
                  levelId: LevelId('hexa-fit-$order'),
                  order: order,
                  unlocked: true,
                  completed: false,
                  stars: 0,
                ),
            ],
          );
          await pumpScreen(tester, setup.screen(), locale: locale);

          // Act
          await tester.tap(find.widgetWithText(ChoiceChip, 'HEXA FIT'));
          await tester.pumpAndSettle();

          // Assert
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('should_meet_the_touch_target_size_when_the_board_is_shown', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });

    testWidgets('should_read_a_row_as_one_item_when_semantics_are_on', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(find.bySemanticsLabel(RegExp('ana')), findsOneWidget);
      semantics.dispose();
    });
  });
}
