import 'package:meta/meta.dart';

/// A short message above the board, such as `+300`.
///
/// [key] names the message (for example `message.pointsGained`) and [args]
/// fills its placeholders (`{'points': 300}`). The screen looks up the text
/// by the key and shows the key itself when it has no text.
@immutable
final class GameMessageView {
  const GameMessageView(this.key, {this.args = const {}});

  final String key;
  final Map<String, int> args;
}
