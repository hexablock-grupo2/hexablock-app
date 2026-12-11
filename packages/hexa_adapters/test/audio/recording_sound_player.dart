import 'package:hexa_adapters/hexa_adapters.dart';

/// A sound player that writes down what it was asked, like `play:place`.
final class RecordingSoundPlayer implements ISoundPlayer {
  final List<String> calls = [];

  /// While it is true, [loop] fails after it is written down.
  bool loopFails = false;

  @override
  Future<void> prepare(Set<String> sounds) async =>
      calls.add('prepare:${sounds.join(',')}');

  @override
  Future<void> play(String sound) async => calls.add('play:$sound');

  @override
  Future<void> loop(String sound) async {
    calls.add('loop:$sound');
    if (loopFails) {
      throw StateError('no audio');
    }
  }

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<void> setVolume(double volume) async => calls.add('volume:$volume');
}

/// A sound player whose every call throws at once, before any future.
final class ThrowingSoundPlayer implements ISoundPlayer {
  @override
  Future<void> prepare(Set<String> sounds) => throw StateError('no audio');

  @override
  Future<void> play(String sound) => throw StateError('no audio');

  @override
  Future<void> loop(String sound) => throw StateError('no audio');

  @override
  Future<void> stop() => throw StateError('no audio');

  @override
  Future<void> setVolume(double volume) => throw StateError('no audio');
}

/// A sound player whose every call fails, like a plugin without a device.
final class FailingSoundPlayer implements ISoundPlayer {
  @override
  Future<void> prepare(Set<String> sounds) =>
      Future.error(StateError('no audio'));

  @override
  Future<void> play(String sound) => Future.error(StateError('no audio'));

  @override
  Future<void> loop(String sound) => Future.error(StateError('no audio'));

  @override
  Future<void> stop() => Future.error(StateError('no audio'));

  @override
  Future<void> setVolume(double volume) => Future.error(StateError('no audio'));
}
