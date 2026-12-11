import 'dart:io';
import 'dart:isolate';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/variant_fixtures.dart';

final class _Levels implements ILevelSource {
  @override
  Future<Result<List<LevelDto>, AppError>> levelsOf(GameId gameId) async =>
      const Success([]);

  @override
  Future<Result<void, AppError>> refresh(GameId gameId) async =>
      const Success(null);
}

final class _Submission implements ILeaderboardSubmission {
  @override
  List<ResultSubmissionDto> resultsOf(PlayerProgress progress) => const [];
}

/// What the tests check in every module, whatever its types are.
final class _ModuleCase {
  const _ModuleCase({
    required this.name,
    required this.descriptor,
    required this.sounds,
    required this.animationSounds,
    required this.factoryId,
    required this.capabilities,
    required this.hasLevels,
    required this.events,
    required this.startBoard,
    required this.cellCount,
    required this.startPanel,
    required this.firstMove,
    required this.restoredCells,
    required this.startCells,
    required this.progress,
    required this.result,
    required this.level,
    required this.stars,
  });

  final String name;
  final VariantDescriptor descriptor;
  final Map<String, String> sounds;

  /// The sound ids its animations may play. Empty when it has none.
  final Set<String> animationSounds;
  final GameId factoryId;
  final VariantCapabilities capabilities;
  final bool hasLevels;

  /// One instance of every event the variant can raise, with the shared ones.
  final List<GameEvent> events;

  /// The start board drawn with the module's cell mapper.
  final BoardView Function() startBoard;
  final int cellCount;

  /// The start panel drawn with the module's panel mapper.
  final PanelView Function() startPanel;

  /// What the module's gesture mapper makes of the gesture that suits the
  /// variant.
  final Optional<Object> Function() firstMove;

  /// The occupied cells of the start state, and of the same state saved and
  /// read again by the module's serializer.
  final Map<HexCoord, Object> Function() startCells;
  final Map<HexCoord, Object> Function() restoredCells;

  final IProgressModel progress;

  /// A won game (or a lost endless one) to record, the level it was played
  /// on and the stars it is worth. Both are empty for the endless variants.
  final GameResult result;
  final LevelId? level;
  final int stars;
}

const _shared = <GameEvent>[
  MoveWasRejected(RejectionReason('test')),
  GameOver(GameOutcome.defeat),
];

/// Events that make no sound on purpose: the joins of a slide are heard, not
/// the slide, and the screen sounds the end of the game.
const _silentOnPurpose = {'tiles-slid', 'game-over'};

/// Events whose sound is a cue of the game's animation, not a row of its
/// `sounds()`.
const _voicedByAnimation = {
  'piece-placed',
  'line-cleared',
  'fit-piece-placed',
  'fit-piece-removed',
  'fit-piece-turned',
  'stack-placed',
  'stack-merged',
  'stack-completed',
  'tile-merged',
  'tile-spawned',
};

const _trayKeys = {
  'hexa-lines': 'tray.pieces',
  'hexa-merge': 'tray.none',
  'hexa-sort': 'tray.nextStack',
  'hexa-fit': 'tray.pieces',
};

final _submission = _Submission();
final _at = DateTime.utc(2026, 12, 10);

/// Collects what the tests need from [module], whose game [factory] makes.
_ModuleCase _caseOf<
  TCell extends Object,
  TMove extends Object,
  TState extends IGameState<TCell>,
  TPiece extends Object
>({
  required IVariantModule<TCell, TMove, TState, TPiece> module,
  required GameVariantFactory<TCell, TMove, TState, TPiece> factory,
  required List<GameEvent> events,
  required BoardGesture gesture,
  required int cellCount,
  required GameResult result,
  LevelId? level,
  int stars = 0,
}) {
  TState start() => factory.createSession(1, _at).current().state;
  return _ModuleCase(
    name: factory.gameId().value,
    descriptor: module.descriptor(),
    sounds: module.sounds(),
    animationSounds: module.animations().sounds(),
    factoryId: factory.gameId(),
    capabilities: factory.capabilities(),
    hasLevels: factory.levelId().isPresent,
    events: [..._shared, ...events],
    startBoard: () =>
        BoardViewMapper<TCell>(module.cells()).map(start().board()),
    cellCount: cellCount,
    startPanel: () => module.panel().toPanel(start(), const Optional.empty()),
    firstMove: () => module.gestures().toMove(gesture, start()),
    startCells: () =>
        Map<HexCoord, Object>.from(occupiedCells(start().board())),
    restoredCells: () {
      final saved = module.serializer().toJson(start());
      return switch (module.serializer().fromJson(saved)) {
        Success(:final value) => Map<HexCoord, Object>.from(
          occupiedCells(value.board()),
        ),
        Failure(:final error) => throw StateError('Not readable: $error'),
      };
    },
    progress: module.progressModel(),
    result: result,
    level: level,
    stars: stars,
  );
}

