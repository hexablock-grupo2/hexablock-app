import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import 'recording_sound_player.dart';

final class _UnknownEvent extends GameEvent {
  const _UnknownEvent();

  @override
  String name() => 'something-new';
}

void main() {
  late RecordingSoundPlayer effects;
  late AudioFacade audio;

  setUp(() {
    effects = RecordingSoundPlayer();
    audio = AudioFacade(music: RecordingSoundPlayer(), effects: effects);
  });

  // Every event of every variant, plus the two the engine shares.
  final events = <String, GameEvent>{
    'hexa-lines piece-placed': const PiecePlaced(3),
    'hexa-lines line-cleared': LineCleared(const [], 4),
    'hexa-merge tile-merged': const TileMerged(HexCoord(0, 0), 4),
    'hexa-merge tile-spawned': const TileSpawned(HexCoord(1, 0), 2),
    'hexa-sort stack-merged': const StackMerged(
      HexCoord(0, 0),
      HexCoord(1, 0),
      TileColor.red,
      3,
    ),
    'hexa-sort stack-completed': const StackCompleted(
      HexCoord(0, 0),
      TileColor.blue,
    ),
    'hexa-fit fit-piece-placed': const FitPiecePlaced(PieceId(1)),
    'hexa-fit fit-piece-removed': const FitPieceRemoved(PieceId(1)),
    'shared move-rejected': const MoveWasRejected(RejectionReason('blocked')),
    'shared game-over': const GameOver(GameOutcome.defeat),
  };

  group('default sounds', () {
    for (final MapEntry(key: label, value: event) in events.entries) {
      // should_play_sound_when_<event>_happens
      test('should_play_sound_when_${label.split(' ').last}_happens', () async {
        // Arrange
        final listener = AudioEventListener(audio);

        // Act
        listener.onEvent(event);
        await Future<void>.value();

        // Assert
        final sound = AudioEventListener.defaultSounds[event.name()];
        expect(sound, isNotNull);
        expect(effects.calls, ['play:$sound']);
      });
    }

    // should_have_a_sound_for_every_event_when_default_sounds_are_read
    test(
      'should_have_a_sound_for_every_event_when_default_sounds_are_read',
      () {
        // Arrange
        final names = events.values.map((event) => event.name()).toSet();

        // Act
        final mapped = AudioEventListener.defaultSounds.keys.toSet();

        // Assert
        expect(mapped, names);
      },
    );
  });

  group('mapping', () {
    // should_play_nothing_when_event_has_no_sound
    test('should_play_nothing_when_event_has_no_sound', () async {
      // Arrange
      final listener = AudioEventListener(audio);

      // Act
      listener.onEvent(const _UnknownEvent());
      await Future<void>.value();

      // Assert
      expect(effects.calls, isEmpty);
    });

    // should_play_configured_sound_when_table_is_given
    test('should_play_configured_sound_when_table_is_given', () async {
      // Arrange
      final listener = AudioEventListener(audio, const {
        'something-new': 'boom',
      });

      // Act
      listener.onEvent(const _UnknownEvent());
      await Future<void>.value();

      // Assert
      expect(effects.calls, ['play:boom']);
    });

    // should_play_nothing_when_sound_muted_and_event_happens
    test('should_play_nothing_when_sound_muted_and_event_happens', () async {
      // Arrange
      final listener = AudioEventListener(audio);
      await audio.setSoundMuted(true);
      effects.calls.clear();

      // Act
      listener.onEvent(LineCleared(const [], 1));
      await Future<void>.value();

      // Assert
      expect(effects.calls, isEmpty);
    });

    // should_not_throw_when_player_fails
    test('should_not_throw_when_player_fails', () async {
      // Arrange
      final failing = AudioFacade(
        music: RecordingSoundPlayer(),
        effects: FailingSoundPlayer(),
      );
      final listener = AudioEventListener(failing);

      // Act
      void act() => listener.onEvent(const GameOver(GameOutcome.victory));

      // Assert: no error here, and none reaches the zone afterwards.
      expect(act, returnsNormally);
      await Future<void>.delayed(Duration.zero);
    });
  });
}
