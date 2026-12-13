import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/di/app_composition.dart';
import 'package:hexablock_app/frameworks/di/app_drivers.dart';
import 'package:hexablock_app/frameworks/di/app_launcher.dart';
import 'package:hexablock_app/frameworks/di/app_storage.dart';
import 'package:hexablock_app/frameworks/platform/app_config.dart';
import 'package:hexablock_app/frameworks/platform/preferences_key_value_store.dart';
import 'package:hexablock_app/frameworks/platform/secure_storage_key_value_store.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_hud.dart';
import 'package:hexablock_app/frameworks/presentation/home/variant_card.dart';
import 'package:hexablock_app/frameworks/presentation/welcome/welcome_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'board_tap.dart';
import 'fake_audio_platform.dart';
import 'fake_server.dart';
import 'pump_screen.dart';

/// Runs [body] with the real app on a fake phone.
void appTest(String name, Future<void> Function(AppRig rig) body) =>
    testWidgets(name, (tester) async {
      final rig = AppRig._(tester);
      addTearDown(rig._uninstall);
      try {
        await body(rig);
      } finally {
        await rig.close();
        await (rig.server.silent
            ? rig.waitForTimeouts()
            : rig.waitForRetries());
      }
    });

/// The real app, wired as in production, on a phone whose plugins are fake: it
/// is played through its screens and it says what it sounded like.
class AppRig {
  AppRig._(this.tester) : _audio = FakeAudioPlatform(tester.binding) {
    _audio.install();
    FlutterSecureStorage.setMockInitialValues({});
    // A file that an earlier test was still reading would never arrive.
    rootBundle.clear();
    setScreenSize(tester, const Size(400, 1400));
  }

  final WidgetTester tester;
  final FakeAudioPlatform _audio;
  late AppComposition _app;

  /// What is saved on the phone. It survives [close].
  final SavedData preferences = SavedData();

  final FakeServer server = FakeServer();
  final MemoryLogger logger = MemoryLogger();

  void _uninstall() => _audio.uninstall();

  /// Opens the app. Without [apiBaseUrl] it is offline. When [enterHome] is
  /// true (the default), taps through the welcome screen into the variant hub.
  Future<void> open({
    String apiBaseUrl = '',
    bool musicWaitsForTap = false,
    bool enterHome = true,
  }) async {
    // The plugin starts once for all the tests, so it must not start inside the
    // fake time of one of them.
    await tester.runAsync(AudioPlayer.global.ensureInitialized);
    await tester.pumpWidget(
      AppLauncher(
        key: UniqueKey(),
        logger: logger,
        compose: () => _app = AppComposition(
          config: AppConfig.fromApiBaseUrl(apiBaseUrl),
          drivers: AppDrivers(
            preferences: _openPreferences(),
            httpClient: server.connect,
            clock: const _FixedClock(),
            logger: logger,
          ),
          musicWaitsForTap: musicWaitsForTap,
        ),
      ),
    );
    await settle();
    if (enterHome && find.byType(WelcomeScreen).evaluate().isNotEmpty) {
      await tap(
        find.descendant(
          of: find.byType(WelcomeScreen),
          matching: find.byType(FilledButton),
        ),
      );
    }
  }

  IKeyValueStore _openPreferences() =>
      PreferencesKeyValueStore(_FakePreferences(preferences));

  /// Opens the app with the fake [server].
  Future<void> openOnline({bool enterHome = true}) =>
      open(apiBaseUrl: FakeServer.url, enterHome: enterHome);

