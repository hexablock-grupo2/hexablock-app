import 'package:hexa_engine/hexa_engine.dart';

/// Keeps every event it hears, in order.
final class RecordingListener implements IGameEventListener {
  final List<GameEvent> events = [];

  @override
  void onEvent(GameEvent event) => events.add(event);

  /// The names of the events heard.
  List<String> get names => [for (final event in events) event.name()];
}
