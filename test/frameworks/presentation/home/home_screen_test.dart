import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/presentation/home/home_screen.dart';
import 'package:hexablock_app/frameworks/presentation/widgets/hexa_app_bar.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/game_fakes.dart';
import '../../../support/pump_screen.dart';
import '../../../support/stub_services.dart';

List<FakeVariant> _fourGames() => [
  FakeVariant('hexa-lines'),
  FakeVariant('hexa-fit', hasLevels: true),
  FakeVariant('hexa-sort', hasLevels: true),
  FakeVariant('hexa-merge'),
];

HomeViewModel _homeOf(
  List<FakeVariant> variants, {
  StubCommand<SyncProgress, void>? sync,
}) => HomeViewModel(
  catalog: catalogOf(variants),
  syncProgress: sync ?? StubCommand<SyncProgress, void>.success(null),
  syncLeaderboard: StubCommand<SyncLeaderboard, void>.success(null),
);

HomeScreen _screen(
  HomeViewModel viewModel, {
  void Function(IPlayableVariant)? onPlay,
  void Function(IPlayableVariant)? onContinue,
  VoidCallback? onSettings,
  VoidCallback? onLeaderboard,
  VoidCallback? onAccount,
}) => HomeScreen(
  viewModel: viewModel,
  onPlay: onPlay ?? (_) {},
  onContinue: onContinue ?? (_) {},
  onOpenSettings: onSettings ?? () {},
  onOpenLeaderboard: onLeaderboard,
  onOpenAccount: onAccount,
);

