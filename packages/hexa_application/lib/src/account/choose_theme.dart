import 'package:meta/meta.dart';

/// Command: choose the theme of the screens.
@immutable
final class ChooseTheme {
  const ChooseTheme(this.theme);

  /// The id of the theme, such as `paper`.
  final String theme;
}
