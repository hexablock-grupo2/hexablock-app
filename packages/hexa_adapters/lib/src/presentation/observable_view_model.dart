import 'package:meta/meta.dart';

/// Something a screen can watch for changes, without Flutter.
///
/// Layer 4 adapts it to Flutter's `ChangeNotifier`, so this layer stays pure
/// Dart.
abstract interface class IObservable {
  /// Calls [listener] after every change, until it is removed.
  void addListener(void Function() listener);

  /// Stops calling [listener].
  void removeListener(void Function() listener);
}

/// Base of every view model: it keeps the listeners and tells them when the
/// state changes (Observer).
abstract class ObservableViewModel implements IObservable {
  final List<void Function()> _listeners = [];
  bool _disposed = false;

  /// Does nothing once the view model is disposed.
  @override
  void addListener(void Function() listener) {
    if (!_disposed) {
      _listeners.add(listener);
    }
  }

  @override
  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  /// Tells every listener that the state changed.
  ///
  /// It walks a copy of the listeners, so a listener may add or remove
  /// listeners while it is called. A listener removed during the walk is not
  /// called, and the walk stops when a listener disposes the view model.
  @protected
  void notifyListeners() {
    for (final listener in List.of(_listeners)) {
      if (_disposed) {
        return;
      }
      if (_listeners.contains(listener)) {
        listener();
      }
    }
  }

  /// Drops every listener. After it, [notifyListeners] calls nobody.
  @mustCallSuper
  void dispose() {
    _disposed = true;
    _listeners.clear();
  }
}
