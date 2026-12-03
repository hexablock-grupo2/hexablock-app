import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

/// Command: change the game's language.
@immutable
final class ChangeLanguage {
  const ChangeLanguage(this.language);

  /// A language code such as `es`, or empty to follow the device.
  final Optional<String> language;
}
