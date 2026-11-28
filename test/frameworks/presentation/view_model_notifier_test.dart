import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/observable_view_model.dart';
import 'package:hexablock_app/frameworks/presentation/view_model_notifier.dart';

class _TestViewModel extends ObservableViewModel {
  void change() => notify();
}

void main() {
  test('should_notify_flutter_listeners_when_view_model_notifies', () {
    // Arrange
    final viewModel = _TestViewModel();
    final notifier = ViewModelNotifier(viewModel);
    addTearDown(notifier.dispose);
    var calls = 0;
    notifier.addListener(() => calls++);

    // Act
    viewModel.change();

    // Assert
    expect(calls, 1);
  });

  test('should_stop_forwarding_when_notifier_is_disposed', () {
    // Arrange
    final viewModel = _TestViewModel();
    final notifier = ViewModelNotifier(viewModel);
    notifier.dispose();

    // Act
    // Forwarding to a disposed ChangeNotifier would throw in debug mode.
    void act() => viewModel.change();

    // Assert
    expect(act, returnsNormally);
  });
}
