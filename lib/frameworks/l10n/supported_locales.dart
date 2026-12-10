import 'package:flutter/widgets.dart';

/// Languages the app ships (statement §5.1.11: at least Spanish and English).
///
/// Order matters: when the device language is not supported, Flutter's
/// default resolution picks the first entry, so English is the fallback.
const List<Locale> appSupportedLocales = [Locale('en'), Locale('es')];
