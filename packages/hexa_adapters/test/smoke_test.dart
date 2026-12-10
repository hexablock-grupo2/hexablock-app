import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

/// Keeps the texts in memory, like a device that never fails.
final class _InMemoryStore implements IKeyValueStore {
  final Map<String, String> _texts = {};

  @override
  Future<Result<Optional<String>, AppError>> read(String key) async {
    final text = _texts[key];
    return Success(text == null ? const Optional.empty() : Optional.of(text));
  }

  @override
  Future<Result<void, AppError>> write(String key, String text) async {
    _texts[key] = text;
    return const Success(null);
  }

  @override
  Future<Result<void, AppError>> delete(String key) async {
    _texts.remove(key);
    return const Success(null);
  }

  @override
  Future<Result<List<String>, AppError>> keys() async =>
      Success(_texts.keys.toList());
}

void main() {
  test('should_load_the_same_settings_when_they_were_saved', () async {
    // Arrange
    final repository = LocalSettingsRepository(_InMemoryStore());
    const settings = UserSettings(
      language: Optional.of('es'),
      soundMuted: true,
      musicMuted: false,
    );

    // Act
    final saved = await repository.save(settings);
    final loaded = await repository.load();

    // Assert
    expect(saved.isSuccess, isTrue);
    expect(loaded, const Success<UserSettings, AppError>(settings));
  });
}
