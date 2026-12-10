import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/game_panel_mapper.dart';
import '../../presentation/views/panel_view.dart';
import '../shared/shape_view.dart';

/// Shows the three coloured pieces of the Hexa Lines tray and the streak.
final class LinesPanelMapper implements IGamePanelMapper<LinesState> {
  const LinesPanelMapper();

  @override
  PanelView toPanel(LinesState state, Optional<int> selectedTray) => PanelView(
    tray: TrayView('tray.pieces', [
      for (var i = 0; i < state.tray.length; i++)
        TrayItemView(
          shape: shapeView(
            state.tray[i].shape,
            color: Optional.of(state.tray[i].color.name),
          ),
          selected: selectedTray == Optional.of(i),
        ),
    ]),
    stats: [StatView('stat.streak', state.streak)],
  );
}
