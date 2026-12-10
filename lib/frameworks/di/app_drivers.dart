import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:http/http.dart' as http;

import '../platform/audio_backend.dart';
import '../platform/audioplayers_backend.dart';
import '../platform/bundle_asset_reader.dart';
import '../platform/console_logger.dart';
import '../platform/preferences_key_value_store.dart';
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

  /// The music stays behind the effects, which play at full volume.
  static const double _musicVolume = 0.4;

  final IKeyValueStore preferences;
  final ISecureKeyValueStore secrets = const SecureStorageKeyValueStore();
  final IAssetReader assets = BundleAssetReader();
  final AudioBackend music = AudioplayersBackend(volume: _musicVolume);
  final AudioBackend effects = AudioplayersBackend(mixWithOthers: true);

  /// Opens the connection to the server. Not called when there is none.
  final http.Client Function() httpClient;

  final IClock clock;
  final ILogger logger;
}
