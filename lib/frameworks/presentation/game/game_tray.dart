import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../l10n/keyed_texts.dart';
import '../../rendering/hex_board_painter.dart';
import '../../theme/hexa_theme.dart';
import 'idle_hint_layer.dart';
import 'piece_drag.dart';

/// The tray under the board: the pieces or stacks the player can pick.
///
/// Tapping an item picks it, and a tap on the board then places it. Dragging
/// it onto the board places it where it is dropped. An item that can turn
/// has a button for each direction, clockwise and counterclockwise.
///
/// With [direction] horizontal the items line up in a row that scrolls
/// sideways, under the board. With it vertical they wrap in rows and the
/// parent scrolls up and down, beside the board. When there is something to
/// scroll, an item is dragged only across that way, so scrolling and dragging
/// do not fight; otherwise it is dragged any way, and lifted on a touch.
class GameTray extends StatelessWidget {
  const GameTray({
    super.key,
    required this.tray,
    required this.drag,
    required this.onSelect,
    required this.onRotate,
    required this.scrolls,
    this.enabled = true,
    this.direction = Axis.horizontal,
  });

  final TrayView tray;

  /// Follows the item that the player carries.
  final PieceDrag drag;

  /// Whether the tray has anything to scroll.
  final bool scrolls;

  /// Picks the item at the index, or clears the choice when it is empty.
  final void Function(Optional<int> index) onSelect;

  final void Function(int index, {required bool clockwise}) onRotate;

  /// Whether the items react to the player; they do not while the game waits.
  final bool enabled;

  /// The way the items line up, which is also the way the tray scrolls.
  final Axis direction;

  List<Widget> _items() => [
    for (var i = 0; i < tray.items.length; i++)
      _TrayItem(
        index: i,
        item: tray.items[i],
        drag: drag,
        enabled: enabled,
        dragAxis: scrolls
            ? Optional.of(flipAxis(direction))
            : const Optional.empty(),
        onSelect: onSelect,
        onRotate: onRotate,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              keyedText(l10n, tray.key),
              style: TextStyle(
                color: tokens.hudLabel,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            if (direction == Axis.horizontal)
              LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: _items(),
                    ),
                  ),
                ),
              )
            else
              Wrap(alignment: WrapAlignment.center, children: _items()),
          ],
        ),
      ),
    );
  }
}

class _TrayItem extends StatelessWidget {
  const _TrayItem({
    required this.index,
    required this.item,
    required this.drag,
    required this.enabled,
    required this.dragAxis,
    required this.onSelect,
    required this.onRotate,
  });

  final int index;

  /// The way it is dragged, or empty when it is any way.
  final Optional<Axis> dragAxis;

  final PieceDrag drag;
  final TrayItemView item;
  final bool enabled;
  final void Function(Optional<int> index) onSelect;
  final void Function(int index, {required bool clockwise}) onRotate;

  void _touch(PointerDownEvent event) {
    final slot = (event.position - event.localPosition) & _Piece.size;
    drag.touch(
      index,
      pointer: event.pointer,
      at: event.position,
      slot: slot.deflate(_Piece.margin),
    );
    if (!dragAxis.isPresent) {
      drag.lift(index, item.shape);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void toggle() =>
        onSelect(item.selected ? const Optional.empty() : Optional.of(index));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            selected: item.selected,
            enabled: enabled,
            label: l10n.gameTrayPieceLabel(index + 1),
            excludeSemantics: true,
            onTap: enabled ? toggle : null,
            child: Listener(
              onPointerDown: enabled ? _touch : null,
              onPointerMove: (event) => drag.moveFinger(
                index,
                pointer: event.pointer,
                to: event.position,
              ),
              onPointerUp: (event) => drag.letGo(event.pointer),
              onPointerCancel: (event) => drag.letGo(event.pointer),
              child: Draggable<int>(
                // The axis is read only once.
                key: ValueKey(dragAxis),
                data: index,
                maxSimultaneousDrags: enabled ? 1 : 0,
                affinity: switch (dragAxis) {
                  Present(value: final axis) => axis,
                  Empty() => null,
                },
                dragAnchorStrategy: pointerDragAnchorStrategy,
                onDragStarted: () => drag.startMoving(index, item.shape),
                onDraggableCanceled: (_, _) => drag.cancel(index),
                // The carried piece is drawn over the whole screen instead.
                feedback: const SizedBox.shrink(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: enabled ? toggle : null,
                  child: ListenableBuilder(
                    listenable: drag.trayLook,
                    builder: (context, piece) => Transform.translate(
                      offset: Offset(drag.shakeOf(index), 0),
                      child: Opacity(
                        opacity: drag.carries(index) ? 0.3 : 1,
                        child: piece,
                      ),
                    ),
                    child: HintedTrayItem(
                      index: index,
                      child: _Piece(item: item),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (item.rotatable)
            TurnButtonsHint(
              index: index,
              builder: (context, pulse) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _RotateButton(
                    tooltip: l10n.gameRotateCounterclockwise,
                    icon: Icons.rotate_left_rounded,
                    pulse: pulse,
                    onPressed: enabled
                        ? () => onRotate(index, clockwise: false)
                        : null,
                  ),
                  _RotateButton(
                    tooltip: l10n.gameRotateClockwise,
                    icon: Icons.rotate_right_rounded,
                    pulse: pulse,
                    onPressed: enabled
                        ? () => onRotate(index, clockwise: true)
                        : null,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Piece extends StatelessWidget {
  const _Piece({required this.item});

  static const Size size = Size(96, 72);

  /// The room around the piece: the border and the padding.
  static const double margin = _border + _padding;
  static const double _border = 2;
  static const double _padding = 6;

  final TrayItemView item;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Container(
      width: size.width,
      height: size.height,
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.buttonRadius),
        border: Border.all(
          color: item.selected ? tokens.accentText : Colors.transparent,
          width: _border,
        ),
      ),
      child: CustomPaint(
        painter: HexBoardPainter(board: item.shape, theme: tokens),
      ),
    );
  }
}

class _RotateButton extends StatelessWidget {
  const _RotateButton({
    required this.tooltip,
    required this.icon,
    required this.pulse,
    required this.onPressed,
  });

  /// How much a button grows when the idle hint points at it.
  static const double _growth = 0.25;

  final String tooltip;
  final IconData icon;

  /// How much the idle hint points at the button, from 0 to 1.
  final double pulse;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final calm = MediaQuery.disableAnimationsOf(context);
    return Transform.scale(
      scale: calm ? 1 : 1 + _growth * pulse,
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon),
        color: Color.lerp(tokens.hudLabel, tokens.accentText, pulse),
        style: IconButton.styleFrom(minimumSize: const Size.square(48)),
        onPressed: onPressed,
      ),
    );
  }
}
