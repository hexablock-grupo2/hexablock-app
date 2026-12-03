// HexaBlock Suite (client) - class diagram - EDITABLE SOURCE.
// Edit this file, then rebuild the SVG, the PlantUML copy and the viewer:
//   cd docs/diagrams/tools && npm ci && node build.mjs
// Style: the professor's whiteboard notation. A class box holds only its kind
// («interface», «abstract», «enum»), its name (generics as <T>), attributes and
// methods with parameters and return types. No pattern labels inside the boxes.
// Visibility: + public, - private, # protected (template-method steps).
//
// classes: K(id, group, name, kind, attrs[], ops[], port?)
// rels   : [source, type, target, label?, multiplicity?]
//          type = impl | ext | uses | aggr | comp, written "dependant -> dependency".
// layout : optional ELK options; run `ELK_SEARCH=1 node build-class-diagram.mjs ...`
//          to compare seeds after a change.

export const title = 'HexaBlock Suite (client) · Class diagram v4';
export const bands = {
  C4: { title: 'Layer 4 · Frameworks & Drivers', pkg: 'lib/frameworks/ (Flutter)', fill: '#F4F5F7', stroke: '#8A93A2', head: '#D5DAE1' },
  C3: { title: 'Layer 3 · Interface Adapters', pkg: 'lib/adapters/', fill: '#ECF3FC', stroke: '#6E9BD3', head: '#C4DAF5' },
  C2: { title: 'Layer 2 · Use Cases (Application)', pkg: 'packages/hexa_application', fill: '#F3EEFA', stroke: '#9A7CC4', head: '#D9C9EF' },
  C1: { title: 'Layer 1 · Entities (Domain)', pkg: 'packages/hexa_engine · packages/hexa_variants', fill: '#FDF7E3', stroke: '#C9A227', head: '#F6E2A0' },
};
export const layout = { 'elk.randomSeed': '19' }; // fewest crossings among 20 seeds tried for v4 (~424)
export const portColor = { head: '#CFEBC8', label: 'Port (interface between layers)' };
export const notes = [
  "Only inheritance, implementation, aggregation/composition (with multiplicity) and «uses» between collaborating classes are drawn. A data type that already appears in an attribute or parameter gets no arrow, except short links so that no class is left unconnected.",
  "Result<T, E> and Optional<T> are utility generics from packages/hexa_common, which every layer may use. As agreed in class, utility generics are not drawn as classes: they only appear in signatures.",
  "A type parameter shows its bound (extends) where a contract or a reusable class declares it. Classes that only pass it on (GameEngine, GameSession, the use cases) repeat the bound in the code, not in the diagram.",
  "GameSession hands out IUndoable, IRedoable and ITimed, implemented by three private classes in its own file. In GameSession.start and restore, … stands for the shared parameters: game and level ids, engine, random source, capabilities and star rating.",
  "Points and stars are both optional: a variant gives points only if its factory has a scoring policy, and stars only if it has a star rating. \"No points\" is never written as a score of zero.",
  "External libraries (SharedPreferences, Client, AudioPlayer, FlutterSecureStorage, AssetBundle, Canvas) only appear as attribute or parameter types.",
  "Promise<T> follows the course notation; the Dart code uses Future<T>. The domain receives the time as data (at: DateTime); IClock is a layer 2 port.",
  "Use cases never return the game session, the player progress or any other domain object with behaviour; responses may carry immutable domain values. A DTO exists only when there is something to convert; simple data is passed as is.",
];

export const groups = [
  { id: 'c4s', band: 'C4', sub: 'Screens and board painter' },
  { id: 'c4', band: 'C4', sub: 'Platform glue code' },
  { id: 'c3a', band: 'C3', sub: 'Presentation, level reading and serialization interfaces; network and disk DTOs' },
  { id: 'c3b', band: 'C3', sub: 'View models' },
  { id: 'c3v', band: 'C3', sub: 'View DTOs (what the screens receive and send)' },
  { id: 'c3r', band: 'C3', sub: 'Variant catalog' },
  { id: 'c3e', band: 'C3', sub: 'Use case decorators' },
  { id: 'c3c', band: 'C3', sub: 'Repositories (they use the libraries directly)' },
  { id: 'c3s', band: 'C3', sub: 'State serializers of each variant (continue a saved game)' },
  { id: 'c3f', band: 'C3', sub: 'HTTP gateways and tokens' },
  { id: 'c3d', band: 'C3', sub: 'Level sources and readers, audio' },
  { id: 'c2a', band: 'C2', sub: 'Input ports and application error' },
  { id: 'c2p', band: 'C2', sub: 'Output ports · game, clock, levels, settings and logging' },
  { id: 'c2q', band: 'C2', sub: 'Output ports · progress, leaderboard and account' },
  { id: 'c2b', band: 'C2', sub: 'Use cases · game' },
  { id: 'c2c', band: 'C2', sub: 'Use cases · progress, leaderboard and levels' },
  { id: 'c2d', band: 'C2', sub: 'Use cases · account and settings' },
  { id: 'c2r', band: 'C2', sub: 'Response models and application data' },
  { id: 'c1a', band: 'C1', sub: 'Variants · factories' },
  { id: 'c1v', band: 'C1', sub: 'Variants · rules' },
  { id: 'c1w', band: 'C1', sub: 'Variants · scoring and stars' },
  { id: 'c1z', band: 'C1', sub: 'Variants · stack source and level builders' },
  { id: 'c1t', band: 'C1', sub: 'Variants · states and moves' },
  { id: 'c1u', band: 'C1', sub: 'Variants · cells, levels and shared colours' },
  { id: 'c1e', band: 'C1', sub: 'Events' },
  { id: 'c1x', band: 'C1', sub: 'Generic engine · contracts that each variant implements or extends' },
  { id: 'c1y', band: 'C1', sub: 'Generic engine · capabilities, progress, randomness and listeners' },
  { id: 'c1c', band: 'C1', sub: 'Generic engine · reusable implementations' },
  { id: 'c1b', band: 'C1', sub: 'Generic engine · game session' },
  { id: 'c1p', band: 'C1', sub: 'Generic engine · game session phases' },
  { id: 'c1r', band: 'C1', sub: 'Turn results and values' },
  { id: 'c1g', band: 'C1', sub: 'Board geometry and traversals' },
  { id: 'c1h', band: 'C1', sub: 'Shared concepts' },
];

const K = (id, g, name, st, attrs = [], ops = [], port = false) => ({ id, g, name, st, attrs, ops, port });
const I = 'interface', AB = 'abstract';
const G3 = 'TCell, TMove, TState', G4 = 'TCell, TMove, TState, TPiece';
const R = (t) => `Promise<Result<${t}, AppError>>`;
const V = R; // view models answer like use cases: Promise<Result<T, AppError>>
const GAME_VM_OPS = [
  '+ start(level: Optional<LevelId>): ' + V('GameScreenState'),
  '+ continueGame(): ' + V('GameScreenState'),
  '+ play(gesture: BoardGesture): ' + V('GameScreenState'),
  '+ undo(): ' + V('GameScreenState'),
  '+ redo(): ' + V('GameScreenState'),
  '+ pause(): ' + V('GameScreenState'),
  '+ resume(): ' + V('GameScreenState'),
];
const PHASE_OPS = [
  '+ checkMoveAllowed(): Result<void, RejectionReason>',
  '+ afterTurn(outcome: GameOutcome, at: DateTime): ISessionPhase',
  '+ pause(at: DateTime): Result<ISessionPhase, RejectionReason>',
  '+ resume(at: DateTime): Result<ISessionPhase, RejectionReason>',
  '+ isPaused(): bool',
  '+ playedTime(at: DateTime): Duration',
];
const serializer = (id, state) => K(id, 'c3s', `${state}Serializer`, '', [], [`+ toJson(state: ${state}): JsonMap`, `+ fromJson(json: JsonMap): Result<${state}, AppError>`]);

