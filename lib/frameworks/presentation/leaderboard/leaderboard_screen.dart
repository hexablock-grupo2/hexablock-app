import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/leaderboard/leaderboard_view_model.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';
import '../view_model_notifier.dart';
import '../widgets/hexa_app_bar.dart';

/// Global leaderboard by game and, for level-based games, by level
/// (statement §5.2.3).
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key, required this.viewModel});

  final LeaderboardViewModel viewModel;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late final ViewModelNotifier _notifier;

  @override
  void initState() {
    super.initState();
    _notifier = ViewModelNotifier(widget.viewModel);
    widget.viewModel.load();
  }

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Scaffold(
      appBar: HexaAppBar(title: l10n.leaderboardTitle),
      body: ListenableBuilder(
        listenable: _notifier,
        builder: (context, _) {
          final viewModel = widget.viewModel;
          return SafeArea(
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
                      for (final game in viewModel.games)
                        ChoiceChip(
                          label: Text(game.title()),
                          selected: game.gameId() == viewModel.selectedGame,
                          selectedColor: tokens.accent,
                          checkmarkColor: tokens.onAccent,
                          labelStyle: TextStyle(
                            color: game.gameId() == viewModel.selectedGame
                                ? tokens.onAccent
                                : Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                          onSelected: (_) =>
                              viewModel.selectGame(game.gameId()),
                        ),
                    ],
                  ),
                  if (viewModel.levelOptions.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    DropdownButton<String?>(
                      key: const ValueKey('leaderboard-level'),
                      value: viewModel.selectedLevel,
                      isExpanded: true,
                      dropdownColor: tokens.surface,
                      style: const TextStyle(color: Colors.white),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(l10n.leaderboardOverall),
                        ),
                        for (final level in viewModel.levelOptions)
                          DropdownMenuItem(
                            value: level.levelId,
                            child: Text(l10n.leaderboardLevel(level.number)),
                          ),
                      ],
                      onChanged: viewModel.selectLevel,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Expanded(child: _buildTable(l10n, tokens, viewModel.state)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTable(
    AppLocalizations l10n,
    HexaTheme tokens,
    LeaderboardState state,
  ) {
    final number = NumberFormat.decimalPattern(l10n.localeName);
    return switch (state) {
      LeaderboardLoading() => Center(
        child: CircularProgressIndicator(color: tokens.accent),
      ),
      LeaderboardFailed() => Center(
        child: Text(
          l10n.leaderboardLoadError,
          style: TextStyle(color: tokens.hintText),
        ),
      ),
      LeaderboardLoaded(:final entries) when entries.isEmpty => Center(
        child: Text(
          l10n.leaderboardEmpty,
          style: TextStyle(color: tokens.hintText),
        ),
      ),
      LeaderboardLoaded(:final entries) => ListView.separated(
        itemCount: entries.length,
        separatorBuilder: (_, _) => Divider(color: tokens.surfaceBorder),
        itemBuilder: (context, index) {
          final entry = entries[index];
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: entry.rank <= 3 ? tokens.accent : tokens.surface,
              foregroundColor: entry.rank <= 3 ? tokens.onAccent : Colors.white,
              child: Text(
                '${entry.rank}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            title: Text(
              entry.player,
              style: const TextStyle(color: Colors.white),
            ),
            trailing: Text(
              number.format(entry.score),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          );
        },
      ),
    };
  }
}