List<_ModuleCase> _cases() => [
  _caseOf(
    module: HexaLinesModule(
      submission: _submission,
      factories: (_) => FixedFactoryProvider(HexaLinesFactory()),
    ),
    factory: HexaLinesFactory(),
    events: [const PiecePlaced(1), LineCleared(const [], 0)],
    gesture: const PlaceTrayItem(0, 0, 0),
    cellCount: 61,
    result: const GameResult(
      gameId: HexaLinesFactory.id,
      levelId: Optional.empty(),
      outcome: GameOutcome.defeat,
      score: Score(120),
      stars: Optional.empty(),
    ),
  ),
  _caseOf(
    module: HexaMergeModule(
      submission: _submission,
      factories: (_) => FixedFactoryProvider(const HexaMergeFactory()),
    ),
    factory: const HexaMergeFactory(),
    events: [
      TilesSlid(const []),
      const TileMerged(HexCoord.origin, 4),
      const TileSpawned(HexCoord.origin, 2),
    ],
    gesture: const Swipe(0),
    cellCount: 19,
    result: const GameResult(
      gameId: HexaMergeFactory.id,
      levelId: Optional.empty(),
      outcome: GameOutcome.defeat,
      score: Score(500),
      stars: Optional.empty(),
    ),
  ),
  _caseOf(
    module: HexaSortModule(
      submission: _submission,
      factories: (_) => FixedFactoryProvider(HexaSortFactory(sortLevel())),
    ),
    factory: HexaSortFactory(sortLevel()),
    events: [
      const StackPlaced(HexCoord.origin),
      const StackMerged(HexCoord.origin, HexCoord(1, 0), TileColor.red, 2),
      const StackCompleted(HexCoord.origin, TileColor.red),
    ],
    gesture: const TapCell(0, 0),
    cellCount: 19,
    result: const GameResult(
      gameId: HexaSortFactory.id,
      levelId: Optional.of(LevelId('sort-test')),
      outcome: GameOutcome.victory,
      score: Score(300),
      stars: Optional.empty(),
    ),
    level: const LevelId('sort-test'),
  ),
  _caseOf(
    module: HexaFitModule(
      submission: _submission,
      factories: (_) => FixedFactoryProvider(HexaFitFactory(fitLevel())),
    ),
    factory: HexaFitFactory(fitLevel()),
    events: [
      const FitPiecePlaced(PieceId(1)),
      const FitPieceRemoved(PieceId(1)),
      const FitPieceTurned(PieceId(1)),
    ],
    gesture: const PlaceTrayItem(0, 0, 0),
    cellCount: 7,
    result: const GameResult(
      gameId: HexaFitFactory.id,
      levelId: Optional.of(LevelId('fit-test')),
      outcome: GameOutcome.victory,
      score: Score(1500),
      stars: Optional.of(2),
    ),
    level: const LevelId('fit-test'),
    stars: 2,
  ),
];

/// The folder of the bundled sound effects, found from the package.
Future<Directory> _sfxFolder() async {
  final barrel = await Isolate.resolvePackageUri(
    Uri.parse('package:hexa_adapters/hexa_adapters.dart'),
  );
  return Directory.fromUri(barrel!.resolve('../../../assets/audio/sfx/'));
}

