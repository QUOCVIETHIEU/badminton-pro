// Takes the pictures of all cups and medals that menus show, into
// assets/cups. Needs sqlite3 and magick. Run it after any change to
// lib/forge.dart, lib/cups.dart or assets/metal.webp, with
//   flutter test tool/bake_cups.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:badminton_pro/cups.dart';
import 'package:badminton_pro/forge.dart';
import 'package:badminton_pro/main.dart';

void main() => testWidgets('pictures', (t) async {
  await t.runAsync(() async {
    final codec = await ui.instantiateImageCodec(
      File('assets/metal.webp').readAsBytesSync(),
    );
    Cast.metal = (await codec.getNextFrame()).image;
    final events = Process.runSync('sqlite3', [
      'career/catalog.sqlite',
      'select id, tier from event',
    ]).stdout.toString().trim().split('\n').map((l) => l.split('|'));
    final out = Directory('assets/cups')..createSync(recursive: true);
    final raw = Directory.systemTemp.createTempSync('cups');
    Future<void> save(String name, Cast cast) async {
      final image = await photographCup(cast);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final file = File('${raw.path}/$name.png')
        ..writeAsBytesSync(data!.buffer.asUint8List());
      final done = Process.runSync('magick', [
        file.path,
        '-quality',
        '88',
        '${out.path}/$name.webp',
      ]);
      expect(done.exitCode, 0, reason: done.stderr.toString());
    }

    for (final [id, tier] in events) {
      await save(id, castCup(id, tier));
    }
    for (var place = 1; place <= 3; place++) {
      await save('medal$place', castMedal(place));
    }
    raw.deleteSync(recursive: true);
  });
}, timeout: const Timeout(Duration(minutes: 5)));
