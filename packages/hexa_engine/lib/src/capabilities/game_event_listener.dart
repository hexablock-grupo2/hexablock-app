import '../events/game_event.dart';

/// Reacts to what happens in a game (Observer). The engine notifies its
/// listeners without knowing what they do; the sound is one of them.
abstract interface class IGameEventListener {
  void onEvent(GameEvent event);
}
