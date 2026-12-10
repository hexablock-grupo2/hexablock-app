import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/widgets.dart' show LocalizationsDelegate;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;

import 'generated/app_localizations.dart';

/// Delegates for MaterialApp.localizationsDelegates.
///
/// Replaces the generated `AppLocalizations.localizationsDelegates`: in Flutter
/// 3.50 the gen-l10n template still lists the deprecated Material and Cupertino
/// delegates from flutter_localizations, which the material_ui MaterialApp does
/// not accept. Switch back to the generated list once the template is updated.
const List<LocalizationsDelegate<Object>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];
