import 'package:meta/meta.dart';

/// Command: choose the track of the background music.
@immutable
final class ChooseMusic {
  const ChooseMusic(this.track);

  /// The id of the track, such as `guitar`.
  final String track;
}
