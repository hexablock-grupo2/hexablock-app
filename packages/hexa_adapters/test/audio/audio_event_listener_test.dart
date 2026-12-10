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

  // Every event of every variant, plus the two the engine shares, with the
  // sound id each one must play.
  final expected = <(GameEvent, String)>[
    (const PiecePlaced(3), 'place'),
    (LineCleared(const [], 4), 'clear'),
    (const TileMerged(HexCoord(0, 0), 4), 'merge'),
    (const TileSpawned(HexCoord(1, 0), 2), 'spawn'),
    (const StackPlaced(HexCoord(0, 0)), 'place'),
    (
      const StackMerged(HexCoord(0, 0), HexCoord(1, 0), TileColor.red, 3),
      'stack-merge',
    ),
    (const StackCompleted(HexCoord(0, 0), TileColor.blue), 'complete'),
    (const FitPiecePlaced(PieceId(1)), 'fit-place'),
    (const FitPieceRemoved(PieceId(1)), 'fit-remove'),
    (const MoveWasRejected(RejectionReason('blocked')), 'rejected'),
    (const GameOver(GameOutcome.defeat), 'game-over'),
  ];

  group('default sounds', () {
    for (final (event, sound) in expected) {
      test('should_play_${sound}_sound_when_${event.name()}_happens', () async {
        // Arrange
        final listener = AudioEventListener(audio);

        // Act
        listener.onEvent(event);
        await Future<void>.value();

        // Assert
        expect(effects.calls, ['play:$sound']);
      });
    }

    test(
      'should_have_a_sound_for_every_event_when_default_sounds_are_read',
      () {
        // Arrange
        final names = expected.map((row) => row.$1.name()).toSet();

        // Act
        final mapped = AudioEventListener.defaultSounds.keys.toSet();

        // Assert
        expect(mapped, names);
      },
    );
  });

  group('mapping', () {
    test('should_play_nothing_when_event_has_no_sound', () async {
      // Arrange
      final listener = AudioEventListener(audio);

      // Act
      listener.onEvent(const _UnknownEvent());
      await Future<void>.value();

      // Assert
      expect(effects.calls, isEmpty);
    });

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

    test('should_play_nothing_when_sound_muted_and_event_happens', () async {
      // Arrange
      final listener = AudioEventListener(audio);
      await audio.setSoundMuted(true);

      // Act
      listener.onEvent(LineCleared(const [], 1));
      await Future<void>.value();

      // Assert
      expect(effects.calls.where((call) => call.startsWith('play')), isEmpty);
    });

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
