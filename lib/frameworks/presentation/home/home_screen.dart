import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/home/home_view_model.dart';
import '../../../adapters/presentation/home/variant_card_view.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';
import '../variant_hint.dart';
import '../view_model_notifier.dart';
import 'variant_card.dart';

/// Home screen (statement §5.1.1): suite name, settings access and the
/// selector with the game variants, plus access to the leaderboard and the
/// account.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.viewModel,
    required this.variantHints,
    required this.onOpenVariant,
    required this.onOpenSettings,
    required this.onOpenLeaderboard,
    required this.onOpenAccount,
  });

  final HomeViewModel viewModel;
  final Map<String, VariantHint> variantHints;
  final void Function(VariantCardView variant) onOpenVariant;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenLeaderboard;
  final VoidCallback onOpenAccount;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.leaderboardTitle,
                    color: tokens.hudLabel,
                    icon: const Icon(Icons.emoji_events_rounded),
                    onPressed: widget.onOpenLeaderboard,
                  ),
                  IconButton(
                    tooltip: l10n.authTitle,
                    color: tokens.hudLabel,
                    icon: const Icon(Icons.person_rounded),
                    onPressed: widget.onOpenAccount,
                  ),
                  IconButton(
                    tooltip: l10n.homeSettingsTooltip,
                    color: tokens.hudLabel,
                    icon: const Icon(Icons.settings_rounded),
                    onPressed: widget.onOpenSettings,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListenableBuilder(
                  listenable: _notifier,
                  builder: (context, _) => _buildBody(l10n, tokens),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(AppLocalizations l10n, HexaTheme tokens) {
    return switch (widget.viewModel.state) {
      HomeLoading() => Center(
        child: CircularProgressIndicator(color: tokens.accent),
      ),
      HomeFailed() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.homeLoadError, style: TextStyle(color: tokens.hintText)),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: widget.viewModel.load,
              child: Text(l10n.homeRetry),
            ),
          ],
        ),
      ),
      HomeLoaded(:final variants) => GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.62,
        children: [
          for (final variant in variants)
            VariantCard(
              variant: variant,
              hint: widget.variantHints[variant.id]?.call(l10n) ?? '',
              onOpen: () => widget.onOpenVariant(variant),
            ),
        ],
      ),
    };
  }
}
