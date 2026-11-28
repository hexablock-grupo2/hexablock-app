import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/app/hexablock_app.dart';
import 'package:material_ui/material_ui.dart';

/// Pumps [screen] inside the real app shell (theme, translations) on a
/// phone-sized surface (Pixel 7, 411x914 dp) with a fixed [locale].
Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  Locale locale = const Locale('es'),
}) async {
  setPhoneSurface(tester);
  await tester.pumpWidget(HexaBlockApp(locale: locale, home: screen));
  await tester.pumpAndSettle();
}

/// Pixel 7 surface (411x914 dp), restored after the test.
void setPhoneSurface(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}
