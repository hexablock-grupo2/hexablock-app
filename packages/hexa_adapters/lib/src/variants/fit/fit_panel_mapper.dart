import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/game_panel_mapper.dart';
import '../../presentation/views/panel_view.dart';
import '../shared/shape_view.dart';
import 'fit_cell_view_mapper.dart';
import 'fit_tray.dart';

/// Shows the pieces not yet on the figure, as the player has turned them,
/// and how many pieces are placed.
final class FitPanelMapper implements IGamePanelMapper<FitState> {
  const FitPanelMapper();

  @override
  PanelView toPanel(FitState state, Optional<int> selectedTray) {
    final tray = fitTray(state);
    return PanelView(
      tray: TrayView('tray.pieces', [
        for (var i = 0; i < tray.length; i++)
          TrayItemView(
            shape: shapeView(
              tray[i].shape,
              color: Optional.of(FitCellViewMapper.colorOf(tray[i].id)),
            ),
            selected: selectedTray == Optional.of(i),
            rotatable: true,
          ),
      ]),
      stats: [
        StatView(
          'stat.pieces',
          state.pieces.length - tray.length,
          total: Optional.of(state.pieces.length),
        ),
      ],
    );
  }
}
