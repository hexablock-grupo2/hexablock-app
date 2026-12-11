import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/fakes/in_memory_settings_store.dart';
import 'package:hexablock_app/adapters/presentation/fakes/silent_audio_control.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_view.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_view_model.dart';
import 'package:hexablock_app/frameworks/presentation/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../pump_screen.dart';

Future<InMemorySettingsStore> _pumpSettings(
  WidgetTester tester, {
  SettingsView saved = const SettingsView(),
  void Function(String? code)? onLanguageChanged,
  void Function(bool isDark)? onThemeChanged,
}) async {
  final store = InMemorySettingsStore(saved);
  await pumpScreen(
    tester,
    SettingsScreen(
      viewModel: SettingsViewModel(store: store, audio: SilentAudioControl()),
      onLanguageChanged: onLanguageChanged,
      onThemeChanged: onThemeChanged,
    ),
  );
  return store;
}

void main() {
  testWidgets('should_show_saved_values_when_screen_opens', (tester) async {
    // Arrange
    const saved = SettingsView(languageCode: 'es', soundMuted: true);

    // Act
    await _pumpSettings(tester, saved: saved);

    // Assert
    expect(find.text('Ajustes'), findsOneWidget);
    final segmented = tester.widget<SegmentedButton<String>>(
      find.byType(SegmentedButton<String>),
    );
    expect(segmented.selected, {'es'});
    final switches = tester.widgetList<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    expect(switches.map((s) => s.value), [true, false]);
  });

  testWidgets('should_save_and_report_english_when_english_is_tapped', (
    tester,
  ) async {
    // Arrange
    String? reported;
    final store = await _pumpSettings(
      tester,
      onLanguageChanged: (code) => reported = code,
    );

    // Act
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    // Assert
    expect((await store.load()).languageCode, 'en');
    expect(reported, 'en');
  });

  testWidgets('should_follow_device_when_automatic_segment_is_tapped', (
    tester,
  ) async {
    // Arrange
    final store = await _pumpSettings(
      tester,
      saved: const SettingsView(languageCode: 'en'),
    );

    // Act
    await tester.tap(find.text('Automático'));
    await tester.pumpAndSettle();

    // Assert
    expect((await store.load()).languageCode, isNull);
  });

  testWidgets('should_mute_music_when_music_switch_is_toggled', (tester) async {
    // Arrange
    final store = await _pumpSettings(tester);

    // Act
    await tester.tap(find.text('Silenciar música'));
    await tester.pumpAndSettle();

    // Assert
    final saved = await store.load();
    expect(saved.musicMuted, isTrue);
    expect(saved.soundMuted, isFalse);
    final switches = tester.widgetList<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    expect(switches.map((s) => s.value), [false, true]);
  });

  testWidgets('should_save_and_report_light_theme_when_claro_is_tapped', (
    tester,
  ) async {
    // Arrange
    bool? reported;
    final store = await _pumpSettings(
      tester,
      onThemeChanged: (isDark) => reported = isDark,
    );

    // Act
    await tester.tap(find.text('Claro'));
    await tester.pumpAndSettle();

    // Assert
    expect((await store.load()).isDark, isFalse);
    expect(reported, isFalse);
  });
}
