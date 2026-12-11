import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:http/http.dart' as http;

import '../platform/audio_backend.dart';
import '../platform/audioplayers_backend.dart';
import '../platform/bundle_asset_reader.dart';
import '../platform/console_logger.dart';
import '../platform/preferences_key_value_store.dart';
import '../platform/seamless_music.dart';
import '../platform/secure_storage_key_value_store.dart';
import '../platform/system_clock.dart';

/// The device and the network, as the app uses them.
///
/// A test can replace the preferences, the connection, the clock and the log.
/// The others are always the real ones.
final class AppDrivers {
  AppDrivers({
    IKeyValueStore? preferences,
    this.httpClient = http.Client.new,
    this.clock = const SystemClock(),
    this.logger = const ConsoleLogger(),
  }) : preferences = preferences ?? PreferencesKeyValueStore();

  final IKeyValueStore preferences;
  final ISecureKeyValueStore secrets = const SecureStorageKeyValueStore();
  final IAssetReader assets = BundleAssetReader();

  /// The volumes are set from the saved settings when the app starts. For
  /// music that just repeats, with no overlap, use `AudioplayersBackend()`.
  final AudioBackend music = SeamlessMusic(AudioplayersBackend.new);

  /// Few players per effect, so that many effect files do not exhaust the
  /// players the phone allows an app.
  final AudioBackend effects = AudioplayersBackend(
    mixWithOthers: true,
    readyPlayers: 1,
    keptPlayers: 2,
  );

  /// Opens the connection to the server. Not called when there is none.
  final http.Client Function() httpClient;

  final IClock clock;
  final ILogger logger;
}
