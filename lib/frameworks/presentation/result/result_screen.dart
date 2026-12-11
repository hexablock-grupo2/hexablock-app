import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/result/result_view_model.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';
import '../widgets/star_row.dart';

/// Victory and defeat screen (statement §5.1.7): score, stars, and next
/// level / new game after a victory or retry after a defeat.
class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.viewModel,
    required this.title,
    required this.onAction,
    required this.onHome,
  });

  final ResultViewModel viewModel;

  /// Variant name, for example `HEXA FIT`.
  final String title;
  final void Function(ResultAction action) onAction;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final summary = viewModel.summary();
    final action = _primaryAction(summary);
    final stars = summary.stars;
    final headlineColor = summary.victory
        ? tokens.accent
        : tokens.colorFor('red');
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: tokens.hudLabel,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                summary.victory ? l10n.resultVictory : l10n.resultDefeat,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: headlineColor,
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 32),
              Text(
                l10n.hudScore,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: tokens.hudLabel,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                NumberFormat.decimalPattern(l10n.localeName)
                    .format(summary.score),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 48,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (stars != null) ...[
                const SizedBox(height: 16),
                Center(child: StarRow(stars: stars, size: 44)),
              ],
              const SizedBox(height: 40),
              FilledButton(
                onPressed: () => _run(action),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.accent,
                  foregroundColor: tokens.onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tokens.buttonRadius),
                  ),
                ),
                child: Text(
                  _actionLabel(l10n, action),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onHome, child: Text(l10n.resultHome)),
            ],
          ),
        ),
      ),
    );
  }

  /// Next level after winning a level that has one, new game after any
  /// other victory, retry after a defeat (statement §5.1.7).
  static ResultAction _primaryAction(ResultView summary) => switch (summary) {
    ResultView(victory: false) => ResultAction.retry,
    ResultView(hasNextLevel: true) => ResultAction.nextLevel,
    _ => ResultAction.newGame,
  };

  /// Asks the view model and, when the action is possible, reports it.
  Future<void> _run(ResultAction action) async {
    final result = switch (action) {
      ResultAction.nextLevel => await viewModel.nextLevel(),
      ResultAction.newGame => await viewModel.newGame(),
      ResultAction.retry => await viewModel.retry(),
    };
    if (result.isSuccess()) onAction(action);
  }

  static String _actionLabel(AppLocalizations l10n, ResultAction action) =>
      switch (action) {
        ResultAction.nextLevel => l10n.resultNextLevel,
        ResultAction.newGame => l10n.resultNewGame,
        ResultAction.retry => l10n.resultRetry,
      };
}
