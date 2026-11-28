import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/settings/settings_view_model.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';
import '../view_model_notifier.dart';
import '../widgets/hexa_app_bar.dart';

/// Settings (statement §5.1.1, §5.1.10, §5.1.11): language and mute switches.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.viewModel});

  final SettingsViewModel viewModel;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// SegmentedButton needs a non-null value for "follow the device".
  static const _system = 'system';

  late final ViewModelNotifier _notifier;

  @override
  void initState() {
    super.initState();
    _notifier = ViewModelNotifier(widget.viewModel);
    if (!widget.viewModel.isLoaded) widget.viewModel.load();
  }

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Scaffold(
      appBar: HexaAppBar(title: l10n.settingsTitle),
      body: ListenableBuilder(
        listenable: _notifier,
        builder: (context, _) {
          final settings = widget.viewModel.settings;
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              SectionLabel(
                l10n.settingsLanguageSection,
                color: tokens.hudLabel,
              ),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: _system,
                    label: Text(l10n.settingsLanguageSystem),
                  ),
                  ButtonSegment(value: 'es', label: Text(l10n.languageSpanish)),
                  ButtonSegment(value: 'en', label: Text(l10n.languageEnglish)),
                ],
                selected: {settings.languageCode ?? _system},
                onSelectionChanged: (selection) {
                  final value = selection.single;
                  widget.viewModel.setLanguage(value == _system ? null : value);
                },
              ),
              SectionLabel(l10n.settingsAudioSection, color: tokens.hudLabel),
              _MuteSwitch(
                label: l10n.settingsMuteSound,
                value: settings.soundMuted,
                onChanged: widget.viewModel.setSoundMuted,
              ),
              _MuteSwitch(
                label: l10n.settingsMuteMusic,
                value: settings.musicMuted,
                onChanged: widget.viewModel.setMusicMuted,
              ),
            ],
          );
        },
      ),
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
