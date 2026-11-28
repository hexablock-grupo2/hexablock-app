import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/home/playable_variant.dart';
import '../../rendering/hex_board_painter.dart';
import '../../theme/hexa_theme.dart';

/// One game on the home screen, styled like the statement mockups: preview
/// board, one-line hint and a yellow button with the game name.
class VariantCard extends StatelessWidget {
  const VariantCard({
    super.key,
    required this.variant,
    required this.hint,
    required this.onOpen,
  });

  final IPlayableVariant variant;
  final String hint;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return DecoratedBox(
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
            Expanded(
              child: CustomPaint(
                painter: HexBoardPainter(
                  board: variant.preview(),
                  theme: tokens,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hint,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: tokens.hintText, fontSize: 11),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: onOpen,
              style: FilledButton.styleFrom(
                backgroundColor: tokens.accent,
                foregroundColor: tokens.onAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.buttonRadius),
                ),
              ),
              child: Text(
                variant.title(),
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
