import 'dart:ui' show GestureSettings;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_launch.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_screen.dart';

import 'game_fakes.dart';
import 'pump_screen.dart';

/// A [GameScreen] on the phone, what was heard and how the phone buzzed.
class GameStage {
  GameStage(this.tester, GameScreenState state)
    : game = FakeGameViewModel(state);

  final WidgetTester tester;
  final FakeGameViewModel game;
  final List<String> heard = [];
  final List<Object?> buzzes = [];

  Future<void> open({Size size = smallPhone}) async {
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
    // Most phones see a drag sooner than the tests of Flutter do.
    tester.view.gestureSettings = const GestureSettings(physicalTouchSlop: 8);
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

  /// Forgets what was heard and felt until now.
  void forget() {
    heard.clear();
    buzzes.clear();
  }

  /// What screen readers were told since the last time.
  List<String> announced() => [
    for (final said in tester.takeAnnouncements()) said.message,
  ];
}
