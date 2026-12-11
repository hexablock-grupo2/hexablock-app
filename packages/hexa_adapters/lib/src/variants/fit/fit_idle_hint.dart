import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/idle_hint_mapper.dart';
import '../../presentation/views/allowed_gestures.dart';
import '../../presentation/views/idle_hint.dart';
import 'fit_tray.dart';

/// Hints the first piece still in the tray, and that it can be turned. It
/// does not pick a piece by chance, so the hint is always the same.
final class FitIdleHint implements IIdleHintMapper<FitState> {
  const FitIdleHint();

  @override
  IdleHint toHint(FitState state, AllowedGestures allowed) =>
      fitTray(state).isEmpty
      ? IdleHint.none
      : const IdleHint(wiggle: Optional.of(0), pulseTurns: true);
}
