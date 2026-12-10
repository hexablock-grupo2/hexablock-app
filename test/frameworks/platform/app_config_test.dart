import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/platform/app_config.dart';

void main() {
  group('AppConfig', () {
    test('should_answer_offline_when_no_dart_define_is_given', () {
      // Arrange

      // Act
      final config = AppConfig.fromEnvironment();

      // Assert
      expect(config.isOffline, isTrue);
      expect(config.apiBaseUrl, const Optional<Uri>.empty());
    });

    test('should_answer_offline_when_the_url_is_blank', () {
      // Arrange

      // Act
      final config = AppConfig.fromApiBaseUrl('   ');

      // Assert
      expect(config.isOffline, isTrue);
    });

    test('should_keep_the_url_when_it_is_an_https_address', () {
      // Arrange

      // Act
      final config = AppConfig.fromApiBaseUrl('https://api.example.com/v1');

      // Assert
      expect(config.isOffline, isFalse);
      expect(
        config.apiBaseUrl,
        Optional.of(Uri.parse('https://api.example.com/v1')),
      );
    });

    test('should_keep_the_url_when_it_is_a_local_http_address', () {
      // Arrange

      // Act
      final config = AppConfig.fromApiBaseUrl(' http://10.0.2.2:3000 ');

      // Assert
      expect(config.apiBaseUrl, Optional.of(Uri.parse('http://10.0.2.2:3000')));
    });

    test('should_answer_offline_when_the_url_is_not_a_web_address', () {
      // Arrange
      const wrong = ['api.example.com', '/v1', 'ftp://example.com', 'http://'];

      // Act
      final configs = wrong.map(AppConfig.fromApiBaseUrl);

      // Assert
      expect(configs.every((config) => config.isOffline), isTrue);
    });
  });
}
