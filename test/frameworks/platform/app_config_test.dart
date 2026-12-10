import 'package:flutter/foundation.dart';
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

    test('should_not_flag_an_invalid_url_when_no_dart_define_is_given', () {
      // Arrange

      // Act
      final config = AppConfig.fromEnvironment();

      // Assert
      expect(config.hasInvalidUrl, isFalse);
    });

    test('should_answer_offline_without_a_flag_when_the_url_is_blank', () {
      // Arrange

      // Act
      final config = AppConfig.fromApiBaseUrl('   ');

      // Assert
      expect(config.isOffline, isTrue);
      expect(config.hasInvalidUrl, isFalse);
    });

    test('should_keep_the_url_when_it_is_an_https_address', () {
      // Arrange

      // Act
      final config = AppConfig.fromApiBaseUrl(
        ' https://api.example.com/v1 ',
        allowHttp: false,
      );

      // Assert
      expect(config.isOffline, isFalse);
      expect(config.hasInvalidUrl, isFalse);
      expect(
        config.apiBaseUrl,
        Optional.of(Uri.parse('https://api.example.com/v1')),
      );
    });

    test('should_answer_offline_and_flag_it_when_http_is_not_allowed', () {
      // Arrange

      // Act
      final config = AppConfig.fromApiBaseUrl(
        'http://api.example.com',
        allowHttp: false,
      );

      // Assert
      expect(config.isOffline, isTrue);
      expect(config.hasInvalidUrl, isTrue);
    });

    test('should_keep_the_url_when_http_is_allowed', () {
      // Arrange

      // Act
      final config = AppConfig.fromApiBaseUrl(
        'http://localhost:3000',
        allowHttp: true,
      );

      // Assert
      expect(
        config.apiBaseUrl,
        Optional.of(Uri.parse('http://localhost:3000')),
      );
    });

    test('should_allow_http_only_in_debug_builds_when_not_told_otherwise', () {
      // Arrange

      // Act
      final config = AppConfig.fromApiBaseUrl('http://localhost:3000');

      // Assert
      expect(config.isOffline, !kDebugMode);
    });

    test(
      'should_answer_offline_and_flag_it_when_the_url_is_not_a_web_address',
      () {
        // Arrange
        const wrong = [
          'api.example.com',
          '/v1',
          'ftp://example.com',
          'https://',
        ];

        // Act
        final configs = wrong
            .map((text) => AppConfig.fromApiBaseUrl(text, allowHttp: true))
            .toList();

        // Assert
        expect(configs.every((config) => config.isOffline), isTrue);
        expect(configs.every((config) => config.hasInvalidUrl), isTrue);
      },
    );
  });
}