void main() {
  testWidgets('should_show_one_card_per_game_when_the_catalog_has_four', (
    tester,
  ) async {
    // Arrange
    final viewModel = _homeOf(_fourGames());

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    expect(find.byType(HexaAppBar), findsOneWidget);
    expect(find.text('HEXA LINES'), findsOneWidget);
    expect(find.text('HEXA FIT'), findsOneWidget);
    expect(find.text('HEXA SORT'), findsOneWidget);
    expect(find.text('HEXA MERGE'), findsOneWidget);
    expect(find.text('Play'), findsNWidgets(4));
  });

  testWidgets('should_show_the_hint_of_each_game_when_cards_are_built', (
    tester,
  ) async {
    // Arrange
    final viewModel = _homeOf(_fourGames());

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    expect(
      find.text('Place pieces and complete lines on 3 axes'),
      findsOneWidget,
    );
  });

  testWidgets('should_show_the_key_when_a_game_has_no_translation', (
    tester,
  ) async {
    // Arrange
    final viewModel = _homeOf([FakeVariant('hexa-new')]);

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    expect(find.text('variant.hexa-new.title'), findsOneWidget);
  });

  testWidgets('should_show_a_spinner_when_the_cards_are_loading', (
    tester,
  ) async {
    // Arrange
    final gate = Completer<void>();
    final variant = FakeVariant('hexa-lines')..savedGate = gate.future;
    final viewModel = _homeOf([variant]);

    // Act
    await pumpScreen(tester, _screen(viewModel), settle: false);

    // Assert
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('HEXA LINES'), findsNothing);
    gate.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('should_show_the_empty_message_when_there_are_no_games', (
    tester,
  ) async {
    // Arrange
    final viewModel = _homeOf([]);

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    expect(find.text('No games available.'), findsOneWidget);
  });

  testWidgets('should_show_the_sync_bar_when_progress_is_syncing', (
    tester,
  ) async {
    // Arrange
    final gate = Completer<Result<void, AppError>>();
    final sync = StubCommand<SyncProgress, void>((_) => gate.future);
    final viewModel = _homeOf(_fourGames(), sync: sync);

    // Act
    await pumpScreen(tester, _screen(viewModel), settle: false);
    await tester.pump();

    // Assert
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    gate.complete(const Success(null));
    await tester.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('should_offer_continue_and_new_game_when_a_game_is_saved', (
    tester,
  ) async {
    // Arrange
    final variant = FakeVariant('hexa-lines')..saved = const Success(true);
    final viewModel = _homeOf([variant]);

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('New game'), findsOneWidget);
    expect(find.text('Play'), findsNothing);
  });

  testWidgets('should_offer_start_new_when_the_saved_game_is_unreadable', (
    tester,
  ) async {
    // Arrange
    final variant = FakeVariant('hexa-lines')
      ..saved = const Failure(AdapterErrors.unreadableData);
    final viewModel = _homeOf([variant]);

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    expect(find.text('Start new'), findsOneWidget);
    expect(find.text('The saved game could not be read.'), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
  });

  testWidgets('should_call_continue_with_the_variant_when_continue_is_tapped', (
    tester,
  ) async {
    // Arrange
    final variant = FakeVariant('hexa-lines')..saved = const Success(true);
    IPlayableVariant? continued;
    final viewModel = _homeOf([variant]);
    await pumpScreen(
      tester,
      _screen(viewModel, onContinue: (v) => continued = v),
    );

    // Act
    await tester.tap(find.text('Continue'));

    // Assert
    expect(continued, same(variant));
  });

  testWidgets('should_call_play_with_the_variant_when_play_is_tapped', (
    tester,
  ) async {
    // Arrange
    final variants = _fourGames();
    IPlayableVariant? played;
    final viewModel = _homeOf(variants);
    await pumpScreen(tester, _screen(viewModel, onPlay: (v) => played = v));

    // Act
    await tester.tap(find.text('Play').at(2));

    // Assert
    expect(played, same(variants[2]));
  });

  testWidgets('should_hide_account_and_leaderboard_when_build_is_offline', (
    tester,
  ) async {
    // Arrange
    final viewModel = _homeOf(_fourGames());

    // Act
    await pumpScreen(tester, _screen(viewModel));

    // Assert
    expect(find.byTooltip('Leaderboard'), findsNothing);
    expect(find.byTooltip('Account'), findsNothing);
    expect(find.byTooltip('Settings'), findsOneWidget);
  });

  testWidgets('should_call_each_button_when_account_and_leaderboard_exist', (
    tester,
  ) async {
    // Arrange
    final opened = <String>[];
    final viewModel = _homeOf(_fourGames());
    await pumpScreen(
      tester,
      _screen(
        viewModel,
        onSettings: () => opened.add('settings'),
        onLeaderboard: () => opened.add('leaderboard'),
        onAccount: () => opened.add('account'),
      ),
    );

    // Act
    await tester.tap(find.byTooltip('Leaderboard'));
    await tester.tap(find.byTooltip('Account'));
    await tester.tap(find.byTooltip('Settings'));

    // Assert
    expect(opened, ['leaderboard', 'account', 'settings']);
  });

  testWidgets('should_show_spanish_texts_when_the_language_is_spanish', (
    tester,
  ) async {
    // Arrange
    final variant = FakeVariant('hexa-lines')..saved = const Success(true);
    final viewModel = _homeOf([variant]);

    // Act
    await pumpScreen(tester, _screen(viewModel), locale: const Locale('es'));

    // Assert
    expect(find.text('Continuar'), findsOneWidget);
    expect(find.text('Nueva partida'), findsOneWidget);
    expect(find.byTooltip('Ajustes'), findsOneWidget);
  });

  for (final locale in const [Locale('en'), Locale('es')]) {
    testWidgets(
      'should_not_overflow_when_four_cards_are_shown_in_${locale.languageCode}',
      (tester) async {
        // Arrange
        final variants = _fourGames();
        for (final variant in variants) {
          variant.saved = const Failure(AdapterErrors.unreadableData);
        }
        final viewModel = _homeOf(variants);

        // Act
        await pumpScreen(
          tester,
          _screen(viewModel, onLeaderboard: () {}, onAccount: () {}),
          locale: locale,
        );

        // Assert
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('should_meet_the_touch_target_size_when_cards_are_shown', (
    tester,
  ) async {
    // Arrange
    final semantics = tester.ensureSemantics();
    final variant = FakeVariant('hexa-lines')..saved = const Success(true);
    final viewModel = _homeOf([variant]);

    // Act
    await pumpScreen(
      tester,
      _screen(viewModel, onLeaderboard: () {}, onAccount: () {}),
    );

    // Assert
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });
}
