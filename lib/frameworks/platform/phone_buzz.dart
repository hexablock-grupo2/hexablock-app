import 'package:flutter/services.dart';
import 'package:hexa_adapters/hexa_adapters.dart';

/// Makes the phone buzz as strongly as [buzz] says. A phone that cannot buzz
/// does nothing.
Future<void> buzzPhone(Buzz buzz) => switch (buzz) {
  Buzz.none => Future.value(),
  Buzz.light => HapticFeedback.lightImpact(),
  Buzz.medium => HapticFeedback.mediumImpact(),
  Buzz.heavy => HapticFeedback.heavyImpact(),
};
