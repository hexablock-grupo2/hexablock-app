import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_theme.dart';

/// Transparent app bar used across screens, so they share the look of the
/// statement mockups (bold title on the plain background).
class HexaAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HexaAppBar({
    super.key,
    required this.title,
    this.actions = const [],
    this.automaticallyImplyLeading = true,
  });

  final String title;
  final List<Widget> actions;
  final bool automaticallyImplyLeading;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return AppBar(
      // See-through, but still the colour the bar picks its status icons for.
      backgroundColor: tokens.background.withValues(alpha: 0),
      foregroundColor: tokens.text,
      automaticallyImplyLeading: automaticallyImplyLeading,
      elevation: 0,
      // Keep the background when content scrolls under the bar.
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: tokens.text, fontWeight: FontWeight.w900),
      ),
      actions: actions,
    );
  }
}

/// Small uppercase grey label, like the HUD labels of the mockups.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }
}
