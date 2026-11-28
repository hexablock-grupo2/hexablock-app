// Layer 3 port for "this view model changed" (ADR-0004). Pure Dart on purpose:
// Flutter's ChangeNotifier lives in layer 4 and is adapted to this port by
// ViewModelNotifier (lib/frameworks/presentation).

/// What the UI needs to observe a view model.
abstract interface class IObservableViewModel {
  void addListener(void Function() listener);
  void removeListener(void Function() listener);
}

/// Base class that keeps the listeners of a view model.
abstract class ObservableViewModel implements IObservableViewModel {
  final List<void Function()> _listeners = [];

  @override
  void addListener(void Function() listener) => _listeners.add(listener);

  @override
  void removeListener(void Function() listener) => _listeners.remove(listener);

  /// Tells every listener that the state changed. Call it from subclasses only.
  void notify() {
    // Copy so a listener may remove itself while being notified.
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }
}
