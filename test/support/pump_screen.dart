import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/app/hexablock_app.dart';
import 'package:material_ui/material_ui.dart';

/// A small phone: 360 x 640 dp, the smallest screen the screens must fit.
const Size smallPhone = Size(360, 640);

/// Pumps [screen] inside the real app shell (theme, translations) on a screen
/// of [size] dp, in [locale]. It settles every animation unless [settle] is
/// false, which a screen that shows a spinner needs: a spinner never settles.
/// [textScale] is the text size the player chose in the system settings.
Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  Locale locale = const Locale('en'),
  Size size = smallPhone,
  bool settle = true,
  double textScale = 1.0,
}) async {
  setScreenSize(tester, size);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(HexaBlockApp(locale: locale, home: screen));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// The height of the Android buttons that cover the bottom of the screen.
const double systemBarHeight = 48;

/// Shows the Android system buttons over the bottom of the screen, as Android
/// 15 and newer do. Call it before [pumpScreen].
void showSystemBar(WidgetTester tester) {
  const padding = FakeViewPadding(bottom: systemBarHeight);
  tester.view
    ..padding = padding
    ..viewPadding = padding;
  addTearDown(tester.view.reset);
}

/// Sets the test surface to [size] logical pixels, restored after the test.
void setScreenSize(WidgetTester tester, Size size) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
