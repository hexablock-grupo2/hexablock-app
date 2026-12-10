import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexablock_app/frameworks/presentation/widgets/observed_builder.dart';
import 'package:material_ui/material_ui.dart';

class _Counter extends ObservableViewModel {
  int value = 0;

  void increase() {
    value++;
    notifyListeners();
  }
}

Widget _app(_Counter counter) => MaterialApp(
  home: ObservedBuilder(
    viewModel: counter,
    builder: (context) => Text('value ${counter.value}'),
  ),
);

void main() {
  testWidgets('should_rebuild_when_view_model_notifies', (tester) async {
    // Arrange
    final counter = _Counter();
    await tester.pumpWidget(_app(counter));

    // Act
    counter.increase();
    await tester.pump();

    // Assert
    expect(find.text('value 1'), findsOneWidget);
  });

  testWidgets('should_listen_to_the_new_view_model_when_it_is_replaced', (
    tester,
  ) async {
    // Arrange
    final first = _Counter();
    final second = _Counter();
    await tester.pumpWidget(_app(first));
    await tester.pumpWidget(_app(second));

    // Act
    second.increase();
    await tester.pump();

    // Assert
    expect(find.text('value 1'), findsOneWidget);
  });

  testWidgets('should_stop_listening_when_widget_is_removed', (tester) async {
    // Arrange
    final counter = _Counter();
    await tester.pumpWidget(_app(counter));
    await tester.pumpWidget(const SizedBox());

    // Act
    counter.increase();
    await tester.pump();

    // Assert
    expect(tester.takeException(), isNull);
  });
}
