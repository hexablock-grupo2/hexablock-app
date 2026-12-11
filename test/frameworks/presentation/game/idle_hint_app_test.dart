import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexablock_app/frameworks/presentation/game/idle_hint_layer.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/app_rig.dart';
import '../../../support/game_scripts.dart';

IdleHintController _controller(AppRig rig) =>
    rig.tester.widget<IdleHintScope>(find.byType(IdleHintScope)).controller;

/// What each game's hint must hold on a new game.
bool _holdsWhatTheGameHints(String title, IdleHint hint) => switch (title) {
  'HEXA LINES' => hint.wiggle.isPresent && hint.glow.isNotEmpty,
  'HEXA FIT' => hint.wiggle.isPresent && hint.pulseTurns,
  'HEXA SORT' => hint.wiggle.isPresent,
  'HEXA MERGE' => hint.swipes.isNotEmpty,
  _ => false,
};

/// Touches the screen and lets go, so the quiet time starts now. Loading the
/// game takes a while in the fake time of the test.
Future<void> _startQuietTime(AppRig rig) async {
  final finger = await rig.tester.startGesture(const Offset(200, 40));
  await finger.up();
}

/// Waits, looking every 100 ms, until the hint shows. It fails after [most].
Future<void> _waitForHint(AppRig rig, {required Duration most}) async {
  final controller = _controller(rig);
  for (
    var passed = Duration.zero;
    passed < most && !controller.isShowing;
    passed += const Duration(milliseconds: 100)
  ) {
    await rig.tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  for (final script in allGames) {
    group(script.title, () {
      appTest('should_show_its_hint_when_nobody_touches_for_five_seconds', (
        rig,
      ) async {
        // Arrange
        await rig.open();
        await script.start(rig);
        await _startQuietTime(rig);
        final controller = _controller(rig);

        // Act
        await rig.tester.pump(const Duration(milliseconds: 4800));
        final early = controller.isShowing;
        await rig.tester.pump(const Duration(milliseconds: 500));

        // Assert
        expect(early, isFalse);
        expect(controller.isShowing, isTrue);
        expect(_holdsWhatTheGameHints(script.title, controller.shown), isTrue);
        if (controller.shown.glow.isNotEmpty ||
            controller.shown.swipes.isNotEmpty) {
          expect(find.byKey(const ValueKey('idle-hint')), findsOneWidget);
        }
      });

      appTest('should_hide_its_hint_when_the_screen_is_touched', (rig) async {
        // Arrange
        await rig.open();
        await script.start(rig);
        await _startQuietTime(rig);
        final controller = _controller(rig);
        await rig.tester.pump(const Duration(milliseconds: 5300));
        expect(controller.isShowing, isTrue);

        // Act
        final finger = await rig.tester.startGesture(const Offset(200, 40));
        await rig.tester.pump();

        // Assert
        expect(controller.isShowing, isFalse);
        expect(find.byKey(const ValueKey('idle-hint')), findsNothing);
        await finger.up();
      });

      appTest('should_hint_again_when_a_move_was_made', (rig) async {
        // Arrange
        await rig.open();
        await script.start(rig);
        await script.firstMove(rig);

        // Act
        await _waitForHint(rig, most: const Duration(seconds: 12));

        // Assert
        expect(_controller(rig).isShowing, isTrue);
        expect(
          _holdsWhatTheGameHints(script.title, _controller(rig).shown),
          isTrue,
        );
      });
    });
  }
}
