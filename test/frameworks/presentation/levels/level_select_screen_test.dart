import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/presentation/levels/level_select_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/game_fakes.dart';
import '../../../support/pump_screen.dart';
import '../../../support/stub_services.dart';

const _fit = GameId('hexa-fit');

List<LevelSlot> _fifteenLevels() => [
  for (var order = 1; order <= 15; order++)
    LevelSlot(
      levelId: LevelId('hexa-fit-${order.toString().padLeft(2, '0')}'),
      order: order,
      unlocked: order <= 3,
      completed: order <= 2,
      stars: order == 1 ? 3 : (order == 2 ? 1 : 0),
    ),
];

LevelSelectViewModel _viewModel(
  StubQuery<GetLevelSelection, List<LevelSlot>> levels, {
  bool withStars = true,
}) => LevelSelectViewModel(
  levels: levels,
  catalog: catalogOf([
    FakeVariant(
      'hexa-fit',
      hasLevels: true,
      unit: withStars ? LeaderboardUnit.stars : LeaderboardUnit.points,
    ),
  ]),
);

Widget _screen(
  LevelSelectViewModel viewModel, {
  void Function(LevelId)? onOpen,
}) => LevelSelectScreen(
  viewModel: viewModel,
  gameId: _fit,
  onOpenLevel: onOpen ?? (_) {},
);

void main() {
  testWidgets('should_show_every_level_when_levels_are_loaded', (tester) async {
    // Arrange
    final viewModel = _viewModel(StubQuery.success(_fifteenLevels()));

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    expect(find.text('HEXA FIT'), findsOneWidget);
    expect(find.bySemanticsLabel('Level 1, 3 stars'), findsOneWidget);
    expect(find.bySemanticsLabel('Level 3, no stars'), findsOneWidget);
  });

  testWidgets('should_say_one_star_in_the_singular_when_a_level_has_one', (
    tester,
  ) async {
    // Arrange
    final semantics = tester.ensureSemantics();
    final viewModel = _viewModel(StubQuery.success(_fifteenLevels()));

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    expect(find.bySemanticsLabel('Level 2, 1 star'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('should_use_spanish_plurals_when_the_language_is_spanish', (
    tester,
  ) async {
    // Arrange
    final semantics = tester.ensureSemantics();
    final viewModel = _viewModel(StubQuery.success(_fifteenLevels()));

    // Act
    await pumpScreen(tester, _screen(viewModel), locale: const Locale('es'));

    // Assert
    expect(find.bySemanticsLabel('Nivel 1, 3 estrellas'), findsOneWidget);
    expect(find.bySemanticsLabel('Nivel 2, 1 estrella'), findsOneWidget);
    expect(find.bySemanticsLabel('Nivel 3, sin estrellas'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('should_show_a_lock_when_a_level_is_locked', (tester) async {
    // Arrange
    final viewModel = _viewModel(StubQuery.success(_fifteenLevels()));

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    expect(find.byIcon(Icons.lock_rounded), findsWidgets);
    expect(find.bySemanticsLabel('Level 4 locked'), findsOneWidget);
  });

  testWidgets('should_not_open_the_level_when_a_locked_tile_is_tapped', (
    tester,
  ) async {
    // Arrange
    final opened = <LevelId>[];
    final viewModel = _viewModel(StubQuery.success(_fifteenLevels()));
    await pumpScreen(tester, _screen(viewModel, onOpen: opened.add));

    // Act
    await tester.tap(find.byIcon(Icons.lock_rounded).first);
    await tester.pump();

    // Assert
    expect(opened, isEmpty);
  });

  testWidgets('should_open_the_level_when_an_unlocked_tile_is_tapped', (
    tester,
  ) async {
    // Arrange
    final opened = <LevelId>[];
    final viewModel = _viewModel(StubQuery.success(_fifteenLevels()));
    await pumpScreen(tester, _screen(viewModel, onOpen: opened.add));

    // Act
    await tester.tap(find.text('3'));
    await tester.pump();

    // Assert
    expect(opened, [const LevelId('hexa-fit-03')]);
  });

  testWidgets('should_show_progress_and_stars_when_game_gives_stars', (
    tester,
  ) async {
    // Arrange
    final viewModel = _viewModel(StubQuery.success(_fifteenLevels()));

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    expect(find.text('2/15 COMPLETED · ★ 4/45'), findsOneWidget);
  });

  testWidgets('should_show_only_completed_levels_when_game_gives_no_stars', (
    tester,
  ) async {
    // Arrange
    final viewModel = _viewModel(
      StubQuery.success(_fifteenLevels()),
      withStars: false,
    );

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    expect(find.text('2/15 COMPLETED'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
  });

  testWidgets('should_show_a_spinner_when_levels_are_loading', (tester) async {
    // Arrange
    final gate = Completer<Result<List<LevelSlot>, AppError>>();
    final viewModel = _viewModel(StubQuery((_) => gate.future));

    // Act
    await pumpScreen(tester, _screen(viewModel), settle: false);

    // Assert
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    gate.complete(Success(_fifteenLevels()));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('should_show_the_error_and_retry_when_levels_fail_to_load', (
    tester,
  ) async {
    // Arrange
    final levels = StubQuery<GetLevelSelection, List<LevelSlot>>.failure(
      AdapterErrors.unreadableData,
    );
    final viewModel = _viewModel(levels);
    await pumpScreen(tester, _screen(viewModel));
    levels.handler = (_) async => Success(_fifteenLevels());

    // Act
    final errorShown = find
        .text('The levels could not be loaded.')
        .evaluate()
        .isNotEmpty;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    // Assert
    expect(errorShown, isTrue);
    expect(find.text('The levels could not be loaded.'), findsNothing);
    expect(find.bySemanticsLabel('Level 1, 3 stars'), findsOneWidget);
  });

  testWidgets('should_show_the_empty_message_when_the_game_has_no_levels', (
    tester,
  ) async {
    // Arrange
    final viewModel = _viewModel(StubQuery.success(const []));

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    expect(find.text('There are no levels yet.'), findsOneWidget);
  });

  testWidgets('should_show_spanish_texts_when_the_language_is_spanish', (
    tester,
  ) async {
    // Arrange
    final viewModel = _viewModel(StubQuery.success(_fifteenLevels()));

    // Act
    await pumpScreen(tester, _screen(viewModel), locale: const Locale('es'));

    // Assert
    expect(find.text('2/15 COMPLETADOS · ★ 4/45'), findsOneWidget);
    expect(find.bySemanticsLabel('Nivel 4 bloqueado'), findsOneWidget);
  });

  for (final locale in const [Locale('en'), Locale('es')]) {
    testWidgets(
      'should_not_overflow_when_fifteen_levels_are_shown_in_${locale.languageCode}',
      (tester) async {
        // Arrange
        final viewModel = _viewModel(StubQuery.success(_fifteenLevels()));

        // Act
        await pumpScreen(tester, _screen(viewModel), locale: locale);

        // Assert
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('should_meet_the_touch_target_size_when_levels_are_shown', (
    tester,
  ) async {
    // Arrange
    final semantics = tester.ensureSemantics();
    final viewModel = _viewModel(StubQuery.success(_fifteenLevels()));

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });
}