void main() {
  final cases = _cases();

  group('every variant module', () {
    for (final variant in cases) {
      group(variant.name, () {
        test('should_describe_the_variant_like_its_factory_when_built', () {
          // Arrange
          final module = variant;

          // Act
          final descriptor = module.descriptor;
          final capabilities = module.capabilities;

          // Assert
          expect(descriptor.gameId, variant.factoryId);
          expect(descriptor.hasLevels, variant.hasLevels);
          expect(descriptor.hasUndo, capabilities.undo.isPresent);
          expect(descriptor.hasRedo, capabilities.redo);
          expect(descriptor.timed, capabilities.timed);
        });

        // The event list of each case must grow with the variant's events.
        test('should_have_a_sound_for_every_own_event_when_built', () {
          // Arrange
          final sounds = variant.sounds;

          // Act
          final animated = variant.animationSounds.isNotEmpty;
          final silent = [
            for (final event in variant.events)
              if (!sounds.containsKey(event.name()) &&
                  !_silentOnPurpose.contains(event.name()) &&
                  !(animated && _voicedByAnimation.contains(event.name())))
                event.name(),
          ];

          // Assert
          expect(silent, isEmpty);
        });

        test('should_voice_each_event_once_when_a_module_lists_its_sounds', () {
          // Arrange
          final heardAtOnce = variant.sounds.values.toSet();

          // Act
          final heardTwice = heardAtOnce.intersection(variant.animationSounds);

          // Assert
          expect(heardTwice, isEmpty);
        });

        test(
          'should_have_a_file_when_a_module_or_animation_names_a_sound',
          () async {
            // Arrange
            final folder = await _sfxFolder();

            // Act
            final missing = [
              for (final id in {
                ...variant.sounds.values,
                ...variant.animationSounds,
              })
                if (!File('${folder.path}/$id.wav').existsSync()) id,
            ];

            // Assert
            expect(folder.existsSync(), isTrue);
            expect(missing, isEmpty);
          },
        );

        test('should_draw_every_cell_of_the_start_board_when_mapped', () {
          // Arrange
          final board = variant.startBoard;

          // Act
          final view = board();

          // Assert
          expect(view.cells, hasLength(variant.cellCount));
        });

        test('should_draw_its_own_tray_when_game_starts', () {
          // Arrange
          final panel = variant.startPanel;

          // Act
          final drawn = panel();

          // Assert
          expect(drawn.tray.key, _trayKeys[variant.name]);
        });

        test('should_map_its_own_gesture_to_a_move_when_game_starts', () {
          // Arrange
          final move = variant.firstMove;

          // Act
          final mapped = move();

          // Assert
          expect(mapped.isPresent, isTrue);
        });

        test('should_read_the_state_back_when_serializer_round_trips', () {
          // Arrange
          final before = variant.startCells();

          // Act
          final after = variant.restoredCells();

          // Assert
          expect(after, before);
        });
      });
    }
  });

  group('the endless variants', () {
    for (final variant in cases.where((variant) => !variant.hasLevels)) {
      test('should_keep_the_best_score_when_${variant.name}_game_ends', () {
        // Arrange
        final empty = PlayerProgress.empty(variant.factoryId);

        // Act
        final recorded = variant.progress.record(empty, variant.result);

        // Assert
        expect(recorded.bestScore, Optional.of(variant.result.score));
      });
    }
  });

  group('the variants with levels', () {
    for (final variant in cases.where((variant) => variant.hasLevels)) {
      test('should_complete_the_level_when_${variant.name}_is_won', () {
        // Arrange
        final empty = PlayerProgress.empty(variant.factoryId);

        // Act
        final recorded = variant.progress.record(empty, variant.result);

        // Assert
        expect(
          recorded.levelProgress(variant.level!),
          Optional.of(
            LevelProgress(
              completed: true,
              best: Optional.of(variant.result.score),
              stars: variant.stars,
            ),
          ),
        );
      });
    }
  });

  group('the four modules together', () {
    test('should_equal_the_audio_listener_table_when_sounds_are_merged', () {
      // Arrange
      final merged = <String, String>{};
      var conflicts = 0;

      // Act
      for (final variant in cases) {
        variant.sounds.forEach((event, sound) {
          if (merged.containsKey(event) && merged[event] != sound) {
            conflicts++;
          }
          merged[event] = sound;
        });
      }

      // Assert
      expect(conflicts, 0);
      expect(merged, AudioEventListener.defaultSounds);
    });

    test(
      'should_rank_fit_by_stars_and_the_others_by_points_when_described',
      () {
        // Arrange
        final byGame = {
          for (final variant in cases) variant.name: variant.descriptor,
        };

        // Act
        final units = byGame.map(
          (name, d) => MapEntry(name, d.leaderboardUnit),
        );

        // Assert
        expect(units, {
          'hexa-lines': LeaderboardUnit.points,
          'hexa-merge': LeaderboardUnit.points,
          'hexa-sort': LeaderboardUnit.points,
          'hexa-fit': LeaderboardUnit.stars,
        });
        expect(byGame['hexa-fit']!.maxStars, const Optional.of(3));
        expect(byGame['hexa-lines']!.maxStars, const Optional<int>.empty());
        expect(byGame['hexa-merge']!.maxStars, const Optional<int>.empty());
        expect(byGame['hexa-sort']!.maxStars, const Optional<int>.empty());
      },
    );
  });

  group('module parts given by the composition root', () {
    test('should_answer_the_given_submission_when_asked', () {
      // Arrange
      final submission = _Submission();
      final module = HexaMergeModule(
        submission: submission,
        factories: (_) => FixedFactoryProvider(const HexaMergeFactory()),
      );

      // Act
      final answered = module.submission();

      // Assert
      expect(identical(answered, submission), isTrue);
    });

    test('should_build_the_provider_from_the_levels_when_factories_called', () {
      // Arrange
      final levels = _Levels();
      final seen = <ILevelSource>[];
      final module = HexaFitModule(
        submission: _submission,
        factories: (source) {
          seen.add(source);
          return FixedFactoryProvider(HexaFitFactory(fitLevel()));
        },
      );

      // Act
      final provider = module.factories(levels);

      // Assert
      expect(seen, hasLength(1));
      expect(identical(seen.single, levels), isTrue);
      expect(
        provider,
        isA<IGameFactoryProvider<PieceId, FitMove, FitState, FitPiece>>(),
      );
    });
  });
}
