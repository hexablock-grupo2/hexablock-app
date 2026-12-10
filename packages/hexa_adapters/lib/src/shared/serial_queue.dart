/// Runs actions one at a time, in the order they were added. An action that
/// fails or throws does not stop the next ones.
final class SerialQueue {
  Future<void> _last = Future.value();

  /// Runs [action] when the ones before it have finished, and answers what
  /// it answers.
  Future<T> add<T>(Future<T> Function() action) {
    final turn = _last.then((_) => action());
    _last = turn.then<void>((_) {}, onError: (Object _) {});
    return turn;
  }
}
