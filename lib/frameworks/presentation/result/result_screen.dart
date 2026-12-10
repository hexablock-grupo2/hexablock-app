import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/error_texts.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/keyed_texts.dart';
import '../../theme/hexa_theme.dart';
import '../widgets/observed_builder.dart';
import '../widgets/star_row.dart';

/// What the player can do after a game: the score and stars, then the next
/// level after a win, or a new try, and the way back home.
class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.viewModel,
    required this.maxStars,
    required this.onStarted,
    required this.onHome,
  });

  final ResultViewModel viewModel;

  /// The most stars a level gives, to draw the empty ones.
  final int maxStars;

  /// Called when the view model started another game, to show it.
  final VoidCallback onStarted;

  final VoidCallback onHome;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  /// Whether the view model finished looking for a next level. Until then the
  /// main button waits, so it does not change under the player's finger.
  bool _opened = false;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  Future<void> _open() async {
    // A failure to read the levels only means there is no next level.
    final _ = await widget.viewModel.open();
    if (mounted) {
      setState(() => _opened = true);
    }
  }

  Future<void> _start(
    Future<Result<Object, AppError>> Function() action,
  ) async {
    if (_working) {
      return;
    }
    setState(() => _working = true);
    final answer = await action();
    if (!mounted) {
      return;
    }
    setState(() => _working = false);
    switch (answer) {
      case Success():
        widget.onStarted();
      case Failure(:final error):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(errorText(AppLocalizations.of(context), error)),
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Scaffold(
      body: SafeArea(
        child: ObservedBuilder(
          viewModel: widget.viewModel,
          builder: (context) {
            final result = widget.viewModel.state;
            final number = NumberFormat.decimalPattern(l10n.localeName);
            final (label, action) = _primary(l10n, result);
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      variantTitle(l10n, result.gameId),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: tokens.hudLabel,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      header: true,
                      child: Text(
                        result.victory ? l10n.resultVictory : l10n.resultDefeat,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: result.victory
                              ? tokens.accent
                              : tokens.colorFor('red'),
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      keyedText(l10n, 'stat.score'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: tokens.hudLabel,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      number.format(result.score),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (result.stars case Present(value: final stars)) ...[
                      const SizedBox(height: 16),
                      Semantics(
                        label: l10n.resultStarsLabel(stars),
                        child: Center(
                          child: StarRow(
                            stars: stars,
                            max: widget.maxStars < stars
                                ? stars
                                : widget.maxStars,
                            size: 44,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 40),
                    FilledButton(
                      onPressed: _opened && !_working
                          ? () => _start(action)
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.accent,
                        foregroundColor: tokens.onAccent,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            tokens.buttonRadius,
                          ),
                        ),
                      ),
                      child: Text(
                        label,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: widget.onHome,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: Text(l10n.resultHome),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// The main button: the next level after a win that has one, otherwise
  /// another try (a new game when the variant has no levels).
  (String, Future<Result<Object, AppError>> Function()) _primary(
    AppLocalizations l10n,
    ResultView result,
  ) {
    if (result.victory && result.hasNextLevel) {
      return (l10n.resultNextLevel, widget.viewModel.nextLevel);
    }
    final label = result.victory && !result.levelId.isPresent
        ? l10n.resultNewGame
        : l10n.resultRetry;
    return (label, widget.viewModel.retry);
  }
}
