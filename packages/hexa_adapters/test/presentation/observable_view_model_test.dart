import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:test/test.dart';

/// A view model whose only state is a counter.
final class _CounterViewModel extends ObservableViewModel {
  int count = 0;

  void increment() {
    count++;
    notifyListeners();
  }
}

void main() {
  group('ObservableViewModel', () {
    test('should_notify_every_listener_when_notifyListeners', () {
      // Arrange
      final viewModel = _CounterViewModel();
      final calls = <String>[];
      viewModel
        ..addListener(() => calls.add('first'))
        ..addListener(() => calls.add('second'));

      // Act
      viewModel.increment();

      // Assert
      expect(calls, ['first', 'second']);
    });

    test('should_not_notify_removed_listener_when_listener_removed', () {
      // Arrange
      final viewModel = _CounterViewModel();
      var calls = 0;
      void listener() => calls++;
      viewModel
        ..addListener(listener)
        ..removeListener(listener);

      // Act
      viewModel.increment();

      // Assert
      expect(calls, 0);
    });

    test('should_notify_others_when_listener_removes_itself', () {
      // Arrange
      final viewModel = _CounterViewModel();
      final calls = <String>[];
      late void Function() selfRemoving;
      selfRemoving = () {
        calls.add('self-removing');
        viewModel.removeListener(selfRemoving);
      };
      viewModel
        ..addListener(selfRemoving)
        ..addListener(() => calls.add('other'));

      // Act
      viewModel
        ..increment()
        ..increment();

      // Assert
      expect(calls, ['self-removing', 'other', 'other']);
    });

    test('should_notify_nobody_when_disposed', () {
      // Arrange
      final viewModel = _CounterViewModel();
      var calls = 0;
      viewModel
        ..addListener(() => calls++)
        ..dispose()
        ..addListener(() => calls++);

      // Act
      viewModel.increment();

      // Assert
      expect(calls, 0);
    });

    test(
      'should_not_notify_listener_when_removed_by_another_during_notify',
      () {
        // Arrange
        final viewModel = _CounterViewModel();
        final calls = <String>[];
        void removed() => calls.add('removed');
        viewModel
          ..addListener(() {
            calls.add('remover');
            viewModel.removeListener(removed);
          })
          ..addListener(removed);

        // Act
        viewModel.increment();

        // Assert
        expect(calls, ['remover']);
      },
    );

    test('should_stop_notifying_when_disposed_during_notify', () {
      // Arrange
      final viewModel = _CounterViewModel();
      final calls = <String>[];
      viewModel
        ..addListener(() {
          calls.add('disposer');
          viewModel.dispose();
        })
        ..addListener(() => calls.add('later'));

      // Act
      viewModel.increment();

      // Assert
      expect(calls, ['disposer']);
    });
  });
}
