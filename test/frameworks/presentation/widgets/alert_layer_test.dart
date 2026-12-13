import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/app/hexablock_app.dart';
import 'package:hexablock_app/frameworks/presentation/widgets/alert_layer.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_screen.dart';

/// Pumps the app shell with [home] and answers the key of its alert layer.
Future<GlobalKey<AlertLayerState>> _pump(
  WidgetTester tester, {
  Widget home = const Scaffold(),
  Size size = smallPhone,
}) async {
  setScreenSize(tester, size);
  final key = GlobalKey<AlertLayerState>();
  await tester.pumpWidget(HexaBlockApp(alertKey: key, home: home));
  await tester.pumpAndSettle();
  return key;
}

Future<void> _show(
  WidgetTester tester,
  GlobalKey<AlertLayerState> key,
  String text,
) async {
  key.currentState!.show(text);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('should_show_the_text_when_an_alert_is_shown', (tester) async {
    // Arrange
    final key = await _pump(tester);

    // Act
    await _show(tester, key, 'Something happened.');

    // Assert
    expect(find.text('Something happened.'), findsOneWidget);
    expect(find.byKey(AlertLayer.cardKey), findsOneWidget);
  });

  for (final (kind, sounds, warns) in [
    (AlertKind.warning, [AlertLayer.warningSound], true),
    (AlertKind.information, <String>[], false),
  ]) {
    testWidgets('should_look_and_sound_like_its_kind_when_it_is_${kind.name}', (
      tester,
    ) async {
      // Arrange
      final heard = <String>[];
      final key = GlobalKey<AlertLayerState>();
      await tester.pumpWidget(
        HexaBlockApp(
          alertKey: key,
          playSound: heard.add,
          home: const Scaffold(),
        ),
      );

      // Act
      key.currentState!.show('News.', kind: kind);
      await tester.pumpAndSettle();

      // Assert
      expect(heard, sounds);
      expect(find.text('!'), warns ? findsOneWidget : findsNothing);
      expect(
        find.byIcon(Icons.check_rounded),
        warns ? findsNothing : findsOneWidget,
      );
    });
  }

  testWidgets('should_hide_the_card_when_its_time_is_over', (tester) async {
    // Arrange
    final key = await _pump(tester);
    await _show(tester, key, 'Gone soon.');

    // Act
    await tester.pump(const Duration(milliseconds: 3400));
    final stillThere = find.text('Gone soon.').evaluate().isNotEmpty;
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // Assert
    expect(stillThere, isTrue);
    expect(find.text('Gone soon.'), findsNothing);
    expect(find.byKey(AlertLayer.cardKey), findsNothing);
  });

  testWidgets('should_replace_the_text_when_a_new_alert_comes', (tester) async {
    // Arrange
    final key = await _pump(tester);
    await _show(tester, key, 'First.');
    await tester.pump(const Duration(milliseconds: 3000));

    // Act
    await _show(tester, key, 'Second.');
    await tester.pump(const Duration(milliseconds: 1000));

    // Assert
    expect(find.text('First.'), findsNothing);
    expect(find.text('Second.'), findsOneWidget);
  });

  testWidgets('should_be_no_wider_than_its_text_when_the_text_is_short', (
    tester,
  ) async {
    // Arrange
    final key = await _pump(tester);

    // Act
    await _show(tester, key, 'Oops');

    // Assert
    const padding = 2 * 14;
    const icon = 20 + 8;
    final text = tester.getSize(find.text('Oops'));
    final card = tester.getSize(find.byKey(AlertLayer.cardKey));
    expect(card.width, closeTo(text.width + padding + icon, 0.5));
    expect(card.height, 36);
  });

  testWidgets('should_be_centred_under_the_top_bar_when_a_card_is_shown', (
    tester,
  ) async {
    // Arrange
    final key = await _pump(tester);

    // Act
    await _show(tester, key, 'Oops');

    // Assert
    final card = tester.getRect(find.byKey(AlertLayer.cardKey));
    expect(card.center.dx, closeTo(smallPhone.width / 2, 0.5));
    expect(card.top, kToolbarHeight + 8);
  });

  testWidgets('should_wrap_when_the_text_is_long', (tester) async {
    // Arrange
    final key = await _pump(tester);
    final long = List.filled(40, 'word').join(' ');

    // Act
    await _show(tester, key, long);

    // Assert
    final card = tester.getSize(find.byKey(AlertLayer.cardKey));
    expect(card.width, smallPhone.width - 32);
    expect(card.height, greaterThan(36));
    expect(tester.takeException(), isNull);
  });

  testWidgets('should_not_be_wider_than_398_when_the_screen_is_wide', (
    tester,
  ) async {
    // Arrange
    final key = await _pump(tester, size: const Size(900, 500));

    // Act
    await _show(tester, key, List.filled(60, 'word').join(' '));

    // Assert
    final card = tester.getSize(find.byKey(AlertLayer.cardKey));
    expect(card.width, 398);
  });

  testWidgets('should_keep_the_card_when_the_screen_changes', (tester) async {
    // Arrange
    final key = await _pump(
      tester,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('Second screen')),
              ),
            ),
            child: const Text('Go'),
          ),
        ),
      ),
    );
    await _show(tester, key, 'Still here.');

    // Act
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('Second screen'), findsOneWidget);
    expect(find.text('Still here.'), findsOneWidget);
  });

  testWidgets('should_stay_above_every_screen_when_a_card_is_shown', (
    tester,
  ) async {
    // Arrange
    final key = await _pump(tester);

    // Act
    await _show(tester, key, 'On top.');

    // Assert
    final card = find.byKey(AlertLayer.cardKey);
    expect(
      find.descendant(of: find.byType(AlertLayer), matching: card),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(Navigator), matching: card),
      findsNothing,
    );
  });

  testWidgets('should_let_touches_through_when_a_card_is_shown', (
    tester,
  ) async {
    // Arrange
    var taps = 0;
    final key = await _pump(
      tester,
      home: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => taps++,
        child: const SizedBox.expand(),
      ),
    );
    await _show(tester, key, 'Do not block.');

    // Act
    await tester.tap(find.byKey(AlertLayer.cardKey), warnIfMissed: false);

    // Assert
    expect(taps, 1);
  });

  testWidgets('should_announce_the_text_when_a_card_is_shown', (tester) async {
    // Arrange
    final handle = tester.ensureSemantics();
    final key = await _pump(tester);

    // Act
    await _show(tester, key, 'Read me.');

    // Assert
    final node = tester.getSemantics(find.text('Read me.'));
    expect(node.getSemanticsData().label, contains('Read me.'));
    expect(
      tester
          .getSemantics(find.byKey(AlertLayer.cardKey))
          .getSemanticsData()
          .flagsCollection
          .isLiveRegion,
      isTrue,
    );
    handle.dispose();
  });

  testWidgets('should_not_crash_when_the_app_closes_with_a_card_shown', (
    tester,
  ) async {
    // Arrange
    final key = await _pump(tester);
    await _show(tester, key, 'Bye.');

    // Act
    await tester.pumpWidget(const SizedBox());

    // Assert
    expect(tester.takeException(), isNull);
  });

  testWidgets('should_show_celebration_and_play_sound_when_celebrate_called', (
    tester,
  ) async {
    // Arrange
    final heard = <String>[];
    final key = GlobalKey<AlertLayerState>();
    await tester.pumpWidget(
      HexaBlockApp(alertKey: key, playSound: heard.add, home: const Scaffold()),
    );

    // Act
    key.currentState!.celebrate('Theme unlocked: Neon!');
    await tester.pump(const Duration(milliseconds: 300));

    // Assert
    expect(heard, [AlertLayer.celebrationSound]);
    expect(find.byKey(AlertLayer.celebrationKey), findsOneWidget);
    expect(find.text('Theme unlocked: Neon!'), findsOneWidget);

    // Auto-hides after stay duration
    await tester.pump(const Duration(milliseconds: 4100));
    await tester.pumpAndSettle();
    expect(find.byKey(AlertLayer.celebrationKey), findsNothing);
  });

  testWidgets('should_let_touches_through_when_a_celebration_is_shown', (
    tester,
  ) async {
    // Arrange
    var taps = 0;
    final key = await _pump(
      tester,
      home: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => taps++,
        child: const SizedBox.expand(),
      ),
    );
    key.currentState!.celebrate('Unlocked!');
    await tester.pump(const Duration(milliseconds: 400));

    // Act
    await tester.tap(
      find.byKey(AlertLayer.celebrationKey),
      warnIfMissed: false,
    );

    // Assert
    expect(taps, 1);

    // Let timer complete cleanly before test ends.
    await tester.pump(const Duration(milliseconds: 4200));
    await tester.pumpAndSettle();
  });
}
