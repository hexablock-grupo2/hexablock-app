import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

/// Keeps the texts encrypted with the device's secure storage
/// (`flutter_secure_storage`): the Keystore on Android, the browser's crypto
/// on the web.
///
/// On Android, `resetOnError` makes the plugin drop what it can no longer
/// decrypt (for example after a restore on another phone) instead of failing
/// for good, so the player only has to log in again. It is the plugin's
/// default; it is set here so that a plugin update cannot change it.
final class SecureStorageKeyValueStore implements ISecureKeyValueStore {
  const SecureStorageKeyValueStore([
    FlutterSecureStorage storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(resetOnError: true),
    ),
  ]) : _storage = storage;

  final FlutterSecureStorage _storage;

  @override
  Future<Result<Optional<String>, AppError>> read(String key) async {
    try {
      final text = await _storage.read(key: key);
      return Success(text == null ? const Optional.empty() : Optional.of(text));
    } on Object {
      return const Failure(AdapterErrors.unreadableData);
    }
  }

  @override
  Future<Result<void, AppError>> write(String key, String text) async {
    try {
      await _storage.write(key: key, value: text);
      return const Success(null);
    } on Object {
      return const Failure(AppError.storageUnavailable());
    }
  }

  @override
  Future<Result<void, AppError>> delete(String key) async {
    try {
      await _storage.delete(key: key);
      return const Success(null);
    } on Object {
      return const Failure(AppError.storageUnavailable());
    }
  }

  @override
  Future<Result<List<String>, AppError>> keys() async {
    try {
      return Success((await _storage.readAll()).keys.toList());
    } on Object {
      return const Failure(AdapterErrors.unreadableData);
    }
  }
}
