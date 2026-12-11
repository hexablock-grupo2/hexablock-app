import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/common/result.dart';
import '../../../adapters/presentation/settings/settings_view.dart';
import '../../../adapters/presentation/settings/settings_view_model.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';
import '../widgets/hexa_app_bar.dart';

/// Settings (statement §5.1.1, §5.1.10, §5.1.11): language, theme and mute switches.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.viewModel,
    this.onLanguageChanged,
    this.onThemeChanged,
  });

  final SettingsViewModel viewModel;

  /// Called after the language is saved, so the app can switch it live.
  /// The code is null for "Automatic".
  final void Function(String? code)? onLanguageChanged;

  /// Called after the theme mode is saved, so the app can switch it live.
  final void Function(bool isDark)? onThemeChanged;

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

  Future<void> _setDarkMode(bool isDark) async {
    final result = await widget.viewModel.setDarkMode(isDark);
    if (!mounted || !result.isSuccess()) return;
    setState(() => _settings = _settings.withDarkMode(isDark));
    widget.onThemeChanged?.call(isDark);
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
          SectionLabel('Tema', color: tokens.hudLabel),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(
                value: false,
                label: Text('Claro'),
                icon: Icon(Icons.light_mode_outlined),
              ),
              ButtonSegment<bool>(
                value: true,
                label: Text('Oscuro'),
                icon: Icon(Icons.dark_mode_outlined),
              ),
            ],
            selected: {settings.isDark},
            onSelectionChanged: (selection) {
              _setDarkMode(selection.single);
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
      title: Text(label, style: TextStyle(color: tokens.hudLabel)),
      value: value,
      activeThumbColor: tokens.onAccent,
      activeTrackColor: tokens.accent,
      onChanged: onChanged,
    );
  }
}