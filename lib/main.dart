// Composition root (ADR-0002): the only place that picks concrete classes.
// Today every port is a fake; when the engine and the backend client exist,
// swap the fakes here without touching any screen.

import 'package:material_ui/material_ui.dart';

import 'adapters/presentation/fakes/fake_auth_gateway.dart';
import 'adapters/presentation/fakes/fake_game_view_model.dart';
import 'adapters/presentation/fakes/fake_leaderboard_gateway.dart';
import 'adapters/presentation/fakes/fake_level_catalog.dart';
import 'adapters/presentation/fakes/fake_variant_catalog.dart';
import 'adapters/presentation/fakes/in_memory_settings_store.dart';
import 'adapters/presentation/fakes/silent_audio_control.dart';
import 'adapters/presentation/settings/settings_view_model.dart';
import 'frameworks/app/app_dependencies.dart';
import 'frameworks/app/hexablock_root.dart';
import 'frameworks/presentation/variant_hint.dart';

/// Translated hint per variant id. A fifth variant adds one entry here.
final Map<String, VariantHint> variantHints = {
  'hexa-lines': (l10n) => l10n.variantHintLines,
  'hexa-fit': (l10n) => l10n.variantHintFit,
  'hexa-sort': (l10n) => l10n.variantHintSort,
  'hexa-merge': (l10n) => l10n.variantHintMerge,
};

/// The app wired with fakes for every port.
AppDependencies fakeDependencies() => AppDependencies(
  variants: const FakeVariantCatalog(),
  levels: const FakeLevelCatalog(),
  games: FakeGameViewModel.forVariant,
  settings: SettingsViewModel(
    store: InMemorySettingsStore(),
    audio: SilentAudioControl(),
  ),
  auth: const FakeAuthGateway(),
  leaderboard: const FakeLeaderboardGateway(),
  variantHints: variantHints,
);

void main() {
  runApp(HexaBlockRoot(dependencies: fakeDependencies()));
}
