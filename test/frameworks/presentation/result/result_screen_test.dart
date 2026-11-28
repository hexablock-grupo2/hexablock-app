import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/result/game_result_view.dart';
import 'package:hexablock_app/adapters/presentation/result/result_view_model.dart';
import 'package:hexablock_app/frameworks/presentation/result/result_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../pump_screen.dart';

Future<void> _pumpResult(
  WidgetTester tester,
  GameResultView result, {
  void Function(ResultAction action)? onAction,
  VoidCallback? onHome,
}) async {
  await pumpScreen(
    tester,
    ResultScreen(
      viewModel: ResultViewModel(result),
      title: 'HEXA FIT',
      onAction: onAction ?? (_) {},
      onHome: onHome ?? () {},
    ),
  );
}

void main() {
  testWidgets('should_show_score_stars_and_next_level_when_level_is_won', (
    tester,
  ) async {
    // Arrange
    ResultAction? chosen;
    await _pumpResult(
      tester,
      const GameResultView(
        variantId: 'hexa-fit',
        levelId: 'hexa-fit-04',
        victory: true,
        score: 4820,
        stars: 2,
        nextLevelId: 'hexa-fit-05',
      ),
      onAction: (action) => chosen = action,
    );

    // Act
    await tester.tap(find.text('Siguiente nivel'));
    await tester.pump();

    // Assert
    expect(find.text('¡VICTORIA!'), findsOneWidget);
    expect(find.text('4.820'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(2));
    expect(chosen, ResultAction.nextLevel);
  });

  testWidgets('should_offer_retry_when_game_is_lost', (tester) async {
    // Arrange
    ResultAction? chosen;
    await _pumpResult(
      tester,
      const GameResultView(variantId: 'hexa-lines', victory: false, score: 90),
      onAction: (action) => chosen = action,
    );

    // Act
    await tester.tap(find.text('Reintentar'));
    await tester.pump();

    // Assert
    expect(find.text('DERROTA'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    expect(chosen, ResultAction.retry);
  });

  testWidgets('should_go_home_when_home_button_is_tapped', (tester) async {
    // Arrange
    var wentHome = false;
    await _pumpResult(
      tester,
      const GameResultView(variantId: 'hexa-merge', victory: true, score: 2048),
      onHome: () => wentHome = true,
    );

    // Act
    await tester.tap(find.text('Volver al inicio'));
    await tester.pump();

    // Assert
    expect(find.text('Nueva partida'), findsOneWidget);
    expect(wentHome, isTrue);
  });
}
