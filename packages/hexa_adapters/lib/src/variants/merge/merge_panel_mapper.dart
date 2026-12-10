import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/game_panel_mapper.dart';
import '../../presentation/views/panel_view.dart';

/// Hexa Merge has no tray and no values of its own: the score and the
/// moves are on the screen already.
final class MergePanelMapper implements IGamePanelMapper<MergeState> {
  const MergePanelMapper();

  @override
  PanelView toPanel(MergeState state, Optional<int> selectedTray) =>
      PanelView.empty;
}
