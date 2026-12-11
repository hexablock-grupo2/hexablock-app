import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/error_texts.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/keyed_texts.dart';
import '../../theme/hexa_theme.dart';
import '../widgets/async_states.dart';
import '../widgets/hexa_app_bar.dart';
import '../widgets/observed_builder.dart';

/// The best players of a game, or of one level of it. The unit of the values
/// (points or stars) comes from the rows, which get it from the variant data.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({
    super.key,
    required this.viewModel,
    required this.catalog,
  });

  final LeaderboardViewModel viewModel;

  /// The games that can be chosen.
  final VariantCatalog catalog;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

enum _Status { loading, failed, ready }

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late List<VariantDescriptor> _games;
  late VariantDescriptor _game;

  /// The levels of the chosen game; empty when it has none.
  List<LevelSlotView> _levels = const [];
  Optional<LevelId> _level = const Optional.empty();

  _Status _status = _Status.loading;
  AppError? _error;

  /// Counts the loads, so a slow answer of an old choice is ignored.
  int _requests = 0;

  @override
  void initState() {
    super.initState();
    _games = [for (final variant in widget.catalog.all()) variant.descriptor()];
    if (_games.isNotEmpty) {
      _game = _games.first;
      _open(_game);
    }
  }

  Future<void> _open(VariantDescriptor game) async {
    final request = ++_requests;
    setState(() {
      _game = game;
      _levels = const [];
      _level = const Optional.empty();
      _status = _Status.loading;
    });
    if (game.hasLevels) {
      final answer = await widget.viewModel.levels(game.gameId);
      if (!mounted || request != _requests) {
        return;
      }
      switch (answer) {
        case Failure(:final error):
          return _fail(error);
        case Success(value: final levels):
          _levels = levels;
          _level = levels.isEmpty
              ? const Optional.empty()
              : Optional.of(levels.first.levelId);
      }
    }
    await _load(request);
  }

  Future<void> _choose(LevelId level) async {
    final request = ++_requests;
    setState(() {
      _level = Optional.of(level);
      _status = _Status.loading;
    });
    await _load(request);
  }

  Future<void> _load(int request) async {
    final answer = await widget.viewModel.load(_game.gameId, _level);
    if (!mounted || request != _requests) {
      return;
    }
    switch (answer) {
      case Failure(:final error):
        _fail(error);
      case Success():
        setState(() => _status = _Status.ready);
    }
  }

  void _fail(AppError error) => setState(() {
    _status = _Status.failed;
    _error = error;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Scaffold(
      appBar: HexaAppBar(title: l10n.leaderboardTitle),
      body: SafeArea(
        top: false,
        child: _games.isEmpty
            ? EmptyView(message: l10n.leaderboardEmpty)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final game in _games)
                          _Choice(
                            label: variantTitle(l10n, game.gameId),
                            selected: game.gameId == _game.gameId,
                            onSelected: () => _open(game),
                          ),
                      ],
                    ),
                  ),
                  if (_levels.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final level in _levels)
                            _Choice(
                              label: l10n.leaderboardLevel(level.order),
                              selected: _level == Optional.of(level.levelId),
                              onSelected: () => _choose(level.levelId),
                            ),
                        ],
                      ),
                    )
                  else if (!_game.hasLevels)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Text(
                        l10n.leaderboardOverall,
                        style: TextStyle(color: tokens.hudLabel),
                      ),
                    ),
                  Expanded(child: _body(l10n)),
                ],
              ),
      ),
    );
  }

  Widget _body(AppLocalizations l10n) => switch (_status) {
    _Status.loading => const LoadingView(),
    _Status.failed => ErrorView(
      message: _error == null
          ? l10n.leaderboardLoadError
          : errorTextOrNull(l10n, _error!) ?? l10n.leaderboardLoadError,
      onRetry: () => _open(_game),
    ),
    _Status.ready => ObservedBuilder(
      viewModel: widget.viewModel,
      builder: (context) {
        final rows = widget.viewModel.state.rows;
        if (rows.isEmpty) {
          return EmptyView(message: l10n.leaderboardEmpty);
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: rows.length,
          itemBuilder: (context, index) => _Row(row: rows[index]),
        );
      },
    ),
  };
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: tokens.accent,
      checkmarkColor: tokens.onAccent,
      labelStyle: TextStyle(
        color: selected ? tokens.onAccent : tokens.text,
        fontWeight: FontWeight.w800,
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onSelected: (_) => onSelected(),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row});

  final LeaderboardRowView row;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final value = switch (row.unit) {
      LeaderboardUnit.points => l10n.leaderboardPoints(row.value),
      LeaderboardUnit.stars => l10n.leaderboardStars(row.value),
    };
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              child: Text(
                '${row.rank}',
                style: TextStyle(
                  color: row.rank <= 3 ? tokens.accentText : tokens.hudLabel,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Expanded(
              child: Text(
                row.player,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: tokens.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: TextStyle(
                color: tokens.accentText,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
