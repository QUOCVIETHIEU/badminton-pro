import 'dart:io';
import 'dart:math';
import 'package:badminton_pro/career_store.dart';
import 'package:badminton_pro/lineup.dart';
import 'package:badminton_pro/model.dart';
import 'package:badminton_pro/motion.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _nations = [
  for (final line in File('lib/countries.dart').readAsLinesSync())
    if (RegExp(r'^[A-Z]{2}\|').hasMatch(line)) line.substring(0, 2),
];

void main() {
  test('a look keeps every part in its number', () {
    final dice = Random(3);
    for (var i = 0; i < 2000; i++) {
      final look = Look.random(
        dice,
        _nations[i % _nations.length],
        woman: i.isOdd,
      );
      expect(Look.packed(look.id), isTrue);
      expect(Look.of(look.id).parts, look.parts);
    }
  });

  test('every nation has people and names of its own', () {
    expect(_nations.length, greaterThan(190));
    for (final woman in [false, true]) {
      for (final nation in _nations) {
        final all = drawLineup(
          Random(7),
          List.filled(40, nation),
          woman: woman,
        );
        expect({for (final a in all) a.name}, hasLength(40), reason: nation);
        for (final a in all) {
          expect(a.name.trim(), isNotEmpty);
          expect(a.name.length, lessThanOrEqualTo(longestName), reason: a.name);
        }
      }
    }
  });

  test('a face turns from one mood to another, and wears real skin', () {
    Body.loadAthletes(
      ByteData.sublistView(File('assets/athletes.bin').readAsBytesSync()),
    );
    final dice = Random(5);
    for (var i = 0; i < 8; i++) {
      final look = Look.random(dice, _nations[i * 20], woman: i.isOdd);
      final [calm, ...others] = [
        for (final mood in Mood.values)
          portrait(true, woman: i.isOdd, lookId: look.id, mood: mood),
      ];
      for (final body in others) {
        expect(body.points.length, calm.points.length);
        expect(body.faces.raw, calm.faces.raw);
      }
      // Head, both arms with their hands, and both legs, all on the picture.
      expect(calm.hide.length, greaterThanOrEqualTo(8));
      for (final (:start, :at) in calm.hide) {
        expect(start + at.length ~/ 2, lessThanOrEqualTo(calm.points.length));
        for (var k = 1; k < at.length; k += 2) {
          expect(at[k], inInclusiveRange(.8, 1.5));
        }
      }
    }
  });

  test('the hand closes round the handle of the racket', () {
    Body.loadAthletes(
      ByteData.sublistView(File('assets/athletes.bin').readAsBytesSync()),
    );
    for (final woman in [false, true]) {
      for (final shaft in const [
        P(.24, .66, -.71),
        P(0, 1, .2),
        P(.3, .2, 1),
      ]) {
        const grip = P(.33, .16, .84);
        final body = Body(true, detail: true, woman: woman);
        // The sleeve is sewn to a shirt.
        body.torso(
          const P(0, 0, .9),
          const P(0, 0, 1.42),
          const P(0, .03, 1.63),
          1,
          0,
        );
        body.arm(
          const P(.2, 0, 1.4),
          const P(.27, -.06, 1.11),
          grip,
          1,
          gripAxis: shaft.unit,
        );
        // How far skin near the grip is from the middle line of the handle.
        final (:start, :at) = body.hide.last;
        var least = 1.0;
        final round = <int>{};
        final aside = shaft.unit.cross(const P(1, 0, .1)).unit;
        final across = shaft.unit.cross(aside);
        for (var i = start; i < start + at.length ~/ 2; i++) {
          final q = body.points[i] - grip, along = q.dot(shaft.unit);
          if (along.abs() > .03) continue;
          final out = q - shaft.unit * along;
          least = min(least, out.length);
          if (out.length < .030) {
            round.add(
              (atan2(out.dot(across), out.dot(aside)) / pi * 4).floor(),
            );
          }
        }
        expect(least, greaterThan(.0140));
        expect(round.length, greaterThanOrEqualTo(7));
      }
    }
  });

  test('a standing player holds the racket with a nearly straight wrist', () {
    Body.loadAthletes(
      ByteData.sublistView(File('assets/athletes.bin').readAsBytesSync()),
    );
    for (final sex in [0, 1]) {
      for (final build in [0, 1, 3, 5]) {
        for (final height in [165, 180, 195]) {
          final body = standing(
            blue: true,
            woman: sex == 1,
            lookId: Look(sex: sex, build: build, height: height).id,
          );
          expect(body.wristBend, greaterThan(0));
          expect(body.wristBend * 180 / pi, lessThan(30));
        }
      }
    }
  });

  test('every style of hair can be worn by a whole player', () {
    Body.loadAthletes(
      ByteData.sublistView(File('assets/athletes.bin').readAsBytesSync()),
    );
    for (var i = 0; i < Look.hairs.length; i++) {
      for (final sex in [Look.male, Look.female]) {
        final body = standing(
          blue: true,
          woman: sex == Look.female,
          lookId: Look(sex: sex, hair: i).id,
        );
        final p = body.points.raw;
        for (var k = 0; k < 3 * body.points.length; k++) {
          if (!p[k].isFinite) fail('${Look.hairs[i].name}: point ${k ~/ 3}');
        }
        body.recycle();
      }
    }
  });

  test('each career meets other rivals, at home from its own nation', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = await Directory.systemTemp.createTemp('looks');
    await databaseFactory.setDatabasesPath(dir.path);
    final store = await CareerStore.open();
    final look = Look.random(Random(1), 'IS', woman: false);
    final seasons = <Season>[];
    for (final name in ['One', 'Two']) {
      final id = await store.create(
        name,
        'IS',
        'EU',
        'MS',
        look.id,
        leftHanded: false,
      );
      seasons.add(await store.load(id));
    }
    var [one, two] = seasons;
    expect(one.lookId, look.id);
    final names = [
      for (final s in seasons)
        {
          for (final r in s.table)
            if (r['athlete'] != 'SELF') r['name'] ?? r['alias'],
        },
    ];
    expect(names[0], hasLength(499));
    expect(names[0].intersection(names[1]).length, lessThan(100));
    // On to the first local event open to the player.
    while (two.events.every((e) => two.gate(e) != null)) {
      await two.skipWeek();
      two = await store.load(two.id);
    }
    await two.enter(two.events.firstWhere((e) => two.gate(e) == null));
    two = await store.load(two.id);
    final drawn = <Map>[];
    void find(Object? part) {
      if (part is List) part.forEach(find);
      if (part is Map) {
        if (part['face_seed'] != null) drawn.add(part);
        part.values.forEach(find);
      }
    }

    find(two.draw);
    expect(drawn, isNotEmpty);
    for (final r in drawn) {
      expect(r['nation'], 'IS');
      expect(Look.packed(r['face_seed'] as int), isTrue);
      expect(names[1], isNot(contains(r['alias'])));
    }
    await store.db.close();
    await dir.delete(recursive: true);
  });

  test('a face turns from calm to every mood without a change of build', () {
    for (final woman in [true, false]) {
      for (int i = 0; i < 6; i++) {
        final id = Look.random(Random(i), 'VN', woman: woman).id;
        Body bust(Mood mood) =>
            portrait(true, woman: woman, lookId: id, bust: true, mood: mood);
        final calm = bust(Mood.calm);
        for (final mood in [Mood.joy, Mood.regret]) {
          final end = bust(mood), way = Morph(calm, end);
          expect(end.points.length, calm.points.length);
          expect(way.to(0), isFalse);
          expect(way.to(1), isTrue);
          final n = 3 * end.points.length;
          for (int k = 0; k < n; k += 97) {
            expect(way.body.points.raw[k], closeTo(end.points.raw[k], 1e-9));
          }
          expect(way.body.colors.raw.take(n ~/ 3), end.colors.raw.take(n ~/ 3));
        }
      }
    }
  });
}
