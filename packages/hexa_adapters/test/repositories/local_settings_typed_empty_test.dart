import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

/// A store that keeps the texts in memory.
final class _MemoryStore implements IKeyValueStore {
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

/// The settings that [repository] loads, failing the test if it cannot load.
Future<UserSettings> _load(LocalSettingsRepository repository) async {
  final loaded = await repository.load();
  expect(loaded, isA<Success<UserSettings, AppError>>());
  return (loaded as Success<UserSettings, AppError>).value;
}

void main() {
  group('LocalSettingsRepository', () {
    // The only test that fails without the readOptionalField fix.
    test('should_read_empty_optional_with_the_field_type_when_field_is_'
        'missing', () async {
      // Arrange
      final repository = LocalSettingsRepository(_MemoryStore());
      final saved = await repository.save(const UserSettings.defaults());
      expect(saved, isA<Success<void, AppError>>());

      // Act
      final settings = await _load(repository);

      // Assert
      expect(settings.language.runtimeType, equals(Empty<String>));
    });

    test(
      'should_equal_defaults_when_settings_saved_without_language',
      () async {
        // Arrange
        final repository = LocalSettingsRepository(_MemoryStore());
        final saved = await repository.save(const UserSettings.defaults());
        expect(saved, isA<Success<void, AppError>>());

        // Act
        final settings = await _load(repository);

        // Assert
        expect(settings, equals(const UserSettings.defaults()));
      },
    );
  });
}
