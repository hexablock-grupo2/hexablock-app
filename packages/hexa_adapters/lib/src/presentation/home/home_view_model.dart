import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../../catalog/playable_variant_contract.dart';
import '../../catalog/variant_catalog.dart';
import '../../shared/adapter_errors.dart';
import '../observable_view_model.dart';
import '../views/value_equality.dart';

/// What the home screen knows about the saved game of a variant.
enum SavedGameStatus {
  /// There is no saved game.
  none,

  /// There is a saved game that can be continued.
  available,

  /// A game is saved but cannot be read.
  unreadable,
}

/// One variant's card on the home screen.
@immutable
final class VariantCardView {
  const VariantCardView({
    required this.gameId,
    required this.hasLevels,
    required this.savedGame,
  });

  final GameId gameId;

  /// Whether the player picks a level before playing.
  final bool hasLevels;

  final SavedGameStatus savedGame;

  /// Whether the card offers "Continue".
  bool get canContinue => savedGame == SavedGameStatus.available;

  /// Whether the card offers "Start new" because the saved game cannot be
  /// read. Starting a game replaces the damaged one.
  bool get offersStartNew => savedGame == SavedGameStatus.unreadable;

  @override
  bool operator ==(Object other) =>
      other is VariantCardView &&
      other.gameId == gameId &&
      other.hasLevels == hasLevels &&
      other.savedGame == savedGame;

  @override
  int get hashCode => Object.hash(gameId, hasLevels, savedGame);
}

/// What the home screen draws.
@immutable
final class HomeState {
  const HomeState({required this.cards, required this.syncing});

  /// Nothing loaded yet.
  static const HomeState empty = HomeState(cards: [], syncing: false);

  /// One card per variant, in the order of the catalog. The list is not
  /// copied: whoever builds the state must not change it afterwards.
  final List<VariantCardView> cards;

  /// Whether the progress is being synchronised with the account.
  final bool syncing;

  @override
  bool operator ==(Object other) =>
      other is HomeState &&
      other.syncing == syncing &&
      sameElements(other.cards, cards);

  @override
  int get hashCode => Object.hash(syncing, Object.hashAll(cards));
}

/// The home screen: one card per variant of the catalog.
final class HomeViewModel extends ObservableViewModel {
  HomeViewModel({
    required this._catalog,
    required this._syncProgress,
    required this._syncLeaderboard,
  });

  final VariantCatalog _catalog;
  final ICommandService<SyncProgress, void> _syncProgress;
  final ICommandService<SyncLeaderboard, void> _syncLeaderboard;

  HomeState _state = HomeState.empty;

  HomeState get state => _state;

  /// The variants to open, in the order of the catalog.
  List<IPlayableVariant> games() => _catalog.all();

  /// Loads the cards, then synchronises the progress with the account.
  ///
  /// The synchronisation is best effort: without an account or a network
  /// the player just keeps the progress of this device, so it never makes
  /// this fail.
  Future<Result<void, AppError>> open() async {
    final cards = <VariantCardView>[];
    for (final variant in _catalog.all()) {
      cards.add(await _cardOf(variant));
    }
    _state = HomeState(cards: List.unmodifiable(cards), syncing: true);
    notifyListeners();
    try {
      await _bestEffort(_syncProgress.execute(const SyncProgress()));
      await _bestEffort(_syncLeaderboard.execute(const SyncLeaderboard()));
    } finally {
      _state = HomeState(cards: _state.cards, syncing: false);
      notifyListeners();
    }
    return const Success(null);
  }

  /// Waits for [command] and ignores how it ended: a failed sync leaves the
  /// progress of the device as it is.
  Future<void> _bestEffort(Future<Result<void, AppError>> command) async {
    final _ = await command;
  }

  Future<VariantCardView> _cardOf(IPlayableVariant variant) async {
    final descriptor = variant.descriptor();
    final status = switch (await variant.hasSavedGame()) {
      Success(value: true) => SavedGameStatus.available,
      Success() => SavedGameStatus.none,
      Failure(:final error) when error == AdapterErrors.unreadableData =>
        SavedGameStatus.unreadable,
      // Any other failure is shown as no saved game: nothing can be offered.
      Failure() => SavedGameStatus.none,
    };
    return VariantCardView(
      gameId: descriptor.gameId,
      hasLevels: descriptor.hasLevels,
      savedGame: status,
    );
  }
}
