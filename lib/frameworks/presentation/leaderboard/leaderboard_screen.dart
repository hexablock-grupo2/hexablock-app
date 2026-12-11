import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/common/app_error.dart';
import '../../../adapters/presentation/common/result.dart';
import '../../../adapters/presentation/home/playable_variant.dart';
import '../../../adapters/presentation/leaderboard/leaderboard_view_model.dart';
import '../../../adapters/presentation/levels/level_select_view_model.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';
import '../widgets/hexa_app_bar.dart';

/// Global leaderboard by game and, for level-based games, by level
/// (statement §5.2.3). The chosen game and level are screen state; the view
/// model only answers queries.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({
    super.key,
    required this.viewModel,
    required this.games,
  });

  final LeaderboardViewModel viewModel;

  /// The games to choose from, the first one selected at start.
  final List<IPlayableVariant> games;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  String? _selectedGame;
  String? _selectedLevel;
  List<LevelSlotView> _levelOptions = const [];

  /// Null while loading.
  Result<List<LeaderboardEntryView>, AppError>? _entries;

  @override
  void initState() {
    super.initState();
    final games = widget.games;
    if (games.isEmpty) {
      _entries = const Success([]);
    } else {
      _selectGame(games.first);
    }
  }

  Future<void> _selectGame(IPlayableVariant game) async {
    setState(() {
      _selectedGame = game.gameId();
      _selectedLevel = null;
      _levelOptions = const [];
      _entries = null;
    });
    if (game.hasLevels()) {
      final levels = await widget.viewModel.levels(game.gameId());
      if (!mounted) return;
      switch (levels) {
        case Success(:final value):
          setState(() => _levelOptions = value);
        case Failure(:final error):
          setState(() => _entries = Failure(error));
          return;
      }
    }
    await _loadEntries();
  }

  Future<void> _selectLevel(String? levelId) async {
    setState(() {
      _selectedLevel = levelId;
      _entries = null;
    });
    await _loadEntries();
  }

  Future<void> _loadEntries() async {
    final game = _selectedGame;
    if (game == null) return;
    final result = await widget.viewModel.load(game, _selectedLevel);
    if (mounted) setState(() => _entries = result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Scaffold(
      appBar: HexaAppBar(title: l10n.leaderboardTitle),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final game in widget.games)
                    ChoiceChip(
                      label: Text(game.title()),
                      selected: game.gameId() == _selectedGame,
                      backgroundColor: tokens.surface,
                      selectedColor: tokens.accent,
                      checkmarkColor: tokens.onAccent,
                      labelStyle: TextStyle(
                        color: game.gameId() == _selectedGame
                            ? tokens.onAccent
                            : tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                      onSelected: (_) => _selectGame(game),
                    ),
                ],
              ),
              if (_levelOptions.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButton<String?>(
                  key: const ValueKey('leaderboard-level'),
                  value: _selectedLevel,
                  isExpanded: true,
                  dropdownColor: tokens.surface,
                  style: TextStyle(color: tokens.textPrimary),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(l10n.leaderboardOverall),
                    ),
                    for (final level in _levelOptions)
                      DropdownMenuItem(
                        value: level.levelId,
                        child: Text(l10n.leaderboardLevel(level.order)),
                      ),
                  ],
                  onChanged: _selectLevel,
                ),
              ],
              const SizedBox(height: 12),
              Expanded(child: _buildTable(l10n, tokens, _entries)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTable(
    AppLocalizations l10n,
    HexaTheme tokens,
    Result<List<LeaderboardEntryView>, AppError>? state,
  ) {
    final number = NumberFormat.decimalPattern(l10n.localeName);
    return switch (state) {
      null => Center(child: CircularProgressIndicator(color: tokens.accent)),
      Failure() => Center(
        child: Text(
          l10n.leaderboardLoadError,
          style: TextStyle(color: tokens.hintText),
        ),
      ),
      Success(value: final entries) when entries.isEmpty => Center(
        child: Text(
          l10n.leaderboardEmpty,
          style: TextStyle(color: tokens.hintText),
        ),
      ),
      Success(value: final entries) => ListView.separated(
        itemCount: entries.length,
        separatorBuilder: (_, _) => Divider(color: tokens.surfaceBorder),
        itemBuilder: (context, index) {
          final entry = entries[index];
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: entry.rank <= 3 ? tokens.accent : tokens.surface,
              foregroundColor: entry.rank <= 3
                  ? tokens.onAccent
                  : tokens.textPrimary,
              child: Text(
                '${entry.rank}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            title: Text(
              entry.player,
              style: TextStyle(color: tokens.textPrimary),
            ),
            trailing: Text(
              number.format(entry.score),
              style: TextStyle(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          );
        },
      ),
    };
  }
}