export const classes = [
  // ================================================================== C4 screens and board painter
  K('HomeScreen', 'c4s', 'HomeScreen', '', ['- viewModel: HomeViewModel']),
  K('LevelSelectScreen', 'c4s', 'LevelSelectScreen', '', ['- viewModel: LevelSelectViewModel']),
  K('GameScreen', 'c4s', 'GameScreen', '', ['- viewModel: IGameViewModel', '- painter: HexBoardPainter']),
  K('PauseMenuScreen', 'c4s', 'PauseMenuScreen', '', ['- viewModel: IGameViewModel']),
  K('ResultScreen', 'c4s', 'ResultScreen', '', ['- viewModel: ResultViewModel']),
  K('SettingsScreen', 'c4s', 'SettingsScreen', '', ['- viewModel: SettingsViewModel']),
  K('LoginScreen', 'c4s', 'LoginScreen', '', ['- viewModel: LoginViewModel']),
  K('LeaderboardScreen', 'c4s', 'LeaderboardScreen', '', ['- viewModel: LeaderboardViewModel']),
  K('BoardPainter', 'c4s', 'HexBoardPainter', '', ['- board: BoardView'], ['+ paint(canvas: Canvas, size: Size): void']),

  // ================================================================== C4 platform code
  K('SystemClock', 'c4', 'SystemClock', '', [], ['+ now(): DateTime']),
  K('ConsoleLogger', 'c4', 'ConsoleLogger', '', [], ['+ info(message: String): void', '+ error(message: String, error: AppError): void']),

  // ================================================================== C3 (a) presentation interfaces, level reading, serialization, network and disk DTOs
  K('ICellViewMapper', 'c3a', 'ICellViewMapper<TCell>', I, [], ['+ toCellView(cell: TCell): CellView']),
  K('IGestureMapper', 'c3a', 'IGestureToMoveMapper<TMove, TState>', I, [], ['+ toMove(gesture: BoardGesture, state: TState): Optional<TMove>']),
  K('IPlayableVariant', 'c3a', 'IPlayableVariant', I, [], ['+ gameId(): GameId', '+ hasLevels(): bool', '+ hasSavedGame(): Promise<bool>', '+ createGameViewModel(): IGameViewModel']),
  K('IGameVM', 'c3a', 'IGameViewModel', I, [], GAME_VM_OPS),
  K('ILevelSource', 'c3a', 'ILevelSource', I, [], ['+ levelsOf(gameId: GameId): ' + R('List<LevelDto>')]),
  K('ILevelReader', 'c3a', 'ILevelReader<TLevel>', I, [], ['+ read(dto: LevelDto): Result<TLevel, InvalidLevel>']),
  K('IStateSerializer', 'c3a', 'IStateSerializer<TState>', I, [], ['+ toJson(state: TState): JsonMap', '+ fromJson(json: JsonMap): Result<TState, AppError>']),
  K('ProgressDto', 'c3a', 'ProgressDto', '', ['+ gameId: String', '+ bestScore: Optional<int>', '+ levels: List<JsonMap>'], ['+ fromPlayerProgress(progress: PlayerProgress): ProgressDto', '+ toPlayerProgress(): PlayerProgress']),
  K('LevelDto', 'c3a', 'LevelDto', '', ['+ id: String', '+ gameId: String', '+ order: int', '+ schemaVersion: int', '+ section: JsonMap']),
  K('SavedGameDto', 'c3a', 'SavedGameDto', '', ['+ gameId: String', '+ levelId: Optional<String>', '+ seed: int', '+ score: Optional<int>', '+ moves: int', '+ undos: int', '+ playedMillis: int', '+ state: JsonMap']),

  // ================================================================== C3 (b) view models
  K('GameVM', 'c3b', `GameViewModel<${G3}>`, '', ['- startGame: ICommandService<StartGame>', '- applyMove: ICommandService<ApplyMove<TMove>>', '- undoMove: ICommandService<UndoMove>', '- redoMove: ICommandService<RedoMove>', '- setPaused: ICommandService<SetPaused>', '- getActiveGame: IQueryService<GetActiveGame, ActiveGameResponse<TState>>', '- saveProgress: ICommandService<SaveProgress>', '- boardMapper: BoardViewMapper<TCell>', '- gestures: IGestureToMoveMapper<TMove, TState>'],
    GAME_VM_OPS),
  K('BoardMapper', 'c3b', 'BoardViewMapper<TCell>', '', ['- cells: ICellViewMapper<TCell>'], ['+ map(board: HexBoard<TCell>): BoardView']),
  K('HomeVM', 'c3b', 'HomeViewModel', '', ['- catalog: VariantCatalog', '- syncProgress: ICommandService<SyncProgress>', '- syncLeaderboard: ICommandService<SyncLeaderboard>'], ['+ games(): List<IPlayableVariant>', '+ open(): ' + V('void')]),
  K('SettingsVM', 'c3b', 'SettingsViewModel', '', ['- languageChange: ICommandService<ChangeLanguage>', '- soundMute: ICommandService<SetSoundMuted>'], ['+ changeLanguage(code: String): ' + V('void'), '+ setMuted(muted: bool): ' + V('void')]),
  K('LoginVM', 'c3b', 'LoginViewModel', '', ['- loginUser: ICommandService<Login>', '- registerUser: ICommandService<RegisterUser>'], ['+ login(form: LoginForm): ' + V('void'), '+ register(form: RegisterForm): ' + V('void')]),
  K('ResultVM', 'c3b', 'ResultViewModel', '', ['- startGame: ICommandService<StartGame>', '- result: GameResult'], ['+ summary(): ResultView', '+ nextLevel(): ' + V('void'), '+ retry(): ' + V('void'), '+ newGame(): ' + V('void')]),
  K('LevelSelectVM', 'c3b', 'LevelSelectViewModel', '', ['- levels: IQueryService<GetLevelSelection, List<LevelSlot>>'], ['+ slots(gameId: GameId): ' + V('List<LevelSlot>')]),
  K('LeaderboardVM', 'c3b', 'LeaderboardViewModel', '', ['- leaderboard: IQueryService<GetLeaderboard, List<LeaderboardEntry>>'], ['+ load(gameId: GameId, level: Optional<LevelId>): ' + V('List<LeaderboardEntry>')]),

  // ================================================================== C3 (v) view DTOs
  K('GameScreenState', 'c3v', 'GameScreenState', '', ['+ board: BoardView', '+ score: Optional<int>', '+ moves: int', '+ playedTime: Optional<Duration>', '+ timerRunning: bool', '+ paused: bool', '+ finished: bool', '+ canUndo: bool', '+ canRedo: bool']),
  K('BoardView', 'c3v', 'BoardView', '', ['+ cells: List<CellView>']),
  K('CellView', 'c3v', 'CellView', '', ['+ q: int', '+ r: int', '+ color: String', '+ label: String']),
  K('BoardGesture', 'c3v', 'BoardGesture', '', ['+ kind: String', '+ q: int', '+ r: int', '+ trayIndex: Optional<int>', '+ swipeAngle: Optional<double>']),
  K('ResultView', 'c3v', 'ResultView', '', ['+ victory: bool', '+ score: Optional<int>', '+ stars: Optional<int>', '+ hasNextLevel: bool']),
  K('LoginForm', 'c3v', 'LoginForm', '', ['+ email: String', '+ password: String']),
  K('RegisterForm', 'c3v', 'RegisterForm', '', ['+ email: String', '+ username: String', '+ password: String']),

  // ================================================================== C3 (r) variant catalog
  K('VariantCatalog', 'c3r', 'VariantCatalog', '', ['- variants: List<IPlayableVariant>'], ['+ register(variant: IPlayableVariant): void', '+ all(): List<IPlayableVariant>', '+ byId(gameId: GameId): Optional<IPlayableVariant>']),
  K('PlayableVariant', 'c3r', `PlayableVariant<${G4}>`, '', [`- factories: IGameFactoryProvider<${G4}>`, '- progressModel: IProgressModel', '- cellViews: ICellViewMapper<TCell>', '- gestures: IGestureToMoveMapper<TMove, TState>', '- getActiveGame: IQueryService<GetActiveGame, ActiveGameResponse<TState>>'], ['+ gameId(): GameId', '+ hasLevels(): bool', '+ hasSavedGame(): Promise<bool>', '+ createGameViewModel(): IGameViewModel']),

  // ================================================================== C3 (e) use-case decorators
  K('LogCmd', 'c3e', 'LoggingCommandDecorator<TCommand>', '', ['- decoratee: ICommandService<TCommand>', '- logger: ILogger', '- clock: IClock'], ['+ execute(command: TCommand): ' + R('void')]),
  K('AuthCmd', 'c3e', 'AuthorizationCommandDecorator<TCommand>', '', ['- decoratee: ICommandService<TCommand>', '- tokens: IAuthTokenRepository'], ['+ execute(command: TCommand): ' + R('void')]),
  K('CacheQry', 'c3e', 'CachingQueryDecorator<TQuery, TResult>', '', ['- decoratee: IQueryService<TQuery, TResult>', '- clock: IClock', '- ttl: Duration'], ['+ execute(query: TQuery): ' + R('TResult')]),

  // ================================================================== C3 (c) repositories
  K('PrefsProgressRepo', 'c3c', 'SharedPrefsProgressRepository', '', ['- prefs: SharedPreferences'], ['+ load(gameId: GameId): ' + R('PlayerProgress'), '+ save(progress: PlayerProgress): ' + R('void'), '+ loadAll(): ' + R('List<PlayerProgress>')]),
  K('PrefsSettingsRepo', 'c3c', 'SharedPrefsSettingsRepository', '', ['- prefs: SharedPreferences'], ['+ load(): ' + R('UserSettings'), '+ save(settings: UserSettings): ' + R('void')]),
  K('PrefsSessionRepo', 'c3c', `SharedPrefsGameSessionRepository<${G4}>`, '', ['- prefs: SharedPreferences', '- serializer: IStateSerializer<TState>', `- factories: IGameFactoryProvider<${G4}>`, '- clock: IClock', `- active: Optional<GameSession<${G3}>>`], [`+ save(session: GameSession<${G3}>): ` + R('void'), '+ findActive(): ' + R(`GameSession<${G3}>`), '+ delete(): ' + R('void')]),
  K('LevelRepo', 'c3c', 'LevelRepository', '', ['- source: ILevelSource'], ['+ levelsOf(gameId: GameId): ' + R('List<LevelRef>'), '+ refreshFromRemote(gameId: GameId): ' + R('void')]),
  K('FactoryProvider', 'c3c', `GameFactoryProvider<${G4}, TLevel>`, '', ['- source: ILevelSource', '- reader: Optional<ILevelReader<TLevel>>', `- build: (level: Optional<TLevel>) → GameVariantFactory<${G4}>`], [`+ factoryFor(level: Optional<LevelId>): ` + R(`GameVariantFactory<${G4}>`)]),

  // ================================================================== C3 (s) state serializers, one per variant
  serializer('LinesSerializer', 'LinesState'),
  serializer('FitSerializer', 'FitState'),
  serializer('SortSerializer', 'SortState'),
  serializer('MergeSerializer', 'MergeState'),

  // ================================================================== C3 (f) HTTP gateways and token storage
  K('HttpProgressGw', 'c3f', 'HttpProgressGateway', '', ['- client: Client'], ['+ pull(): ' + R('List<PlayerProgress>'), '+ push(progress: List<PlayerProgress>): ' + R('void')]),
  K('HttpLeaderboardGw', 'c3f', 'HttpLeaderboardGateway', '', ['- client: Client'], ['+ top(gameId: GameId, level: Optional<LevelId>, limit: int): ' + R('List<LeaderboardEntry>'), '+ submit(result: GameResult): ' + R('void')]),
  K('HttpAuthGw', 'c3f', 'HttpAuthGateway', '', ['- client: Client'], ['+ login(email: String, password: String): ' + R('AuthTokens'), '+ register(email: String, username: String, password: String): ' + R('void')]),
  K('SecureTokenRepo', 'c3f', 'SecureAuthTokenRepository', '', ['- storage: FlutterSecureStorage'], ['+ isAuthenticated(): Promise<bool>', '+ store(tokens: AuthTokens): ' + R('void'), '+ clear(): ' + R('void')]),

  // ================================================================== C3 (d) level sources, readers, audio
  K('CompositeLevelSource', 'c3d', 'CompositeLevelSource', '', ['- children: List<ILevelSource>'], ['+ levelsOf(gameId: GameId): ' + R('List<LevelDto>')]),
  K('AssetLevelSource', 'c3d', 'AssetLevelSource', '', ['- bundle: AssetBundle'], ['+ levelsOf(gameId: GameId): ' + R('List<LevelDto>')]),
  K('RemoteLevelSource', 'c3d', 'CachedRemoteLevelSource', '', ['- client: Client', '- prefs: SharedPreferences'], ['+ levelsOf(gameId: GameId): ' + R('List<LevelDto>'), '+ refresh(gameId: GameId): ' + R('void')]),
  K('FitReader', 'c3d', 'FitLevelReader', '', [], ['+ read(dto: LevelDto): Result<FitLevel, InvalidLevel>']),
  K('SortReader', 'c3d', 'SortLevelReader', '', [], ['+ read(dto: LevelDto): Result<SortLevel, InvalidLevel>']),
  K('AudioFacade', 'c3d', 'AudioFacade', '', ['- music: AudioPlayer', '- effects: AudioPlayer', '- muted: bool'], ['+ playEffect(id: String): Promise<void>', '+ startMusic(): Promise<void>', '+ stopMusic(): Promise<void>', '+ setMuted(muted: bool): Promise<void>']),
  K('AudioListener', 'c3d', 'AudioEventListener', '', ['- audio: AudioFacade', '- sounds: Map<String, String>'], ['+ onEvent(event: GameEvent): void']),

  // ================================================================== C2 (a) driving ports and application error
  K('ICommandService', 'c2a', 'ICommandService<TCommand>', I, [], ['+ execute(command: TCommand): ' + R('void')], true),
  K('IQueryService', 'c2a', 'IQueryService<TQuery, TResult>', I, [], ['+ execute(query: TQuery): ' + R('TResult')], true),
  K('AppError', 'c2a', 'AppError', '', ['+ code: String', '+ message: String']),

  // ================================================================== C2 (p, q) driven ports
  K('ISessionRepo', 'c2p', `IGameSessionRepository<${G3}>`, I, [], [`+ save(session: GameSession<${G3}>): ` + R('void'), '+ findActive(): ' + R(`GameSession<${G3}>`), '+ delete(): ' + R('void')], true),
  K('IFactoryProvider', 'c2p', `IGameFactoryProvider<${G4}>`, I, [], ['+ factoryFor(level: Optional<LevelId>): ' + R(`GameVariantFactory<${G4}>`)], true),
  K('IClock', 'c2p', 'IClock', I, [], ['+ now(): DateTime'], true),
  K('ILevelRepository', 'c2p', 'ILevelRepository', I, [], ['+ levelsOf(gameId: GameId): ' + R('List<LevelRef>'), '+ refreshFromRemote(gameId: GameId): ' + R('void')], true),
  K('ISettingsRepository', 'c2p', 'ISettingsRepository', I, [], ['+ load(): ' + R('UserSettings'), '+ save(settings: UserSettings): ' + R('void')], true),
  K('IAudioControl', 'c2p', 'IAudioControl', I, [], ['+ setMuted(muted: bool): Promise<void>'], true),
  K('ILogger', 'c2p', 'ILogger', I, [], ['+ info(message: String): void', '+ error(message: String, error: AppError): void'], true),
  K('IProgressRepository', 'c2q', 'IProgressRepository', I, [], ['+ load(gameId: GameId): ' + R('PlayerProgress'), '+ save(progress: PlayerProgress): ' + R('void'), '+ loadAll(): ' + R('List<PlayerProgress>')], true),
  K('IRemoteProgressGw', 'c2q', 'IRemoteProgressGateway', I, [], ['+ pull(): ' + R('List<PlayerProgress>'), '+ push(progress: List<PlayerProgress>): ' + R('void')], true),
  K('ILeaderboardGw', 'c2q', 'ILeaderboardGateway', I, [], ['+ top(gameId: GameId, level: Optional<LevelId>, limit: int): ' + R('List<LeaderboardEntry>'), '+ submit(result: GameResult): ' + R('void')], true),
  K('IAuthGateway', 'c2q', 'IAuthGateway', I, [], ['+ login(email: String, password: String): ' + R('AuthTokens'), '+ register(email: String, username: String, password: String): ' + R('void')], true),
  K('IAuthTokenRepo', 'c2q', 'IAuthTokenRepository', I, [], ['+ isAuthenticated(): Promise<bool>', '+ store(tokens: AuthTokens): ' + R('void'), '+ clear(): ' + R('void')], true),

  // ================================================================== C2 (b) use cases: playing
  K('StartUC', 'c2b', `StartGameUseCase<${G4}>`, '', [`- factories: IGameFactoryProvider<${G4}>`, `- sessions: IGameSessionRepository<${G3}>`, '- clock: IClock'], ['+ execute(command: StartGame): ' + R('void')]),
  K('ApplyUC', 'c2b', `ApplyMoveUseCase<${G3}>`, '', [`- sessions: IGameSessionRepository<${G3}>`, '- clock: IClock'], ['+ execute(command: ApplyMove<TMove>): ' + R('void')]),
  K('UndoUC', 'c2b', `UndoMoveUseCase<${G3}>`, '', [`- sessions: IGameSessionRepository<${G3}>`], ['+ execute(command: UndoMove): ' + R('void')]),
  K('RedoUC', 'c2b', `RedoMoveUseCase<${G3}>`, '', [`- sessions: IGameSessionRepository<${G3}>`], ['+ execute(command: RedoMove): ' + R('void')]),
  K('SetPausedUC', 'c2b', `SetPausedUseCase<${G3}>`, '', [`- sessions: IGameSessionRepository<${G3}>`, '- clock: IClock'], ['+ execute(command: SetPaused): ' + R('void')]),
  K('ActiveGameUC', 'c2b', `GetActiveGameUseCase<${G3}>`, '', [`- sessions: IGameSessionRepository<${G3}>`, '- clock: IClock'], ['+ execute(query: GetActiveGame): ' + R('ActiveGameResponse<TState>')]),

  // ================================================================== C2 (c, d) use cases: progress, leaderboard, levels, account, settings
  K('SaveUC', 'c2c', 'SaveProgressUseCase', '', ['- progress: IProgressRepository', '- model: IProgressModel'], ['+ execute(command: SaveProgress): ' + R('void')]),
  K('SyncUC', 'c2c', 'SyncProgressUseCase', '', ['- local: IProgressRepository', '- remote: IRemoteProgressGateway'], ['+ execute(command: SyncProgress): ' + R('void')]),
  K('SyncLbUC', 'c2c', 'SyncLeaderboardUseCase', '', ['- progress: IProgressRepository', '- leaderboard: ILeaderboardGateway'], ['+ execute(command: SyncLeaderboard): ' + R('void')]),
  K('LeaderboardUC', 'c2c', 'GetLeaderboardUseCase', '', ['- leaderboard: ILeaderboardGateway'], ['+ execute(query: GetLeaderboard): ' + R('List<LeaderboardEntry>')]),
  K('LevelsUC', 'c2c', 'GetLevelSelectionUseCase', '', ['- levels: ILevelRepository', '- progress: IProgressRepository', '- unlockPolicy: ILevelUnlockPolicy'], ['+ execute(query: GetLevelSelection): ' + R('List<LevelSlot>')]),
  K('LoginUC', 'c2d', 'LoginUseCase', '', ['- auth: IAuthGateway', '- tokens: IAuthTokenRepository'], ['+ execute(command: Login): ' + R('void')]),
  K('RegisterUC', 'c2d', 'RegisterUserUseCase', '', ['- auth: IAuthGateway'], ['+ execute(command: RegisterUser): ' + R('void')]),
  K('LanguageUC', 'c2d', 'ChangeLanguageUseCase', '', ['- settings: ISettingsRepository'], ['+ execute(command: ChangeLanguage): ' + R('void')]),
  K('MuteUC', 'c2d', 'SetSoundMutedUseCase', '', ['- settings: ISettingsRepository', '- audio: IAudioControl'], ['+ execute(command: SetSoundMuted): ' + R('void')]),

  // ================================================================== C2 (r) response models and application data
  K('ActiveGameResponse', 'c2r', 'ActiveGameResponse<TState>', '', ['+ snapshot: GameSnapshot<TState>', '+ paused: bool', '+ playedTime: Optional<Duration>', '+ canUndo: bool', '+ canRedo: bool']),
  K('LevelSlot', 'c2r', 'LevelSlot', '', ['+ levelId: LevelId', '+ order: int', '+ unlocked: bool', '+ completed: bool', '+ stars: int']),
  K('LeaderboardEntry', 'c2r', 'LeaderboardEntry', '', ['+ rank: int', '+ player: String', '+ score: int']),
  K('AuthTokens', 'c2r', 'AuthTokens', '', ['+ accessToken: String', '+ refreshToken: String']),

  // ================================================================== C1 variants: factories
  K('LinesFactory', 'c1a', 'HexaLinesFactory', '', ['- radius: int', '- catalog: List<Piece>', '- scoring: IScoringPolicy<LinesState>'], ['+ standardCatalog(): List<Piece> {static}', '# createShape(): HexagonShape', '# createPieceSource(random: IRandomSource): RandomPieceSource<ColoredPiece>', '# createRules(shape: IBoardShape, pieces: IPieceSource<ColoredPiece>, random: IRandomSource): LinesRules', '# createScoring(): Optional<IScoringPolicy<LinesState>>']),
  K('FitFactory', 'c1a', 'HexaFitFactory', '', ['- level: FitLevel'], ['# createShape(): FigureShape', '# createPieceSource(random: IRandomSource): FixedPieceSource<FitPiece>', '# createRules(shape: IBoardShape, pieces: IPieceSource<FitPiece>, random: IRandomSource): FitRules', '# createScoring(): Optional<IScoringPolicy<FitState>>', '# createStarRating(): Optional<IStarRating<FitState>>']),
  K('SortFactory', 'c1a', 'HexaSortFactory', '', ['- level: SortLevel', '- scoring: IScoringPolicy<SortState>'], ['# createShape(): HexagonShape', '# createPieceSource(random: IRandomSource): SortStackSource', '# createRules(shape: IBoardShape, pieces: IPieceSource<ColorStack>, random: IRandomSource): SortRules', '# createScoring(): Optional<IScoringPolicy<SortState>>']),
  K('MergeFactory', 'c1a', 'HexaMergeFactory', '', ['- radius: int', '- scoring: IScoringPolicy<MergeState>'], ['# createShape(): HexagonShape', '# createPieceSource(random: IRandomSource): RandomPieceSource<NumberTile>', '# createRules(shape: IBoardShape, pieces: IPieceSource<NumberTile>, random: IRandomSource): MergeRules', '# createScoring(): Optional<IScoringPolicy<MergeState>>']),

  // ================================================================== C1 variants: rules (steps of GameRulesTemplate)
  K('LinesRules', 'c1v', 'LinesRules', '', ['- shape: IBoardShape', '- pieces: IPieceSource<ColoredPiece>', '+ noSuchPiece: RejectionReason {static}', '+ pieceDoesNotFit: RejectionReason {static}'], ['+ initialState(): LinesState', '# validate(state: LinesState, move: PlacePiece): Result<void, RejectionReason>', '# apply(state: LinesState, move: PlacePiece, elapsed: Duration): StateChange<LinesState>', '# resolve(state: LinesState): StateChange<LinesState>', '# evaluate(state: LinesState): GameOutcome']),
  K('FitRules', 'c1v', 'FitRules', '', ['- level: FitLevel', '- pieces: IPieceSource<FitPiece>', '+ unknownPiece: RejectionReason {static}', '+ pieceAlreadyPlaced: RejectionReason {static}', '+ pieceNotPlaced: RejectionReason {static}', '+ pieceDoesNotFit: RejectionReason {static}'], ['+ initialState(): FitState', '# validate(state: FitState, move: FitMove): Result<void, RejectionReason>', '# apply(state: FitState, move: FitMove, elapsed: Duration): StateChange<FitState>', '# evaluate(state: FitState): GameOutcome']),
  K('SortRules', 'c1v', 'SortRules', '', ['- shape: IBoardShape', '- goals: int', '- stacks: IPieceSource<ColorStack>', '+ cellOutsideBoard: RejectionReason {static}', '+ cellNotEmpty: RejectionReason {static}'], ['+ initialState(): SortState', '# validate(state: SortState, move: PlaceStack): Result<void, RejectionReason>', '# apply(state: SortState, move: PlaceStack, elapsed: Duration): StateChange<SortState>', '# resolve(state: SortState): StateChange<SortState>', '# evaluate(state: SortState): GameOutcome']),
  K('MergeRules', 'c1v', 'MergeRules', '', ['- shape: IBoardShape', '- slider: MergeSlider<NumberTile>', '- spawns: IPieceSource<NumberTile>', '- random: IRandomSource', '- picker: RandomEmptyCellPicker {static}', '+ nothingMoves: RejectionReason {static}'], ['+ initialState(): MergeState', '# validate(state: MergeState, move: Slide): Result<void, RejectionReason>', '# apply(state: MergeState, move: Slide, elapsed: Duration): StateChange<MergeState>', '# resolve(state: MergeState): StateChange<MergeState>', '# evaluate(state: MergeState): GameOutcome']),

  // ================================================================== C1 variants: scoring, stars, piece sources, level builders
  K('LinesScoring', 'c1w', 'LinesScoring', '', ['- clearedCellBonus: int', '- maxStreakBonus: int'], ['+ score(before: LinesState, after: LinesState, events: List<GameEvent>, elapsed: Duration): Score']),
  K('FitStars', 'c1w', 'FitStarRating', '', ['- thresholds: StarThresholds'], ['+ rate(finalState: FitState, stats: PlayStats): int']),
  K('SortScoring', 'c1w', 'SortScoring', '', ['- pointsPerChip: int', '- pointsPerStack: int'], ['+ score(before: SortState, after: SortState, events: List<GameEvent>, elapsed: Duration): Score']),
  K('MergeScoring', 'c1w', 'MergeScoring', '', [], ['+ score(before: MergeState, after: MergeState, events: List<GameEvent>, elapsed: Duration): Score']),
  K('SortStackSource', 'c1z', 'SortStackSource', '', ['- colors: List<TileColor>', '- random: IRandomSource'], ['+ isExhausted(): bool', '+ next(): Optional<ColorStack>']),
  K('FitBuilder', 'c1z', 'FitLevelBuilder', '', ['- id: LevelId'], ['+ withFigure(cells: List<HexCoord>): FitLevelBuilder', '+ addPiece(id: PieceId, piece: Piece): FitLevelBuilder', '+ withThresholds(thresholds: StarThresholds): FitLevelBuilder', '+ build(): Result<FitLevel, InvalidLevel>']),
  K('SortBuilder', 'c1z', 'SortLevelBuilder', '', ['- id: LevelId'], ['+ withRadius(radius: int): SortLevelBuilder', '+ withGoals(goals: int): SortLevelBuilder', '+ withColors(colors: List<TileColor>): SortLevelBuilder', '+ build(): Result<SortLevel, InvalidLevel>']),

  // ================================================================== C1 variants: states and moves
  K('LinesState', 'c1t', 'LinesState', '', ['- board: HexBoard<TileColor>', '+ tray: List<ColoredPiece>', '+ streak: int'], ['+ board(): HexBoard<TileColor>']),
  K('PlacePiece', 'c1t', 'PlacePiece', '', ['+ trayIndex: int', '+ anchor: HexCoord']),
  K('FitState', 'c1t', 'FitState', '', ['- board: HexBoard<PieceId>', '+ pieces: List<FitPiece>'], ['+ board(): HexBoard<PieceId>', '+ isPlaced(piece: PieceId): bool']),
  K('FitMove', 'c1t', 'FitMove', AB, ['+ piece: PieceId']),
  K('PlaceFit', 'c1t', 'PlaceFitPiece', '', ['+ anchor: HexCoord']),
  K('RemoveFit', 'c1t', 'RemoveFitPiece', ''),
  K('RotateFit', 'c1t', 'RotateFitPiece', '', ['+ direction: RotationDirection']),
  K('RotationDirection', 'c1t', 'RotationDirection', 'enum', ['clockwise', 'counterclockwise']),
  K('SortState', 'c1t', 'SortState', '', ['- board: HexBoard<ColorStack>', '+ next: ColorStack', '+ goalsDone: int', '+ goalsTarget: int'], ['+ board(): HexBoard<ColorStack>']),
  K('PlaceStack', 'c1t', 'PlaceStack', '', ['+ at: HexCoord']),
  K('MergeState', 'c1t', 'MergeState', '', ['- board: HexBoard<NumberTile>'], ['+ board(): HexBoard<NumberTile>']),
  K('Slide', 'c1t', 'Slide', '', ['+ direction: HexDirection']),

  // ================================================================== C1 variants: cells and levels
  K('ColoredPiece', 'c1u', 'ColoredPiece', '', ['+ shape: Piece', '+ color: TileColor']),
  K('PieceId', 'c1u', 'PieceId', '', ['+ value: int']),
  K('FitPiece', 'c1u', 'FitPiece', '', ['+ id: PieceId', '+ shape: Piece'], ['+ area(): int', '+ rotated(direction: RotationDirection): FitPiece']),
  K('ColorStack', 'c1u', 'ColorStack', '', ['- chips: List<TileColor>'], ['+ topColor(): TileColor', '+ topRun(): int', '+ withOnTop(color: TileColor, count: int): ColorStack', '+ withoutTop(count: int): Optional<ColorStack>']),
  K('NumberTile', 'c1u', 'NumberTile', '', ['+ value: int'], ['+ canMergeWith(other: NumberTile): bool', '+ mergeWith(other: NumberTile): NumberTile']),
  K('FitLevel', 'c1u', 'FitLevel', '', ['+ id: LevelId', '+ figure: FigureShape', '+ pieces: List<FitPiece>', '+ thresholds: StarThresholds']),
  K('StarThresholds', 'c1u', 'StarThresholds', '', ['+ maxMoves: int', '+ maxTime: Duration']),
  K('SortLevel', 'c1u', 'SortLevel', '', ['+ id: LevelId', '+ radius: int', '+ goals: int', '+ colors: List<TileColor>']),
  K('InvalidLevel', 'c1u', 'InvalidLevel', '', ['+ message: String']),
  K('TileColor', 'c1u', 'TileColor', 'enum', ['red', 'orange', 'yellow', 'green', 'blue', 'purple']),

  // ================================================================== C1 events
  K('GameEvent', 'c1e', 'GameEvent', AB, [], ['+ name(): String {abstract}']),
  K('MoveWasRejected', 'c1e', 'MoveWasRejected', '', ['+ reason: RejectionReason']),
  K('GameOver', 'c1e', 'GameOver', '', ['+ outcome: GameOutcome']),
  K('PiecePlaced', 'c1e', 'PiecePlaced', '', ['+ cells: int']),
  K('LineCleared', 'c1e', 'LineCleared', '', ['+ lines: List<HexLine>', '+ clearedCells: int']),
  K('FitPiecePlaced', 'c1e', 'FitPiecePlaced', '', ['+ piece: PieceId']),
  K('FitPieceRemoved', 'c1e', 'FitPieceRemoved', '', ['+ piece: PieceId']),
  K('StackMerged', 'c1e', 'StackMerged', '', ['+ from: HexCoord', '+ into: HexCoord', '+ color: TileColor', '+ count: int']),
  K('StackCompleted', 'c1e', 'StackCompleted', '', ['+ at: HexCoord', '+ color: TileColor']),
  K('TileMerged', 'c1e', 'TileMerged', '', ['+ at: HexCoord', '+ value: int']),
  K('TileSpawned', 'c1e', 'TileSpawned', '', ['+ at: HexCoord', '+ value: int']),

  // ================================================================== C1 engine contracts implemented or extended by each variant
  K('GameVariantFactory', 'c1x', 'GameVariantFactory<TCell extends Object, TMove, TState extends IGameState<TCell>, TPiece extends Object>', AB, [], [`+ createSession(seed: int, startedAt: DateTime): GameSession<${G3}>`, `+ restoreSession(seed: int, snapshot: GameSnapshot<TState>, played: Duration): GameSession<${G3}>`, '+ gameId(): GameId {abstract}', '+ levelId(): Optional<LevelId> {abstract}', '+ capabilities(): VariantCapabilities {abstract}', '# createShape(): IBoardShape {abstract}', '# createPieceSource(random: IRandomSource): IPieceSource<TPiece> {abstract}', `# createRules(shape: IBoardShape, pieces: IPieceSource<TPiece>, random: IRandomSource): IGameRules<${G3}> {abstract}`, '# createScoring(): Optional<IScoringPolicy<TState>> {abstract}', '# createStarRating(): Optional<IStarRating<TState>>']),
  K('IGameRules', 'c1x', 'IGameRules<TCell extends Object, TMove, TState extends IGameState<TCell>>', I, [], ['+ initialState(): TState', '+ playTurn(state: TState, move: TMove, elapsed: Duration): Result<ResolvedTurn<TState>, RejectionReason>']),
  K('RulesTemplate', 'c1x', 'GameRulesTemplate<TCell extends Object, TMove, TState extends IGameState<TCell>>', AB, [], ['+ playTurn(state: TState, move: TMove, elapsed: Duration): Result<ResolvedTurn<TState>, RejectionReason>', '+ initialState(): TState {abstract}', '# validate(state: TState, move: TMove): Result<void, RejectionReason> {abstract}', '# apply(state: TState, move: TMove, elapsed: Duration): StateChange<TState> {abstract}', '# resolve(state: TState): StateChange<TState>', '# evaluate(state: TState): GameOutcome {abstract}']),
  K('IScoringPolicy', 'c1x', 'IScoringPolicy<TState>', I, [], ['+ score(before: TState, after: TState, events: List<GameEvent>, elapsed: Duration): Score']),
  K('IStarRating', 'c1x', 'IStarRating<TState>', I, [], ['+ rate(finalState: TState, stats: PlayStats): int']),
  K('IPieceSource', 'c1x', 'IPieceSource<TPiece extends Object>', I, [], ['+ isExhausted(): bool', '+ next(): Optional<TPiece>']),
  K('IGameState', 'c1x', 'IGameState<TCell extends Object>', I, [], ['+ board(): HexBoard<TCell>']),
  K('IMergeable', 'c1x', 'IMergeable<T extends IMergeable<T>>', I, [], ['+ canMergeWith(other: T): bool', '+ mergeWith(other: T): T']),

  // ================================================================== C1 capabilities, progress, randomness, listeners
  K('IUndoable', 'c1y', 'IUndoable', I, [], ['+ canUndo(): bool', '+ undo(): Result<void, RejectionReason>']),
  K('IRedoable', 'c1y', 'IRedoable', I, [], ['+ canRedo(): bool', '+ redo(): Result<void, RejectionReason>']),
  K('ITimed', 'c1y', 'ITimed', I, [], ['+ elapsed(at: DateTime): Duration']),
  K('IRandomSeeded', 'c1y', 'IRandomSeeded', I, [], ['+ seed(): int']),
  K('IRandomSource', 'c1y', 'IRandomSource', I, [], ['+ nextInt(maxExclusive: int): int']),
  K('IProgressModel', 'c1y', 'IProgressModel', I, [], ['+ record(progress: PlayerProgress, result: GameResult): PlayerProgress']),
  K('ILevelUnlockPolicy', 'c1y', 'ILevelUnlockPolicy', I, [], ['+ isUnlocked(progress: PlayerProgress, level: LevelId, ordered: List<LevelId>): bool']),
  K('IEventListener', 'c1y', 'IGameEventListener', I, [], ['+ onEvent(event: GameEvent): void']),

  // ================================================================== C1 reusable implementations
  K('BonusScoring', 'c1c', 'BonusMultiplierScoring<TState>', '', ['- inner: IScoringPolicy<TState>', '- multiplier: int'], ['+ score(before: TState, after: TState, events: List<GameEvent>, elapsed: Duration): Score']),
  K('RandomPieceSource', 'c1c', 'RandomPieceSource<TPiece extends Object>', '', ['- candidates: List<TPiece>', '- random: IRandomSource'], ['+ isExhausted(): bool', '+ next(): Optional<TPiece>']),
  K('FixedPieceSource', 'c1c', 'FixedPieceSource<TPiece extends Object>', '', ['- pieces: List<TPiece>'], ['+ isExhausted(): bool', '+ next(): Optional<TPiece>']),
  K('SeededRandom', 'c1c', 'SeededRandomSource', '', ['- state: int'], ['+ nextInt(maxExclusive: int): int', '+ seed(): int']),
  K('HighScoreModel', 'c1c', 'HighScoreProgressModel', '', [], ['+ record(progress: PlayerProgress, result: GameResult): PlayerProgress']),
  K('LevelsModel', 'c1c', 'LevelsProgressModel', '', ['- withStars: bool'], ['+ record(progress: PlayerProgress, result: GameResult): PlayerProgress', '+ isUnlocked(progress: PlayerProgress, level: LevelId, ordered: List<LevelId>): bool']),
  K('MergeSlider', 'c1c', 'MergeSlider<TCell extends IMergeable<TCell>>', '', [], ['+ slide(board: HexBoard<TCell>, direction: HexDirection): SlideOutcome<TCell>']),
  K('SlideOutcome', 'c1c', 'SlideOutcome<TCell extends Object>', '', ['+ board: HexBoard<TCell>', '+ merges: List<CellMerge<TCell>>', '+ changed: bool']),
  K('CellMerge', 'c1c', 'CellMerge<TCell extends Object>', '', ['+ at: HexCoord', '+ cell: TCell']),
  K('EmptyCellPicker', 'c1c', 'RandomEmptyCellPicker', '', [], ['+ pick<TCell>(board: HexBoard<TCell>, random: IRandomSource): Optional<HexCoord>']),

  // ================================================================== C1 the game being played
  K('GameSession', 'c1b', `GameSession<${G3}>`, '', ['- gameId: GameId', '- levelId: Optional<LevelId>', `- engine: GameEngine<${G3}>`, '- random: IRandomSeeded', '- starRating: Optional<IStarRating<TState>>', '- history: Optional<MoveHistory<TMove, TState>>', '- phase: ISessionPhase', '- current: GameSnapshot<TState>', '+ nothingToUndo: RejectionReason {static}', '+ nothingToRedo: RejectionReason {static}', '+ noUndosLeft: RejectionReason {static}'],
    ['+ start(…, startedAt: DateTime): GameSession<…>', '+ restore(…, snapshot: GameSnapshot<TState>, played: Duration): GameSession<…>', '+ current(): GameSnapshot<TState>', '+ play(move: TMove, at: DateTime): Result<PlayedTurn<TState>, RejectionReason>', '+ pause(at: DateTime): Result<void, RejectionReason>', '+ resume(at: DateTime): Result<void, RejectionReason>', '+ isPaused(): bool', '+ undoable(): Optional<IUndoable>', '+ redoable(): Optional<IRedoable>', '+ timed(): Optional<ITimed>', '+ result(): Optional<GameResult>', '+ seedToContinue(): int', '+ addListener(listener: IGameEventListener): void']),
  K('GameEngine', 'c1b', `GameEngine<${G3}>`, '', [`- rules: IGameRules<${G3}>`, '- scoring: Optional<IScoringPolicy<TState>>', '- listeners: List<IGameEventListener>'], ['+ start(): GameSnapshot<TState>', '+ play(current: GameSnapshot<TState>, move: TMove, elapsed: Duration): Result<PlayedTurn<TState>, RejectionReason>', '+ addListener(listener: IGameEventListener): void']),
  K('MoveHistory', 'c1b', 'MoveHistory<TMove, TState>', '', ['- policy: UndoPolicy', '- done: List<MoveRecord<TMove, TState>>', '- undone: List<MoveRecord<TMove, TState>>'], ['+ record(record: MoveRecord<TMove, TState>): void', '+ canUndo(): bool', '+ canRedo(): bool', '+ undo(): Optional<GameSnapshot<TState>>', '+ redo(): Optional<GameSnapshot<TState>>']),
  K('MoveRecord', 'c1b', 'MoveRecord<TMove, TState>', '', ['+ move: TMove', '+ before: GameSnapshot<TState>', '+ after: GameSnapshot<TState>']),
  K('VariantCapabilities', 'c1b', 'VariantCapabilities', '', ['+ undo: Optional<UndoPolicy>', '+ redo: bool', '+ timed: bool']),
  K('UndoPolicy', 'c1b', 'UndoPolicy', AB, [], ['+ canKeep(moves: int): bool {abstract}', '+ canUndoAgain(undosUsed: int): bool {abstract}']),
  K('UnlimitedUndo', 'c1b', 'UnlimitedUndo', '', [], ['+ canKeep(moves: int): bool', '+ canUndoAgain(undosUsed: int): bool']),
  K('LimitedUndo', 'c1b', 'LimitedUndo', '', ['+ moves: int', '+ uses: int'], ['+ canKeep(moves: int): bool', '+ canUndoAgain(undosUsed: int): bool']),
  K('GameResult', 'c1b', 'GameResult', '', ['+ gameId: GameId', '+ levelId: Optional<LevelId>', '+ outcome: GameOutcome', '+ score: Optional<Score>', '+ stars: Optional<int>']),
  K('PlayStats', 'c1b', 'PlayStats', '', ['+ moves: int', '+ elapsed: Duration']),

  // ================================================================== C1 phases of the game (State)
  K('ISessionPhase', 'c1p', 'ISessionPhase', I, [], PHASE_OPS),
  K('PlayingPhase', 'c1p', 'PlayingPhase', '', ['- playedBefore: Duration', '- since: DateTime'], PHASE_OPS),
  K('PausedPhase', 'c1p', 'PausedPhase', '', ['- played: Duration', '+ gamePaused: RejectionReason {static}'], PHASE_OPS),
  K('FinishedPhase', 'c1p', 'FinishedPhase', '', ['- played: Duration', '+ outcome: GameOutcome', '+ gameFinished: RejectionReason {static}'], PHASE_OPS),

  // ================================================================== C1 results and turn values
  K('RejectionReason', 'c1r', 'RejectionReason', '', ['+ code: String']),
  K('PlayedTurn', 'c1r', 'PlayedTurn<TState>', '', ['+ snapshot: GameSnapshot<TState>', '+ events: List<GameEvent>']),
  K('StateChange', 'c1r', 'StateChange<TState>', '', ['+ state: TState', '+ events: List<GameEvent>']),
  K('ResolvedTurn', 'c1r', 'ResolvedTurn<TState>', '', ['+ state: TState', '+ events: List<GameEvent>', '+ outcome: GameOutcome']),
  K('GameSnapshot', 'c1r', 'GameSnapshot<TState>', '', ['+ state: TState', '+ score: Optional<Score>', '+ outcome: GameOutcome', '+ moves: int', '+ undos: int']),

  // ================================================================== C1 geometry and shared concepts
  K('HexBoard', 'c1g', 'HexBoard<TCell extends Object>', '', ['- shape: IBoardShape', '- cells: Map<HexCoord, TCell>'], ['+ cellAt(coord: HexCoord): Optional<TCell>', '+ isEmptyAt(coord: HexCoord): bool', '+ cells(): IHexIterator<HexCoord>', '+ neighborsOf(coord: HexCoord): IHexIterator<HexCoord>', '+ linesAlong(axis: HexAxis): IHexIterator<HexLine>', '+ ring(center: HexCoord, radius: int): IHexIterator<HexCoord>', '+ put(coord: HexCoord, cell: TCell): HexBoard<TCell>', '+ clear(coord: HexCoord): HexBoard<TCell>']),
  K('IBoardShape', 'c1g', 'IBoardShape', I, [], ['+ cells(): Set<HexCoord>', '+ contains(coord: HexCoord): bool']),
  K('HexagonShape', 'c1g', 'HexagonShape', '', ['- radius: int'], ['+ cells(): Set<HexCoord>', '+ contains(coord: HexCoord): bool']),
  K('FigureShape', 'c1g', 'FigureShape', '', ['- cells: Set<HexCoord>'], ['+ cells(): Set<HexCoord>', '+ contains(coord: HexCoord): bool']),
  K('HexCoord', 'c1g', 'HexCoord', '', ['+ q: int', '+ r: int', '+ origin: HexCoord {static}'], ['+ s(): int', '+ neighbor(direction: HexDirection): HexCoord', '+ distanceTo(other: HexCoord): int', '+ rotated60(center: HexCoord, steps: int): HexCoord']),
  K('HexLine', 'c1g', 'HexLine', '', ['+ axis: HexAxis', '+ cells: List<HexCoord>']),
  K('IHexIterator', 'c1g', 'IHexIterator<T extends Object>', I, [], ['+ hasNext(): bool', '+ next(): Optional<T>']),
  K('CellIterator', 'c1g', 'CellIterator', '', ['- shape: IBoardShape'], ['+ hasNext(): bool', '+ next(): Optional<HexCoord>']),
  K('AxisLineIterator', 'c1g', 'AxisLineIterator', '', ['- shape: IBoardShape', '- axis: HexAxis'], ['+ hasNext(): bool', '+ next(): Optional<HexLine>']),
  K('NeighborIterator', 'c1g', 'NeighborIterator', '', ['- shape: IBoardShape', '- center: HexCoord'], ['+ hasNext(): bool', '+ next(): Optional<HexCoord>']),
  K('RingIterator', 'c1g', 'RingIterator', '', ['- shape: IBoardShape', '- center: HexCoord', '- radius: int'], ['+ hasNext(): bool', '+ next(): Optional<HexCoord>']),
  K('HexDirection', 'c1g', 'HexDirection', 'enum', ['east', 'southEast', 'southWest', 'west', 'northWest', 'northEast'], ['+ offset(): HexCoord', '+ opposite(): HexDirection']),
  K('HexAxis', 'c1g', 'HexAxis', 'enum', ['q', 'r', 's']),
  K('Piece', 'c1g', 'Piece', '', ['- offsets: Set<HexCoord>'], ['+ rotated60(steps: int): Piece', '+ placedAt(anchor: HexCoord): List<HexCoord>']),
  K('GameOutcome', 'c1h', 'GameOutcome', 'enum', ['inProgress', 'victory', 'defeat']),
  K('Score', 'c1h', 'Score', '', ['+ points: int', '+ zero: Score {static}'], ['+ plus(other: Score): Score', '+ isHigherThan(other: Score): bool', '+ higherOf(a: Optional<Score>, b: Optional<Score>): Optional<Score> {static}']),
  K('GameId', 'c1h', 'GameId', '', ['+ value: String']),
  K('LevelId', 'c1h', 'LevelId', '', ['+ value: String']),
  K('PlayerProgress', 'c1h', 'PlayerProgress', '', ['+ gameId: GameId', '+ bestScore: Optional<Score>', '- levels: Map<LevelId, LevelProgress>'], ['+ empty(gameId: GameId): PlayerProgress', '+ levelProgress(level: LevelId): Optional<LevelProgress>', '+ withBestScore(score: Score): PlayerProgress', '+ withLevel(level: LevelId, progress: LevelProgress): PlayerProgress', '+ merge(other: PlayerProgress): PlayerProgress']),
  K('LevelProgress', 'c1h', 'LevelProgress', '', ['+ completed: bool', '+ best: Optional<Score>', '+ stars: int'], ['+ merge(other: LevelProgress): LevelProgress']),
];

