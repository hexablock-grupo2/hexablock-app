import 'package:hexa_application/hexa_application.dart';

/// A clock that always tells the time the test sets.
final class FixedClock implements IClock {
  FixedClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;

  void advance(Duration duration) => current = current.add(duration);
}

/// A clock that moves forward by [step] every time it is read, so the time
/// a use case "took" is known.
final class SteppingClock implements IClock {
  SteppingClock(this.step) : _now = DateTime.utc(2026, 12, 10);

  final Duration step;
  DateTime _now;

  @override
  DateTime now() {
    final current = _now;
    _now = _now.add(step);
    return current;
  }
}
