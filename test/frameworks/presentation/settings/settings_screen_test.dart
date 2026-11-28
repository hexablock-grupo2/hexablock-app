import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/fakes/in_memory_settings_store.dart';
import 'package:hexablock_app/adapters/presentation/fakes/silent_audio_control.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_view.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_view_model.dart';
import 'package:hexablock_app/frameworks/presentation/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../pump_screen.dart';

SettingsViewModel _viewModel([SettingsView saved = const SettingsView()]) =>
    SettingsViewModel(
      store: InMemorySettingsStore(saved),
      audio: SilentAudioControl(),
    );

void main() {
  testWidgets('should_show_saved_values_when_screen_opens', (tester) async {
    // Arrange
    final viewModel = _viewModel(
      const SettingsView(languageCode: 'es', soundMuted: true),
    );

    // Act
    await pumpScreen(tester, SettingsScreen(viewModel: viewModel));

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

  testWidgets('should_choose_english_when_english_segment_is_tapped', (
    tester,
  ) async {
    // Arrange
    final viewModel = _viewModel();
    await pumpScreen(tester, SettingsScreen(viewModel: viewModel));

    // Act
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    // Assert
    expect(viewModel.settings.languageCode, 'en');
  });

  testWidgets('should_follow_device_when_automatic_segment_is_tapped', (
    tester,
  ) async {
    // Arrange
    final viewModel = _viewModel(const SettingsView(languageCode: 'en'));
    await pumpScreen(tester, SettingsScreen(viewModel: viewModel));

    // Act
    await tester.tap(find.text('Automático'));
    await tester.pumpAndSettle();

    // Assert
    expect(viewModel.settings.languageCode, isNull);
  });

  testWidgets('should_mute_music_when_music_switch_is_toggled', (tester) async {
    // Arrange
    final viewModel = _viewModel();
    await pumpScreen(tester, SettingsScreen(viewModel: viewModel));

    // Act
    await tester.tap(find.text('Silenciar música'));
    await tester.pumpAndSettle();

    // Assert
    expect(viewModel.settings.musicMuted, isTrue);
    expect(viewModel.settings.soundMuted, isFalse);
  });
}
