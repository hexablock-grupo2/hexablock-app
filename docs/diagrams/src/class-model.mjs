// HexaBlock Suite (client) — Core Architectural Class Diagram (EDITABLE SOURCE).
// Focused on the core domain engine, four variants, application use cases/ports,
// interface adapters/AOP decorators, and high-level framework boundaries as
// specified in section 4.1 of the project statement (low-level widgets, visual
// animation DTOs, and composition-root wiring are intentionally omitted).
//
// Rebuild SVG, PlantUML, and interactive viewer.html:
//   cd docs/diagrams/tools && npm ci && node build.mjs

export const title = 'HexaBlock Suite (client) · Core Architecture Class Diagram';
export const bands = {
  C4: { title: 'Layer 4 · Frameworks & Drivers', pkg: 'lib/frameworks/ (Flutter UI & Platform Adapters)', fill: '#F4F5F7', stroke: '#8A93A2', head: '#D5DAE1' },
  C3: { title: 'Layer 3 · Interface Adapters', pkg: 'packages/hexa_adapters (pure Dart)', fill: '#ECF3FC', stroke: '#6E9BD3', head: '#C4DAF5' },
  C2: { title: 'Layer 2 · Use Cases (Application)', pkg: 'packages/hexa_application (pure Dart)', fill: '#F3EEFA', stroke: '#9A7CC4', head: '#D9C9EF' },
  C1: { title: 'Layer 1 · Entities (Domain)', pkg: 'packages/hexa_engine · packages/hexa_variants (pure Dart)', fill: '#FDF7E3', stroke: '#C9A227', head: '#F6E2A0' },
};
export const portColor = { head: '#CFEBC8', label: 'Port (interface owned by an inner layer, implemented outside it)' };
export const notes = [
  'Focused architectural diagram (§4.1): highlights generic engine, 4 variants, use cases, ports, AOP decorators, and main adapters; omits low-level Flutter widgets, animation/hint DTOs, and composition root.',
  'Result<T, E> and Optional<T> live in packages/hexa_common (shared kernel); every Dart Future<T> async return type is shown explicitly.',
];

export const views = [
  {
    id: 'diagram',
    short: 'diagram',
    label: 'Class Diagram',
    title: 'Core Architecture (Layers 1–4)',
    subtitle: 'Click any class in viewer.html to highlight its direct relations and inspect its attributes, methods, and dependencies.',
    maxWidth: 2800,
    layout: {
      'elk.layered.thoroughness': '15',
      'elk.layered.crossingMinimization.greedySwitch.type': 'TWO_SIDED',
      'elk.layered.nodePlacement.strategy': 'NETWORK_SIMPLEX',
      'elk.layered.mergeEdges': 'true',
      'elk.randomSeed': '52',
    },
    groups: [
      'f-ui', 'f-drv',
      'p-aop', 'p-vm', 'p-mod', 'p-infra',
      'a-ports-in', 'a-uc', 'a-ports-out',
      'v-variants', 'e-contracts', 'e-engine', 'e-board',
    ],
    notes: [
      'Dependencies point strictly inwards (Layer 4 → Layer 3 → Layer 2 → Layer 1). Zero variant conditionals exist in GameEngine, GameSession, or Use Cases.',
    ],
  },
];

export const groups = [
  { id: 'f-ui', band: 'C4', sub: 'Generic UI & data-driven theming (shared by all variants)' },
  { id: 'f-drv', band: 'C4', sub: 'Framework & platform adapters' },
  { id: 'p-aop', band: 'C3', sub: 'AOP cross-cutting decorators (SOLID, no AOP library)' },
  { id: 'p-vm', band: 'C3', sub: 'Presentation view models & variant catalog' },
  { id: 'p-mod', band: 'C3', sub: 'Variant modules & per-variant strategies' },
  { id: 'p-infra', band: 'C3', sub: 'Repositories, HTTP gateways, level sources & audio subsystem' },
  { id: 'a-ports-in', band: 'C2', sub: 'Driving ports (uniform command/query boundaries)' },
  { id: 'a-uc', band: 'C2', sub: 'Generic application use cases (variant-agnostic)' },
  { id: 'a-ports-out', band: 'C2', sub: 'Driven ports (storage, network, audio, time & logging)' },
  { id: 'v-variants', band: 'C1', sub: 'Four concrete variants (generic instantiations of the engine)' },
  { id: 'e-contracts', band: 'C1', sub: 'Generic engine contracts & extension points' },
  { id: 'e-engine', band: 'C1', sub: 'Generic engine, session lifecycle, undo/redo & reusable policies' },
  { id: 'e-board', band: 'C1', sub: 'Generic hexagonal board, shapes, geometry & iterators' },
];

const K = (id, g, name, st, attrs = [], ops = [], port = false, pattern = undefined) => ({
  id, g, name, st, attrs, ops, port, pattern,
});

