import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/error_texts.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/keyed_texts.dart';
import '../../theme/hexa_theme.dart';
import '../widgets/async_states.dart';
import '../widgets/hexa_app_bar.dart';
import '../widgets/observed_builder.dart';

/// The settings: language, the two mute switches, and the reset of the
/// progress of each game of the catalog on this device.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.viewModel,
    required this.catalog,
    this.offlineBuild = false,
  });

  final SettingsViewModel viewModel;

  /// The games whose progress can be reset.
  final VariantCatalog catalog;

  /// Whether this build has no server, which the screen says in a note.
  final bool offlineBuild;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// The segment value of "follow the device". It is not a language code.
  static const String _automatic = '';

  /// Null while loading.
  Result<SettingsView, AppError>? _loaded;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loaded = null);
    final answer = await widget.viewModel.load();
    if (mounted) {
      setState(() => _loaded = answer);
    }
  }

  /// Tells the player why an action failed. Another action still running is
  /// not worth a message.
  void _showFailure(AppError error) {
    if (error == PresentationErrors.busy || !mounted) {
      return;
    }
    _showMessage(errorText(AppLocalizations.of(context), error));
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _run(Future<Result<void, AppError>> action) async {
    if (await action case Failure(:final error)) {
      _showFailure(error);
    }
  }

  Future<void> _confirmReset(VariantDescriptor game) async {
    final l10n = AppLocalizations.of(context);
    final title = variantTitle(l10n, game.gameId);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settingsResetConfirmTitle(title)),
        content: Text(l10n.settingsResetConfirmBody(title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.settingsResetButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    switch (await widget.viewModel.resetProgress(game.gameId)) {
      case Success():
        if (mounted) {
          _showMessage(AppLocalizations.of(context).settingsResetDone);
        }
      case Failure(:final error):
        _showFailure(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: HexaAppBar(title: l10n.settingsTitle),
      body: SafeArea(
        top: false,
        child: switch (_loaded) {
          null => const LoadingView(),
          Failure(:final error) => ErrorView(
            message: errorText(l10n, error),
            onRetry: _load,
          ),
          Success() => ObservedBuilder(
            viewModel: widget.viewModel,
            builder: _content,
          ),
        },
      ),
    );
  }

  Widget _content(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final settings = widget.viewModel.state;
    final chosen = switch (settings.language) {
      Present(value: final code) => code,
      Empty() => _automatic,
    };
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        SectionLabel(l10n.settingsLanguageSection, color: tokens.hudLabel),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _LanguageChip(
              label: l10n.settingsLanguageSystem,
              selected: chosen == _automatic,
              onSelected: () =>
                  _run(widget.viewModel.changeLanguage(const Optional.empty())),
            ),
            for (final code in widget.viewModel.supportedLanguages)
              _LanguageChip(
                label: keyedText(l10n, 'language.$code'),
                selected: chosen == code,
                onSelected: () =>
                    _run(widget.viewModel.changeLanguage(Optional.of(code))),
              ),
          ],
        ),
        SectionLabel(l10n.settingsAudioSection, color: tokens.hudLabel),
        _MuteSwitch(
          label: l10n.settingsMuteSound,
          value: settings.soundMuted,
          onChanged: (muted) => _run(widget.viewModel.setSoundMuted(muted)),
        ),
        _MuteSwitch(
          label: l10n.settingsMuteMusic,
          value: settings.musicMuted,
          onChanged: (muted) => _run(widget.viewModel.setMusicMuted(muted)),
        ),
        SectionLabel(l10n.settingsResetProgress, color: tokens.hudLabel),
        Text(
          l10n.settingsResetNote,
          style: TextStyle(color: tokens.hintText, fontSize: 12),
        ),
        const SizedBox(height: 8),
        for (final variant in widget.catalog.all())
          _ResetTile(
            title: variantTitle(l10n, variant.descriptor().gameId),
            onReset: () => _confirmReset(variant.descriptor()),
          ),
        if (widget.offlineBuild) ...[
          const SizedBox(height: 16),
          Text(
            l10n.settingsOfflineNote,
            style: TextStyle(color: tokens.hintText, fontSize: 12),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _LanguageChip extends StatelessWidget {
  const _LanguageChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: tokens.accent,
      checkmarkColor: tokens.onAccent,
      labelStyle: TextStyle(
        color: selected ? tokens.onAccent : Colors.white,
        fontWeight: FontWeight.w800,
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onSelected: (_) => onSelected(),
    );
  }
}

class _MuteSwitch extends StatelessWidget {
  const _MuteSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(color: Colors.white)),
      value: value,
      activeThumbColor: tokens.onAccent,
      activeTrackColor: tokens.accent,
      onChanged: onChanged,
    );
  }
}

class _ResetTile extends StatelessWidget {
  const _ResetTile({required this.title, required this.onReset});

  final String title;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Semantics(
            label: l10n.settingsResetGameLabel(title),
            button: true,
            excludeSemantics: true,
            onTap: onReset,
            child: OutlinedButton(
              onPressed: onReset,
              style: OutlinedButton.styleFrom(minimumSize: const Size(88, 48)),
              child: Text(l10n.settingsResetButton),
            ),
          ),
        ],
      ),
    );
  }
}
