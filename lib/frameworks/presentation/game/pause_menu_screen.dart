import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';

/// The pause menu: it covers the game while it is paused and offers to resume,
/// restart or leave.
class PauseMenuScreen extends StatelessWidget {
  const PauseMenuScreen({
    super.key,
    required this.onResume,
    required this.onRestart,
    required this.onExit,
    this.hint,
  });

  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onExit;

  /// A one-line reminder of the game, shown under the title.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    const buttonSize = Size.fromHeight(48);
    return ColoredBox(
      color: tokens.background.withValues(alpha: 0.95),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.pauseTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: tokens.accentText,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                ),
                if (hint != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    hint!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tokens.hintText, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: onResume,
                  style: FilledButton.styleFrom(
                    minimumSize: buttonSize,
                    backgroundColor: tokens.accent,
                    foregroundColor: tokens.onAccent,
                  ),
                  child: Text(l10n.pauseResume),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: onRestart,
                  style: OutlinedButton.styleFrom(minimumSize: buttonSize),
                  child: Text(l10n.pauseRestart),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: onExit,
                  style: OutlinedButton.styleFrom(minimumSize: buttonSize),
                  child: Text(l10n.pauseExit),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
