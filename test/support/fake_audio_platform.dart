import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// One call the audioplayers plugin sent to the platform.
class AudioCall {
  const AudioCall(this.method, this.playerId, this.arguments);

  final String method;
  final String playerId;
  final Map<Object?, Object?> arguments;

  @override
  String toString() => '$method($playerId, $arguments)';
}

/// Stands in for the native side of `audioplayers`: it records every call
/// sent through the plugin's channels and answers the way a device does, so
/// the real Dart plugin code runs without a device.
class FakeAudioPlatform {
  FakeAudioPlatform(this._binding);

  static const String _channelName = 'xyz.luan/audioplayers';
  static const String _globalChannelName = 'xyz.luan/audioplayers.global';

  final TestWidgetsFlutterBinding _binding;
  final List<AudioCall> calls = [];
  final Map<String, MockStreamHandlerEventSink> _sinks = {};
  final Set<String> _created = {};
  late final Directory _temp;

  /// While it is set, `method` calls wait for it before they answer.
  final Map<String, Completer<void>> _gates = {};

  /// Methods whose next call fails.
  final Set<String> _failing = {};

  /// What every player answers about its file: how long it is and where it
  /// is now. Null until a test sets them, as on a device that cannot tell.
  Duration? length;
  Duration? position;

  /// Starts answering. Call [uninstall] in a tear-down.
  void install() {
    _temp = Directory.systemTemp.createTempSync('hexablock_audio_');
    final messenger = _binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async =>
          call.method == 'getTemporaryDirectory' ? _temp.path : null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel(_channelName),
      _answer,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel(_globalChannelName),
      (call) async => null,
    );
    messenger.setMockStreamHandler(
      const EventChannel('$_globalChannelName/events'),
      MockStreamHandler.inline(onListen: (arguments, events) {}),
    );
  }

  void uninstall() {
    final messenger = _binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
    messenger.setMockMethodCallHandler(const MethodChannel(_channelName), null);
    for (final id in _created) {
      messenger.setMockStreamHandler(
        EventChannel('$_channelName/events/$id'),
        null,
      );
    }
    _temp.deleteSync(recursive: true);
  }

  /// The calls of [method], in order, optionally of one player.
  List<AudioCall> callsOf(String method, {String? playerId}) => [
    for (final call in calls)
      if (call.method == method &&
          (playerId == null || call.playerId == playerId))
        call,
  ];

  /// The players created so far, in order.
  List<String> get playerIds => [
    for (final call in calls)
      if (call.method == 'create') call.playerId,
  ];

  /// Whether a player that was created is still getting its file, which is
  /// read and written for real.
  bool get isLoading {
    const ready = {'setSourceUrl', 'stop', 'dispose'};
    final pending = playerIds.toSet();
    for (final call in calls) {
      if (ready.contains(call.method)) {
        pending.remove(call.playerId);
      }
    }
    return pending.isNotEmpty;
  }

  /// Makes every call of [method] wait until the returned function is called.
  void Function() hold(String method) {
    final gate = Completer<void>();
    _gates[method] = gate;
    return () {
      _gates.remove(method);
      gate.complete();
    };
  }

  /// Makes the next call of [method] fail the way a device error does. The
  /// call is still recorded.
  void failNext(String method) => _failing.add(method);

  /// Completes when the plugin has sent a call of [method].
  Future<void> untilCalled(String method) async {
    while (callsOf(method).isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<Object?> _answer(MethodCall call) async {
    final arguments = call.arguments as Map<Object?, Object?>;
    final playerId = arguments['playerId']! as String;
    calls.add(AudioCall(call.method, playerId, arguments));
    await _gates[call.method]?.future;
    if (_failing.remove(call.method)) {
      throw PlatformException(code: 'fake-failure', message: call.method);
    }
    switch (call.method) {
      case 'create':
        _created.add(playerId);
        _binding.defaultBinaryMessenger.setMockStreamHandler(
          EventChannel('$_channelName/events/$playerId'),
          MockStreamHandler.inline(
            // What these return is sent to the plugin, so they return nothing.
            onListen: (arguments, events) {
              _sinks[playerId] = events;
            },
            onCancel: (arguments) {
              _sinks.remove(playerId);
            },
          ),
        );
      case 'setSourceUrl':
        // A player that is disposed while its file loads hears nothing more.
        while (!_sinks.containsKey(playerId) &&
            callsOf('dispose', playerId: playerId).isEmpty) {
          await Future<void>.delayed(Duration.zero);
        }
        _sinks[playerId]?.success({'event': 'audio.onPrepared', 'value': true});
      case 'getDuration':
        return length?.inMilliseconds;
      case 'getCurrentPosition':
        return position?.inMilliseconds;
    }
    return null;
  }
}