const bind = (...t) => `«bind» <${t.join(', ')}>`;
export const rels = [
  // ---------------- C4 screens -> view models; painter; platform code -> ports
  ['HomeScreen', 'uses', 'HomeVM'], ['LevelSelectScreen', 'uses', 'LevelSelectVM'], ['GameScreen', 'uses', 'IGameVM'], ['GameScreen', 'uses', 'BoardPainter'],
  ['PauseMenuScreen', 'uses', 'IGameVM'], ['ResultScreen', 'uses', 'ResultVM'], ['SettingsScreen', 'uses', 'SettingsVM'], ['LoginScreen', 'uses', 'LoginVM'], ['LeaderboardScreen', 'uses', 'LeaderboardVM'],
  ['BoardPainter', 'uses', 'BoardView'],
  ['SystemClock', 'impl', 'IClock'], ['ConsoleLogger', 'impl', 'ILogger'],

  // ---------------- C3 presentation and variant catalog
  ['GameVM', 'impl', 'IGameVM'], ['GameVM', 'uses', 'ICommandService'], ['GameVM', 'uses', 'IQueryService'], ['GameVM', 'uses', 'BoardMapper'], ['GameVM', 'uses', 'IGestureMapper'],
  ['BoardMapper', 'uses', 'ICellViewMapper'], ['BoardMapper', 'uses', 'BoardView', 'creates'],
  ['HomeVM', 'uses', 'VariantCatalog'], ['HomeVM', 'uses', 'ICommandService'], ['SettingsVM', 'uses', 'ICommandService'], ['LoginVM', 'uses', 'ICommandService'], ['ResultVM', 'uses', 'ICommandService'],
  ['LevelSelectVM', 'uses', 'IQueryService'], ['LeaderboardVM', 'uses', 'IQueryService'],
  ['VariantCatalog', 'aggr', 'IPlayableVariant', '', '0..*'], ['PlayableVariant', 'impl', 'IPlayableVariant'], ['IPlayableVariant', 'uses', 'IGameVM'], ['PlayableVariant', 'uses', 'GameVM', 'creates'],
  ['PlayableVariant', 'aggr', 'IFactoryProvider', '', '1'], ['PlayableVariant', 'aggr', 'IProgressModel', '', '1'], ['PlayableVariant', 'aggr', 'ICellViewMapper', '', '1'], ['PlayableVariant', 'aggr', 'IGestureMapper', '', '1'],
  ['PlayableVariant', 'uses', 'IQueryService'],

  // ---------------- C3 view DTOs (short links, so none floats)
  ['IGameVM', 'uses', 'GameScreenState'], ['IGameVM', 'uses', 'BoardGesture'], ['IGameVM', 'uses', 'AppError'],
  ['GameScreenState', 'aggr', 'BoardView', '', '1'], ['BoardView', 'comp', 'CellView', '', '0..*'],
  ['LoginVM', 'uses', 'LoginForm'], ['LoginVM', 'uses', 'RegisterForm'], ['ResultVM', 'uses', 'ResultView', 'creates'],

  // ---------------- C3 use-case decorators
  ['LogCmd', 'impl', 'ICommandService'], ['LogCmd', 'aggr', 'ICommandService', '', '1'], ['LogCmd', 'uses', 'ILogger'], ['LogCmd', 'uses', 'IClock'],
  ['AuthCmd', 'impl', 'ICommandService'], ['AuthCmd', 'aggr', 'ICommandService', '', '1'], ['AuthCmd', 'uses', 'IAuthTokenRepo'],
  ['CacheQry', 'impl', 'IQueryService'], ['CacheQry', 'aggr', 'IQueryService', '', '1'], ['CacheQry', 'uses', 'IClock'],

  // ---------------- C3 repositories, serializers and gateways
  ['PrefsProgressRepo', 'impl', 'IProgressRepository'], ['PrefsProgressRepo', 'uses', 'ProgressDto'],
  ['PrefsSettingsRepo', 'impl', 'ISettingsRepository'],
  ['PrefsSessionRepo', 'impl', 'ISessionRepo'], ['PrefsSessionRepo', 'uses', 'IStateSerializer'], ['PrefsSessionRepo', 'uses', 'IFactoryProvider'], ['PrefsSessionRepo', 'uses', 'IClock'], ['PrefsSessionRepo', 'uses', 'SavedGameDto'],
  ['LinesSerializer', 'impl', 'IStateSerializer', bind('LinesState')], ['FitSerializer', 'impl', 'IStateSerializer', bind('FitState')],
  ['SortSerializer', 'impl', 'IStateSerializer', bind('SortState')], ['MergeSerializer', 'impl', 'IStateSerializer', bind('MergeState')],
  ['LevelRepo', 'impl', 'ILevelRepository'], ['LevelRepo', 'aggr', 'ILevelSource', '', '1'],
  ['FactoryProvider', 'impl', 'IFactoryProvider'], ['FactoryProvider', 'aggr', 'ILevelSource', '', '1'], ['FactoryProvider', 'aggr', 'ILevelReader', '', '0..1'],
  ['HttpProgressGw', 'impl', 'IRemoteProgressGw'], ['HttpProgressGw', 'uses', 'ProgressDto'],
  ['HttpLeaderboardGw', 'impl', 'ILeaderboardGw'],
  ['HttpAuthGw', 'impl', 'IAuthGateway'],
  ['SecureTokenRepo', 'impl', 'IAuthTokenRepo'],

  // ---------------- C3 level sources, readers, audio
  ['CompositeLevelSource', 'impl', 'ILevelSource'], ['CompositeLevelSource', 'aggr', 'ILevelSource', '', '1..*'],
  ['AssetLevelSource', 'impl', 'ILevelSource'], ['RemoteLevelSource', 'impl', 'ILevelSource'],
  ['FitReader', 'impl', 'ILevelReader', bind('FitLevel')], ['FitReader', 'uses', 'FitBuilder'],
  ['SortReader', 'impl', 'ILevelReader', bind('SortLevel')], ['SortReader', 'uses', 'SortBuilder'],
  ['AudioFacade', 'impl', 'IAudioControl'], ['AudioListener', 'impl', 'IEventListener'], ['AudioListener', 'aggr', 'AudioFacade', '', '1'],

  // ---------------- C2 driving ports, use cases and driven ports
  ['ICommandService', 'uses', 'AppError'], ['IQueryService', 'uses', 'AppError'],
  ['StartUC', 'impl', 'ICommandService'], ['ApplyUC', 'impl', 'ICommandService'], ['UndoUC', 'impl', 'ICommandService'], ['RedoUC', 'impl', 'ICommandService'],
  ['SetPausedUC', 'impl', 'ICommandService'],
  ['SaveUC', 'impl', 'ICommandService'], ['SyncUC', 'impl', 'ICommandService'], ['SyncLbUC', 'impl', 'ICommandService'], ['LoginUC', 'impl', 'ICommandService'],
  ['RegisterUC', 'impl', 'ICommandService'], ['LanguageUC', 'impl', 'ICommandService'], ['MuteUC', 'impl', 'ICommandService'],
  ['LeaderboardUC', 'impl', 'IQueryService'], ['LevelsUC', 'impl', 'IQueryService'], ['ActiveGameUC', 'impl', 'IQueryService'],
  ['StartUC', 'uses', 'IFactoryProvider'], ['StartUC', 'uses', 'ISessionRepo'], ['StartUC', 'uses', 'IClock'], ['StartUC', 'uses', 'GameVariantFactory'],
  ['ApplyUC', 'uses', 'ISessionRepo'], ['ApplyUC', 'uses', 'IClock'], ['UndoUC', 'uses', 'ISessionRepo'], ['RedoUC', 'uses', 'ISessionRepo'],
  ['SetPausedUC', 'uses', 'ISessionRepo'], ['SetPausedUC', 'uses', 'IClock'],
  ['ActiveGameUC', 'uses', 'ISessionRepo'], ['ActiveGameUC', 'uses', 'IClock'], ['ActiveGameUC', 'uses', 'ActiveGameResponse', 'creates'],
  ['SaveUC', 'uses', 'IProgressRepository'], ['SaveUC', 'uses', 'IProgressModel'],
  ['SyncUC', 'uses', 'IProgressRepository'], ['SyncUC', 'uses', 'IRemoteProgressGw'],
  ['SyncLbUC', 'uses', 'IProgressRepository'], ['SyncLbUC', 'uses', 'ILeaderboardGw'],
  ['LeaderboardUC', 'uses', 'ILeaderboardGw'],
  ['LevelsUC', 'uses', 'ILevelRepository'], ['LevelsUC', 'uses', 'IProgressRepository'], ['LevelsUC', 'uses', 'ILevelUnlockPolicy'], ['LevelsUC', 'uses', 'LevelSlot', 'creates'],
  ['LoginUC', 'uses', 'IAuthGateway'], ['LoginUC', 'uses', 'IAuthTokenRepo'], ['RegisterUC', 'uses', 'IAuthGateway'],
  ['LanguageUC', 'uses', 'ISettingsRepository'], ['MuteUC', 'uses', 'ISettingsRepository'], ['MuteUC', 'uses', 'IAudioControl'],
  ['ILeaderboardGw', 'uses', 'LeaderboardEntry'], ['IAuthGateway', 'uses', 'AuthTokens'],

  // ---------------- C1 variants: factories, rules, scoring
  ['LinesFactory', 'ext', 'GameVariantFactory', bind('TileColor', 'PlacePiece', 'LinesState', 'ColoredPiece')],
  ['FitFactory', 'ext', 'GameVariantFactory', bind('PieceId', 'FitMove', 'FitState', 'FitPiece')],
  ['SortFactory', 'ext', 'GameVariantFactory', bind('ColorStack', 'PlaceStack', 'SortState', 'ColorStack')],
  ['MergeFactory', 'ext', 'GameVariantFactory', bind('NumberTile', 'Slide', 'MergeState', 'NumberTile')],
  ['LinesFactory', 'uses', 'LinesRules', 'creates'], ['FitFactory', 'uses', 'FitRules', 'creates'], ['SortFactory', 'uses', 'SortRules', 'creates'], ['MergeFactory', 'uses', 'MergeRules', 'creates'],
  ['LinesFactory', 'aggr', 'IScoringPolicy', '', '1'], ['SortFactory', 'aggr', 'IScoringPolicy', '', '1'], ['MergeFactory', 'aggr', 'IScoringPolicy', '', '1'],
  ['FitFactory', 'uses', 'FitStars', 'creates'], ['SortFactory', 'uses', 'SortStackSource', 'creates'],

  ['LinesRules', 'ext', 'RulesTemplate', bind('TileColor', 'PlacePiece', 'LinesState')], ['LinesRules', 'aggr', 'IPieceSource', '', '1'],
  ['FitRules', 'ext', 'RulesTemplate', bind('PieceId', 'FitMove', 'FitState')], ['FitRules', 'aggr', 'FitLevel', '', '1'], ['FitRules', 'aggr', 'IPieceSource', '', '1'],
  ['SortRules', 'ext', 'RulesTemplate', bind('ColorStack', 'PlaceStack', 'SortState')], ['SortRules', 'aggr', 'IPieceSource', '', '1'],
  ['MergeRules', 'ext', 'RulesTemplate', bind('NumberTile', 'Slide', 'MergeState')], ['MergeRules', 'aggr', 'IPieceSource', '', '1'], ['MergeRules', 'aggr', 'MergeSlider', '', '1'],

  ['LinesScoring', 'impl', 'IScoringPolicy', bind('LinesState')],
  ['SortScoring', 'impl', 'IScoringPolicy', bind('SortState')], ['MergeScoring', 'impl', 'IScoringPolicy', bind('MergeState')],
  ['FitStars', 'impl', 'IStarRating', bind('FitState')],
  ['SortStackSource', 'impl', 'IPieceSource', bind('ColorStack')], ['SortStackSource', 'uses', 'IRandomSource'],
  ['FitBuilder', 'uses', 'FitLevel', 'creates'], ['SortBuilder', 'uses', 'SortLevel', 'creates'],

  // ---------------- C1 variants: states, moves, cells, levels
  ['LinesState', 'impl', 'IGameState', bind('TileColor')], ['LinesState', 'aggr', 'ColoredPiece', '', '0..*'],
  ['FitState', 'impl', 'IGameState', bind('PieceId')],
  ['PlaceFit', 'ext', 'FitMove'], ['RemoveFit', 'ext', 'FitMove'], ['RotateFit', 'ext', 'FitMove'], ['RotateFit', 'uses', 'RotationDirection'],
  ['SortState', 'impl', 'IGameState', bind('ColorStack')],
  ['MergeState', 'impl', 'IGameState', bind('NumberTile')],
  ['NumberTile', 'impl', 'IMergeable', bind('NumberTile')],

  // ---------------- C1 events
  ['MoveWasRejected', 'ext', 'GameEvent'], ['GameOver', 'ext', 'GameEvent'],
  ['PiecePlaced', 'ext', 'GameEvent'], ['LineCleared', 'ext', 'GameEvent'], ['FitPiecePlaced', 'ext', 'GameEvent'], ['FitPieceRemoved', 'ext', 'GameEvent'],
  ['StackMerged', 'ext', 'GameEvent'], ['StackCompleted', 'ext', 'GameEvent'], ['TileMerged', 'ext', 'GameEvent'], ['TileSpawned', 'ext', 'GameEvent'],
  ['IEventListener', 'uses', 'GameEvent'],

  // ---------------- C1 engine contracts and reusable implementations
  ['GameVariantFactory', 'uses', 'GameSession', 'creates'], ['GameVariantFactory', 'uses', 'SeededRandom', 'creates'],
  ['RulesTemplate', 'impl', 'IGameRules'], ['RulesTemplate', 'uses', 'IGameState'], ['RulesTemplate', 'uses', 'StateChange'], ['RulesTemplate', 'uses', 'ResolvedTurn', 'creates'],
  ['BonusScoring', 'impl', 'IScoringPolicy'], ['BonusScoring', 'aggr', 'IScoringPolicy', '', '1'],
  ['RandomPieceSource', 'impl', 'IPieceSource'], ['RandomPieceSource', 'uses', 'IRandomSource'], ['FixedPieceSource', 'impl', 'IPieceSource'],
  ['SeededRandom', 'impl', 'IRandomSource'], ['SeededRandom', 'impl', 'IRandomSeeded'],
  ['HighScoreModel', 'impl', 'IProgressModel'], ['LevelsModel', 'impl', 'IProgressModel'], ['LevelsModel', 'impl', 'ILevelUnlockPolicy'],
  ['MergeSlider', 'uses', 'IMergeable'], ['MergeSlider', 'uses', 'HexBoard'], ['MergeSlider', 'uses', 'SlideOutcome', 'creates'], ['SlideOutcome', 'comp', 'CellMerge', '', '0..*'],
  ['EmptyCellPicker', 'uses', 'IHexIterator'], ['EmptyCellPicker', 'uses', 'IRandomSource'], ['MergeRules', 'uses', 'EmptyCellPicker'],

  // ---------------- C1 the game being played and its phases
  ['GameSession', 'comp', 'GameEngine', '', '1'], ['GameSession', 'comp', 'MoveHistory', '', '0..1'], ['GameSession', 'comp', 'ISessionPhase', '', '1'],
  ['GameSession', 'uses', 'IUndoable'], ['GameSession', 'uses', 'IRedoable'], ['GameSession', 'uses', 'ITimed'],
  ['GameSession', 'aggr', 'IRandomSeeded', '', '1'], ['GameSession', 'aggr', 'IStarRating', '', '0..1'],
  ['GameEngine', 'aggr', 'IGameRules', '', '1'], ['GameEngine', 'aggr', 'IScoringPolicy', '', '0..1'], ['GameEngine', 'aggr', 'IEventListener', '', '0..*'],
  ['PlayingPhase', 'impl', 'ISessionPhase'], ['PausedPhase', 'impl', 'ISessionPhase'], ['FinishedPhase', 'impl', 'ISessionPhase'],
  ['PlayingPhase', 'uses', 'PausedPhase', 'creates'], ['PausedPhase', 'uses', 'PlayingPhase', 'creates'], ['PlayingPhase', 'uses', 'FinishedPhase', 'creates'],
  ['MoveHistory', 'comp', 'MoveRecord', '', '0..*'], ['MoveHistory', 'aggr', 'UndoPolicy', '', '1'],
  ['UnlimitedUndo', 'ext', 'UndoPolicy'], ['LimitedUndo', 'ext', 'UndoPolicy'],

  // ---------------- C1 geometry and shared concepts
  ['HexBoard', 'aggr', 'IBoardShape', '', '1'], ['HexBoard', 'uses', 'HexCoord'],
  ['HexagonShape', 'impl', 'IBoardShape'], ['FigureShape', 'impl', 'IBoardShape'],
  ['CellIterator', 'impl', 'IHexIterator', bind('HexCoord')], ['AxisLineIterator', 'impl', 'IHexIterator', bind('HexLine')], ['NeighborIterator', 'impl', 'IHexIterator', bind('HexCoord')], ['RingIterator', 'impl', 'IHexIterator', bind('HexCoord')],
  ['HexBoard', 'uses', 'CellIterator', 'creates'], ['HexBoard', 'uses', 'AxisLineIterator', 'creates'], ['HexBoard', 'uses', 'NeighborIterator', 'creates'], ['HexBoard', 'uses', 'RingIterator', 'creates'],
  ['LinesRules', 'uses', 'IHexIterator'], ['MergeSlider', 'uses', 'IHexIterator'], ['SortRules', 'uses', 'IHexIterator'], ['FitRules', 'uses', 'IHexIterator'],
  ['HexCoord', 'uses', 'HexDirection'], ['Piece', 'uses', 'HexCoord'],
  ['PlayerProgress', 'comp', 'LevelProgress', '', '0..*'],

  // ---------------- short structural links (same or neighbouring stripe), so no class floats
  ['LinesRules', 'uses', 'PlacePiece'], ['FitRules', 'uses', 'FitMove'], ['SortRules', 'uses', 'PlaceStack'], ['MergeRules', 'uses', 'Slide'],
  ['FitState', 'uses', 'PieceId'], ['SortState', 'uses', 'ColorStack'], ['FitLevel', 'comp', 'StarThresholds', '', '1'], ['FitLevel', 'comp', 'FitPiece', '', '1..*'], ['FitBuilder', 'uses', 'InvalidLevel', 'creates'],
  ['VariantCapabilities', 'aggr', 'UndoPolicy', '', '0..1'], ['GameSession', 'uses', 'GameResult', 'creates'], ['GameSession', 'uses', 'PlayStats', 'creates'],
  ['MoveWasRejected', 'aggr', 'RejectionReason', '', '1'],
  ['GameEngine', 'uses', 'PlayedTurn', 'creates'], ['PlayedTurn', 'aggr', 'GameSnapshot', '', '1'], ['MoveRecord', 'aggr', 'GameSnapshot', '', '2'],
  ['GameSnapshot', 'uses', 'GameOutcome'], ['GameSnapshot', 'uses', 'Score'],
  ['HexBoard', 'uses', 'HexLine'], ['HexLine', 'uses', 'HexAxis'], ['ColoredPiece', 'uses', 'TileColor'],
  ['PlayerProgress', 'uses', 'GameId'], ['PlayerProgress', 'uses', 'LevelId'],
  ['ILevelSource', 'uses', 'LevelDto'],
];
