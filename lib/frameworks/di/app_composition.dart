import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

import '../navigation/app_dependencies.dart';
import '../platform/app_config.dart';
import '../theme/hexa_themes.dart';
import 'app_audio.dart';
import 'app_drivers.dart';
import 'app_screens.dart';
import 'app_storage.dart';
import 'app_use_cases.dart';
import 'server_gateways.dart';
import 'variant_wiring.dart';
import 'variants.dart';

/// The composition root: it builds every object of the app and connects them
/// by hand. It is the only place that knows the concrete classes.
final class AppComposition {
  AppComposition({
    required AppConfig config,
    required AppDrivers drivers,
    this._musicWaitsForTap = kIsWeb,
  }) {
    if (config.hasInvalidUrl) {
      drivers.logger.error(
        'API_BASE_URL is not a valid address, so the app works offline',
        AdapterErrors.offline,
      );
    }
    final aspects = UseCaseAspects(drivers.logger, drivers.clock);

    _storage = AppStorage(
      device: drivers.preferences,
      secrets: drivers.secrets,
    );
    _server = switch (config.apiBaseUrl) {
      Present(value: final url) => HttpServerGateways(
        baseUrl: url,
        client: drivers.httpClient(),
        storage: _storage,
      ),
      Empty() => const OfflineServerGateways(),
    };
    _audio = AppAudio(music: drivers.music, effects: drivers.effects);

    final levels = CompositeLevelSource([
      AssetLevelSource(drivers.assets),
      ..._server.levels(),
    ]);
    final games = VariantWiring(
      storage: _storage,
      levels: levels,
      audio: _audio.facade,
      aspects: aspects,
      clock: drivers.clock,
    );
    registerVariants(games);

    dependencies = composeScreens(
      catalog: games.catalog,
      online: _server.isOnline,
      playSound: _audio.playEffect,
      prepareSounds: (game) => _audio.prepareGame(games.soundsOf(game)),
      useCases: AppUseCases(
        storage: _storage,
        server: _server,
        levels: levels,
        audio: _audio.facade,
        submissions: games.submissions,
        aspects: aspects,
        themes: [for (final theme in hexaThemes) theme.id],
        themeRules: themeUnlockRules(),
      ),
    );
  }

  /// A browser refuses to play anything before the player touches the page.
  final bool _musicWaitsForTap;

  late final AppStorage _storage;
  late final IServerGateways _server;
  late final AppAudio _audio;

  /// What the screens need.
  late final AppDependencies dependencies;

  /// Reads the settings and starts the sound. It fails when the device cannot
  /// read what it saved.
  Future<Result<void, AppError>> start() async {
    if (await _storage.check() case Failure(:final error)) {
      return Failure(error);
    }
    switch (await dependencies.settings.load()) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final settings):
        await _audio.start(
          soundMuted: settings.soundMuted,
          musicMuted: settings.musicMuted,
          soundVolume: settings.soundVolume,
          musicVolume: settings.musicVolume,
          musicTrack: settings.musicTrack,
        );
        if (!_musicWaitsForTap) {
          _audio.startMusic();
        }
        return const Success(null);
    }
  }

  /// The player touched the screen.
  void onTap() => _audio.startMusic();

  /// Silences the app and closes the connection.
  void dispose() {
    _audio.dispose();
    _server.dispose();
    dependencies
      ..home.dispose()
      ..settings.dispose()
      ..login.dispose()
      ..leaderboard.dispose()
      ..levels.dispose();
  }
}
