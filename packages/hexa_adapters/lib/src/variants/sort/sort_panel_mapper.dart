import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/game_panel_mapper.dart';
import '../../presentation/views/board_view.dart';
import '../../presentation/views/panel_view.dart';
import 'sort_cell_view_mapper.dart';

/// Shows the next stack as the only tray item and the goals reached.
final class SortPanelMapper implements IGamePanelMapper<SortState> {
  const SortPanelMapper();

  @override
  PanelView toPanel(SortState state, Optional<int> selectedTray) => PanelView(
    tray: TrayView('tray.nextStack', [
      TrayItemView(
        shape: BoardView([
          stackView(HexCoord.origin, state.next),
        ], cellsCanStack: true),
        selected: selectedTray == const Optional.of(0),
      ),
    ]),
    stats: [
      StatView(
        'stat.goals',
        state.goalsDone,
        total: Optional.of(state.goalsTarget),
      ),
    ],
  );
}
