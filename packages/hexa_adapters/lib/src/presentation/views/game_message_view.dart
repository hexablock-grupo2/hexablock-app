import 'package:meta/meta.dart';

import 'value_equality.dart';

/// A short message above the board, such as `+300`.
///
/// [key] names the message (for example `message.pointsGained`) and [args]
/// fills its placeholders (`{'points': 300}`). The screen looks up the text
/// by the key and shows the key itself when it has no text. [args] is not
/// copied, so whoever builds the message must not change the map afterwards.
@immutable
final class GameMessageView {
  const GameMessageView(this.key, {this.args = const {}});

  final String key;
  final Map<String, int> args;

  @override
  bool operator ==(Object other) =>
      other is GameMessageView &&
      other.key == key &&
      sameEntries(other.args, args);

  @override
  int get hashCode => Object.hash(key, hashEntries(args));
}