export const classes = [
  // ================================================================== Layer 4 · Frameworks & Drivers
  K('GameScreen', 'f-ui', 'GameScreen', '', [
    '+ viewModel: IGameViewModel',
    '+ playSound: void Function(String)',
  ], [
    '+ createState(): State<GameScreen>',
  ]),
  K('HexBoardPainter', 'f-ui', 'HexBoardPainter', '', [
    '+ board: BoardView',
    '+ theme: HexaTheme',
    '+ layout: HexLayout',
  ], [
    '+ paint(canvas: Canvas, size: Size): void',
    '+ shouldRepaint(old: HexBoardPainter): bool',
  ]),
  K('HexaTheme', 'f-ui', 'HexaTheme', '', [
    '+ id: String',
    '+ brightness: Brightness',
    '+ background: Color',
    '+ accent: Color',
    '+ pieceColors: Map<String, Color>',
    '+ tileColors: Map<String, Color>',
  ], [
    '+ lerp(other: HexaTheme?, t: double): HexaTheme',
  ]),
  K('ViewModelNotifier', 'f-drv', 'ViewModelNotifier', '', [
    '- _viewModel: IObservable',
  ], [
    '+ dispose(): void',
  ], false, 'Adapter'),
  K('PreferencesKeyValueStore', 'f-drv', 'PreferencesKeyValueStore', '', [
    '- _preferences: SharedPreferencesAsync',
  ], [
    '+ read(key: String): Future<Result<Optional<String>, AppError>>',
    '+ write(key: String, value: String): Future<Result<void, AppError>>',
    '+ delete(key: String): Future<Result<void, AppError>>',
  ], false, 'Adapter'),
  K('PluginSoundPlayer', 'f-drv', 'PluginSoundPlayer', '', [
    '- _backend: AudioBackend',
    '- _volume: double',
  ], [
    '+ prepare(sounds: Set<String>): Future<void>',
    '+ play(sound: String): Future<void>',
    '+ loop(sound: String): Future<void>',
    '+ setVolume(volume: double): Future<void>',
  ], false, 'Adapter'),

  // ================================================================== Layer 3 · Interface Adapters
  K('LoggingDecorator', 'p-aop', 'LoggingDecorator<TIn, TOut>', '', [
    '- _inner: ICommandService<TIn, TOut>',
    '- _logger: ILogger',
    '- _clock: IClock',
  ], [
    '+ execute(request: TIn): Future<Result<TOut, AppError>>',
  ], false, 'Decorator (AOP)'),
  K('ErrorHandlingDecorator', 'p-aop', 'ErrorHandlingDecorator<TIn, TOut>', '', [
    '- _inner: ICommandService<TIn, TOut>',
    '- _logger: ILogger',
    '- _networkRetries: int',
  ], [
    '+ execute(request: TIn): Future<Result<TOut, AppError>>',
  ], false, 'Decorator (AOP)'),

  K('IObservable', 'p-vm', 'IObservable', 'interface', [], [
    '+ addListener(listener: void Function()): void',
    '+ removeListener(listener: void Function()): void',
  ], true),
  K('IGameViewModel', 'p-vm', 'IGameViewModel', 'interface', [
    '+ state: GameScreenState',
  ], [
    '+ start(level: Optional<LevelId>): Future<Result<GameScreenState, AppError>>',
    '+ play(gesture: BoardGesture): Future<Result<GameScreenState, AppError>>',
    '+ undo(): Future<Result<GameScreenState, AppError>>',
    '+ redo(): Future<Result<GameScreenState, AppError>>',
    '+ pause(): Future<Result<GameScreenState, AppError>>',
    '+ idleHint(): IdleHint',
  ]),
  K('GameViewModel', 'p-vm', 'GameViewModel<TCell, TMove, TState>', '', [
    '- _useCases: GameUseCases<TMove, TState>',
    '- _animations: ITurnAnimationMapper<TState>',
    '- _hints: IIdleHintMapper<TState>',
    '- _state: GameScreenState',
  ], [
    '+ start(level: Optional<LevelId>): Future<Result<GameScreenState, AppError>>',
    '+ play(gesture: BoardGesture): Future<Result<GameScreenState, AppError>>',
    '+ undo(): Future<Result<GameScreenState, AppError>>',
    '+ idleHint(): IdleHint',
  ]),
  K('SettingsViewModel', 'p-vm', 'SettingsViewModel', '', [
    '- _state: SettingsView',
    '- _chooseTheme: ICommandService<ChooseTheme, void>',
    '- _getAvailableThemes: IQueryService<GetAvailableThemes, List<ThemeAvailability>>',
  ], [
    '+ load(): Future<Result<SettingsView, AppError>>',
    '+ chooseTheme(theme: String): Future<Result<void, AppError>>',
    '+ refreshThemes(): Future<Result<List<ThemeOptionView>, AppError>>',
  ]),
  K('VariantCatalog', 'p-vm', 'VariantCatalog', '', [
    '- _variants: Map<GameId, IPlayableVariant>',
  ], [
    '+ register(variant: IPlayableVariant): void',
    '+ all(): List<IPlayableVariant>',
    '+ byId(gameId: GameId): Optional<IPlayableVariant>',
  ]),

  K('IVariantModule', 'p-mod', 'IVariantModule<TCell, TMove, TState, TPiece>', 'interface', [], [
    '+ descriptor(): VariantDescriptor',
    '+ factories(levels: ILevelSource): IGameFactoryProvider<TCell, TMove, TState, TPiece>',
    '+ serializer(): IStateSerializer<TState>',
    '+ animations(): ITurnAnimationMapper<TState>',
    '+ hints(): IIdleHintMapper<TState>',
    '+ progressModel(): IProgressModel',
  ], false, 'Abstract Factory'),
  K('IStateSerializer', 'p-mod', 'IStateSerializer<TState>', 'interface', [], [
    '+ toJson(state: TState): JsonMap',
    '+ fromJson(json: JsonMap): Result<TState, AppError>',
  ], false, 'Strategy'),
  K('ITurnAnimationMapper', 'p-mod', 'ITurnAnimationMapper<TState>', 'interface', [], [
    '+ toAnimation(before: TState, events: List<GameEvent>, after: TState): TurnAnimation',
    '+ sounds(): Set<String>',
  ], false, 'Strategy'),
  K('IIdleHintMapper', 'p-mod', 'IIdleHintMapper<TState>', 'interface', [], [
    '+ toHint(state: TState, allowed: AllowedGestures): IdleHint',
  ], false, 'Strategy'),

  K('IKeyValueStore', 'p-infra', 'IKeyValueStore', 'interface', [], [
    '+ read(key: String): Future<Result<Optional<String>, AppError>>',
    '+ write(key: String, value: String): Future<Result<void, AppError>>',
    '+ delete(key: String): Future<Result<void, AppError>>',
  ], true),
  K('ILevelSource', 'p-infra', 'ILevelSource', 'interface', [], [
    '+ levelsOf(gameId: GameId): Future<Result<List<LevelDto>, AppError>>',
    '+ refresh(gameId: GameId): Future<Result<void, AppError>>',
  ], true),
  K('LocalGameSessionRepository', 'p-infra', 'LocalGameSessionRepository<TCell, TMove, TState, TPiece>', '', [
    '- _store: IKeyValueStore',
    '- _serializer: IStateSerializer<TState>',
    '- _factories: IGameFactoryProvider<TCell, TMove, TState, TPiece>',
  ], [
    '+ save(session: GameSession<TCell, TMove, TState>): Future<Result<void, AppError>>',
    '+ findActive(): Future<Result<Optional<GameSession<TCell, TMove, TState>>, AppError>>',
    '+ delete(): Future<Result<void, AppError>>',
  ]),
  K('LocalProgressRepository', 'p-infra', 'LocalProgressRepository', '', [
    '- _store: IKeyValueStore',
  ], [
    '+ load(gameId: GameId): Future<Result<PlayerProgress, AppError>>',
    '+ save(progress: PlayerProgress): Future<Result<void, AppError>>',
  ]),
  K('LocalThemeUnlockRepository', 'p-infra', 'LocalThemeUnlockRepository', '', [
    '- _store: IKeyValueStore',
  ], [
    '+ loadUnlocked(): Future<Result<Set<String>, AppError>>',
    '+ saveUnlocked(themeIds: Set<String>): Future<Result<void, AppError>>',
  ]),
  K('CompositeLevelSource', 'p-infra', 'CompositeLevelSource', '', [
    '- _children: List<ILevelSource>',
  ], [
    '+ levelsOf(gameId: GameId): Future<Result<List<LevelDto>, AppError>>',
    '+ refresh(gameId: GameId): Future<Result<void, AppError>>',
  ], false, 'Composite'),
  K('HttpProgressGateway', 'p-infra', 'HttpProgressGateway', '', [
    '- _api: HexaApiClient',
  ], [
    '+ pull(): Future<Result<List<PlayerProgress>, AppError>>',
    '+ push(progress: List<PlayerProgress>): Future<Result<void, AppError>>',
  ]),
  K('OfflineServer', 'p-infra', 'OfflineServer', '', [], [
    '+ login(email: String, password: String): Future<Result<AuthTokens, AppError>>',
    '+ pull(): Future<Result<List<PlayerProgress>, AppError>>',
    '+ top(gameId: GameId, level: Optional<LevelId>, limit: int): Future<Result<List<LeaderboardEntry>, AppError>>',
  ], false, 'Null Object'),
  K('ISoundPlayer', 'p-infra', 'ISoundPlayer', 'interface', [], [
    '+ play(sound: String): Future<void>',
    '+ loop(sound: String): Future<void>',
    '+ setVolume(volume: double): Future<void>',
  ], true),
  K('AudioFacade', 'p-infra', 'AudioFacade', '', [
    '- _music: ISoundPlayer',
    '- _effects: ISoundPlayer',
  ], [
    '+ playEffect(sound: String): Future<void>',
    '+ setSoundMuted(muted: bool): Future<void>',
    '+ setMusicMuted(muted: bool): Future<void>',
    '+ chooseMusic(track: String): Future<void>',
  ], false, 'Facade'),
  K('AudioEventListener', 'p-infra', 'AudioEventListener', '', [
    '- _audio: AudioFacade',
    '- _sounds: Map<String, String>',
  ], [
    '+ onEvent(event: GameEvent): void',
  ], false, 'Observer'),

  // ================================================================== Layer 2 · Use Cases (Application)
  K('ICommandService', 'a-ports-in', 'ICommandService<TCommand, TResponse>', 'interface', [], [
    '+ execute(command: TCommand): Future<Result<TResponse, AppError>>',
  ], true),
  K('IQueryService', 'a-ports-in', 'IQueryService<TQuery, TResult>', 'interface', [], [
    '+ execute(query: TQuery): Future<Result<TResult, AppError>>',
  ], true),

  K('StartGameUseCase', 'a-uc', 'StartGameUseCase<TCell, TMove, TState, TPiece>', '', [
    '- _factories: IGameFactoryProvider<TCell, TMove, TState, TPiece>',
    '- _sessions: IGameSessionRepository<TCell, TMove, TState>',
    '- _clock: IClock',
  ], [
    '+ execute(command: StartGame): Future<Result<ActiveGameResponse<TState>, AppError>>',
  ]),
  K('ApplyMoveUseCase', 'a-uc', 'ApplyMoveUseCase<TCell, TMove, TState>', '', [
    '- _sessions: IGameSessionRepository<TCell, TMove, TState>',
    '- _recorder: FinishedGameRecorder<TCell, TMove, TState>',
    '- _clock: IClock',
  ], [
    '+ execute(command: ApplyMove<TMove>): Future<Result<ActiveGameResponse<TState>, AppError>>',
  ]),
  K('UndoMoveUseCase', 'a-uc', 'UndoMoveUseCase<TCell, TMove, TState>', '', [
    '- _sessions: IGameSessionRepository<TCell, TMove, TState>',
    '- _clock: IClock',
  ], [
    '+ execute(command: UndoMove): Future<Result<ActiveGameResponse<TState>, AppError>>',
  ]),
  K('CheckMovesUseCase', 'a-uc', 'CheckMovesUseCase<TCell, TMove, TState>', '', [
    '- _sessions: IGameSessionRepository<TCell, TMove, TState>',
  ], [
    '+ execute(query: CheckMoves<TMove>): Future<Result<List<bool>, AppError>>',
  ]),
  K('SyncProgressUseCase', 'a-uc', 'SyncProgressUseCase', '', [
    '- _local: IProgressRepository',
    '- _remote: IRemoteProgressGateway',
  ], [
    '+ execute(command: SyncProgress): Future<Result<void, AppError>>',
  ]),
  K('GetLeaderboardUseCase', 'a-uc', 'GetLeaderboardUseCase', '', [
    '- _leaderboard: ILeaderboardGateway',
  ], [
    '+ execute(query: GetLeaderboard): Future<Result<List<LeaderboardEntry>, AppError>>',
  ]),
  K('LoginUseCase', 'a-uc', 'LoginUseCase', '', [
    '- _auth: IAuthGateway',
    '- _tokens: IAuthTokenRepository',
  ], [
    '+ execute(command: Login): Future<Result<void, AppError>>',
  ]),
  K('CheckThemeUnlocksUseCase', 'a-uc', 'CheckThemeUnlocksUseCase', '', [
    '+ progress: IProgressRepository',
    '+ unlocks: IThemeUnlockRepository',
    '- _rulesByTheme: Map<String, ThemeUnlockRule>',
  ], [
    '+ execute(command: CheckThemeUnlocks): Future<Result<List<String>, AppError>>',
  ]),

  K('IGameSessionRepository', 'a-ports-out', 'IGameSessionRepository<TCell, TMove, TState>', 'interface', [], [
    '+ save(session: GameSession<TCell, TMove, TState>): Future<Result<void, AppError>>',
    '+ findActive(): Future<Result<Optional<GameSession<TCell, TMove, TState>>, AppError>>',
    '+ delete(): Future<Result<void, AppError>>',
  ], true),
  K('IGameFactoryProvider', 'a-ports-out', 'IGameFactoryProvider<TCell, TMove, TState, TPiece>', 'interface', [], [
    '+ factoryFor(level: Optional<LevelId>): Future<Result<GameVariantFactory<TCell, TMove, TState, TPiece>, AppError>>',
  ], true),
  K('IProgressRepository', 'a-ports-out', 'IProgressRepository', 'interface', [], [
    '+ load(gameId: GameId): Future<Result<PlayerProgress, AppError>>',
    '+ save(progress: PlayerProgress): Future<Result<void, AppError>>',
  ], true),
  K('IThemeUnlockRepository', 'a-ports-out', 'IThemeUnlockRepository', 'interface', [], [
    '+ loadUnlocked(): Future<Result<Set<String>, AppError>>',
    '+ saveUnlocked(themeIds: Set<String>): Future<Result<void, AppError>>',
  ], true),
  K('IRemoteProgressGateway', 'a-ports-out', 'IRemoteProgressGateway', 'interface', [], [
    '+ pull(): Future<Result<List<PlayerProgress>, AppError>>',
    '+ push(progress: List<PlayerProgress>): Future<Result<void, AppError>>',
  ], true),
  K('ILeaderboardGateway', 'a-ports-out', 'ILeaderboardGateway', 'interface', [], [
    '+ top(gameId: GameId, level: Optional<LevelId>, limit: int): Future<Result<List<LeaderboardEntry>, AppError>>',
    '+ submit(progress: PlayerProgress): Future<Result<void, AppError>>',
  ], true),
  K('IAuthGateway', 'a-ports-out', 'IAuthGateway', 'interface', [], [
    '+ login(email: String, password: String): Future<Result<AuthTokens, AppError>>',
    '+ register(email: String, username: String, password: String): Future<Result<void, AppError>>',
  ], true),
  K('IAudioControl', 'a-ports-out', 'IAudioControl', 'interface', [], [
    '+ setSoundMuted(muted: bool): Future<void>',
    '+ setMusicMuted(muted: bool): Future<void>',
    '+ chooseMusic(track: String): Future<void>',
  ], true),
  K('IClock', 'a-ports-out', 'IClock', 'interface', [], [
    '+ now(): DateTime',
  ], true),
  K('ILogger', 'a-ports-out', 'ILogger', 'interface', [], [
    '+ info(message: String): void',
    '+ error(message: String, error: AppError): void',
  ], true),

  // ================================================================== Layer 1 · Entities (Domain)
  // Four Variants (instantiating the generic engine)
  K('HexaLinesFactory', 'v-variants', 'HexaLinesFactory', '', [
    '+ id: GameId {static}',
    '- _scoring: IScoringPolicy<LinesState>',
  ], [
    '# createShape(): HexagonShape',
    '# createPieceSource(random: IRandomSource): IPieceSource<ColoredPiece>',
    '# createRules(...): LinesRules',
  ]),
  K('LinesRules', 'v-variants', 'LinesRules', '', [
    '- _shape: IBoardShape',
    '- _pieces: IPieceSource<ColoredPiece>',
  ], [
    '+ initialState(): LinesState',
    '# validate(state: LinesState, move: PlacePiece): Result<void, RejectionReason>',
    '# resolve(state: LinesState): StateChange<LinesState>',
    '# evaluate(state: LinesState): GameOutcome',
  ]),
  K('HexaFitFactory', 'v-variants', 'HexaFitFactory', '', [
    '+ id: GameId {static}',
    '- _level: FitLevel',
  ], [
    '# createShape(): FigureShape',
    '# createPieceSource(random: IRandomSource): FixedPieceSource<FitPiece>',
    '# createRules(...): FitRules',
  ]),
  K('FitRules', 'v-variants', 'FitRules', '', [
    '- _level: FitLevel',
    '- _pieces: IPieceSource<FitPiece>',
  ], [
    '+ initialState(): FitState',
    '# validate(state: FitState, move: FitMove): Result<void, RejectionReason>',
    '# apply(state: FitState, move: FitMove, elapsed: Duration): StateChange<FitState>',
    '# evaluate(state: FitState): GameOutcome',
  ]),
  K('FitLevelBuilder', 'v-variants', 'FitLevelBuilder', '', [
    '- _id: LevelId',
    '- _pieces: List<FitPiece>',
  ], [
    '+ withFigure(cells: List<HexCoord>): FitLevelBuilder',
    '+ addPiece(id: PieceId, piece: Piece): FitLevelBuilder',
    '+ build(): Result<FitLevel, InvalidLevel>',
  ], false, 'Builder'),
  K('HexaSortFactory', 'v-variants', 'HexaSortFactory', '', [
    '+ id: GameId {static}',
    '- _level: SortLevel',
  ], [
    '# createShape(): HexagonShape',
    '# createPieceSource(random: IRandomSource): SortStackSource',
    '# createRules(...): SortRules',
  ]),
  K('SortRules', 'v-variants', 'SortRules', '', [
    '- _shape: IBoardShape',
    '- _stacks: IPieceSource<ColorStack>',
  ], [
    '+ initialState(): SortState',
    '# validate(state: SortState, move: PlaceStack): Result<void, RejectionReason>',
    '# resolve(state: SortState): StateChange<SortState>',
    '# evaluate(state: SortState): GameOutcome',
  ]),
  K('SortLevelBuilder', 'v-variants', 'SortLevelBuilder', '', [
    '- _id: LevelId',
  ], [
    '+ withRadius(radius: int): SortLevelBuilder',
    '+ withGoals(goals: int): SortLevelBuilder',
    '+ build(): Result<SortLevel, InvalidLevel>',
  ], false, 'Builder'),
  K('HexaMergeFactory', 'v-variants', 'HexaMergeFactory', '', [
    '+ id: GameId {static}',
    '- _scoring: IScoringPolicy<MergeState>',
  ], [
    '# createShape(): HexagonShape',
    '# createPieceSource(random: IRandomSource): RandomPieceSource<NumberTile>',
    '# createRules(...): MergeRules',
  ]),
  K('MergeRules', 'v-variants', 'MergeRules', '', [
    '- _shape: IBoardShape',
    '- _slider: MergeSlider<NumberTile>',
    '- _random: IRandomSource',
  ], [
    '+ initialState(): MergeState',
    '# validate(state: MergeState, move: Slide): Result<void, RejectionReason>',
    '# resolve(state: MergeState): StateChange<MergeState>',
    '# evaluate(state: MergeState): GameOutcome',
  ]),
  K('NumberTile', 'v-variants', 'NumberTile', '', [
    '+ value: int',
  ], [
    '+ canMergeWith(other: NumberTile): bool',
    '+ mergeWith(other: NumberTile): NumberTile',
  ]),

  // Engine Contracts & Extension Points
  K('GameVariantFactory', 'e-contracts', 'GameVariantFactory<TCell, TMove, TState, TPiece>', 'abstract', [], [
    '+ createSession(seed: int, startedAt: DateTime): GameSession<TCell, TMove, TState>',
    '# createShape(): IBoardShape {abstract}',
    '# createPieceSource(random: IRandomSource): IPieceSource<TPiece> {abstract}',
    '# createRules(...): IGameRules<TCell, TMove, TState> {abstract}',
    '# createScoring(): IScoringPolicy<TState> {abstract}',
  ], false, 'Abstract Factory'),
  K('IGameRules', 'e-contracts', 'IGameRules<TCell, TMove, TState>', 'interface', [], [
    '+ initialState(): TState',
    '+ playTurn(state: TState, move: TMove, elapsed: Duration): Result<ResolvedTurn<TState>, RejectionReason>',
    '+ check(state: TState, move: TMove): Result<void, RejectionReason>',
  ], false, 'Strategy'),
  K('GameRulesTemplate', 'e-contracts', 'GameRulesTemplate<TCell, TMove, TState>', 'abstract', [], [
    '+ playTurn(state: TState, move: TMove, elapsed: Duration): Result<ResolvedTurn<TState>, RejectionReason>',
    '+ check(state: TState, move: TMove): Result<void, RejectionReason>',
    '# validate(state: TState, move: TMove): Result<void, RejectionReason> {abstract}',
    '# apply(state: TState, move: TMove, elapsed: Duration): StateChange<TState> {abstract}',
    '# resolve(state: TState): StateChange<TState>',
    '# evaluate(state: TState): GameOutcome {abstract}',
  ], false, 'Template Method'),
  K('IGameState', 'e-contracts', 'IGameState<TCell extends Object>', 'interface', [], [
    '+ board(): HexBoard<TCell>',
  ]),
  K('IScoringPolicy', 'e-contracts', 'IScoringPolicy<TState>', 'interface', [], [
    '+ score(before: TState, after: TState, events: List<GameEvent>, stats: PlayStats): Score',
  ], false, 'Strategy'),
  K('IPieceSource', 'e-contracts', 'IPieceSource<TPiece extends Object>', 'interface', [], [
    '+ isExhausted(): bool',
    '+ next(): Optional<TPiece>',
  ], false, 'Strategy'),
  K('IProgressModel', 'e-contracts', 'IProgressModel', 'interface', [], [
    '+ record(progress: PlayerProgress, result: GameResult): PlayerProgress',
  ], false, 'Strategy'),
  K('IMergeable', 'e-contracts', 'IMergeable<T extends IMergeable<T>>', 'interface', [], [
    '+ canMergeWith(other: T): bool',
    '+ mergeWith(other: T): T',
  ]),
  K('IGameEventListener', 'e-contracts', 'IGameEventListener', 'interface', [], [
    '+ onEvent(event: GameEvent): void',
  ], false, 'Observer'),

  // Generic Engine, Session & Policies
  K('GameEngine', 'e-engine', 'GameEngine<TCell, TMove, TState>', '', [
    '- _rules: IGameRules<TCell, TMove, TState>',
    '- _scoring: IScoringPolicy<TState>',
    '- _listeners: List<IGameEventListener>',
  ], [
    '+ start(): GameSnapshot<TState>',
    '+ play(current: GameSnapshot<TState>, move: TMove, elapsed: Duration): Result<PlayedTurn<TState>, RejectionReason>',
    '+ check(current: GameSnapshot<TState>, move: TMove): Result<void, RejectionReason>',
    '+ addListener(listener: IGameEventListener): void',
  ]),
  K('GameSession', 'e-engine', 'GameSession<TCell, TMove, TState>', '', [
    '- _engine: GameEngine<TCell, TMove, TState>',
    '- _phase: ISessionPhase',
    '- _current: GameSnapshot<TState>',
    '- _history: Optional<MoveHistory<TMove, TState>>',
  ], [
    '+ play(move: TMove, at: DateTime): Result<PlayedTurn<TState>, RejectionReason>',
    '+ check(move: TMove): Result<void, RejectionReason>',
    '+ pause(at: DateTime): Result<void, RejectionReason>',
    '+ resume(at: DateTime): Result<void, RejectionReason>',
    '+ undoable(): Optional<IUndoable>',
    '+ redoable(): Optional<IRedoable>',
  ]),
  K('ISessionPhase', 'e-engine', 'ISessionPhase', 'interface', [], [
    '+ checkMoveAllowed(): Result<void, RejectionReason>',
    '+ afterTurn(outcome: GameOutcome, at: DateTime): ISessionPhase',
    '+ pause(at: DateTime): Result<ISessionPhase, RejectionReason>',
    '+ resume(at: DateTime): Result<ISessionPhase, RejectionReason>',
  ], false, 'State'),
  K('GameSnapshot', 'e-engine', 'GameSnapshot<TState>', '', [
    '+ state: TState',
    '+ score: Score',
    '+ outcome: GameOutcome',
    '+ moves: int',
  ], [], false, 'Memento'),
  K('MoveHistory', 'e-engine', 'MoveHistory<TMove, TState>', '', [
    '- _policy: UndoPolicy',
    '- _done: List<MoveRecord<TMove, TState>>',
    '- _undone: List<MoveRecord<TMove, TState>>',
  ], [
    '+ record(record: MoveRecord<TMove, TState>): void',
    '+ undo(): Optional<GameSnapshot<TState>>',
    '+ redo(): Optional<GameSnapshot<TState>>',
  ], false, 'Memento'),
  K('IUndoable', 'e-engine', 'IUndoable', 'interface', [], [
    '+ canUndo(): bool',
    '+ undo(): Result<void, RejectionReason>',
  ]),
  K('IRedoable', 'e-engine', 'IRedoable', 'interface', [], [
    '+ canRedo(): bool',
    '+ redo(): Result<void, RejectionReason>',
  ]),
  K('ITimed', 'e-engine', 'ITimed', 'interface', [], [
    '+ elapsed(at: DateTime): Duration',
  ]),
  K('BonusMultiplierScoring', 'e-engine', 'BonusMultiplierScoring<TState>', '', [
    '- _inner: IScoringPolicy<TState>',
    '- _multiplier: double',
  ], [
    '+ score(before: TState, after: TState, events: List<GameEvent>, stats: PlayStats): Score',
  ], false, 'Decorator'),
  K('MergeSlider', 'e-engine', 'MergeSlider<TCell extends IMergeable<TCell>>', '', [], [
    '+ slide(board: HexBoard<TCell>, direction: HexDirection): SlideOutcome<TCell>',
  ]),

  // Generic Board & Geometry
  K('HexBoard', 'e-board', 'HexBoard<TCell extends Object>', '', [
    '- _shape: IBoardShape',
    '- _cells: Map<HexCoord, TCell>',
  ], [
    '+ cellAt(coord: HexCoord): Optional<TCell>',
    '+ put(coord: HexCoord, cell: TCell): HexBoard<TCell>',
    '+ clear(coord: HexCoord): HexBoard<TCell>',
    '+ cells(): IHexIterator<HexCoord>',
    '+ linesAlong(axis: HexAxis): IHexIterator<HexLine>',
    '+ neighborsOf(coord: HexCoord): IHexIterator<HexCoord>',
  ]),
  K('IBoardShape', 'e-board', 'IBoardShape', 'interface', [
    '+ cells: Set<HexCoord>',
  ], [
    '+ contains(coord: HexCoord): bool',
  ], false, 'Strategy'),
  K('HexagonShape', 'e-board', 'HexagonShape', '', [
    '- _radius: int',
    '+ cells: Set<HexCoord>',
  ], [
    '+ contains(coord: HexCoord): bool',
  ]),
  K('FigureShape', 'e-board', 'FigureShape', '', [
    '- _cells: Set<HexCoord>',
    '+ cells: Set<HexCoord>',
  ], [
    '+ contains(coord: HexCoord): bool',
  ]),
  K('IHexIterator', 'e-board', 'IHexIterator<T extends Object>', 'interface', [], [
    '+ next(): Optional<T>',
  ], false, 'Iterator'),
  K('HexCoord', 'e-board', 'HexCoord', '', [
    '+ q: int',
    '+ r: int',
  ], [
    '+ neighbor(direction: HexDirection): HexCoord',
    '+ distanceTo(other: HexCoord): int',
    '+ rotated60(center: HexCoord, steps: int): HexCoord',
  ]),
  K('Piece', 'e-board', 'Piece', '', [
    '- _offsets: Set<HexCoord>',
  ], [
    '+ placedAt(anchor: HexCoord): List<HexCoord>',
    '+ rotated60(steps: int): Piece',
  ]),
];

