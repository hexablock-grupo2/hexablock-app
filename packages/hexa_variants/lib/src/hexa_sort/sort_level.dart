import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/invalid_level.dart';
import '../shared/tile_color.dart';

/// One Hexa Sort level: its board size, how many stacks to complete and
/// which colours appear. More colours make a level harder.
///
/// It can only be made by [SortLevelBuilder] (both live in this file, so
/// the constructor stays private): a level that exists is always valid.
final class SortLevel {
  SortLevel._(this.id, this.radius, this.goals, Iterable<TileColor> colors)
    : colors = List.unmodifiable(colors);

  final LevelId id;
  final int radius;

  /// How many stacks of ten chips of one colour win the level.
  final int goals;
  final List<TileColor> colors;
}

/// Builds a [SortLevel] step by step from a level file, and checks it once
/// at the end (Builder).
///
/// Mutable while it is being filled in; [build] answers the level, or why
/// its data is not valid.
final class SortLevelBuilder {
  SortLevelBuilder(this._id);

  final LevelId _id;
  var _radius = 2;
  var _goals = 1;
  var _colors = <TileColor>[];

  /// The board radius. The statement's board is radius 2 (19 cells).
  SortLevelBuilder withRadius(int radius) {
    _radius = radius;
    return this;
  }

  SortLevelBuilder withGoals(int goals) {
    _goals = goals;
    return this;
  }

  /// The colours that can appear. A colour given twice counts once.
  SortLevelBuilder withColors(List<TileColor> colors) {
    _colors = colors.toSet().toList();
    return this;
  }

  /// The level, or why its data is not valid: a radius below 1, no goal,
  /// or fewer than two colours (with one colour there is nothing to sort).
  Result<SortLevel, InvalidLevel> build() {
    if (_radius < 1) {
      return Failure(InvalidLevel('${_id.value}: radius must be 1 or more'));
    }
    if (_goals < 1) {
      return Failure(InvalidLevel('${_id.value}: needs at least one goal'));
    }
    if (_colors.length < 2) {
      return Failure(InvalidLevel('${_id.value}: needs at least two colours'));
    }
    return Success(SortLevel._(_id, _radius, _goals, _colors));
  }
}
