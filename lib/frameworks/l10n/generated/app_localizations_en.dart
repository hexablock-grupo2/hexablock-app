// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'HexaBlock Suite';

  @override
  String get homeSettingsTooltip => 'Settings';

  @override
  String get variantHintLines => 'Place pieces and complete lines on 3 axes';

  @override
  String get variantHintFit => 'Fit every piece into the closed shape';

  @override
  String get variantHintSort => 'Stack chips and merge same-colour stacks';

  @override
  String get variantHintMerge =>
      'Slide in 6 directions and merge equal numbers';

  @override
  String get homeLoadError => 'The games could not be loaded.';

  @override
  String get homeRetry => 'Retry';

  @override
  String get comingSoon => 'Coming soon';
}
