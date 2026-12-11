import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'app_storage.dart';

/// Turns a variant's module into a game that can be played: it asks the module
/// (Abstract Factory) for the parts of its variant and gives them to the
/// generic use cases, which are the same for every game.
///
/// It never asks which variant it is wiring.
final class VariantWiring {
  VariantWiring({
    required this._storage,
    required this._levels,
    required this._audio,
    required this._aspects,
    required this._clock,
  });

  final AppStorage _storage;
  final ILevelSource _levels;
  final AudioFacade _audio;
  final UseCaseAspects _aspects;
  final IClock _clock;

  /// The games registered so far.
  final VariantCatalog catalog = VariantCatalog();

  /// What each registered game sends to its leaderboard.
  final Map<GameId, ILeaderboardSubmission> submissions = {};

  final Map<GameId, Set<String>> _sounds = {};

  /// The sound ids the events and the animations of a registered game may
  /// play.
  Set<String> soundsOf(GameId game) => _sounds[game] ?? const {};

  /// Adds the game of [module].
  ///
  /// Bounded generics: the same bounds as [IVariantModule], so the compiler
  /// checks that the parts of one variant fit together.
  void register<
    TCell extends Object,
    TMove extends Object,
    TState extends IGameState<TCell>,
    TPiece extends Object
  >(IVariantModule<TCell, TMove, TState, TPiece> module) {
    final descriptor = module.descriptor();
    final animations = module.animations();
    catalog.register(
      PlayableVariant<TCell, TMove, TState>(
        descriptor: descriptor,
        useCases: _useCasesOf(module, descriptor.gameId),
        cells: module.cells(),
        gestures: module.gestures(),
        panel: module.panel(),
        animations: animations,
        hints: module.hints(),
        clock: _clock,
      ),
    );
    submissions[descriptor.gameId] = module.submission();
    _sounds[descriptor.gameId] = {
      ...module.sounds().values,
      ...animations.sounds(),
    };
  }

  GameUseCases<TMove, TState> _useCasesOf<
    TCell extends Object,
    TMove extends Object,
    TState extends IGameState<TCell>,
    TPiece extends Object
  >(IVariantModule<TCell, TMove, TState, TPiece> module, GameId gameId) {
    final factories = module.factories(_levels);
    // The sounds listen to every game that goes through the repository, new
    // or restored.
    final sessions = ListeningGameSessionRepository<TCell, TMove, TState>(
      LocalGameSessionRepository<TCell, TMove, TState, TPiece>(
        store: _storage.device,
        gameId: gameId,
        serializer: module.serializer(),
        factories: factories,
        clock: _clock,
      ),
      [AudioEventListener(_audio, module.sounds())],
    );
    final progressModel = module.progressModel();
    // The result of a game goes to whoever is the owner when the move starts.
    final applyMove =
        PerOwnerCommand<ApplyMove<TMove>, ActiveGameResponse<TState>>(
          _storage.owners,
          (owner) => ApplyMoveUseCase(
            sessions,
            FinishedGameRecorder(
              sessions,
              _storage.progressOf(owner),
              progressModel,
            ),
            _clock,
          ),
        );
    final log = ActiveGameLogFormatter<TCell, TState>();
    ICommandService<TCommand, ActiveGameResponse<TState>> command<TCommand>(
      ICommandService<TCommand, ActiveGameResponse<TState>> useCase,
    ) => _aspects.command(useCase, describeResponse: Optional.of(log.format));

    return GameUseCases(
      start: command(StartGameUseCase(factories, sessions, _clock)),
      applyMove: command(applyMove),
      undo: command(UndoMoveUseCase(sessions, _clock)),
      redo: command(RedoMoveUseCase(sessions, _clock)),
      setPaused: command(SetPausedUseCase(sessions, _clock)),
      getActive: _aspects.query(
        GetActiveGameUseCase(sessions, _clock),
        describeResponse: Optional.of(
          (active) => switch (active) {
            Present(value: final game) => log.format(game),
            Empty() => 'no saved game',
          },
        ),
      ),
      checkMoves: _aspects.query(
        CheckMovesUseCase<TCell, TMove, TState>(sessions),
        describeRequest: Optional.of((check) => '${check.moves.length} moves'),
        describeResponse: Optional.of(
          (answers) => '${answers.where((allowed) => allowed).length} allowed',
        ),
      ),
    );
  }
}
