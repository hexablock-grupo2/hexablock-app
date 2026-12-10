import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/adapter_errors.dart';
import 'json_reading.dart';
import 'key_value_store.dart';

/// Whose progress is saved on the device: an account, or the guest while
/// nobody has ever logged in.
///
/// [toString] is not overridden on purpose, so an account id never ends up
/// in a log.
@immutable
final class ProgressOwner {
  /// Nobody has ever logged in on this device.
  const ProgressOwner.guest() : id = '', _isFirst = true;

  /// The account [id]. The first account that logged in on this device takes
  /// the place of the guest, so it also has what was played before.
  const ProgressOwner.account(this.id, {required this._isFirst});

  /// The id of the account. Empty for the guest, so it is never the id of an
  /// account.
  final String id;

  final bool _isFirst;

  /// What goes in front of the keys of this owner's data. The guest and the
  /// first account share the keys without prefix.
  String get keyPrefix => _isFirst ? '' : 'account.$id.';

  @override
  bool operator ==(Object other) =>
      other is ProgressOwner && other.id == id && other._isFirst == _isFirst;

  @override
  int get hashCode => Object.hash(id, _isFirst);
}

/// Remembers on the device who owns the progress, under `progress-owner`.
///
/// Only a login changes it. After a logout or an expired session the last
/// account is still the owner: its progress stays on the screen and the
/// player goes on offline.
///
/// The first account inherits the guest's progress without copying anything:
/// the record says that the keys without prefix are now its own. That is one
/// write, so it cannot be left half done or happen twice.
final class ProgressOwners {
  ProgressOwners(this._device);

  static const String _key = 'progress-owner';

  final IKeyValueStore _device;

  /// The owner now. A record that cannot be read is a failure
  /// ([AdapterErrors.unreadableData]), never the guest: that could give one
  /// player's progress to another.
  @useResult
  Future<Result<ProgressOwner, AppError>> current() async =>
      switch (await _record()) {
        Failure(:final error) => Failure(error),
        Success(value: Empty()) => const Success(ProgressOwner.guest()),
        Success(value: Present(value: (:final current, :final first))) =>
          Success(ProgressOwner.account(current, isFirst: current == first)),
      };

  /// Makes the account [id] the owner. The data of the others stays saved.
  @useResult
  Future<Result<void, AppError>> changeTo(String id) async {
    switch (await _record()) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final saved):
        final first = switch (saved) {
          Present(:final value) => value.first,
          Empty() => id,
        };
        return _device.write(_key, jsonEncode({'current': id, 'first': first}));
    }
  }

  Future<Result<Optional<({String current, String first})>, AppError>>
  _record() async => switch (await readSavedJson(_device, _key)) {
    Failure(:final error) => Failure(error),
    Success(value: Empty()) => const Success(Optional.empty()),
    Success(
      value: Present(
        value: {'current': final String current, 'first': final String first},
      ),
    ) =>
      Success(Optional.of((current: current, first: first))),
    Success() => const Failure(AdapterErrors.unreadableData),
  };
}
