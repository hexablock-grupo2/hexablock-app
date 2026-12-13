import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../l10n/keyed_texts.dart';
import '../../theme/hexa_theme.dart';
import '../widgets/async_states.dart';
import '../widgets/hexa_app_bar.dart';
import '../widgets/observed_builder.dart';
import '../widgets/star_row.dart';

/// The levels of a game: how many are won, which are locked and the stars of
/// each. Locked levels cannot be opened.
class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({
    super.key,
    required this.viewModel,
    required this.gameId,
    required this.onOpenLevel,
    this.routeObserver,
    this.onOpenSettings,
    this.onOpenLeaderboard,
    this.onOpenAccount,
  });

  final LevelSelectViewModel viewModel;
  final GameId gameId;
  final void Function(LevelId level) onOpenLevel;

  /// When given, the levels are read again each time this screen is shown
  /// again, for example after a game was won on top of it.
  final RouteObserver<ModalRoute<void>>? routeObserver;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenLeaderboard;
  final VoidCallback? onOpenAccount;

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> with RouteAware {
  /// Null while loading.
  Result<List<LevelSlotView>, AppError>? _slots;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is ModalRoute<void>) {
      widget.routeObserver?.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    widget.routeObserver?.unsubscribe(this);
    super.dispose();
  }

  /// Shown again: read the levels once more, keeping the old ones on screen
  /// until the new ones arrive.
  @override
  void didPopNext() {
    unawaited(_refresh());
  }

  /// A reload that fails keeps what is shown: old levels are better than an
  /// error for a list that was fine a moment ago.
  Future<void> _refresh() async {
    final answer = await widget.viewModel.slots(widget.gameId);
    if (!mounted) {
      return;
    }
    if (answer is Success || _slots is! Success) {
      setState(() => _slots = answer);
    }
  }

  Future<void> _load() async {
    setState(() => _slots = null);
    final answer = await widget.viewModel.slots(widget.gameId);
    if (mounted) {
      setState(() => _slots = answer);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Scaffold(
      appBar: HexaAppBar(
        title: variantTitle(l10n, widget.gameId),
        actions: [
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
          if (widget.onOpenSettings case final open?)
            IconButton(
              tooltip: l10n.homeSettingsTooltip,
              color: tokens.hudLabel,
              icon: const Icon(Icons.settings_rounded),
              onPressed: open,
            ),
        ],
      ),
      body: switch (_slots) {
        null => const LoadingView(),
        Failure() => ErrorView(message: l10n.levelLoadError, onRetry: _load),
        Success(value: final slots) when slots.isEmpty => EmptyView(
          message: l10n.levelSelectEmpty,
        ),
        Success(value: final slots) => ObservedBuilder(
          viewModel: widget.viewModel,
          builder: (context) => _LevelGrid(
            state: widget.viewModel.state,
            slots: slots,
            onOpenLevel: widget.onOpenLevel,
          ),
        ),
      },
    );
  }
}

class _LevelGrid extends StatelessWidget {
  const _LevelGrid({
    required this.state,
    required this.slots,
    required this.onOpenLevel,
  });

  final LevelSelectState state;
  final List<LevelSlotView> slots;
  final void Function(LevelId level) onOpenLevel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final progress = switch (state.maxStars) {
      Present(value: final most) => l10n.levelSelectProgress(
        state.completed,
        slots.length,
        state.stars,
        most * slots.length,
      ),
      Empty() => l10n.levelSelectProgressNoStars(state.completed, slots.length),
    };
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              progress,
              style: TextStyle(
                color: tokens.hudLabel,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 88,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                ),
                itemCount: slots.length,
                itemBuilder: (context, index) => _LevelTile(
                  slot: slots[index],
                  maxStars: state.maxStars,
                  onTap: slots[index].unlocked
                      ? () => onOpenLevel(slots[index].levelId)
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.slot,
    required this.maxStars,
    required this.onTap,
  });

  final LevelSlotView slot;
  final Optional<int> maxStars;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final radius = BorderRadius.circular(tokens.cardRadius / 1.5);
    final label = switch ((slot.unlocked, maxStars)) {
      (false, _) => l10n.levelLockedLabel(slot.order),
      (true, Present()) => l10n.levelTileLabelStars(slot.order, slot.stars),
      (true, Empty()) => l10n.levelTileLabel(slot.order),
    };
    final content = slot.unlocked
        ? Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${slot.order}',
                style: TextStyle(
                  color: tokens.text,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (maxStars case Present(value: final most)) ...[
                const SizedBox(height: 4),
                StarRow(stars: slot.stars, max: most),
              ],
            ],
          )
        : Icon(Icons.lock_rounded, color: tokens.hudLabel);
    return Semantics(
      button: true,
      enabled: slot.unlocked,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: slot.unlocked ? tokens.surface : tokens.emptyCell,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: slot.completed ? tokens.accentText : tokens.surfaceBorder,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Center(child: content),
        ),
      ),
    );
  }
}
