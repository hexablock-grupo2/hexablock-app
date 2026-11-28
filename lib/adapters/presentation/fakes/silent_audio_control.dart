// FAKE: no audio is played yet; it only remembers the mute switches.
// Replace with an adapter over an audio package once approved.

import '../settings/settings_ports.dart';

class SilentAudioControl implements IAudioControl {
  bool soundMuted = false;
  bool musicMuted = false;

  @override
  void setSoundMuted(bool muted) => soundMuted = muted;

  @override
  void setMusicMuted(bool muted) => musicMuted = muted;
}