export const rels = [
  // Layer 4 -> Layer 3
  ['GameScreen', 'uses', 'IGameViewModel'],
  ['GameScreen', 'uses', 'HexBoardPainter', 'creates'],
  ['HexBoardPainter', 'aggr', 'HexaTheme', '', '1'],
  ['ViewModelNotifier', 'uses', 'IObservable'],
  ['PreferencesKeyValueStore', 'impl', 'IKeyValueStore'],
  ['PluginSoundPlayer', 'impl', 'ISoundPlayer'],

  // Layer 3 -> Layer 2 & internal Layer 3
  ['LoggingDecorator', 'impl', 'ICommandService'],
  ['LoggingDecorator', 'impl', 'IQueryService'],
  ['LoggingDecorator', 'uses', 'ILogger'],
  ['LoggingDecorator', 'uses', 'IClock'],
  ['ErrorHandlingDecorator', 'impl', 'ICommandService'],
  ['ErrorHandlingDecorator', 'impl', 'IQueryService'],
  ['ErrorHandlingDecorator', 'uses', 'ILogger'],

  ['IGameViewModel', 'impl', 'IObservable'],
  ['GameViewModel', 'impl', 'IGameViewModel'],
  ['GameViewModel', 'uses', 'ICommandService'],
  ['GameViewModel', 'uses', 'IQueryService'],
  ['GameViewModel', 'uses', 'ITurnAnimationMapper'],
  ['GameViewModel', 'uses', 'IIdleHintMapper'],
  ['SettingsViewModel', 'impl', 'IObservable'],
  ['SettingsViewModel', 'uses', 'ICommandService'],
  ['SettingsViewModel', 'uses', 'IQueryService'],
  ['VariantCatalog', 'uses', 'IVariantModule'],

  ['IVariantModule', 'uses', 'ILevelSource'],
  ['IVariantModule', 'uses', 'IGameFactoryProvider', 'creates'],
  ['IVariantModule', 'uses', 'IStateSerializer', 'creates'],
  ['IVariantModule', 'uses', 'ITurnAnimationMapper', 'creates'],
  ['IVariantModule', 'uses', 'IIdleHintMapper', 'creates'],
  ['IVariantModule', 'uses', 'IProgressModel', 'creates'],

  ['CompositeLevelSource', 'impl', 'ILevelSource'],
  ['CompositeLevelSource', 'aggr', 'ILevelSource', '', '0..*'],

  ['LocalGameSessionRepository', 'impl', 'IGameSessionRepository'],
  ['LocalGameSessionRepository', 'uses', 'IKeyValueStore'],
  ['LocalGameSessionRepository', 'uses', 'IStateSerializer'],
  ['LocalGameSessionRepository', 'uses', 'IGameFactoryProvider'],
  ['LocalProgressRepository', 'impl', 'IProgressRepository'],
  ['LocalProgressRepository', 'uses', 'IKeyValueStore'],
  ['LocalThemeUnlockRepository', 'impl', 'IThemeUnlockRepository'],
  ['LocalThemeUnlockRepository', 'uses', 'IKeyValueStore'],
  ['HttpProgressGateway', 'impl', 'IRemoteProgressGateway'],
  ['OfflineServer', 'impl', 'IRemoteProgressGateway'],
  ['OfflineServer', 'impl', 'ILeaderboardGateway'],
  ['OfflineServer', 'impl', 'IAuthGateway'],
  ['AudioFacade', 'impl', 'IAudioControl'],
  ['AudioFacade', 'aggr', 'ISoundPlayer', '', '2'],
  ['AudioEventListener', 'impl', 'IGameEventListener'],
  ['AudioEventListener', 'aggr', 'AudioFacade', '', '1'],

  // Layer 2 -> Layer 2 ports & Layer 1 domain
  ['StartGameUseCase', 'impl', 'ICommandService'],
  ['StartGameUseCase', 'uses', 'IGameFactoryProvider'],
  ['StartGameUseCase', 'uses', 'IGameSessionRepository'],
  ['StartGameUseCase', 'uses', 'IClock'],
  ['ApplyMoveUseCase', 'impl', 'ICommandService'],
  ['ApplyMoveUseCase', 'uses', 'IGameSessionRepository'],
  ['ApplyMoveUseCase', 'uses', 'IProgressRepository'],
  ['ApplyMoveUseCase', 'uses', 'IProgressModel'],
  ['UndoMoveUseCase', 'impl', 'ICommandService'],
  ['UndoMoveUseCase', 'uses', 'IGameSessionRepository'],
  ['CheckMovesUseCase', 'impl', 'IQueryService'],
  ['CheckMovesUseCase', 'uses', 'IGameSessionRepository'],
  ['SyncProgressUseCase', 'impl', 'ICommandService'],
  ['SyncProgressUseCase', 'uses', 'IProgressRepository'],
  ['SyncProgressUseCase', 'uses', 'IRemoteProgressGateway'],
  ['GetLeaderboardUseCase', 'impl', 'IQueryService'],
  ['GetLeaderboardUseCase', 'uses', 'ILeaderboardGateway'],
  ['LoginUseCase', 'impl', 'ICommandService'],
  ['LoginUseCase', 'uses', 'IAuthGateway'],
  ['CheckThemeUnlocksUseCase', 'impl', 'ICommandService'],
  ['CheckThemeUnlocksUseCase', 'uses', 'IProgressRepository'],
  ['CheckThemeUnlocksUseCase', 'uses', 'IThemeUnlockRepository'],

  ['IGameSessionRepository', 'uses', 'GameSession'],
  ['IGameFactoryProvider', 'uses', 'GameVariantFactory'],

  // Layer 1 · Four Variants -> Generic Engine
  ['HexaLinesFactory', 'ext', 'GameVariantFactory', '«bind» <TileColor, PlacePiece, LinesState, ColoredPiece>'],
  ['HexaLinesFactory', 'uses', 'LinesRules', 'creates'],
  ['HexaLinesFactory', 'uses', 'HexagonShape', 'creates'],
  ['LinesRules', 'ext', 'GameRulesTemplate', '«bind» <TileColor, PlacePiece, LinesState>'],
  ['LinesRules', 'uses', 'IPieceSource'],

  ['HexaFitFactory', 'ext', 'GameVariantFactory', '«bind» <PieceId, FitMove, FitState, FitPiece>'],
  ['HexaFitFactory', 'uses', 'FitRules', 'creates'],
  ['HexaFitFactory', 'uses', 'FigureShape', 'creates'],
  ['FitRules', 'ext', 'GameRulesTemplate', '«bind» <PieceId, FitMove, FitState>'],
  ['FitLevelBuilder', 'uses', 'FigureShape', 'creates'],
  ['FitLevelBuilder', 'uses', 'Piece'],

  ['HexaSortFactory', 'ext', 'GameVariantFactory', '«bind» <ColorStack, PlaceStack, SortState, ColorStack>'],
  ['HexaSortFactory', 'uses', 'SortRules', 'creates'],
  ['HexaSortFactory', 'uses', 'HexagonShape', 'creates'],
  ['SortRules', 'ext', 'GameRulesTemplate', '«bind» <ColorStack, PlaceStack, SortState>'],
  ['SortLevelBuilder', 'uses', 'HexagonShape'],

  ['HexaMergeFactory', 'ext', 'GameVariantFactory', '«bind» <NumberTile, Slide, MergeState, NumberTile>'],
  ['HexaMergeFactory', 'uses', 'MergeRules', 'creates'],
  ['HexaMergeFactory', 'uses', 'HexagonShape', 'creates'],
  ['MergeRules', 'ext', 'GameRulesTemplate', '«bind» <NumberTile, Slide, MergeState>'],
  ['MergeRules', 'aggr', 'MergeSlider', '«bind» <NumberTile>', '1'],
  ['NumberTile', 'impl', 'IMergeable', '«bind» <NumberTile>'],

  // Layer 1 · Generic Engine internal structure
  ['GameVariantFactory', 'uses', 'GameSession', 'creates'],
  ['GameVariantFactory', 'uses', 'GameEngine', 'creates'],
  ['GameVariantFactory', 'uses', 'IBoardShape'],
  ['GameVariantFactory', 'uses', 'IPieceSource'],
  ['GameVariantFactory', 'uses', 'IScoringPolicy'],
  ['GameRulesTemplate', 'impl', 'IGameRules'],
  ['BonusMultiplierScoring', 'impl', 'IScoringPolicy'],
  ['BonusMultiplierScoring', 'aggr', 'IScoringPolicy', '', '1'],

  ['GameEngine', 'aggr', 'IGameRules', '', '1'],
  ['GameEngine', 'aggr', 'IScoringPolicy', '', '1'],
  ['GameEngine', 'aggr', 'IGameEventListener', '', '0..*'],
  ['GameEngine', 'uses', 'GameSnapshot', 'creates'],

  ['GameSession', 'comp', 'GameEngine', '', '1'],
  ['GameSession', 'comp', 'ISessionPhase', '', '1'],
  ['GameSession', 'comp', 'MoveHistory', '', '0..1'],
  ['GameSession', 'aggr', 'GameSnapshot', '', '1'],
  ['GameSession', 'uses', 'IUndoable'],
  ['GameSession', 'uses', 'IRedoable'],
  ['GameSession', 'uses', 'ITimed'],
  ['MoveHistory', 'aggr', 'GameSnapshot', '', '0..*'],
  ['GameSnapshot', 'aggr', 'IGameState', '', '1'],
  ['IGameState', 'uses', 'HexBoard'],

  ['MergeSlider', 'uses', 'HexBoard'],
  ['MergeSlider', 'uses', 'IMergeable'],

  // Layer 1 · Board & Geometry
  ['HexBoard', 'aggr', 'IBoardShape', '', '1'],
  ['HexBoard', 'uses', 'HexCoord'],
  ['HexBoard', 'uses', 'IHexIterator', 'creates'],
  ['HexagonShape', 'impl', 'IBoardShape'],
  ['FigureShape', 'impl', 'IBoardShape'],
  ['Piece', 'comp', 'HexCoord', '', '1..*'],
];
