import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_theme.dart';

/// [stars] filled stars out of [max], in the accent colour. It is decoration:
/// the screen that shows it gives the meaning through its own label.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.max = 3, this.size = 14});

  final int stars;
  final int max;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < max; i++)
            Icon(
              i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size,
              color: i < stars ? tokens.accentText : tokens.hudLabel,
            ),
        ],
      ),
    );
  }
}
