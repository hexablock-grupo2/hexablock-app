import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_level_catalog.dart';
import 'package:hexablock_app/adapters/presentation/levels/level_select_view_model.dart';
import 'package:hexablock_app/frameworks/presentation/levels/level_select_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../pump_screen.dart';

Future<void> _pumpLevels(
  WidgetTester tester, {
  void Function(String levelId)? onOpenLevel,
}) async {
  await pumpScreen(
    tester,
    LevelSelectScreen(
      title: 'HEXA FIT',
      viewModel: LevelSelectViewModel(
        variantId: 'hexa-fit',
        catalog: const FakeLevelCatalog(),
      ),
      onOpenLevel: onOpenLevel ?? (_) {},
    ),
  );
}

void main() {
  testWidgets('should_show_progress_and_locks_when_levels_load', (
    tester,
  ) async {
    // Arrange
    const lockedLevels = 11; // 15 levels, 3 completed, 1 next unlocked.

    // Act
    await _pumpLevels(tester);

    // Assert
    expect(find.text('HEXA FIT'), findsOneWidget);
    expect(find.text('3/15 COMPLETADOS · ★ 6/45'), findsOneWidget);
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(lockedLevels));
  });

  testWidgets('should_open_level_when_an_unlocked_level_is_tapped', (
    tester,
  ) async {
    // Arrange
    String? opened;
    await _pumpLevels(tester, onOpenLevel: (id) => opened = id);

    // Act
    await tester.tap(find.text('4'));
    await tester.pump();

    // Assert
    expect(opened, 'hexa-fit-04');
  });

  testWidgets('should_ignore_tap_when_level_is_locked', (tester) async {
    // Arrange
    String? opened;
    await _pumpLevels(tester, onOpenLevel: (id) => opened = id);

    // Act
    await tester.tap(find.bySemanticsLabel('Nivel 5 bloqueado'));
    await tester.pump();

    // Assert
    expect(opened, isNull);
  });
}
