import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/common/app_error.dart';
import '../../../adapters/presentation/common/result.dart';
import '../../../adapters/presentation/levels/level_select_view_model.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';
import '../widgets/hexa_app_bar.dart';
import '../widgets/star_row.dart';

/// Level selection for level-based variants (statement §5.1.2): progress
/// indicator, locked levels and stars.
class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({
    super.key,
    required this.viewModel,
    required this.gameId,
    required this.title,
    required this.onOpenLevel,
  });

  final LevelSelectViewModel viewModel;
  final String gameId;

  /// Variant name, for example `HEXA FIT`.
  final String title;
  final void Function(String levelId) onOpenLevel;

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  /// Null while loading.
  Result<List<LevelSlotView>, AppError>? _slots;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _slots = null);
    final result = await widget.viewModel.slots(widget.gameId);
    if (mounted) setState(() => _slots = result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Scaffold(
      appBar: HexaAppBar(title: widget.title),
      body: switch (_slots) {
        null => Center(child: CircularProgressIndicator(color: tokens.accent)),
        Failure() => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.levelLoadError,
                style: TextStyle(color: tokens.hintText),
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: Text(l10n.homeRetry)),
            ],
          ),
        ),
        Success(:final value) => _LevelGrid(
          slots: value,
          onOpenLevel: widget.onOpenLevel,
        ),
      },
    );
  }
}

class _LevelGrid extends StatelessWidget {
  const _LevelGrid({required this.slots, required this.onOpenLevel});

  final List<LevelSlotView> slots;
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
              slots.completedCount,
              slots.length,
              slots.starCount,
              slots.maxStarCount,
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
                for (final slot in slots)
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
                '${slot.order}',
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
            label: l10n.levelLockedLabel(slot.order),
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
