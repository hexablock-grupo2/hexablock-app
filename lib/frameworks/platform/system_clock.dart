import 'package:hexa_application/hexa_application.dart';

/// The device's clock.
final class SystemClock implements IClock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}
