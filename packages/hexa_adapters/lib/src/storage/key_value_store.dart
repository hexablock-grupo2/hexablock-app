import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/adapter_errors.dart';

/// A place on the device that keeps texts, each one under a key.
///
/// The repositories save through it, so this layer does not know which
/// library keeps the data: layer 4 implements it with the preferences or
/// with the secure storage, and the composition root chooses.
///
/// It never throws because of the device. When the device cannot write, the
/// answer is [AppError.storageUnavailable] and what was saved stays; when it
/// cannot read, the answer is [AdapterErrors.unreadableData].
abstract interface class IKeyValueStore {
  /// The text saved under [key], or empty when there is none.
  @useResult
  Future<Result<Optional<String>, AppError>> read(String key);

  /// Saves [text] under [key], in place of the one before.
  @useResult
  Future<Result<void, AppError>> write(String key, String text);

  /// Deletes what is saved under [key]. It works also when there is nothing.
  @useResult
  Future<Result<void, AppError>> delete(String key);

  /// Every key with something saved, without any order.
  @useResult
  Future<Result<List<String>, AppError>> keys();
}