  /// Closes the app.
  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await settle();
  }

  /// Lets plugins and animations finish, and every sound load. It does not
  /// wait for the last frame, because an effect asks for frames while it plays.
  Future<void> settle() async {
    var quiet = 0;
    for (var i = 0; quiet < 15 && i < 1000; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 2)),
      );
      await tester.pump(const Duration(milliseconds: 60));
      quiet = _audio.isLoading ? 0 : quiet + 1;
    }
  }

  /// Lets the player see the last move and then how the game ended, until the
  /// result opens.
  Future<void> waitForResult() async {
    for (var i = 0; i < 2; i++) {
      await tester.pump(const Duration(seconds: 5));
    }
    await settle();
  }

  /// Lets every request that the app sends again be sent: opening the home
  /// screen sends two, one after the other.
  Future<void> waitForRetries() async {
    for (var i = 0; i < 2; i++) {
      await tester.pump(const Duration(seconds: 3));
      await settle();
    }
  }

  /// Lets the app give up on the levels of a server that does not answer.
  Future<void> waitForLevels() async {
    await tester.pump(const Duration(seconds: 3));
    await settle();
  }

  /// Lets the app give up on every request that gets no answer: each one is
  /// sent twice and waits for seconds, and opening the home screen sends two.
  Future<void> waitForTimeouts() async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 13));
      await settle();
    }
  }

  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await settle();
  }

  /// The button with [text] on the home card of the game called [title].
  Finder cardButton(String title, String text) => find.descendant(
    of: find.ancestor(of: find.text(title), matching: find.byType(VariantCard)),
    matching: find.text(text),
  );

  Future<void> tapCell(int q, int r) async {
    await tester.tapAt(boardCellCenter(tester, q, r));
    await settle();
  }

  /// Picks the first piece of the tray and puts it on a cell.
  Future<void> placeFirstPiece(int q, int r) async {
    await tap(find.byType(Draggable<int>).first);
    await tapCell(q, r);
  }

  /// Goes back to the screen before this one.
  Future<void> goBack() async {
    await tester.pageBack();
    await settle();
  }

  /// Turns a switch of the settings, from the home screen and back.
  Future<void> toggleSetting(String label) async {
    await tap(find.byTooltip('Settings'));
    await tap(find.text(label));
    await goBack();
  }

  /// Logs in from the home screen and comes back to it. Another player who is
  /// logged in is logged out first.
  Future<void> logIn(String player) async {
    await tap(find.byTooltip('Account'));
    final logOut = find.byKey(const ValueKey('auth-logout'));
    if (logOut.evaluate().isNotEmpty) {
      await tap(logOut);
    }
    await fillIn('email', '$player@example.com');
    await fillIn('password', password);
    await tap(find.byKey(const ValueKey('auth-submit')));
  }

  /// The password of every player.
  static const String password = 'a-secret-password';

  Future<void> fillIn(String field, String text) =>
      tester.enterText(find.byKey(ValueKey('auth-$field')), text);

  /// The games of the open app.
  VariantCatalog get games => _app.dependencies.catalog;

  /// The guest's progress in a game, as it is saved on the phone.
  Future<PlayerProgress> savedProgress(GameId game) async {
    final storage = AppStorage(
      device: _openPreferences(),
      secrets: const SecureStorageKeyValueStore(),
    );
    return switch (await storage.progress.load(game)) {
      Success(:final value) => value,
      Failure(:final error) => throw StateError(error.code),
    };
  }

  /// The game on the screen.
  GameScreenState get game =>
      tester.widget<GameHud>(find.byType(GameHud)).state;

  /// Every sound that was played, in order, as a file under `assets/audio/`.
  List<String> get heard => [
    for (final call in _audio.callsOf('resume')) _fileOf(call.playerId),
  ];

  /// The sound effects that were loaded, played or not.
  Set<String> get loadedEffects => {
    for (final call in _audio.callsOf('setSourceUrl'))
      if ((call.arguments['url']! as String).contains('/sfx/'))
        (call.arguments['url']! as String).split('/sfx/').last,
  };

  /// The sound effects that were played, in order.
  List<String> get heardEffects => [
    for (final file in heard)
      if (file.startsWith('sfx/')) file.substring('sfx/'.length),
  ];

  /// Tells the app how long the music is and where it is now.
  void setMusicTime({required Duration length, required Duration position}) {
    _audio
      ..length = length
      ..position = position;
  }

  /// The calls of [method] to the players of the music, or of the effects.
  int musicCalls(String method) => _calls(method, 'music/');
  int effectCalls(String method) => _calls(method, 'sfx/');

  int _calls(String method, String folder) => _audio
      .callsOf(method)
      .where((call) => _fileOf(call.playerId).startsWith(folder))
      .length;

  /// The volumes the players of the file under `assets/audio/` were given,
  /// in order. An effect gets its volume each time it starts.
  List<double> volumesOf(String file) => [
    for (final call in _audio.callsOf('setVolume'))
      if (_fileOf(call.playerId) == file) call.arguments['volume']! as double,
  ];

  String _fileOf(String playerId) {
    final sources = _audio.callsOf('setSourceUrl', playerId: playerId);
    return sources.isEmpty
        ? ''
        : (sources.last.arguments['url']! as String).split('audio/').last;
  }
}

/// What is saved on the phone.
class SavedData {
  final Map<String, String> data = {};

  /// While it is true, every call fails.
  bool broken = false;

  /// Saves the settings the way version 1.0.0 did: the mutes only. The
  /// volumes, the track and the theme are written only when given.
  void saveSettings({
    bool soundMuted = false,
    bool musicMuted = false,
    int? soundVolume,
    int? musicVolume,
    String? musicTrack,
    String? theme,
  }) => data['settings'] = jsonEncode({
    'soundMuted': soundMuted,
    'musicMuted': musicMuted,
    'soundVolume': ?soundVolume,
    'musicVolume': ?musicVolume,
    'musicTrack': ?musicTrack,
    'theme': ?theme,
  });

  Map<String, String> read() =>
      broken ? throw PlatformException(code: 'broken') : data;
}

/// The preferences of the phone, in memory.
class _FakePreferences implements SharedPreferencesAsync {
  _FakePreferences(this._saved);

  final SavedData _saved;

  Map<String, String> get _data => _saved.read();

  @override
  Future<String?> getString(String key) async => _data[key];

  @override
  Future<void> setString(String key, String value) async => _data[key] = value;

  @override
  Future<void> remove(String key) async => _data.remove(key);

  @override
  Future<Set<String>> getKeys({Set<String>? allowList}) async =>
      _data.keys.toSet();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Keeps the lines of the log.
class MemoryLogger implements ILogger {
  final List<String> lines = [];

  @override
  void info(String message) => lines.add(message);

  @override
  void error(String message, AppError error) =>
      lines.add('$message: ${error.code}');
}

/// Always the same time, so every game starts from the same seed.
class _FixedClock implements IClock {
  const _FixedClock();

  @override
  DateTime now() => DateTime.utc(2026, 12, 10, 12);
}
