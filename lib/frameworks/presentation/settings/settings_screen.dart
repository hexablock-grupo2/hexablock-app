import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/common/result.dart';
import '../../../adapters/presentation/settings/settings_view.dart';
import '../../../adapters/presentation/settings/settings_view_model.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';
import '../widgets/hexa_app_bar.dart';

/// Settings (statement §5.1.1, §5.1.10, §5.1.11): language and mute switches.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.viewModel,
    this.onLanguageChanged,
  });

  final SettingsViewModel viewModel;

  /// Called after the language is saved, so the app can switch it live.
  /// The code is null for "Automatic".
  final void Function(String? code)? onLanguageChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// SegmentedButton needs a non-null value for "follow the device".
  static const _system = 'system';

  SettingsView _settings = const SettingsView();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final result = await widget.viewModel.settings();
    if (!mounted) return;
    if (result case Success(:final value)) setState(() => _settings = value);
  }

  Future<void> _changeLanguage(String? code) async {
    final result = await widget.viewModel.changeLanguage(code);
    if (!mounted || !result.isSuccess()) return;
    setState(() => _settings = _settings.withLanguage(code));
    widget.onLanguageChanged?.call(code);
  }

  Future<void> _setSoundMuted(bool muted) async {
    final result = await widget.viewModel.setMuted(muted);
    if (!mounted || !result.isSuccess()) return;
    setState(() => _settings = _settings.withSoundMuted(muted));
  }

  Future<void> _setMusicMuted(bool muted) async {
    final result = await widget.viewModel.setMusicMuted(muted);
    if (!mounted || !result.isSuccess()) return;
    setState(() => _settings = _settings.withMusicMuted(muted));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final settings = _settings;
    return Scaffold(
      appBar: HexaAppBar(title: l10n.settingsTitle),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          SectionLabel(l10n.settingsLanguageSection, color: tokens.hudLabel),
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
              _changeLanguage(value == _system ? null : value);
            },
          ),
          SectionLabel(l10n.settingsAudioSection, color: tokens.hudLabel),
          _MuteSwitch(
            label: l10n.settingsMuteSound,
            value: settings.soundMuted,
            onChanged: _setSoundMuted,
          ),
          _MuteSwitch(
            label: l10n.settingsMuteMusic,
            value: settings.musicMuted,
            onChanged: _setMusicMuted,
          ),
        ],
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
