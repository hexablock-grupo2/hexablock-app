import 'package:hexa_common/hexa_common.dart';

import '../views/panel_view.dart';

/// How one variant shows its tray and its HUD values (Strategy).
abstract interface class IGamePanelMapper<TState> {
  /// The tray and HUD values of [state], with the tray item at
  /// [selectedTray] marked as selected. It reads only the current state, so
  /// it never makes the messages that compare two states.
  PanelView toPanel(TState state, Optional<int> selectedTray);
}
