import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/levels/level_select_view_model.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';
import '../view_model_notifier.dart';
import '../widgets/hexa_app_bar.dart';
import '../widgets/star_row.dart';

/// Level selection for level-based variants (statement §5.1.2): progress
/// indicator, locked levels and stars.
class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({
    super.key,
    required this.viewModel,
    required this.title,
    required this.onOpenLevel,
  });

  final LevelSelectViewModel viewModel;

  /// Variant name, for example `HEXA FIT`.
  final String title;
  final void Function(String levelId) onOpenLevel;

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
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
      appBar: HexaAppBar(title: widget.title),
      body: ListenableBuilder(
        listenable: _notifier,
        builder: (context, _) => switch (widget.viewModel.state) {
          LevelSelectLoading() => Center(
            child: CircularProgressIndicator(color: tokens.accent),
          ),
          LevelSelectFailed() => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.levelLoadError,
                  style: TextStyle(color: tokens.hintText),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: widget.viewModel.load,
                  child: Text(l10n.homeRetry),
                ),
              ],
            ),
          ),
          final LevelSelectLoaded loaded => _LevelGrid(
            state: loaded,
            onOpenLevel: widget.onOpenLevel,
          ),
        },
      ),
    );
  }
}

class _LevelGrid extends StatelessWidget {
  const _LevelGrid({required this.state, required this.onOpenLevel});

  final LevelSelectLoaded state;
  final void Function(String levelId) onOpenLevel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.levelSelectProgress(
              state.completedCount,
              state.slots.length,
              state.starCount,
              state.maxStarCount,
            ),
            style: TextStyle(
              color: tokens.hudLabel,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.count(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              children: [
                for (final slot in state.slots)
                  _LevelTile(
                    slot: slot,
                    onTap: slot.unlocked
                        ? () => onOpenLevel(slot.levelId)
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.slot, required this.onTap});

  final LevelSlotView slot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final radius = BorderRadius.circular(tokens.cardRadius / 1.5);
    final content = slot.unlocked
        ? Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${slot.number}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              StarRow(stars: slot.stars),
            ],
          )
        : Semantics(
            label: l10n.levelLockedLabel(slot.number),
            child: Icon(Icons.lock_rounded, color: tokens.hudLabel),
          );
    return Material(
      color: slot.unlocked ? tokens.surface : tokens.emptyCell,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: slot.completed ? tokens.accent : tokens.surfaceBorder,
        ),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Center(child: content),
      ),
    );
  }
}
