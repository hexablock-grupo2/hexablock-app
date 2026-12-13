import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/error_texts.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/keyed_texts.dart';
import '../../theme/hexa_theme.dart';
import '../../theme/hexa_themes.dart';
import '../widgets/alert_layer.dart';
import '../widgets/async_states.dart';
import '../widgets/hexa_app_bar.dart';
import '../widgets/observed_builder.dart';

/// The settings: language, the two mute switches with their volume bars, the
/// music track, the theme, and the reset of the progress of each game of the
/// catalog on this device.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.viewModel,
    required this.catalog,
    this.offlineBuild = false,
    required this.playSound,
  });

  final SettingsViewModel viewModel;

  /// Plays a sound effect by id.
  final void Function(String sound) playSound;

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

  /// The effect that plays when the sounds bar is released.
  static const String _sampleSound = 'place';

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
    AlertLayer.of(context).show(errorText(AppLocalizations.of(context), error));
  }

  Future<void> _run(Future<Result<void, AppError>> action) async {
    if (await action case Failure(:final error)) {
      _showFailure(error);
    }
  }

  /// Lets the player hear the new volume of the sound effects: the sample
  /// plays once that volume is saved and applied.
  Future<void> _playSample(int volume) async {
    await _run(widget.viewModel.setSoundVolume(volume));
    if (mounted) {
      widget.playSound(_sampleSound);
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
        await widget.viewModel.refreshThemes();
        if (mounted) {
          AlertLayer.of(context).show(
            AppLocalizations.of(context).settingsResetDone,
            kind: AlertKind.information,
          );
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
            _OptionChip(
              label: l10n.settingsLanguageSystem,
              selected: chosen == _automatic,
              onSelected: () =>
                  _run(widget.viewModel.changeLanguage(const Optional.empty())),
            ),
            for (final code in widget.viewModel.supportedLanguages)
              _OptionChip(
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
        _VolumeBar(
          label: l10n.settingsSoundVolume,
          volume: settings.soundVolume,
          onChanged: (volume) => _run(widget.viewModel.setSoundVolume(volume)),
          onReleased: _playSample,
        ),
        _MuteSwitch(
          label: l10n.settingsMuteMusic,
          value: settings.musicMuted,
          onChanged: (muted) => _run(widget.viewModel.setMusicMuted(muted)),
        ),
        _VolumeBar(
          label: l10n.settingsMusicVolume,
          volume: settings.musicVolume,
          onChanged: (volume) => _run(widget.viewModel.setMusicVolume(volume)),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Text(
            l10n.settingsMusicTrack,
            style: TextStyle(color: tokens.text),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final track in widget.viewModel.musicTracks)
              _OptionChip(
                label: keyedText(l10n, 'music.$track'),
                selected: settings.musicTrack == track,
                onSelected: () => _run(widget.viewModel.chooseMusic(track)),
              ),
          ],
        ),
        SectionLabel(l10n.settingsThemeSection, color: tokens.hudLabel),
        _ThemeSelector(
          options: settings.availableThemes.isEmpty
              ? [
                  for (final theme in widget.viewModel.themes)
                    ThemeOptionView(themeId: theme, unlocked: true),
                ]
              : settings.availableThemes,
          selectedTheme: settings.theme,
          onSelect: (id) => _run(widget.viewModel.chooseTheme(id)),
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

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector({
    required this.options,
    required this.selectedTheme,
    required this.onSelect,
  });

  final List<ThemeOptionView> options;
  final String selectedTheme;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unlocked = [
      for (final option in options)
        if (option.unlocked) option,
    ];
    final locked = [
      for (final option in options)
        if (!option.unlocked) option,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in unlocked)
              _ThemeChip(
                option: option,
                selected: selectedTheme == option.themeId,
                onSelected: () => onSelect(option.themeId),
              ),
          ],
        ),
        if (locked.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final option in locked) ...[
            _LockedThemeTile(
              option: option,
              label: l10n.themeName(option.themeId),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.option,
    required this.selected,
    required this.onSelected,
  });

  final ThemeOptionView option;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final preview = hexaThemeOf(option.themeId);
    return ChoiceChip(
      avatar: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: preview.background,
          border: Border.all(
            color: selected ? tokens.onAccent : preview.accent,
            width: 2.5,
          ),
        ),
      ),
      label: Text(l10n.themeName(option.themeId)),
      selected: selected,
      showCheckmark: false,
      selectedColor: tokens.accent,
      labelStyle: TextStyle(
        color: selected ? tokens.onAccent : tokens.text,
        fontWeight: FontWeight.w800,
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onSelected: (_) => onSelected(),
    );
  }
}

class _LockedThemeTile extends StatelessWidget {
  const _LockedThemeTile({required this.option, required this.label});

  final ThemeOptionView option;
  final String label;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final preview = hexaThemeOf(option.themeId);
    final requirement = switch (option.unlockGameId) {
      Present(value: final gameId) =>
        option.isLevelGoal
            ? l10n.themeUnlockLevels(
                variantTitle(l10n, gameId),
                option.currentProgress,
                option.targetProgress,
              )
            : l10n.themeUnlockScore(
                variantTitle(l10n, gameId),
                option.currentProgress,
                option.targetProgress,
              ),
      Empty() => '',
    };
    return Semantics(
      label: l10n.themeLockedTooltip(label),
      enabled: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.surface,
          border: Border.all(color: tokens.surfaceBorder),
          borderRadius: BorderRadius.circular(tokens.buttonRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: preview.background,
                  border: Border.all(color: preview.accent, width: 3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: tokens.text,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (requirement.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        requirement,
                        style: TextStyle(color: tokens.hintText, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.lock_rounded, color: tokens.hudLabel, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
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
        color: selected ? tokens.onAccent : tokens.text,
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
      title: Text(label, style: TextStyle(color: tokens.text)),
      value: value,
      activeThumbColor: tokens.background,
      activeTrackColor: tokens.accentText,
      onChanged: onChanged,
    );
  }
}

/// A volume from 0 to 100 in ten steps. It saves on every change and calls
/// [onReleased] with the last value when the finger lets go.
class _VolumeBar extends StatelessWidget {
  const _VolumeBar({
    required this.label,
    required this.volume,
    required this.onChanged,
    this.onReleased,
  });

  static const int _steps = 10;

  final String label;
  final int volume;
  final ValueChanged<int> onChanged;
  final ValueChanged<int>? onReleased;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    // One node for a screen reader: the name of the bar and its slider.
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: tokens.text)),
          Slider(
            value: volume.toDouble(),
            max: UserSettings.maxVolume.toDouble(),
            divisions: _steps,
            label: '$volume',
            activeColor: tokens.accentText,
            onChanged: (value) => onChanged(value.round()),
            onChangeEnd: (value) => onReleased?.call(value.round()),
          ),
        ],
      ),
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
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(color: tokens.text, fontWeight: FontWeight.w800),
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
