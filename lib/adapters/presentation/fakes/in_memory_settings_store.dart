// FAKE: keeps settings in memory only; they are lost when the app closes.
// Replace with a persistent adapter (shared_preferences) once approved.

import '../settings/settings_ports.dart';
import '../settings/settings_view.dart';

class InMemorySettingsStore implements ISettingsStore {
  InMemorySettingsStore([this._saved = const SettingsView()]);

  SettingsView _saved;

  @override
  Future<SettingsView> load() async => _saved;

  @override
  Future<void> save(SettingsView settings) async => _saved = settings;
}
