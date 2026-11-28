import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/board_view.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_variant_catalog.dart';
import 'package:hexablock_app/adapters/presentation/home/home_view_model.dart';
import 'package:hexablock_app/adapters/presentation/home/variant_card_view.dart';
import 'package:hexablock_app/adapters/presentation/home/variant_catalog.dart';
import 'package:hexablock_app/frameworks/app/hexablock_app.dart';
import 'package:hexablock_app/frameworks/presentation/home/home_screen.dart';
import 'package:hexablock_app/main.dart' show variantHints;
import 'package:material_ui/material_ui.dart';

class _FailOnceCatalog implements IVariantCatalog {
  var _calls = 0;

  @override
  Future<List<VariantCardView>> loadVariants() async {
    if (_calls++ == 0) throw Exception('offline');
    return const [
      VariantCardView(
        id: 'hexa-lines',
        title: 'HEXA LINES',
        preview: BoardView([]),
      ),
    ];
  }
}

/// Pumps the home screen on a phone-sized surface (Pixel 7, 411x914 dp).
Future<void> _pumpHome(
  WidgetTester tester, {
  IVariantCatalog catalog = const FakeVariantCatalog(),
  Locale locale = const Locale('es'),
  void Function(VariantCardView variant)? onOpenVariant,
  VoidCallback? onOpenSettings,
}) async {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    HexaBlockApp(
      locale: locale,
      home: HomeScreen(
        viewModel: HomeViewModel(catalog),
        variantHints: variantHints,
        onOpenVariant: onOpenVariant ?? (_) {},
        onOpenSettings: onOpenSettings ?? () {},
        onOpenLeaderboard: () {},
        onOpenAccount: () {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('should_show_the_four_variant_buttons_when_catalog_loads', (
    tester,
  ) async {
    // Arrange
    const titles = ['HEXA LINES', 'HEXA FIT', 'HEXA SORT', 'HEXA MERGE'];

    // Act
    await _pumpHome(tester);

    // Assert
    expect(find.text('HexaBlock Suite'), findsOneWidget);
    for (final title in titles) {
      expect(find.widgetWithText(FilledButton, title), findsOneWidget);
    }
  });

  testWidgets('should_show_spanish_hints_when_locale_is_spanish', (
    tester,
  ) async {
    // Arrange
    const locale = Locale('es');

    // Act
    await _pumpHome(tester, locale: locale);

    // Assert
    expect(
      find.text('Coloca piezas y completa líneas en 3 ejes'),
      findsOneWidget,
    );
    expect(
      find.text('Desliza en 6 direcciones y fusiona números iguales'),
      findsOneWidget,
    );
  });

  testWidgets('should_show_english_hints_when_locale_is_english', (
    tester,
  ) async {
    // Arrange
    const locale = Locale('en');

    // Act
    await _pumpHome(tester, locale: locale);

    // Assert
    expect(find.text('Fit every piece into the closed shape'), findsOneWidget);
  });

  testWidgets('should_report_variant_id_when_its_button_is_tapped', (
    tester,
  ) async {
    // Arrange
    String? opened;
    await _pumpHome(tester, onOpenVariant: (v) => opened = v.id);

    // Act
    await tester.tap(find.widgetWithText(FilledButton, 'HEXA SORT'));
    await tester.pump();

    // Assert
    expect(opened, 'hexa-sort');
  });

  testWidgets('should_open_settings_when_settings_button_is_tapped', (
    tester,
  ) async {
    // Arrange
    var settingsOpened = false;
    await _pumpHome(tester, onOpenSettings: () => settingsOpened = true);

    // Act
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pump();

    // Assert
    expect(settingsOpened, isTrue);
  });

  testWidgets('should_show_variants_when_retry_is_tapped_after_failure', (
    tester,
  ) async {
    // Arrange
    await _pumpHome(tester, catalog: _FailOnceCatalog());
    expect(find.text('No se pudieron cargar los juegos.'), findsOneWidget);

    // Act
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    // Assert
    expect(find.widgetWithText(FilledButton, 'HEXA LINES'), findsOneWidget);
  });
}
