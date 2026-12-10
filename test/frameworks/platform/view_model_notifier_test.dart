import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexablock_app/frameworks/platform/view_model_notifier.dart';

class _TestViewModel extends ObservableViewModel {
  void change() => notifyListeners();
}

void main() {
  group('ViewModelNotifier', () {
    test('should_notify_flutter_listeners_when_the_view_model_changes', () {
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

    test('should_stop_forwarding_when_the_notifier_is_disposed', () {
      // Arrange
      final viewModel = _TestViewModel();
      final notifier = ViewModelNotifier(viewModel);
      notifier.dispose();

      // Act
      // A disposed ChangeNotifier throws in debug mode if it is notified.
      void act() => viewModel.change();

      // Assert
      expect(act, returnsNormally);
    });
  });
}
