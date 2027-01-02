// Smoke test for the Career screens: every tab builds without layout errors
// on a phone landscape and a desktop window.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:badminton_pro/model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:badminton_pro/career_store.dart';
import 'package:badminton_pro/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  setUpAll(
    () async => Body.loadAthletes(await rootBundle.load('assets/athletes.bin')),
  );

  // Road swaps the header to Tour map, Calendar and Journal; the back arrow
  // (null) returns to the main menu. The Store swaps it to
  // each kind of gear.
  const pages = [
    'Road',
    'Calendar',
    null,
    'Store',
    null,
    'Rankings',
    'Event standings',
    null,
    'Road',
    'Journal',
    null,
  ];

  for (final size in const [Size(740, 360), Size(844, 390), Size(1280, 800)]) {
    testWidgets('career tabs build at ${size.width.toInt()}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dir = await tester.runAsync(
        () => Directory.systemTemp.createTemp('career_ui'),
      );
      await tester.runAsync(() async {
        await databaseFactory.setDatabasesPath(dir!.path);
        final store = await CareerStore.open();
        await store.create('Smoke', 'VN', 'AS', 'MS', 0, leftHanded: false);
        await store.db.close();
      });

      WidgetController.hitTestWarningShouldBeFatal = true;
      Future<void> press(Finder f) async {
        await tester.ensureVisible(f.first);
        await tester.pump();
        await tester.tap(f.first);
      }

      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tester.pumpWidget(
        MaterialApp(theme: ThemeData.dark(), home: const CareerMenu()),
      );
      await settle();
      // A saved career opens straight into the hub, with Quick Match there.
      expect(find.textContaining('Continue'), findsNothing);
      expect(find.text('Smoke'), findsWidgets);
      expect(find.text('QUICK MATCH'), findsOneWidget);
      for (final title in pages) {
        await press(
          title == null
              ? find.byIcon(Icons.arrow_back_rounded)
              : find.widgetWithText(TextButton, title),
        );
        await settle();
        await tester.pump(const Duration(seconds: 1));
        if (title == 'Store') {
          // The class tabs narrow the rail, which shows four cards at once.
          const classes = {
            'Shoes': ['Basic', 'Rare', 'Mythic', 'All gear'],
            'Kit': <String>[],
            'Accessory': ['On the body', 'Bags', 'Courtside', 'All gear'],
            'Drink': ['Light boost', 'Top boost', 'All gear'],
            'Racket': [
              'Rare',
              'Legendary',
              'All gear',
              // Nothing for \$100: the empty shelf offers a way back.
              'Affordable',
              'Affordable',
            ],
          };
          for (final MapEntry(key: cat, value: grades) in classes.entries) {
            await press(find.widgetWithText(TextButton, cat));
            await settle();
            for (final grade in grades) {
              await press(find.widgetWithText(TextButton, grade));
              await settle();
            }
          }
          // The club's loan racket has no price; the cheapest is $750.
          expect(find.textContaining(r'$750'), findsOneWidget);
          // The last row of the plate dyes the racket; the loan one for free.
          final row = find.bySemanticsLabel(RegExp('^Main colour'));
          await tester.tapAt(const Offset(110, 200));
          await settle();
          expect(find.text('Original'), findsOneWidget);
          final at = tester.getRect(row);
          await tester.tapAt(at.centerLeft + Offset(at.width * 1.5 / 12, 6));
          await settle();
          expect(find.text('Ruby'), findsOneWidget);
          Navigator.of(tester.element(row)).pop();
          await settle();
          expect(row, findsNothing);
          Finder arrow(IconData icon) => find.widgetWithIcon(InkWell, icon);
          expect(arrow(Icons.chevron_left_rounded), findsNothing);
          await press(arrow(Icons.chevron_right_rounded));
          await settle();
          expect(arrow(Icons.chevron_left_rounded), findsOneWidget);
        }
      }
      expect(find.textContaining('CAREER ROAD'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
    });
  }

  testWidgets('creating a player opens the career home', (tester) async {
    tester.view.physicalSize = const Size(740, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    WidgetController.hitTestWarningShouldBeFatal = true;
    final dir = await tester.runAsync(
      () => Directory.systemTemp.createTemp('career_new'),
    );
    await tester.runAsync(() => databaseFactory.setDatabasesPath(dir!.path));
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(
      MaterialApp(theme: ThemeData.dark(), home: const CareerMenu()),
    );
    await settle();
    expect(find.text('Enter a name to begin'), findsOneWidget);
    await tester.tap(find.text('Female'));
    await tester.tap(find.text('Left'));
    await tester.pump();
    // The looks have a page of their own; out here is only the form.
    expect(find.text('Hair'), findsNothing);
    Future<void> turn() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    // One button goes round the six views, back to the whole player.
    for (final view in const [
      'Full',
      'Head',
      'Chest',
      'Back',
      'Arms',
      'Legs',
    ]) {
      expect(find.byTooltip(view), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('views')));
      await turn();
    }
    expect(find.byTooltip('Full'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('editLook')));
    await turn();
    // Every part can be chosen; the dice make up all of them.
    for (final (page, parts) in const [
      ('Body', ['Slim', 'Heavy']),
      ('Face', ['Eyes', 'Nose', 'Ears', 'Large']),
      ('Hair', []),
    ]) {
      await tester.tap(find.text(page));
      await tester.pump(const Duration(milliseconds: 400));
      for (final part in parts) {
        // The strip opens at what the dice chose, which may be far along.
        // and only what is near is built: go back to its start, then along.
        if (find.text(part).evaluate().isEmpty) {
          final strip = find.descendant(
            of: find.byType(GridView),
            matching: find.byType(Scrollable),
          );
          tester.state<ScrollableState>(strip).position.jumpTo(0);
          await tester.pump();
          await tester.scrollUntilVisible(
            find.text(part),
            80,
            scrollable: strip,
          );
        }
        await tester.ensureVisible(find.text(part));
        await tester.pump();
        await tester.tap(find.text(part));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull, reason: page);
    }
    expect(find.text('Beard'), findsNothing);
    // Every part can be looked at.
    for (final part in const [
      'Head',
      'Chest',
      'Back',
      'Arms',
      'Legs',
      'Full',
    ]) {
      await tester.tap(find.text(part));
      await tester.pump(const Duration(milliseconds: 200));
    }
    // The board holds every move of the match, in this very page.
    await tester.tap(find.text('Motion'));
    await tester.pump(const Duration(milliseconds: 400));
    for (final (kind, moves) in const [
      (
        'Footwork',
        ['Ready', 'Walk', 'Run', 'Side step', 'Split step', 'Leave it'],
      ),
      (
        'Strokes',
        ['Clear', 'Drop', 'Smash', 'Save', 'Block', 'Serve', 'Receive'],
      ),
      ('Tricks', ['Two-beat clear', 'Smash feint', 'Jump slice']),
      ('Celebration', ['Handshake', 'Victory']),
    ]) {
      await tester.tap(find.text(kind));
      await tester.pump(const Duration(milliseconds: 100));
      for (final move in moves) {
        await tester.tap(find.text(move));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(tester.takeException(), isNull, reason: move);
        expect(tester.hasRunningAnimations, isTrue, reason: move);
      }
    }
    // Played by itself it goes on to the next move.
    await tester.tap(find.text('Play all'));
    await tester.pump();
    expect(find.text('Ready'), findsOneWidget);
    for (var i = 0; i < 460; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Net drop'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();
    expect(find.text('Play all'), findsNothing);
    // At rest again nothing is drawn anew.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.hasRunningAnimations, isFalse);
    await tester.tap(find.text('Random'));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await turn();
    expect(find.text('Hair'), findsNothing);
    await tester.tap(find.text('Enter a name to begin'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const ValueKey('nationPicker')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('CHOOSE NATION'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      ),
      'ICE',
    );
    await tester.pump();
    await tester.tap(find.text('Iceland'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('CHOOSE NATION'), findsNothing);
    expect(find.text('Iceland'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('playerName')), 'Lan');
    tester.testTextInput.hide();
    await tester.pump();
    await tester.tap(find.text('Begin career'));
    await settle();
    expect(find.textContaining('CAREER ROAD'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
  });
}
