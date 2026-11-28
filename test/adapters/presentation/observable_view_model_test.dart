import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/observable_view_model.dart';

class _CounterViewModel extends ObservableViewModel {
  int value = 0;

  void increment() {
    value++;
    notify();
  }
}

void main() {
  test('should_call_every_listener_when_view_model_notifies', () {
    // Arrange
    final viewModel = _CounterViewModel();
    var first = 0;
    var second = 0;
    viewModel
      ..addListener(() => first++)
      ..addListener(() => second++);

    // Act
    viewModel.increment();

    // Assert
    expect(first, 1);
    expect(second, 1);
  });

  test('should_not_call_listener_when_it_was_removed', () {
    // Arrange
    final viewModel = _CounterViewModel();
    var calls = 0;
    void listener() => calls++;
    viewModel.addListener(listener);
    viewModel.removeListener(listener);

    // Act
    viewModel.increment();

    // Assert
    expect(calls, 0);
  });

  test('should_keep_notifying_others_when_a_listener_removes_itself', () {
    // Arrange
    final viewModel = _CounterViewModel();
    var others = 0;
    late void Function() selfRemoving;
    selfRemoving = () => viewModel.removeListener(selfRemoving);
    viewModel
      ..addListener(selfRemoving)
      ..addListener(() => others++);

    // Act
    viewModel.increment();
    viewModel.increment();

    // Assert
    expect(others, 2);
  });
}
