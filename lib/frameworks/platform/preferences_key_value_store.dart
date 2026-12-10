import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the texts in the device preferences (`shared_preferences`).
///
/// For settings, saved games and progress. Nothing here is secret: the tokens
/// go to [ISecureKeyValueStore].
final class PreferencesKeyValueStore implements IKeyValueStore {
  PreferencesKeyValueStore([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<Result<Optional<String>, AppError>> read(String key) async {
    try {
      final text = await _preferences.getString(key);
      return Success(text == null ? const Optional.empty() : Optional.of(text));
    } on Object {
      return const Failure(AdapterErrors.unreadableData);
    }
  }

  @override
  Future<Result<void, AppError>> write(String key, String text) async {
    try {
      await _preferences.setString(key, text);
      return const Success(null);
    } on Object {
      return const Failure(AppError.storageUnavailable());
    }
  }

  @override
  Future<Result<void, AppError>> delete(String key) async {
    try {
      await _preferences.remove(key);
      return const Success(null);
    } on Object {
      return const Failure(AppError.storageUnavailable());
    }
  }

  @override
  Future<Result<List<String>, AppError>> keys() async {
    try {
      return Success((await _preferences.getKeys()).toList());
    } on Object {
      return const Failure(AdapterErrors.unreadableData);
    }
  }
}
