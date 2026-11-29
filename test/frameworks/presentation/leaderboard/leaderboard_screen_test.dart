import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_leaderboard_gateway.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_level_catalog.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_variant_catalog.dart';
import 'package:hexablock_app/adapters/presentation/leaderboard/leaderboard_view_model.dart';
import 'package:hexablock_app/frameworks/presentation/leaderboard/leaderboard_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../pump_screen.dart';

/// Remembers the last table the screen asked for.
class _RecordingGateway implements ILeaderboardGateway {
  (String, String?)? last;

  @override
  Future<List<LeaderboardEntryView>> top(String variantId, {String? levelId}) {
    last = (variantId, levelId);
    return const FakeLeaderboardGateway().top(variantId, levelId: levelId);
  }
}

Future<_RecordingGateway> _pumpLeaderboard(WidgetTester tester) async {
  final gateway = _RecordingGateway();
  await pumpScreen(
    tester,
    LeaderboardScreen(
      games: fakeVariantCatalog().all(),
      viewModel: LeaderboardViewModel(
        levelCatalog: const FakeLevelCatalog(),
        gateway: gateway,
      ),
    ),
  );
  return gateway;
}

final _levelFilter = find.byKey(const ValueKey('leaderboard-level'));

void main() {
  testWidgets('should_show_game_chips_and_ranking_when_opened', (tester) async {
    // Arrange
    const titles = ['HEXA LINES', 'HEXA FIT', 'HEXA SORT', 'HEXA MERGE'];

    // Act
    await _pumpLeaderboard(tester);

    // Assert
    expect(find.text('Clasificación'), findsOneWidget);
    for (final title in titles) {
      expect(find.widgetWithText(ChoiceChip, title), findsOneWidget);
    }
    expect(find.text('1'), findsOneWidget);
    expect(_levelFilter, findsNothing);
  });

  testWidgets('should_show_level_filter_when_level_game_is_chosen', (
    tester,
  ) async {
    // Arrange
    await _pumpLeaderboard(tester);

    // Act
    await tester.tap(find.widgetWithText(ChoiceChip, 'HEXA FIT'));
    await tester.pumpAndSettle();

    // Assert
    expect(_levelFilter, findsOneWidget);
    expect(find.text('General'), findsOneWidget);
  });

  testWidgets('should_filter_by_level_when_a_level_is_picked', (tester) async {
    // Arrange
    final gateway = await _pumpLeaderboard(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'HEXA SORT'));
    await tester.pumpAndSettle();

    // Act
    await tester.tap(_levelFilter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nivel 2').last);
    await tester.pumpAndSettle();

    // Assert
    expect(gateway.last, ('hexa-sort', 'hexa-sort-02'));
    expect(find.text('Nivel 2'), findsOneWidget);
  });
}
