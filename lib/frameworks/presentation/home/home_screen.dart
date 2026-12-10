import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';
import '../widgets/async_states.dart';
import '../widgets/observed_builder.dart';
import 'variant_card.dart';

/// The home screen: the suite's name, the buttons to the settings, the
/// leaderboard and the account, and one card for each game of the catalog.
///
/// A build with no server passes no [onOpenLeaderboard] and no
/// [onOpenAccount], and their buttons are not shown.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.viewModel,
    required this.onPlay,
    required this.onContinue,
    required this.onOpenSettings,
    this.onOpenLeaderboard,
    this.onOpenAccount,
  });

  final HomeViewModel viewModel;

  /// Starts a game of the variant, or opens its level selection.
  final void Function(IPlayableVariant variant) onPlay;

  /// Continues the saved game of the variant.
  final void Function(IPlayableVariant variant) onContinue;

  final VoidCallback onOpenSettings;
  final VoidCallback? onOpenLeaderboard;
  final VoidCallback? onOpenAccount;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Null while the first load runs.
  Result<void, AppError>? _opened;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    setState(() => _opened = null);
    final answer = await widget.viewModel.open();
    if (mounted) {
      setState(() => _opened = answer);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.appTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (widget.onOpenLeaderboard case final open?)
                    IconButton(
                      tooltip: l10n.homeLeaderboardTooltip,
                      color: tokens.hudLabel,
                      icon: const Icon(Icons.emoji_events_rounded),
                      onPressed: open,
                    ),
                  if (widget.onOpenAccount case final open?)
                    IconButton(
                      tooltip: l10n.homeAccountTooltip,
                      color: tokens.hudLabel,
                      icon: const Icon(Icons.person_rounded),
                      onPressed: open,
                    ),
                  IconButton(
                    tooltip: l10n.homeSettingsTooltip,
                    color: tokens.hudLabel,
                    icon: const Icon(Icons.settings_rounded),
                    onPressed: widget.onOpenSettings,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ObservedBuilder(
                  viewModel: widget.viewModel,
                  builder: (context) => _body(context, l10n),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final state = widget.viewModel.state;
    if (_opened case Failure()) {
      return ErrorView(message: l10n.errorGeneric, onRetry: _open);
    }
    if (_opened == null && state.cards.isEmpty) {
      return const LoadingView();
    }
    if (state.cards.isEmpty) {
      return EmptyView(message: l10n.homeEmpty);
    }
    final variants = {
      for (final variant in widget.viewModel.games())
        variant.descriptor().gameId: variant,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.syncing)
          LinearProgressIndicator(semanticsLabel: l10n.homeSyncing),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.separated(
            itemCount: state.cards.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final card = state.cards[index];
              final variant = variants[card.gameId];
              if (variant == null) {
                return const SizedBox.shrink();
              }
              return VariantCard(
                card: card,
                colorIndex: index,
                onPlay: () => widget.onPlay(variant),
                onContinue: () => widget.onContinue(variant),
              );
            },
          ),
        ),
      ],
    );
  }
}
