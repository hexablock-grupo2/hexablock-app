import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../l10n/keyed_texts.dart';
import '../../rendering/hex_board_painter.dart';
import '../../theme/hexa_theme.dart';

/// One game on the home screen: an icon, its name and hint, and what the
/// player can do with it (play, continue, or start new when the saved game is
/// damaged). The name and hint come from the translations by game id, so the
/// card never asks which variant it shows.
class VariantCard extends StatelessWidget {
  const VariantCard({
    super.key,
    required this.card,
    required this.colorIndex,
    required this.onPlay,
    required this.onContinue,
  });

  final VariantCardView card;

  /// Picks the icon's colour from the theme's palette, so every card in the
  /// list looks different without the card knowing the game.
  final int colorIndex;

  final VoidCallback onPlay;
  final VoidCallback onContinue;

  /// A flower of seven hexagons: the suite's icon, drawn by the same painter
  /// as the boards.
  static BoardView _icon(String token) => BoardView([
    for (final (q, r) in const [
      (0, 0),
      (1, 0),
      (0, 1),
      (-1, 1),
      (-1, 0),
      (0, -1),
      (1, -1),
    ])
      CellView(q: q, r: r, color: Optional.of(token)),
  ]);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final colors = tokens.pieceColors.keys.toList();
    final title = variantTitle(l10n, card.gameId);
    return Semantics(
      container: true,
      label: title,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.surface,
          border: Border.all(color: tokens.surfaceBorder),
          borderRadius: BorderRadius.circular(tokens.cardRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: SizedBox.square(
                      dimension: 56,
                      child: CustomPaint(
                        painter: HexBoardPainter(
                          board: _icon(colors[colorIndex % colors.length]),
                          theme: tokens,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          variantHint(l10n, card.gameId),
                          style: TextStyle(
                            color: tokens.hintText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (card.offersStartNew) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.homeSavedUnreadable,
                  style: TextStyle(color: tokens.colorFor('orange')),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (card.canContinue)
                    _CardButton(
                      label: l10n.homeContinue,
                      filled: true,
                      onPressed: onContinue,
                    ),
                  _CardButton(
                    label: switch (card.savedGame) {
                      SavedGameStatus.available => l10n.homeNewGame,
                      SavedGameStatus.unreadable => l10n.homeStartNew,
                      SavedGameStatus.none => l10n.homePlay,
                    },
                    filled: !card.canContinue,
                    onPressed: onPlay,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardButton extends StatelessWidget {
  const _CardButton({
    required this.label,
    required this.filled,
    required this.onPressed,
  });

  final String label;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    const size = Size(96, 48);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.buttonRadius),
    );
    final child = Text(
      label,
      style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5),
    );
    return filled
        ? FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              minimumSize: size,
              backgroundColor: tokens.accent,
              foregroundColor: tokens.onAccent,
              shape: shape,
            ),
            child: child,
          )
        : OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(minimumSize: size, shape: shape),
            child: child,
          );
  }
}
