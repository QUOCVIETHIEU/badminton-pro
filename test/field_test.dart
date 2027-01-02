// Enters every event of the road for players of several countries and checks
// who is in the draw: home events for one country, small ones without the
// stars, championships with a limit for each country.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:badminton_pro/career_store.dart';
import 'package:badminton_pro/model.dart' show Look;
import 'package:badminton_pro/nations.dart';

const home = {
  'Club', 'District', 'Province', 'ClubNationals', //
  'JuniorU17', 'JuniorU19', 'National', 'NationalGames',
};

/// The best and the last world rank that may come.
const ranks = {
  'Club': null, 'District': null, 'Province': null, //
  'JuniorU17': null, 'JuniorU19': null,
  'ClubNationals': (351, 500), 'National': (201, 500),
  'NationalGames': (161, 500), 'Future': (201, 400), 'Series': (151, 300),
  'Challenge': (101, 220), 'Lift100': (51, 160), 'Lift300': (21, 95),
  'Lift500': (1, 64), 'Lift750': (1, 48), 'Crown': (1, 60),
  'Finals': (1, 16),
};
const each = {
  'Finals': 2,
  'Continental': 4,
  'Intercontinental': 3,
  'World': 4,
  'Games': 2, //
};

/// The seeds must stand apart: no two of the best 2, 4 or 8 meet before the
/// final, the semi-final or the quarter-final, and the player meets the first
/// seed in the final only.
void checkDraw(Season s, Map e, String why) {
  final d = s.draw;
  int key(Map r) =>
      r['id'] == 'SELF' ? s.p['world_rank'] as int : r['rank'] as int? ?? 9999;
  void apart(List<Map> order, int parts) {
    final n = order.length;
    if (n < 4) return;
    final best = [...order]
      ..sort((a, b) {
        final diff = home.contains(e['tier']) ? 0 : key(a) - key(b);
        return diff != 0 ? diff : (b['rating'] as int) - (a['rating'] as int);
      });
    // Equal ones may stand for each other.
    bool sure(int i) =>
        !home.contains(e['tier']) && key(best[i - 1]) != key(best[i]) ||
        best[i - 1]['rating'] != best[i]['rating'];
    for (var k = 2; k <= parts; k *= 2) {
      if (!sure(k)) continue;
      final blocks = {
        for (final r in best.take(k)) order.indexOf(r) ~/ (n ~/ k),
      };
      expect(blocks, hasLength(k), reason: '$why, the first $k seeds');
    }
  }

  final self = s.self;
  if (Season.groupWidth(e.cast()) > 0) {
    final groups = (d['groups'] as List).cast<List>();
    expect(groups.first.first['id'], 'SELF');
    expect(groups.length * Season.groupWidth(e.cast()), e['draw'], reason: why);
    return;
  }
  final main = d['stage'] == 'Qualifier' ? d['bench'] : d['field'];
  final order = [self, ...(main as List).cast<Map>()];
  final n = order.length;
  expect(n, e['draw'], reason: why);
  apart(
    order,
    n >= 32
        ? 8
        : n >= 16
        ? 4
        : 2,
  );
  if (d['stage'] == 'Qualifier') {
    expect((d['field'] as List).any((r) => r['wild'] == true), isFalse);
  }
  // Qualifying is for those who entered outside the first 28.
  if (e['q_ms'] as int > 0) {
    final better = order.skip(1).where((r) => key(r) < key(self)).length;
    if (d['stage'] != 'Qualifier') expect(better, lessThan(28), reason: why);
    if (d['stage'] == 'Qualifier') expect(better, greaterThan(26), reason: why);
  }
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every event has the players it would have', () async {
    final dir = await Directory.systemTemp.createTemp('field');
    await databaseFactory.setDatabasesPath(dir.path);
    final store = await CareerStore.open();
    for (final (nation, division) in [
      ('VN', 'MS'), ('CN', 'WS'), ('IS', 'MS'), //
      ('NG', 'WS'), ('BR', 'MS'), ('AU', 'WS'),
    ]) {
      final woman = division == 'WS';
      final id = await store.create(
        'Field $nation',
        nation,
        zoneOf[nation]!,
        division,
        Look.random(Random(1), nation, woman: woman).id,
        leftHanded: false,
      );
      await store.db.rawInsert(
        "INSERT OR REPLACE INTO inventory(owner,item,qty,equipped) SELECT ?,id,1,category FROM item i WHERE category IN ('Racket','Shoes','Kit') AND tier=(SELECT max(tier) FROM item WHERE category=i.category) GROUP BY category",
        [id],
      );
      var s = await store.load(id);
      final top = {for (final r in s.table.take(20)) r['nation']}.length;
      expect(top, greaterThan(4));
      var before = 0.0;
      for (var c = 0; c < s.chapters.length; c++) {
        await store.db.rawUpdate('UPDATE profile SET completed=? WHERE id=?', [
          c,
          id,
        ]);
        s = await store.load(id);
        final e = s.goalEvent!, tier = '${e['tier']}';
        if (s.money < s.cost(e)) {
          await store.db.insert('ledger', {
            'owner': id,
            'week_no': s.week,
            'amount': 1000000,
            'reason': 'Gift',
            'token': 'gift/$c',
          });
          s = await store.load(id);
        }
        expect(s.gate(e), isNull, reason: '$nation $tier');
        await s.enter(e);
        s = await store.load(id);
        final d = s.draw, people = <Map>[];
        for (final r in [...d['field'] as List, ...d['bench'] as List]) {
          people.add(r as Map);
        }
        final why = '$nation $tier';
        final rated = [for (final r in people) r['rating'] as int]..sort();
        final guests = people.where((r) => r['wild'] == true).toList();
        expect(guests.length, lessThanOrEqualTo(tier == 'Crown' ? 2 : 1));
        final ranked = [
          for (final r in people)
            if (r['wild'] != true) ?r['rank'] as int?,
        ]..sort();
        final count = <Object?, int>{nation: 1};
        for (final r in people) {
          count.update(r['nation'], (n) => n + 1, ifAbsent: () => 1);
        }
        final mean = rated.reduce((a, b) => a + b) / rated.length;
        // ignore: avoid_print
        print(
          '${why.padRight(20)} ${people.length + 1} players, rating '
          '${rated.first}-${rated.last} mean ${mean.toStringAsFixed(0)}, '
          'ranked ${ranked.length}'
          '${ranked.isEmpty ? '' : ' (#${ranked.first}-${ranked.last})'}, '
          '${count.length} countries',
        );
        expect(people.length + 1, greaterThanOrEqualTo(e['draw'] as int));
        expect({for (final r in people) r['id']}, hasLength(people.length));
        expect(
          {for (final r in people) r['alias']}.length,
          people.length,
          reason: why,
        );
        for (final r in people) {
          expect(Look.packed(r['face_seed'] as int), isTrue, reason: why);
          expect('${r['id']}'.startsWith('guest-'), r['rank'] == null);
        }
        if (home.contains(tier)) expect(count.keys, [nation], reason: why);
        if (ranks.containsKey(tier) && ranked.isNotEmpty) {
          final (best, last) = ranks[tier]!;
          expect(ranked.first, greaterThanOrEqualTo(best), reason: why);
          expect(ranked.last, lessThanOrEqualTo(last), reason: why);
        }
        if (tier == 'Continental') {
          for (final n in count.keys) {
            expect(zoneOf[n], zoneOf[nation], reason: why);
          }
        }
        if (each[tier] case final most?) {
          expect(count.values.reduce(max), lessThanOrEqualTo(most));
        }
        final mine = s.p['world_rank'] as int;
        final ranksOf = <Object?, List<int>>{
          nation: [mine],
        };
        for (final r in people) {
          (ranksOf[r['nation']] ??= []).add(r['rank'] as int? ?? 9999);
        }
        if (tier == 'Games') {
          for (final r in ranksOf.values.where((r) => r.length > 1)) {
            expect(r.every((v) => v <= 16), isTrue, reason: why);
          }
        }
        if (tier == 'World') {
          for (final r in ranksOf.entries) {
            final others = [...r.value]..sort();
            for (final (i, v) in others.indexed) {
              if (v == mine && r.key == nation) continue;
              if (i >= 1) expect(v, lessThanOrEqualTo(150), reason: why);
              if (i >= 2) expect(v, lessThanOrEqualTo(24), reason: why);
              if (i >= 3) expect(v, lessThanOrEqualTo(8), reason: why);
            }
          }
        }
        if (tier == 'World' || tier == 'Games') {
          expect({for (final n in count.keys) zoneOf[n]}, hasLength(5));
        }
        checkDraw(s, e, why);
        if (tier == 'Intercontinental') {
          expect({for (final n in count.keys) zoneOf[n]}, hasLength(5));
        }
        // The road climbs: no step up is a real fall in the level of the field.
        if (c < 15) {
          expect(mean, greaterThan(before - 3), reason: why);
          before = mean;
        }
        await store.db.delete('entry', where: 'owner=?', whereArgs: [id]);
        if (tier.startsWith('Lift')) {
          // In the middle of those who entered: straight into the main draw.
          final rank = switch (tier) {
            'Lift100' => 100,
            'Lift300' => 50,
            _ => 25,
          };
          final was = s.p['world_rank'];
          await store.db.rawUpdate(
            'UPDATE profile SET world_rank=? WHERE id=?',
            [rank, id],
          );
          s = await store.load(id);
          await s.enter(s.goalEvent!);
          s = await store.load(id);
          expect(s.draw['stage'], 'Knockout', reason: why);
          checkDraw(s, e, why);
          await store.db.delete('entry', where: 'owner=?', whereArgs: [id]);
          await store.db.rawUpdate(
            'UPDATE profile SET world_rank=? WHERE id=?',
            [was, id],
          );
        }
      }
    }
    await store.db.close();
    await dir.delete(recursive: true);
  });

  test('a group of three: two matches, and only the winner goes on', () async {
    final dir = await Directory.systemTemp.createTemp('three');
    await databaseFactory.setDatabasesPath(dir.path);
    final store = await CareerStore.open();
    const win = [(15, 9), (15, 12)], lose = [(12, 15), (13, 15)];
    for (final (first, second, through) in [
      (win, win, true),
      (lose, lose, false),
      (win, lose, null), // Up to the third match of the group.
    ]) {
      final id = await store.create(
        'Three ${first == win}${second == win}',
        'VN',
        'AS',
        'MS',
        Look.random(Random(1), 'VN', woman: false).id,
        leftHanded: false,
      );
      await store.db.rawInsert(
        "INSERT OR REPLACE INTO inventory(owner,item,qty,equipped) SELECT ?,id,1,category FROM item i WHERE category IN ('Racket','Shoes','Kit') AND tier=(SELECT max(tier) FROM item WHERE category=i.category) GROUP BY category",
        [id],
      );
      await store.db.rawUpdate('UPDATE profile SET completed=20 WHERE id=?', [
        id,
      ]);
      await store.db.insert('ledger', {
        'owner': id,
        'week_no': 1,
        'amount': 1000000,
        'reason': 'Gift',
        'token': 'gift',
      });
      var s = await store.load(id);
      expect(s.goalEvent!['tier'], 'World');
      await s.enter(s.goalEvent!);
      s = await store.load(id);
      expect(s.groupOutlook(), isNull);
      await s.finish(first, false, const []);
      s = await store.load(id);
      expect(s.groupOutlook(), hasLength(4));
      await s.finish(second, false, const []);
      s = await store.load(id);
      final row = (await store.db.query(
        'entry',
        where: 'owner=?',
        whereArgs: [id],
      )).single;
      final b = jsonDecode(row['bracket_json'] as String) as Map;
      final days = [
        for (final r in b['rounds'] as List)
          if (r['stage'] == 'Group') r as Map,
      ];
      expect([for (final d in days) d['day']], [1, 2, 3]);
      for (final d in days) {
        expect(d['matches'], hasLength(16));
      }
      for (final g in b['groups'] as List) {
        for (final m in g as List) {
          expect(m['played'], 2);
        }
      }
      final on = s.event != null;
      if (through != null) expect(on, through);
      expect(row['result'], on ? null : 'GROUP');
      if (on) {
        // Sixteen in the knockout, each the winner of a group.
        expect(s.round, 'Round of 16');
        final winners = {
          for (final g in b['groups'] as List)
            Season.standings(g as List).first['id'],
        };
        expect({
          'SELF',
          for (final r in s.draw['field'] as List) r['id'],
        }, winners);
        for (var i = 0; i < 4; i++) {
          await s.finish(win, false, const []);
          s = await store.load(id);
        }
        expect(s.event, isNull);
        expect(s.chapter, 21);
      }
    }
    await store.db.close();
    await dir.delete(recursive: true);
  });
}
