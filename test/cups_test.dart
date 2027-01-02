// The cups and medals: every event has its own, in the forge and as a picture.
import 'dart:io';
import 'package:badminton_pro/cups.dart';
import 'package:badminton_pro/forge.dart';
import 'package:badminton_pro/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late List<(String, String)> events;

  setUpAll(() async {
    final db = await databaseFactoryFfi.openDatabase(
      File('career/catalog.sqlite').absolute.path,
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );
    events = [
      for (final r in await db.query('event', columns: ['id', 'tier']))
        ('${r['id']}', '${r['tier']}'),
    ];
    await db.close();
  });

  test('every event and medal has its picture', () {
    for (final name in [
      for (final (id, _) in events) id,
      for (var place = 1; place <= 3; place++) 'medal$place',
    ]) {
      expect(
        File('assets/cups/$name.webp').existsSync(),
        isTrue,
        reason: '$name: run flutter test tool/bake_cups.dart',
      );
    }
  });

  test('each tier has a design of its own, light enough to turn', () {
    final seen = <(int, int), String>{};
    final tiers = {for (final (id, tier) in events) tier: id};
    expect(tiers, hasLength(21));
    void check(String name, Cast cast) {
      expect(cast.points, lessThan(65536), reason: name);
      expect(cast.faces, lessThan(50000), reason: name);
      expect(cast.wide, inInclusiveRange(.15, .7), reason: name);
      final twin = seen[(cast.points, cast.faces)];
      expect(twin, isNull, reason: '$name is $twin');
      seen[(cast.points, cast.faces)] = name;
    }

    for (final MapEntry(key: tier, value: id) in tiers.entries) {
      check(tier, castCup(id, tier));
    }
    check('medal', castMedal(1));
  });

  test('a result brings home the cup, a medal or nothing', () {
    int? place(String result, [String tier = 'Lift500']) =>
        Trophy.won('T10-01', tier, result)?.place;
    expect(place('WIN'), 0);
    expect(place('F'), 2);
    expect(place('SF'), 3);
    expect(place('QF'), isNull);
    // The Games play for bronze; whoever loses that match goes without.
    expect(place('BRONZE', 'Games'), 3);
    expect(place('SF', 'Games'), isNull);
  });
}
