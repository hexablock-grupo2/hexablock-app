import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/adapter_errors.dart';
import '../shared/json_support.dart';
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
///
/// A damaged record blocks everything that asks for the owner until the next
/// login replaces it.
final class ProgressOwners {
  ProgressOwners(this._device);

  static const String _key = 'progress-owner';

  final IKeyValueStore _device;

  /// The owner now. A record that cannot be read is a failure
  /// ([AdapterErrors.unreadableData]), never the guest: that could give one
  /// player's progress to another. The next login repairs it ([changeTo]).
  @useResult
  Future<Result<ProgressOwner, AppError>> current() async =>
      switch (await _device.read(_key)) {
        Failure(:final error) => Failure(error),
        Success(value: Empty()) => const Success(ProgressOwner.guest()),
        Success(value: Present(value: final text)) => switch (_decode(text)) {
          Present(value: (:final current, :final first)) => Success(
            ProgressOwner.account(current, isFirst: current == first),
          ),
          Empty() => const Failure(AdapterErrors.unreadableData),
        },
      };

  /// Makes the account [id] the owner. The data of the others stays saved.
  ///
  /// A record that is not valid is replaced, so a login repairs it. The new
  /// one has no first account (`first` is empty, which is never an id), so
  /// nobody inherits the keys without prefix: they stay with the old first
  /// account. A device that cannot read fails and nothing is overwritten.
  @useResult
  Future<Result<void, AppError>> changeTo(String id) async {
    switch (await _device.read(_key)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final saved):
        final first = switch (saved) {
          Empty() => id,
          Present(value: final text) => switch (_decode(text)) {
            Present(:final value) => value.first,
            Empty() => '',
          },
        };
        return _device.write(_key, jsonEncode({'current': id, 'first': first}));
    }
  }

  /// The record in [text], or empty when it is not one.
  static Optional<({String current, String first})> _decode(String text) =>
      switch (readJsonObject(text)) {
        Present(
          value: {'current': final String current, 'first': final String first},
        ) =>
          Optional.of((current: current, first: first)),
        _ => const Optional.empty(),
      };
}
