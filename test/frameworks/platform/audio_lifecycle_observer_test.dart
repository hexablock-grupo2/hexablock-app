import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/platform/audio_lifecycle_observer.dart';

/// Records the order of the calls it gets.
class _FakeSound implements PausableSound {
  _FakeSound(this.name, this.log, {this.fails = false, this.delay});

  final String name;
  final List<String> log;
  final bool fails;
  final Duration? delay;

  @override
  Future<void> pause() => _record('pause');

  @override
  Future<void> resume() => _record('resume');

  Future<void> _record(String call) async {
    if (delay != null) {
      await Future<void>.delayed(delay!);
    }
    log.add('$name.$call');
    if (fails) {
      throw StateError('no audio device');
    }
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> log;
  late AudioLifecycleObserver observer;

  setUp(() {
    log = [];
    observer = AudioLifecycleObserver([
      _FakeSound('music', log),
      _FakeSound('effects', log),
    ]);
  });

  group('AudioLifecycleObserver', () {
    test('should_pause_every_sound_when_the_app_is_hidden', () async {
      // Arrange

      // Act
      observer.didChangeAppLifecycleState(AppLifecycleState.hidden);
      await observer.idle;

      // Assert
      expect(log, ['music.pause', 'effects.pause']);
    });

    test('should_pause_every_sound_when_the_app_is_paused', () async {
      // Arrange

      // Act
      observer.didChangeAppLifecycleState(AppLifecycleState.paused);
      await observer.idle;

      // Assert
      expect(log, ['music.pause', 'effects.pause']);
    });

    test('should_resume_every_sound_when_the_app_is_resumed', () async {
      // Arrange

      // Act
      observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await observer.idle;

      // Assert
      expect(log, ['music.resume', 'effects.resume']);
    });

    test('should_do_nothing_when_the_app_is_only_inactive', () async {
      // Arrange

      // Act
      observer.didChangeAppLifecycleState(AppLifecycleState.inactive);
      observer.didChangeAppLifecycleState(AppLifecycleState.detached);
      await observer.idle;

      // Assert
      expect(log, isEmpty);
    });

    test('should_reach_the_other_sounds_when_one_cannot_be_held', () async {
      // Arrange
      final broken = AudioLifecycleObserver([
        _FakeSound('music', log, fails: true),
        _FakeSound('effects', log),
      ]);

      // Act
      broken.didChangeAppLifecycleState(AppLifecycleState.hidden);
      await broken.idle;

      // Assert
      expect(log, ['music.pause', 'effects.pause']);
    });

    test(
      'should_keep_the_order_when_the_app_is_hidden_and_shown_fast',
      () async {
        // Arrange
        final slow = AudioLifecycleObserver([
          _FakeSound('music', log, delay: const Duration(milliseconds: 20)),
        ]);

        // Act
        slow.didChangeAppLifecycleState(AppLifecycleState.hidden);
        slow.didChangeAppLifecycleState(AppLifecycleState.resumed);
        await slow.idle;

        // Assert
        expect(log, ['music.pause', 'music.resume']);
      },
    );
  });

  group('AudioLifecycleObserver attached to the binding', () {
    tearDown(() {
      observer.dispose();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    test('should_pause_and_resume_when_the_binding_changes_state', () async {
      // Arrange
      observer.start();

      // Act
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await observer.idle;
      final paused = log.toSet();
      log.clear();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await observer.idle;

      // Assert
      expect(paused, {'music.pause', 'effects.pause'});
      expect(log, ['music.resume', 'effects.resume']);
    });

    test('should_ignore_the_binding_when_it_is_disposed', () async {
      // Arrange
      observer.start();
      observer.dispose();

      // Act
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await observer.idle;

      // Assert
      expect(log, isEmpty);
    });
  });
}
