/// A background music track: its id, its bundled file and how loud the file
/// is compared with the others.
final class MusicTrack {
  const MusicTrack({required this.id, required this.file, this.gain = 1.0});

  /// The id saved in the settings.
  final String id;

  /// The file, as declared in `pubspec.yaml`.
  final String file;

  /// From 0 to 1: lowers a track that was recorded louder than the others.
  final double gain;
}

/// The tracks the player can choose from. The first one is the default.
abstract final class MusicTracks {
  static const List<MusicTrack> all = [
    MusicTrack(id: 'guitar', file: 'assets/audio/music/guitar.ogg'),
    MusicTrack(id: 'uke', file: 'assets/audio/music/uke.ogg'),
    MusicTrack(id: 'piano', file: 'assets/audio/music/piano.ogg'),
  ];

  /// The music stays behind the effects: at the top of the bar the music
  /// plays at this share of the full volume.
  static const double level = 0.6;

  /// The track with this id, or the first one when there is none: a track
  /// that was removed in a later version cannot break the music.
  static MusicTrack of(String id) =>
      all.firstWhere((track) => track.id == id, orElse: () => all.first);

  /// The loudest the music with this track id may play, from 0 to 1.
  static double levelOf(String id) => level * of(id).gain;
}
