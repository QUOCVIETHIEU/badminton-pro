// A language chosen in the settings is seen at once on the page below them.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:badminton_pro/career_store.dart';
import 'package:badminton_pro/main.dart';
import 'package:badminton_pro/model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  setUpAll(
    () async => Body.loadAthletes(await rootBundle.load('assets/athletes.bin')),
  );

  for (final (made, english, vietnamese) in const [
    (
      false,
      ['Body', 'Face', 'Hair', 'PLAYER NAME', 'RACKET HAND', 'SEX', 'Random'],
      ['Cơ thể', 'Khuôn mặt', 'TÊN TUYỂN THỦ', 'TAY THUẬN', 'Ngẫu nhiên'],
    ),
    (
      true,
      ['RACKET', 'SHOES', 'QUICK MATCH', 'NEXT MILESTONE', 'Register now'],
      ['VỢT', 'GIÀY', 'ĐẤU NHANH', 'MỤC TIÊU TIẾP THEO', 'Đăng ký ngay'],
    ),
  ]) {
    testWidgets('${made ? 'home' : 'creation'} follows the language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        final dir = await Directory.systemTemp.createTemp('language');
        await databaseFactory.setDatabasesPath(dir.path);
        if (!made) return;
        final store = await CareerStore.open();
        await store.create('Smoke', 'VN', 'AS', 'MS', 0, leftHanded: false);
        await store.db.close();
      });
      Future<void> settle() async {
        for (var i = 0; i < 8; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      Future<void> choose(String language) async {
        await tester.tap(find.byIcon(Icons.settings_rounded).first);
        await settle();
        await tester.tap(find.text(language).last);
        await settle();
        await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
        await settle();
      }

      await tester.pumpWidget(const CareerApp());
      await settle();
      for (final (language, shown, gone) in [
        ('Tiếng Việt', vietnamese, english),
        ('English', english, vietnamese),
      ]) {
        await choose(language);
        for (final word in shown) {
          expect(find.text(word), findsWidgets, reason: '$word in $language');
        }
        for (final word in gone) {
          expect(find.text(word), findsNothing, reason: '$word in $language');
        }
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
