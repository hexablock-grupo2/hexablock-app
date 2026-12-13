import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../rendering/hex_board_painter.dart';
import '../../theme/hexa_theme.dart';

/// Initial welcome screen leading into the variant selection hub, with quick
/// access to account and settings.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.onStart,
    this.onLogin,
    this.onRegister,
    this.onSettings,
  });

  final VoidCallback onStart;

  /// Opens the sign-in screen. Null in offline builds.
  final VoidCallback? onLogin;

  /// Opens the registration screen. Null in offline builds.
  final VoidCallback? onRegister;

  /// Opens the settings screen.
  final VoidCallback? onSettings;

  static BoardView _emblem(List<String> keys) {
    String token(int index) =>
        keys.isEmpty ? 'yellow' : keys[index % keys.length];
    const coords = [(0, 0), (1, 0), (0, 1), (-1, 1), (-1, 0), (0, -1), (1, -1)];
    return BoardView([
      for (var i = 0; i < coords.length; i++)
        CellView(
          q: coords[i].$1,
          r: coords[i].$2,
          color: Optional.of(token(i == 0 ? 2 : i)),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final colorKeys = tokens.pieceColors.keys.toList();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ExcludeSemantics(
                      child: SizedBox.square(
                        dimension: 136,
                        child: CustomPaint(
                          painter: HexBoardPainter(
                            board: _emblem(colorKeys),
                            theme: tokens,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.appTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: tokens.text,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.welcomeSubtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: tokens.hintText,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 36),
                  FilledButton(
                    onPressed: onStart,
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.accent,
                      foregroundColor: tokens.onAccent,
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          tokens.buttonRadius,
                        ),
                      ),
                    ),
                    child: Text(
                      l10n.welcomeStart,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  if (onLogin != null || onRegister != null) ...[
                    const SizedBox(height: 12),
                    _AuthButtons(
                      onLogin: onLogin,
                      onRegister: onRegister,
                      tokens: tokens,
                      l10n: l10n,
                    ),
                  ],
                  if (onSettings != null) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: onSettings,
                      icon: const Icon(Icons.settings_rounded, size: 20),
                      label: Text(
                        l10n.settingsTitle,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: _secondaryStyle(tokens),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

ButtonStyle _secondaryStyle(HexaTheme tokens) => OutlinedButton.styleFrom(
  foregroundColor: tokens.text,
  backgroundColor: tokens.surface,
  side: BorderSide(color: tokens.surfaceBorder),
  minimumSize: const Size.fromHeight(48),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(tokens.buttonRadius),
  ),
);

class _AuthButtons extends StatelessWidget {
  const _AuthButtons({
    required this.onLogin,
    required this.onRegister,
    required this.tokens,
    required this.l10n,
  });

  final VoidCallback? onLogin;
  final VoidCallback? onRegister;
  final HexaTheme tokens;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final style = _secondaryStyle(tokens);
    final buttons = [
      if (onLogin != null)
        OutlinedButton.icon(
          onPressed: onLogin,
          icon: const Icon(Icons.login_rounded, size: 18),
          label: Text(
            l10n.authLogin,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          style: style,
        ),
      if (onRegister != null)
        OutlinedButton.icon(
          onPressed: onRegister,
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
          label: Text(
            l10n.authRegister,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          style: style,
        ),
    ];
    final stacked =
        buttons.length == 1 || MediaQuery.textScalerOf(context).scale(14) > 18;
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < buttons.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            buttons[i],
          ],
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: buttons[0]),
        const SizedBox(width: 10),
        Expanded(child: buttons[1]),
      ],
    );
  }
}
