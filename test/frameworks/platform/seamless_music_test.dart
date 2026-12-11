import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/platform/audio_backend.dart';
import 'package:hexablock_app/frameworks/platform/audio_lifecycle_observer.dart';
import 'package:hexablock_app/frameworks/platform/plugin_sound_player.dart';
import 'package:hexablock_app/frameworks/platform/seamless_music.dart';

const Duration _length = Duration(seconds: 85);
const Duration _tenSeconds = Duration(seconds: 10);

/// A player whose loop moves with the time of the test.
class _FakePlayer implements LoopBackend {
  _FakePlayer(this._phone, this.volume, {required this.mixWithOthers});

  final _Phone _phone;
  final bool mixWithOthers;
  double volume;
  String file = '';
  bool _looping = false;
  bool _held = false;
  bool disposed = false;

  /// How far the loop was when it last started to move, and when that was.
  Duration _from = Duration.zero;
  Duration _since = Duration.zero;

  bool get sounding => _looping && !_held && !disposed;

  Duration get position => Duration(
    microseconds:
        (sounding ? _from + _phone.now - _since : _from).inMicroseconds %
        _length.inMicroseconds,
  );

  void _move(void Function() change) {
    _from = position;
    _since = _phone.now;
    change();
  }

  @override
  Future<void> playLooped(String file) async {
    await _phone.loadGate?.future;
    if (_phone.failing) {
      throw StateError('no audio device');
    }
    this.file = file;
    _move(() => _looping = true);
  }

  @override
  Future<void> pause() async => _move(() => _held = true);

  @override
  Future<void> resume() async {
    if (_phone.failing) {
      throw StateError('no audio device');
    }
    _move(() => _held = false);
  }

  @override
  Future<void> stop() async => _move(() => _looping = false);

  @override
  Future<void> dispose() async => disposed = true;

  @override
  Future<void> setVolume(double volume) async {
    if (_phone.failing) {
      throw StateError('no audio device');
    }
    this.volume = volume;
  }

  @override
  Future<Optional<LoopProgress>> progress() async => switch (_phone.length) {
    null => const Optional.empty(),
    final length => Optional.of(
      LoopProgress(length: length, position: position),
    ),
  };

  @override
  Future<void> prepare(List<String> files) async {}

  @override
  Future<void> playOnce(String file) async {}
}

/// The players that were made, and how the device answers.
class _Phone {
  _Phone(this._tester) : _start = _tester.binding.clock.now();

  final WidgetTester _tester;
  final DateTime _start;
  final List<_FakePlayer> players = [];

  /// Null on a device that does not know how long a track is.
  Duration? length = _length;

  bool failing = false;

  /// While it is set, a loop waits for it before it starts.
  Completer<void>? loadGate;

  Duration get now => _tester.binding.clock.now().difference(_start);

  List<_FakePlayer> get sounding => [
    for (final player in players)
      if (player.sounding) player,
  ];

  /// The players that were not thrown away.
  List<_FakePlayer> get alive => [
    for (final player in players)
      if (!player.disposed) player,
  ];

  SeamlessMusic get music => _music;

  late final SeamlessMusic _music = SeamlessMusic(({
    required volume,
    required mixWithOthers,
  }) {
    final player = _FakePlayer(this, volume, mixWithOthers: mixWithOthers);
    players.add(player);
    return player;
  });

  Future<void> wait(Duration time) => _tester.pump(time);

  /// Plays a track until it is 2 s from its end: half of the overlap.
  Future<void> playToTheOverlap() async {
    await music.playLooped('guitar');
    await wait(_length - const Duration(seconds: 4));
    await wait(const Duration(seconds: 2));
  }
}

/// The framework fails a test that leaves a timer running.
void _musicTest(String name, Future<void> Function(_Phone phone) body) =>
    testWidgets(name, (tester) async {
      final phone = _Phone(tester);
      await body(phone);
      await phone.music.stop();
    });

