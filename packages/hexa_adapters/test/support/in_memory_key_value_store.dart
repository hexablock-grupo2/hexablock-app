import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

/// A [IKeyValueStore] that keeps its texts in memory: the "device" of the
/// repository tests. It fails like a real device does, when a test asks it
/// to: [failWrites] answers `storage-unavailable` and [failReads] answers
/// `unreadable-data`.
class InMemoryKeyValueStore implements IKeyValueStore {
  /// What is saved, by key.
  final Map<String, String> texts = {};

  bool failWrites = false;
  bool failReads = false;

  /// The keys that cannot be written, even when the others can.
  final Set<String> failWritesOf = {};

  /// Replaces every saved text with [text], as a damaged device would.
  void corruptAll(String text) {
    for (final key in texts.keys.toList()) {
      texts[key] = text;
    }
  }

  @override
  Future<Result<Optional<String>, AppError>> read(String key) async {
    if (failReads) {
      return const Failure(AdapterErrors.unreadableData);
    }
    final text = texts[key];
    return Success(text == null ? const Optional.empty() : Optional.of(text));
  }

  @override
  Future<Result<void, AppError>> write(String key, String text) async {
    if (failWrites || failWritesOf.contains(key)) {
      return const Failure(AppError.storageUnavailable());
    }
    texts[key] = text;
    return const Success(null);
  }

  @override
  Future<Result<void, AppError>> delete(String key) async {
    if (failWrites) {
      return const Failure(AppError.storageUnavailable());
    }
    texts.remove(key);
    return const Success(null);
  }

  @override
  Future<Result<List<String>, AppError>> keys() async {
    if (failReads) {
      return const Failure(AdapterErrors.unreadableData);
    }
    return Success(texts.keys.toList());
  }
}

/// The same store, typed as the one for secrets.
final class InMemorySecureKeyValueStore extends InMemoryKeyValueStore
    implements ISecureKeyValueStore {}
