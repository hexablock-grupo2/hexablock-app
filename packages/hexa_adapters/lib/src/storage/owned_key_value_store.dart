import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import 'key_value_store.dart';
import 'progress_owner.dart';

/// The part of the device that belongs to one owner (Decorator over
/// [IKeyValueStore]): it puts the owner's prefix in front of every key, so
/// the repository that uses it does not know about accounts.
final class OwnedKeyValueStore implements IKeyValueStore {
  /// The part of whoever is the owner at each call.
  OwnedKeyValueStore.ofCurrent(this._device, ProgressOwners owners)
    : _owner = owners.current;

  /// The part of [owner], even after another account logs in.
  OwnedKeyValueStore.of(this._device, ProgressOwner owner)
    : _owner = (() async => Success(owner));

  final IKeyValueStore _device;
  final Future<Result<ProgressOwner, AppError>> Function() _owner;

  @override
  @useResult
  Future<Result<Optional<String>, AppError>> read(String key) =>
      _with((prefix) => _device.read('$prefix$key'));

  @override
  @useResult
  Future<Result<void, AppError>> write(String key, String text) =>
      _with((prefix) => _device.write('$prefix$key', text));

  @override
  @useResult
  Future<Result<void, AppError>> delete(String key) =>
      _with((prefix) => _device.delete('$prefix$key'));

  /// The keys of the owner, without the prefix. An owner without prefix sees
  /// every key of the device; the ones of other accounts start with theirs.
  @override
  @useResult
  Future<Result<List<String>, AppError>> keys() => _with(
    (prefix) async => switch (await _device.keys()) {
      Failure(:final error) => Failure(error),
      Success(value: final all) => Success([
        for (final key in all)
          if (key.startsWith(prefix)) key.substring(prefix.length),
      ]),
    },
  );

  Future<Result<T, AppError>> _with<T>(
    Future<Result<T, AppError>> Function(String prefix) action,
  ) async => switch (await _owner()) {
    Failure(:final error) => Failure(error),
    Success(value: final owner) => await action(owner.keyPrefix),
  };
}