void main() {
  group('SeamlessMusic when a track repeats', () {
    _musicTest('should_play_one_loop_when_the_music_starts', (phone) async {
      // Arrange
      await phone.music.setVolume(0.4);

      // Act
      await phone.music.playLooped('guitar');

      // Assert
      final player = phone.sounding.single;
      expect(player.file, 'guitar');
      expect(player.volume, 0.4);
      expect(player.mixWithOthers, isFalse);
    });

    _musicTest('should_play_one_loop_when_the_repeat_is_far', (phone) async {
      // Arrange
      await phone.music.playLooped('guitar');

      // Act
      await phone.wait(const Duration(seconds: 80));

      // Assert
      expect(phone.sounding, hasLength(1));
    });

    _musicTest('should_cross_the_volumes_when_the_track_repeats', (
      phone,
    ) async {
      // Arrange
      await phone.music.setVolume(0.4);

      // Act
      await phone.playToTheOverlap();

      // Assert
      final [old, next] = phone.sounding;
      expect(next.file, 'guitar');
      expect(old.volume, closeTo(0.2, 0.02));
      expect(next.volume, closeTo(0.2, 0.02));
    });

    _musicTest('should_leave_one_loop_when_the_overlap_ends', (phone) async {
      // Arrange
      await phone.music.setVolume(0.4);
      await phone.playToTheOverlap();

      // Act
      await phone.wait(const Duration(seconds: 3));

      // Assert
      expect(phone.sounding.single, same(phone.players.last));
      expect(phone.players.first.disposed, isTrue);
      expect(phone.sounding.single.volume, 0.4);
    });

    _musicTest('should_overlap_again_when_the_track_repeats_again', (
      phone,
    ) async {
      // Arrange
      await phone.playToTheOverlap();
      await phone.wait(const Duration(seconds: 3));

      // Act
      await phone.wait(const Duration(seconds: 77));
      await phone.wait(const Duration(seconds: 1));

      // Assert
      expect(phone.players, hasLength(3));
      expect(phone.sounding, hasLength(2));
    });

    // Android pauses the player that loses the audio focus.
    _musicTest('should_not_take_the_focus_when_the_next_loop_joins', (
      phone,
    ) async {
      // Arrange

      // Act
      await phone.playToTheOverlap();

      // Assert
      expect(phone.players.last.mixWithOthers, isTrue);
    });

    _musicTest('should_just_loop_when_the_length_is_unknown', (phone) async {
      // Arrange
      phone.length = null;
      await phone.music.playLooped('guitar');

      // Act
      await phone.wait(const Duration(minutes: 5));

      // Assert
      expect(phone.players, hasLength(1));
      expect(phone.sounding, hasLength(1));
    });

    _musicTest('should_just_loop_when_the_track_is_short', (phone) async {
      // Arrange
      phone.length = const Duration(seconds: 3);
      await phone.music.playLooped('guitar');

      // Act
      await phone.wait(const Duration(minutes: 5));

      // Assert
      expect(phone.players, hasLength(1));
    });

    _musicTest('should_go_on_with_the_loop_when_the_next_one_fails', (
      phone,
    ) async {
      // Arrange
      await phone.music.setVolume(0.4);
      await phone.music.playLooped('guitar');
      phone.failing = true;

      // Act
      await phone.wait(_length - const Duration(seconds: 4));
      await phone.wait(_tenSeconds);

      // Assert
      expect(phone.players, hasLength(2));
      expect(phone.sounding.single, same(phone.players.first));
      expect(phone.sounding.single.volume, 0.4);
    });

    _musicTest('should_wait_longer_when_the_phone_held_the_music_meanwhile', (
      phone,
    ) async {
      // Arrange: a call holds the player itself, without telling the app.
      await phone.music.playLooped('guitar');
      await phone.players.single.pause();
      await phone.wait(_tenSeconds);
      await phone.players.single.resume();

      // Act: the overlap was due after 71 s more, and now it is after 81 s.
      await phone.wait(const Duration(seconds: 75));
      final early = phone.sounding.length;
      await phone.wait(const Duration(seconds: 8));

      // Assert
      expect(early, 1);
      expect(phone.sounding, hasLength(2));
    });

    _musicTest('should_go_on_with_the_loop_when_the_next_one_is_slow', (
      phone,
    ) async {
      // Arrange
      await phone.music.playLooped('guitar');
      phone.loadGate = Completer<void>();

      // Act
      await phone.wait(_length - const Duration(seconds: 4));
      await phone.wait(const Duration(seconds: 20));

      // Assert
      expect(phone.sounding.single, same(phone.players.first));
      expect(phone.sounding.single.volume, 1.0);

      // Act: it is ready at last.
      phone.loadGate!.complete();
      await phone.wait(const Duration(seconds: 1));
      final during = phone.sounding.length;
      await phone.wait(const Duration(seconds: 5));

      // Assert
      expect(during, 2);
      expect(phone.sounding.single, same(phone.players.last));
      expect(phone.sounding.single.volume, 1.0);
    });
  });

  group('SeamlessMusic while the next loop loads', () {
    /// How a load that something interrupted ends at last.
    final endings = <String, void Function(Completer<void> load)>{
      'fails': (load) => load.completeError(StateError('no audio device')),
      'times_out': (load) => load.completeError(TimeoutException('slow')),
      'ends_late': (load) => load.complete(),
    };

    /// Starts the guitar and then a load that does not end: the piano's, or
    /// the guitar's when it repeats.
    Future<Completer<void>> startToLoad(
      _Phone phone, {
      required bool change,
    }) async {
      await phone.music.playLooped('guitar');
      final load = phone.loadGate = Completer<void>();
      if (change) {
        unawaited(phone.music.playLooped('piano').onError((_, _) {}));
      } else {
        await phone.wait(_length - const Duration(seconds: 4));
      }
      await phone.wait(const Duration(seconds: 1));
      expect(phone.players, hasLength(2));
      // The next load is as fast as any.
      phone.loadGate = null;
      return load;
    }

    for (final MapEntry(key: how, value: end) in endings.entries) {
      for (final change in [false, true]) {
        final what = '${how}_${change ? 'in_a_change' : 'in_a_repeat'}';
        final wanted = change ? 'piano' : 'guitar';

        _musicTest(
          'should_keep_the_music_held_when_hidden_and_the_load_$what',
          (phone) async {
            // Arrange
            final load = await startToLoad(phone, change: change);

            // Act
            await phone.music.pause();
            end(load);
            await phone.wait(_tenSeconds);

            // Assert: the guitar is ready to go on, and nothing is heard.
            expect(phone.sounding, isEmpty);
            expect(phone.alive.single, same(phone.players.first));
          },
        );

        _musicTest('should_hear_one_loop_when_shown_after_the_load_$what', (
          phone,
        ) async {
          // Arrange
          final load = await startToLoad(phone, change: change);
          await phone.music.pause();
          end(load);
          await phone.wait(_tenSeconds);

          // Act
          await phone.music.resume();
          await phone.wait(_tenSeconds);

          // Assert
          expect(phone.sounding.single.file, wanted);
          expect(phone.sounding.single.volume, 1.0);
          expect(phone.alive, hasLength(1));
        });

        _musicTest('should_hear_one_loop_when_shown_before_the_load_$what', (
          phone,
        ) async {
          // Arrange
          final load = await startToLoad(phone, change: change);
          await phone.music.pause();
          await phone.music.resume();

          // Act
          end(load);
          await phone.wait(_tenSeconds);

          // Assert
          expect(phone.sounding.single.file, wanted);
          expect(phone.sounding.single.volume, 1.0);
          expect(phone.alive, hasLength(1));
        });

        _musicTest('should_stay_silent_when_muted_and_the_load_$what', (
          phone,
        ) async {
          // Arrange
          final load = await startToLoad(phone, change: change);

          // Act
          await phone.music.stop();
          end(load);
          await phone.wait(_tenSeconds);

          // Assert
          expect(phone.alive, isEmpty);
        });

        _musicTest('should_hear_one_loop_when_unmuted_after_the_load_$what', (
          phone,
        ) async {
          // Arrange
          final load = await startToLoad(phone, change: change);
          await phone.music.stop();
          end(load);

          // Act
          await phone.music.playLooped('guitar');
          await phone.wait(_tenSeconds);

          // Assert
          expect(phone.sounding.single.volume, 1.0);
          expect(phone.alive, hasLength(1));
        });

        _musicTest('should_follow_the_bar_when_moved_and_the_load_$what', (
          phone,
        ) async {
          // Arrange
          final load = await startToLoad(phone, change: change);

          // Act
          await phone.music.setVolume(0.2);
          final heard = phone.sounding.single.volume;
          end(load);
          await phone.wait(_tenSeconds);

          // Assert
          expect(heard, 0.2);
          expect(phone.sounding.single.volume, 0.2);
          expect(phone.alive, hasLength(1));
        });

        _musicTest(
          'should_hear_the_last_track_when_chosen_and_the_load_$what',
          (phone) async {
            // Arrange
            final load = await startToLoad(phone, change: change);

            // Act
            final changing = phone.music.playLooped('uke');
            final during = phone.sounding.length;
            await changing;
            end(load);
            await phone.wait(_tenSeconds);

            // Assert: the guitar goes on until the ukulele is ready.
            expect(during, 1);
            expect(phone.sounding.single.file, 'uke');
            expect(phone.sounding.single.volume, 1.0);
            expect(phone.alive, hasLength(1));
          },
        );
      }
    }

    _musicTest('should_start_the_music_when_hidden_during_the_first_load', (
      phone,
    ) async {
      // Arrange
      final load = phone.loadGate = Completer<void>();
      unawaited(phone.music.playLooped('guitar').onError((_, _) {}));
      await phone.music.pause();
      load.completeError(StateError('no audio device'));
      phone.loadGate = null;
      await phone.wait(_tenSeconds);
      final hidden = phone.alive.length;

      // Act
      await phone.music.resume();
      await phone.wait(const Duration(seconds: 1));

      // Assert
      expect(hidden, 0);
      expect(phone.sounding.single.file, 'guitar');
    });

    _musicTest('should_try_again_when_the_first_load_failed_on_every_show', (
      phone,
    ) async {
      // Arrange
      phone.failing = true;
      await expectLater(phone.music.playLooped('guitar'), throwsStateError);
      await phone.music.pause();
      await phone.music.resume();
      await phone.wait(const Duration(seconds: 1));
      await phone.music.pause();
      phone.failing = false;

      // Act
      await phone.music.resume();
      await phone.wait(const Duration(seconds: 1));

      // Assert
      expect(phone.sounding.single.file, 'guitar');
    });

    // The app tells the sounds that it is hidden or shown one at a time, so
    // showing it must not wait for a load.
    for (final change in [false, true]) {
      _musicTest('should_stay_silent_when_shown_and_hidden_at_once_in_a_'
          '${change ? 'change' : 'repeat'}', (phone) async {
        // Arrange
        final player = PluginSoundPlayer.music(phone.music);
        final lifecycle = AudioLifecycleObserver([player]);
        await player.loop('guitar');
        phone.loadGate = Completer<void>();
        if (change) {
          unawaited(player.loop('piano'));
        } else {
          await phone.wait(_length - const Duration(seconds: 4));
        }
        await phone.wait(const Duration(seconds: 1));

        // Act
        lifecycle
          ..didChangeAppLifecycleState(AppLifecycleState.hidden)
          ..didChangeAppLifecycleState(AppLifecycleState.resumed)
          ..didChangeAppLifecycleState(AppLifecycleState.hidden);
        await phone.wait(_tenSeconds);
        final hidden = phone.sounding.length;
        phone.loadGate!.complete();
        phone.loadGate = null;
        lifecycle.didChangeAppLifecycleState(AppLifecycleState.resumed);
        await phone.wait(_tenSeconds);

        // Assert
        expect(hidden, 0);
        expect(
          phone.sounding.single.file,
          contains(change ? 'piano' : 'guitar'),
        );
        expect(phone.alive, hasLength(1));
      });
    }

    _musicTest('should_be_silent_when_hidden_again_after_a_failed_change', (
      phone,
    ) async {
      // Arrange
      final load = await startToLoad(phone, change: true);
      await phone.music.pause();
      load.completeError(StateError('no audio device'));
      phone.loadGate = Completer<void>();
      final showing = phone.music.resume();
      await phone.wait(const Duration(seconds: 1));
      phone.loadGate!.completeError(StateError('no audio device'));
      await showing;
      final shown = phone.sounding.length;

      // Act
      await phone.music.pause();
      await phone.wait(_tenSeconds);

      // Assert: the guitar went on, and the failure was not worth an error.
      expect(shown, 1);
      expect(phone.sounding, isEmpty);
    });

    _musicTest('should_have_the_volume_when_the_bar_moves_in_the_first_load', (
      phone,
    ) async {
      // Arrange
      final load = phone.loadGate = Completer<void>();
      final starting = phone.music.playLooped('guitar');
      await phone.music.setVolume(0.2);

      // Act
      load.complete();
      await starting;

      // Assert
      expect(phone.sounding.single.volume, 0.2);
    });
  });

  group('SeamlessMusic when the track changes', () {
    _musicTest('should_hear_both_tracks_when_the_track_changes', (phone) async {
      // Arrange
      await phone.music.playLooped('guitar');

      // Act
      await phone.music.playLooped('piano');
      await phone.wait(const Duration(milliseconds: 250));

      // Assert
      final [old, next] = phone.sounding;
      expect(next.file, 'piano');
      expect(old.volume, closeTo(0.5, 0.01));
      expect(next.volume, closeTo(0.5, 0.01));
    });

    _musicTest('should_hear_only_the_new_track_when_half_a_second_passed', (
      phone,
    ) async {
      // Arrange
      await phone.music.playLooped('guitar');

      // Act
      await phone.music.playLooped('piano');
      await phone.wait(const Duration(milliseconds: 500));

      // Assert
      expect(phone.sounding.single.file, 'piano');
      expect(phone.sounding.single.volume, 1.0);
    });

    _musicTest('should_hear_only_the_last_track_when_many_are_chosen', (
      phone,
    ) async {
      // Arrange
      await phone.music.playLooped('guitar');

      // Act
      unawaited(phone.music.playLooped('piano'));
      unawaited(phone.music.playLooped('uke'));
      unawaited(phone.music.playLooped('guitar'));
      await phone.music.playLooped('piano');
      await phone.wait(const Duration(seconds: 1));

      // Assert
      expect(phone.sounding.single, same(phone.players.last));
      expect(phone.sounding.single.file, 'piano');
      expect(phone.sounding.single.volume, 1.0);
    });

    _musicTest('should_hear_only_the_new_track_when_changed_in_an_overlap', (
      phone,
    ) async {
      // Arrange
      await phone.playToTheOverlap();

      // Act
      await phone.music.playLooped('piano');
      await phone.wait(const Duration(seconds: 1));

      // Assert
      expect(phone.sounding.single.file, 'piano');
      expect(phone.sounding.single.volume, 1.0);
    });

    _musicTest('should_keep_the_old_track_when_the_new_one_fails', (
      phone,
    ) async {
      // Arrange
      await phone.music.playLooped('guitar');
      phone.failing = true;

      // Act
      final change = phone.music.playLooped('piano');

      // Assert
      await expectLater(change, throwsStateError);
      await phone.wait(_tenSeconds);
      expect(phone.sounding.single.file, 'guitar');
      expect(phone.sounding.single.volume, 1.0);
    });

    _musicTest('should_play_only_the_new_track_when_changed_while_held', (
      phone,
    ) async {
      // Arrange
      await phone.music.playLooped('guitar');
      await phone.music.pause();

      // Act
      await phone.music.playLooped('piano');

      // Assert
      expect(phone.sounding.single.file, 'piano');
      expect(phone.sounding.single.volume, 1.0);
      expect(phone.sounding.single.mixWithOthers, isFalse);
    });
  });

  // should_stay_silent_when_muted_or_hidden_during_the_overlap
  group('SeamlessMusic during an overlap', () {
    _musicTest('should_stay_silent_when_muted_during_the_overlap', (
      phone,
    ) async {
      // Arrange
      await phone.playToTheOverlap();

      // Act
      await phone.music.stop();
      await phone.wait(_tenSeconds);

      // Assert
      expect(phone.sounding, isEmpty);
      expect(phone.players.every((player) => player.disposed), isTrue);
    });

    _musicTest('should_start_one_track_when_unmuted_after_the_overlap', (
      phone,
    ) async {
      // Arrange
      await phone.playToTheOverlap();
      await phone.music.stop();
      await phone.wait(_tenSeconds);

      // Act
      await phone.music.playLooped('guitar');
      await phone.wait(_tenSeconds);

      // Assert
      expect(phone.sounding.single.volume, 1.0);
    });

    _musicTest('should_stay_silent_when_hidden_during_the_overlap', (
      phone,
    ) async {
      // Arrange
      await phone.playToTheOverlap();

      // Act
      await phone.music.pause();
      await phone.wait(_tenSeconds);

      // Assert
      expect(phone.sounding, isEmpty);
    });

    _musicTest('should_resume_one_track_when_shown_after_the_overlap', (
      phone,
    ) async {
      // Arrange
      await phone.music.setVolume(0.4);
      await phone.playToTheOverlap();
      await phone.music.pause();
      await phone.wait(_tenSeconds);

      // Act
      await phone.music.resume();
      await phone.wait(_tenSeconds);

      // Assert
      expect(phone.sounding.single.file, 'guitar');
      expect(phone.sounding.single.volume, 0.4);
    });

    _musicTest('should_stay_silent_when_muted_while_the_next_loop_loads', (
      phone,
    ) async {
      // Arrange
      await phone.music.playLooped('guitar');
      phone.loadGate = Completer<void>();
      await phone.wait(_length - const Duration(seconds: 4));

      // Act
      await phone.music.stop();
      phone.loadGate!.complete();
      await phone.wait(_tenSeconds);

      // Assert
      expect(phone.players, hasLength(2));
      expect(phone.sounding, isEmpty);
    });

    _musicTest('should_follow_the_bar_when_the_volume_changes', (phone) async {
      // Arrange
      await phone.playToTheOverlap();

      // Act
      await phone.music.setVolume(0.2);

      // Assert
      final [old, next] = phone.sounding;
      expect(old.volume, closeTo(0.1, 0.01));
      expect(next.volume, closeTo(0.1, 0.01));
      await phone.wait(const Duration(seconds: 3));
      expect(phone.sounding.single.volume, 0.2);
    });
  });

  group('SeamlessMusic while the app is hidden', () {
    _musicTest('should_stay_silent_when_the_repeat_would_come', (phone) async {
      // Arrange
      await phone.music.playLooped('guitar');
      await phone.music.pause();

      // Act
      await phone.wait(const Duration(minutes: 5));

      // Assert
      expect(phone.players, hasLength(1));
      expect(phone.sounding, isEmpty);
    });

    _musicTest('should_overlap_on_time_when_shown_again', (phone) async {
      // Arrange
      await phone.music.playLooped('guitar');
      await phone.wait(const Duration(seconds: 40));
      await phone.music.pause();
      await phone.wait(const Duration(minutes: 5));
      await phone.music.resume();

      // Act
      await phone.wait(const Duration(seconds: 40));
      final before = phone.sounding.length;
      await phone.wait(const Duration(seconds: 2));

      // Assert
      expect(before, 1);
      expect(phone.sounding, hasLength(2));
    });

    _musicTest('should_resume_when_the_first_resume_failed', (phone) async {
      // Arrange
      await phone.music.playLooped('guitar');
      await phone.music.pause();
      phone.failing = true;
      await expectLater(phone.music.resume(), throwsStateError);
      phone.failing = false;

      // Act
      await phone.music.resume();

      // Assert
      expect(phone.sounding, hasLength(1));
    });

    _musicTest('should_stay_silent_when_muted_and_then_shown', (phone) async {
      // Arrange
      await phone.music.playLooped('guitar');
      await phone.music.pause();
      await phone.music.stop();

      // Act
      await phone.music.resume();
      await phone.wait(_tenSeconds);

      // Assert
      expect(phone.sounding, isEmpty);
    });

    _musicTest('should_stay_silent_when_hidden_before_any_music', (
      phone,
    ) async {
      // Arrange
      await phone.music.pause();

      // Act
      await phone.music.resume();

      // Assert
      expect(phone.players, isEmpty);
    });
  });

  testWidgets('should_ask_for_no_frames_when_the_music_overlaps', (
    tester,
  ) async {
    // Arrange
    final phone = _Phone(tester);

    // Act
    await phone.playToTheOverlap();

    // Assert
    expect(phone.sounding, hasLength(2));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.binding.transientCallbackCount, 0);
    await phone.music.stop();
  });
}
