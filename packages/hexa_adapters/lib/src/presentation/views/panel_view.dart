import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import 'board_view.dart';
import 'value_equality.dart';

/// One value of the HUD, such as `PIECES 2/5`.
///
/// [key] names the value (`stat.pieces`, `stat.goals`, `stat.streak`,
/// `stat.score`, `stat.moves`). The screen looks up its label by the key and
/// shows the key itself when it has no label, so a new value is a new
/// translation, not new code.
@immutable
final class StatView {
  const StatView(this.key, this.value, {this.total = const Optional.empty()});

  final String key;
  final int value;

  /// Shown as `value/total` when present.
  final Optional<int> total;

  @override
  bool operator ==(Object other) =>
      other is StatView &&
      other.key == key &&
      other.value == value &&
      other.total == total;

  @override
  int get hashCode => Object.hash(key, value, total);
}

/// One piece or stack offered in the tray.
@immutable
final class TrayItemView {
  const TrayItemView({
    required this.shape,
    required this.selected,
    this.rotatable = false,
  });

  /// The cells of the item as offsets from its anchor, which is (0, 0), as
  /// in the engine's `Piece`. Placing the item puts the anchor on the cell
  /// given by `PlaceTrayItem`.
  final BoardView shape;

  /// Whether the player picked it to place it next.
  final bool selected;

  /// Whether the screen offers to rotate it.
  final bool rotatable;

  @override
  bool operator ==(Object other) =>
      other is TrayItemView &&
      other.shape == shape &&
      other.selected == selected &&
      other.rotatable == rotatable;

  @override
  int get hashCode => Object.hash(shape, selected, rotatable);
}

/// What the tray under the board offers.
///
/// [key] names the tray for its title (`tray.pieces`, `tray.nextStack`, or
/// `tray.none` when the game has no tray), looked up like [StatView.key].
/// [items] is not copied, so whoever builds the tray must not change the
/// list afterwards.
@immutable
final class TrayView {
  const TrayView(this.key, this.items);

  /// A game without a tray.
  static const TrayView none = TrayView('tray.none', []);

  final String key;
  final List<TrayItemView> items;

  @override
  bool operator ==(Object other) =>
      other is TrayView && other.key == key && sameElements(other.items, items);

  @override
  int get hashCode => Object.hash(key, Object.hashAll(items));
}

/// Everything around the board that changes between variants: the tray and
/// the HUD values.
///
/// [stats] is not copied, so whoever builds the panel must not change the
/// list afterwards.
@immutable
final class PanelView {
  const PanelView({required this.tray, required this.stats});

  /// No tray and no HUD values.
  static const PanelView empty = PanelView(tray: TrayView.none, stats: []);

  final TrayView tray;
  final List<StatView> stats;

  @override
  bool operator ==(Object other) =>
      other is PanelView &&
      other.tray == tray &&
      sameElements(other.stats, stats);

  @override
  int get hashCode => Object.hash(tray, Object.hashAll(stats));
}
