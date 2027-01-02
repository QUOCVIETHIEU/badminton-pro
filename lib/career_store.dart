import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'lineup.dart';
import 'model.dart' show Look;
import 'nations.dart';

part 'career_draw.dart';
part 'career_field.dart';
part 'rewards.dart';

/// A number with its thousands parted, as in 1,234.
String parted(int n) =>
    '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

/// An amount in dollars, as in \$1,234.
String usd(int n) => '\$${parted(n)}';

/// Seconds as on a match clock: 4:05, or 1:02:09 from an hour on.
String clockOf(int seconds) {
  String two(int n) => '$n'.padLeft(2, '0');
  final h = seconds ~/ 3600, m = seconds ~/ 60 % 60, s = two(seconds % 60);
  return h > 0 ? '$h:${two(m)}:$s' : '$m:$s';
}

typedef RowData = Map<String, dynamic>;

extension Fields on RowData {
  int numAt(String key) => this[key] as int;
  String str(String key) => this[key] as String;
}

class CareerStore {
  CareerStore._(this.db);
  final Database db;
  static Future<CareerStore> open() async {
    final path = await _path;
    if (!await databaseExists(path)) {
      final seed = await rootBundle.load('career/catalog.sqlite');
      await databaseFactory.writeDatabaseBytes(
        path,
        seed.buffer.asUint8List(seed.offsetInBytes, seed.lengthInBytes),
      );
    }
    final db = await openDatabase(
      path,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys=ON');
        await d.rawQuery('PRAGMA journal_mode=WAL');
        await d.execute('PRAGMA synchronous=FULL');
        await d.rawQuery('PRAGMA busy_timeout=3000');
      },
    );
    final version = await db.getVersion();
    if (version < 1 || version > catalogVersion) {
      throw StateError('Unsupported save version');
    }
    if (version < catalogVersion) await _migrate(db, path, version);
    return CareerStore._(db);
  }

  static const catalogVersion = 22;
  static const _catalog = {
    'item': [
      'category', 'name', 'tier', 'rarity', 'price', 'power', 'accuracy', //
      'endurance', 'recovery', 'shape', 'colors', 'motif', 'detail', 'speed',
    ],
    'event': [
      'tier', 'name', 'week', 'period', 'offset', 'scope', 'format', 'draw', //
      'q_ms', 'q_ws', 'chapter', 'level', 'max_rank', 'racket', 'shoes', 'kit',
      'accessory', 'fitness', 'entry', 'travel', 'prize', 'points',
      'first_item', 'repeat_item', 'qty', 'venue',
    ],
    'chapter': [
      'title', 'tier', 'target', 'opponent', 'scene', 'win_line', //
      'loss_line', 'bonus',
    ],
  };

  // Back up the played file, then refresh catalog rows from the bundled
  // seed. Profiles, inventory, ledger, results and journal stay untouched.
  static Future<void> _migrate(Database db, String path, int from) async {
    await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
    await databaseFactory.writeDatabaseBytes(
      '$path.v$from.bak',
      await databaseFactory.readDatabaseBytes(path),
    );
    final seedPath = '$path.seed';
    final seed = await rootBundle.load('career/catalog.sqlite');
    await databaseFactory.writeDatabaseBytes(
      seedPath,
      seed.buffer.asUint8List(seed.offsetInBytes, seed.lengthInBytes),
    );
    await db.execute(
      "ATTACH DATABASE '${seedPath.replaceAll("'", "''")}' AS seed",
    );
    try {
      await db.transaction((t) async {
        Future<bool> has(String table, String column) async =>
            (await t.rawQuery(
              'PRAGMA table_info($table)',
            )).any((c) => c['name'] == column);
        // Version 3 replaced level and XP with the BWF ranking. Version 4
        // gives each item category one job, adds shoe speed and replaces
        // weekly Fitness and Form with Resilience from training.
        if (!await has('profile', 'form')) {
          await t.execute(
            'ALTER TABLE profile ADD COLUMN form INTEGER NOT NULL DEFAULT 0 CHECK(form BETWEEN 0 AND 5)',
          );
        }
        if (!await has('profile', 'resilience')) {
          await t.execute(
            'ALTER TABLE profile ADD COLUMN resilience INTEGER NOT NULL DEFAULT 0 CHECK(resilience BETWEEN 0 AND 100)',
          );
        }
        if (!await has('item', 'speed')) {
          await t.execute(
            'ALTER TABLE item ADD COLUMN speed INTEGER NOT NULL DEFAULT 0',
          );
          await t.execute('DROP VIEW IF EXISTS loadout');
          await t.execute(
            "CREATE VIEW loadout AS SELECT owner,sum(power) power,sum(accuracy) accuracy,sum(endurance) endurance,sum(speed) speed,"
            "max(CASE WHEN equipped='Racket' THEN tier END) racket,max(CASE WHEN equipped='Shoes' THEN tier END) shoes,"
            "max(CASE WHEN equipped='Kit' THEN tier END) kit,max(CASE WHEN equipped='Accessory' THEN tier END) accessory "
            'FROM inventory JOIN item ON item.id=inventory.item WHERE equipped IS NOT NULL GROUP BY owner',
          );
        }
        for (final MapEntry(key: table, value: columns) in _catalog.entries) {
          for (final c in columns) {
            await t.execute(
              'UPDATE $table SET $c=(SELECT s.$c FROM seed.$table s WHERE s.id=$table.id) WHERE id IN (SELECT id FROM seed.$table)',
            );
          }
          await t.execute(
            'INSERT OR IGNORE INTO $table SELECT * FROM seed.$table',
          );
        }
        // Version 7 follows badminton_roadmap_spec.md: 22 milestones in
        // five acts. Retired events stay for old results but leave every
        // calendar; progress maps onto the nearest new milestone.
        await t.execute(
          'DELETE FROM chapter WHERE id NOT IN (SELECT id FROM seed.chapter)',
        );
        await t.execute(
          "UPDATE event SET scope='RETIRED' WHERE id NOT IN (SELECT id FROM seed.event)",
        );
        if (from < 7) {
          const road = [
            0, 1, 2, 3, 7, 8, 9, 10, 11, 12, 12, 13, 13, 14, //
            14, 15, 15, 16, 16, 17, 17, 17, 17, 17, 22,
          ];
          await t.execute(
            'UPDATE profile SET completed=CASE completed '
            '${[for (final (old, now) in road.indexed) 'WHEN $old THEN $now'].join(' ')} '
            'ELSE completed END',
          );
        }
        // Version 17 has one premium design of each accessory. The older ones
        // leave the bag, every owner gets their price back, and the rows stay
        // for the events of old results.
        if (from < 17) {
          const old =
              "category='Accessory' AND id NOT IN (SELECT id FROM seed.item)";
          await t.execute(
            'INSERT INTO ledger(owner,token,week_no,amount,reason) '
            "SELECT v.owner,'accessories/17',p.week_no,sum(i.price*v.qty),'Old accessories' "
            'FROM inventory v JOIN item i ON i.id=v.item JOIN profile p ON p.id=v.owner '
            'WHERE v.item IN (SELECT id FROM item WHERE $old) GROUP BY v.owner',
          );
          await t.execute(
            'DELETE FROM inventory WHERE item IN (SELECT id FROM item WHERE $old)',
          );
          await t.execute(
            "UPDATE item SET category='Retired',tier=NULL WHERE $old",
          );
        }
        // Version 21 gives every career athletes of its own. Careers that are
        // under way keep the names they know; only the looks are new.
        await t.execute(_lineupTable);
        if (from < 21) {
          for (final row in await t.query('profile')) {
            await _fillLineup(t, row, Random(row.numAt('seed')), known: true);
            final looks = jsonDecode(row.str('appearance')) as Map;
            final old = looks['look'] as int? ?? 0;
            if (Look.packed(old)) continue;
            looks['look'] = Look.random(
              Random(row.numAt('seed') + old),
              row.str('nation'),
              woman: row['division'] == 'WS',
            ).id;
            await t.update(
              'profile',
              {'appearance': jsonEncode(looks)},
              where: 'id=?',
              whereArgs: [row['id']],
            );
          }
        }
        await t.execute('PRAGMA user_version=$catalogVersion');
      });
    } finally {
      await db.execute('DETACH DATABASE seed');
      await databaseFactory.deleteDatabase(seedPath);
    }
  }

  static const _lineupTable =
      'CREATE TABLE IF NOT EXISTS lineup('
      'owner TEXT REFERENCES profile ON DELETE CASCADE,athlete TEXT,alias TEXT NOT NULL,nation TEXT NOT NULL,'
      'look INTEGER NOT NULL,height_cm INTEGER NOT NULL,PRIMARY KEY(owner,athlete))';

  /// Makes up who stands behind each place of the [profile]'s ranking: a new
  /// name, country, face, hair and build. Their strength and style stay with
  /// the place. With [known] names and countries are kept as well.
  static Future<void> _fillLineup(
    DatabaseExecutor t,
    RowData profile,
    Random dice, {
    bool known = false,
  }) async {
    final places = await t.query(
      'opponent',
      columns: ['id', 'alias', 'nation'],
      where: 'division=? AND slot<500',
      whereArgs: [profile['division']],
      orderBy: 'slot',
    );
    final nations = known
        ? [for (final r in places) r.str('nation')]
        : _Nations.ranking(dice, places.length);
    final people = drawLineup(
      dice,
      nations,
      woman: profile['division'] == 'WS',
    );
    final all = t.batch();
    for (final (i, r) in places.indexed) {
      final (:name, :nation, :look) = people[i];
      all.insert('lineup', {
        'owner': profile['id'],
        'athlete': r['id'],
        'alias': known ? r['alias'] : name,
        'nation': nation,
        'look': look.id,
        'height_cm': look.height,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await all.commit(noResult: true);
  }

  static Future<String> get _path async =>
      '${await getDatabasesPath()}/rally-career.sqlite';

  /// Deletes every career on this device: the save file goes and the next
  /// open starts again from the bundled catalog.
  static Future<void> wipe(CareerStore? store) async {
    await store?.db.close();
    await deleteDatabase(await _path);
  }

  /// Starts [owner]'s career over. Road progress, cups, medals, results,
  /// ranking points and the items won at events go; the player, the money
  /// on hand, the items bought in the store and training stay. Returns the
  /// new profile id.
  Future<String> restart(String owner) async {
    final old = await load(owner);
    final journal = [
      for (final row in await db.rawQuery(
        'SELECT kind,payload_json FROM journal WHERE owner=?',
        [owner],
      ))
        (row.str('kind'), jsonDecode(row.str('payload_json')) as Map),
    ];
    // A store purchase logs "Bought <name>" and, in newer saves, the item
    // id. An
    // event payout logs its reward as " • <name> ×<qty>". Anything that
    // cannot be matched is kept: a reset may leave a won item, but must
    // never take a bought one.
    final purchases = [
      for (final (kind, payload) in journal)
        if ((payload['summary'] as String? ?? '').startsWith('Bought '))
          (kind, payload),
    ];
    final boughtNames = <String, int>{};
    final boughtIds = <String, int>{};
    for (final (_, payload) in purchases) {
      final name = (payload['summary'] as String).substring(7);
      boughtNames[name] = (boughtNames[name] ?? 0) + 1;
      if (payload['item'] case final String item) {
        boughtIds[item] = (boughtIds[item] ?? 0) + 1;
      }
    }
    final won = <String, int>{};
    final reward = RegExp(r'•\s*(.+?)\s*×(\d+)');
    for (final (_, payload) in journal) {
      for (final m in reward.allMatches(payload['reward'] as String? ?? '')) {
        won[m[1]!] = (won[m[1]!] ?? 0) + int.parse(m[2]!);
      }
    }
    final inventory = await db.rawQuery(
      'SELECT v.item,v.qty,v.equipped,i.name,i.category,i.tier FROM inventory v JOIN item i ON i.id=v.item WHERE v.owner=?',
      [owner],
    );
    final fresh = await create(
      old.p.str('display_name'),
      old.p.str('nation'),
      old.p.str('zone'),
      old.p.str('division'),
      old.lookId,
      leftHanded: old.leftHanded,
    );
    try {
      await db.transaction((t) async {
        await t.update(
          'profile',
          {
            'appearance': old.p['appearance'],
            'resilience': old.p['resilience'],
            'fitness': old.p['fitness'],
          },
          where: 'id=?',
          whereArgs: [fresh],
        );
        // The new profile starts with the welcome grant; carry the rest.
        await t.insert('ledger', {
          'owner': fresh,
          'token': 'carry',
          'week_no': 1,
          'amount': old.money - 100,
          'reason': 'Carried over',
        });
        for (final row in inventory) {
          final name = row.str('name');
          final have = row.numAt('qty');
          final drink = row['category'] == 'Drink';
          if (!drink && row.numAt('tier') == 0) continue; // Given anew.
          final bought = max(
            boughtNames[name] ?? 0,
            boughtIds[row.str('item')] ?? 0,
          );
          // Drinks: take back the won bottles, but never go below the
          // bottles bought (the player may have drunk the won ones first).
          // Gear: only an item known to be won and never bought goes.
          final qty = drink
              ? min(have, max(have - (won[name] ?? 0), bought))
              : won.containsKey(name) && bought == 0
              ? 0
              : have;
          await t.rawInsert(
            'INSERT OR REPLACE INTO inventory(owner,item,qty,equipped) VALUES(?,?,?,NULL)',
            [fresh, row['item'], qty],
          );
          if (row['equipped'] != null && qty > 0) {
            await t.rawUpdate(
              'UPDATE inventory SET equipped=NULL WHERE owner=? AND equipped=?',
              [fresh, row['equipped']],
            );
            await t.rawUpdate(
              'UPDATE inventory SET equipped=? WHERE owner=? AND item=?',
              [row['equipped'], fresh, row['item']],
            );
          }
        }
        // Keep the purchase records, so a later reset still knows them.
        var n = 0;
        for (final (kind, payload) in purchases) {
          await t.insert('journal', {
            'owner': fresh,
            'token': 'carry/${n++}',
            'week_no': 1,
            'kind': kind,
            'payload_json': jsonEncode({
              'summary': payload['summary'],
              if (payload['item'] != null) 'item': payload['item'],
            }),
          });
        }
        // Gifts already taken stay taken.
        await t.rawInsert(
          "INSERT INTO journal(owner,token,week_no,kind,payload_json) SELECT ?,token,1,kind,payload_json FROM journal WHERE owner=? AND token LIKE 'gift/%'",
          [fresh, owner],
        );
        await t.delete('profile', where: 'id=?', whereArgs: [owner]);
      });
    } catch (_) {
      await db.delete('profile', where: 'id=?', whereArgs: [fresh]);
      rethrow;
    }
    return fresh;
  }

  Future<List<RowData>> profiles() =>
      db.query('profile', orderBy: 'rowid DESC');
  Future<String> create(
    String name,
    String nation,
    String zone,
    String division,
    int look, {
    required bool leftHanded,
  }) async {
    final random = Random.secure();
    final owner = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await db.transaction((t) async {
      await t.insert('profile', {
        'id': owner,
        'display_name': name.trim(),
        'nation': nation,
        'zone': zone,
        'division': division,
        'appearance': jsonEncode({
          'look': look,
          'hand': leftHanded ? 'L' : 'R',
        }),
        'seed': random.nextInt(1 << 30),
      });
      await _fillLineup(t, {'id': owner, 'division': division}, random);
      await t.rawInsert(
        'INSERT INTO standing SELECT ?,id,slot,start_points,0,0 FROM opponent WHERE division=? AND slot<500',
        [owner, division],
      );
      await t.rawInsert("INSERT INTO standing VALUES(?,'SELF',500,0,0,0)", [
        owner,
      ]);
      for (int i = 0; i < 10; i++) {
        await t.rawInsert(
          """INSERT INTO result SELECT ?,id,?,NULL,'Seed',CAST(start_points/10 AS INTEGER)+(start_points%10>?),0 FROM opponent WHERE division=? AND slot<500""",
          [owner, -48 + i * 5, i, division],
        );
      }
      await _seedSelf(t, owner, division);
    });
    return owner;
  }

  /// The player starts last, but with points of their own: a little under
  /// #499, earned like everyone else's over the year before the career.
  static Future<void> _seedSelf(
    DatabaseExecutor t,
    String owner,
    String division,
  ) async {
    final start =
        (Sqflite.firstIntValue(
              await t.rawQuery(
                'SELECT start_points FROM opponent WHERE division=? AND slot=499',
                [division],
              ),
            ) ??
            0) *
        97 ~/
        100;
    for (int i = 0; i < 10; i++) {
      await t.rawInsert(
        "INSERT OR IGNORE INTO result VALUES(?,'SELF',?,NULL,'Seed',?,0)",
        [owner, -48 + i * 5, start ~/ 10 + (start % 10 > i ? 1 : 0)],
      );
    }
    // Counted like the weekly table: results of the last 52 weeks.
    await t.rawUpdate(
      "UPDATE standing SET points=(SELECT coalesce(sum(world),0) FROM result WHERE owner=?1 AND athlete='SELF' AND week_no>(SELECT week_no FROM profile WHERE id=?1)-52) WHERE owner=?1 AND athlete='SELF'",
      [owner],
    );
  }

  Future<Season> load(String owner) async {
    // Careers made before the starting points, still without any points
    // of their own, get them now.
    final bare = await db.rawQuery(
      "SELECT p.division FROM profile p WHERE p.id=? AND NOT EXISTS (SELECT 1 FROM result r WHERE r.owner=p.id AND r.athlete='SELF' AND (r.world>0 OR r.place='Seed'))",
      [owner],
    );
    if (bare.isNotEmpty) {
      await db.transaction(
        (t) => _seedSelf(t, owner, bare.single.str('division')),
      );
    }
    final player = (await db.rawQuery(
      'SELECT p.*,b.dollars,l.* FROM profile p JOIN balance b ON p.id=b.owner JOIN loadout l ON l.owner=p.id WHERE p.id=?',
      [owner],
    )).single;
    final s = Season(this, player);
    await s.read();
    return s;
  }
}

class Season {
  final CareerStore store;
  Database get db => store.db;
  final RowData p;
  Season(this.store, this.p);
  String get id => p.str('id');
  int get week => p.numAt('week_no');
  int get year => (week - 1) ~/ 52 + 1;
  int get day => (week - 1) % 52 + 1;

  /// Stamina points earned by weekly training, 0 to [trainingCap]. Stored
  /// in the profile's resilience column; they never fade.
  int get resilience => min(trainingCap, p.numAt('resilience'));
  static const trainingCap = 26;

  /// The one stamina stat, out of 100: 50 to start, up to +28 from the kit
  /// (2 per kit point) and up to +26 from training. In a match it raises
  /// the energy every rally starts with and slows how fast it drains.
  int staminaWith(int trained) =>
      min(100, 50 + 2 * stat('endurance') + min(trainingCap, trained));
  int get stamina => staminaWith(resilience);

  /// Stamina after one more training week.
  int staminaAfterTraining({bool free = false}) =>
      staminaWith(resilience + trainingGain(resilience, free: free));

  /// Stamina a completed training week adds: 1, or 2 on a free court,
  /// until training has given [trainingCap].
  static int trainingGain(int trained, {bool free = false}) =>
      max(0, min(trainingCap - trained, free ? 2 : 1));

  /// Equipped gear: racket power and accuracy, shoe speed, kit stamina.
  int stat(String key) => p.numAt(key);

  /// BWF World Ranking points (the table from 2027) by finishing position:
  /// winner, runner-up, semi-final, quarter-final, round of 16, round of 32,
  /// round of 64 and the round before it, used here for qualifying.
  static const bwf = {
    'World': [16500, 14100, 11600, 9000, 6600, 4000, 1650, 820],
    'Games': [16500, 14100, 11600, 9000, 6600, 4000, 1650, 820],
    'Finals': [16000, 13600, 11300, 8800, 6400, 3900, 1600, 790],
    'Crown': [13500, 11500, 9500, 7400, 5400, 3300, 1350, 670],
    'Lift750': [11000, 9350, 7700, 6050, 4320, 2660, 1060, 520],
    'Lift500': [9200, 7800, 6420, 5040, 3600, 2220, 880, 430],
    'Lift300': [7000, 5950, 4900, 3850, 2750, 1670, 660, 320],
    'Continental': [7000, 5950, 4900, 3850, 2750, 1670, 660, 320],
    'Lift100': [5500, 4680, 3850, 3030, 2110, 1290, 510, 240],
    'Challenge': [4000, 3400, 2800, 2200, 1520, 920, 360, 170],
    'Series': [2500, 2130, 1750, 1370, 920, 550, 210, 100],
    'Future': [1700, 1420, 1170, 920, 600, 350, 130, 60],
  };

  /// Ranking points for finishing [e] at [place]. Tour events follow the
  /// BWF table; home events use a share of their catalog points.
  static int pointsFor(RowData e, String place) {
    // The championships of Asia count as a 1000 event, those of Europe as a
    // 500 event and the others as a 300 event.
    final table =
        bwf[switch (e['scope']) {
          'AS' when e['tier'] == 'Continental' => 'Crown',
          'EU' when e['tier'] == 'Continental' => 'Lift500',
          _ => e['tier'],
        }];
    if (table == null) {
      const share = {
        'QUAL': 5, 'R64': 10, 'R32': 25, 'R16': 40, 'GROUP': 20, 'QF': 55, //
        'SF': 70, 'BRONZE': 75, 'F': 85, 'WIN': 100,
      };
      return (e.numAt('points') * share[place]! / 100).round();
    }
    return switch (place) {
      'WIN' => table[0],
      'F' => table[1],
      // Olympic bronze 12,850; fourth place keeps the semi-final 11,600.
      'BRONZE' => e['tier'] == 'Games' ? 12850 : table[2],
      'SF' => table[2],
      'QF' => table[3],
      // Finals group exits get the points of fourth in the group at least.
      // The other group exits finish 17th or lower.
      'GROUP' => e['tier'] == 'Finals' ? 8800 : table[5],
      'R16' => table[4],
      'R32' => table[5],
      'R64' => table[6],
      _ => table[7],
    };
  }

  int get money => p.numAt('dollars');
  int get chapter => p.numAt('completed');

  /// Milestones on the career road, from the catalog (22 since version 7).
  int get lastChapter => chapters.length;

  /// A badminton nation plays its own domestic events: where the catalog
  /// has one for the player's nation, it replaces the generic event of
  /// that tier.
  List<RowData> _home(List<RowData> rows) {
    final own = {
      for (final e in rows)
        if (e.str('scope').startsWith('N:')) e['tier'],
    };
    return [
      for (final e in rows)
        if (e.str('scope').startsWith('N:') || !own.contains(e['tier'])) e,
    ];
  }

  int get seed => p.numAt('seed') + week * 131;
  late final RowData appearance = jsonDecode(p.str('appearance')) as RowData;
  late final int lookId = appearance['look'] ?? 0;
  bool get leftHanded => appearance['hand'] == 'L';

  /// Act III ends with the national team call-up.
  static const teamChapter = 8;
  bool get teamKit => chapter >= teamChapter && appearance['teamKit'] == true;
  Future<void> chooseTeamKit(bool wear) => action('National team', (t) async {
    if (chapter < teamChapter || event != null) {
      throw StateError('Kit locked');
    }
    await t.update(
      'profile',
      {
        'appearance': jsonEncode({...appearance, 'teamKit': wear}),
      },
      where: 'id=?',
      whereArgs: [id],
    );
    return wear ? 'National shirt on' : 'Club colours restored';
  });

  /// The shoes, by item id, the player closes with dials and not laces.
  bool hasDials(String item) => _listed('dials').contains(item);

  /// Accessories of different kinds are worn together. One that is owned is
  /// on until the player takes it off.
  bool wears(RowData item) =>
      item.numAt('owned') > 0 && !_listed('off').contains(item['id']);

  List<Object?> _listed(String key) => appearance[key] as List? ?? const [];

  /// A matter of taste, free at any time: it neither moves the season on nor
  /// touches a match in play.
  Future<void> chooseDials(String item, bool on) => _list('dials', item, on);
  Future<void> chooseWorn(String item, bool on) => _list('off', item, !on);

  /// Any main colour but an item's own costs this share of its price more.
  static const dyeShare = .08;

  Map<String, Object?> _colours(String key) =>
      (appearance[key] as Map?)?.cast() ?? const {};

  /// The main colour on an owned item; 0 for the colours it came in.
  int dyeOf(RowData item) =>
      item.numAt('owned') > 0 ? _colours('dyes')[item['id']] as int? ?? 0 : 0;

  /// The colours paid for on [item]. They stay the player's.
  Set<int> _paid(RowData item) => {
    0,
    dyeOf(item),
    ...((_colours('paid')[item['id']] as List?)?.cast<int>() ?? const []),
  };

  /// What main colour [dye] costs on [item], over the price of the item.
  int dyeCost(RowData item, int dye) =>
      _paid(item).contains(dye) ? 0 : (item.numAt('price') * dyeShare).round();

  RowData _dyed(RowData item, int dye) => {
    ...appearance,
    'dyes': {..._colours('dyes'), item.str('id'): dye},
    'paid': {
      ..._colours('paid'),
      item.str('id'): ({..._paid(item), dye}..remove(0)).toList(),
    },
  };

  /// Puts main colour [dye] on an owned item. One that costs nothing is a
  /// matter of taste, like the laces; any other is paid for.
  Future<void> chooseDye(RowData item, int dye) async {
    if (item.numAt('owned') == 0) throw StateError('Buy the item first');
    final cost = dyeCost(item, dye);
    if (cost == 0) {
      appearance.addAll(_dyed(item, dye));
      return _saveLook();
    }
    return action('Colour', (t) async {
      if (money < cost) throw StateError('Insufficient funds');
      await cash(t, -cost, 'Colour');
      await _keepLook(t, _dyed(item, dye));
      return 'New colour for ${item['name']}';
    });
  }

  Future<void> _keepLook(DatabaseExecutor t, RowData look) => t.update(
    'profile',
    {'appearance': jsonEncode(look)},
    where: 'id=?',
    whereArgs: [id],
  );

  Future<void> _list(String key, String item, bool on) {
    appearance[key] = [
      for (final i in _listed(key))
        if (i != item) i,
      if (on) item,
    ];
    return _saveLook();
  }

  Future<void> _saveLook() => _keepLook(db, appearance);

  bool get woman => p['division'] == 'WS';
  late List<RowData> items, events, table, chapters;
  late RowData goal;
  // The one event this chapter is won at. It is always open: time runs in
  // the background and the player never waits for a week.
  RowData? goalEvent;

  /// The fixed event of every chapter, by chapter id - 1.
  List<RowData?> roadEvents = [];
  RowData? event;
  RowData draw = {};
  int get gameNo => (draw['results'] as List)
      .where((line) => !line.toString().startsWith('Team '))
      .length;
  String get gameId => 'm$gameNo';
  RowData get rival => draw['next'] as RowData;
  late final List<RowData> milestones;
  final invites = <String, List<String>>{};
  final practice = <String, String>{};
  final mastered = <String>{};
  final training = <String, String>{};
  // Court passes from a missed District goal. Each doubles the Resilience
  // one weekly training session adds.
  int freeCourts = 0;
  // Head-to-head per opponent id: wins, losses and the AI reads it finished
  // the last real match with. A rival remembers how you played them.
  final h2h = <String, RowData>{};
  // The player's own counted results from the last 52 weeks.
  List<RowData> recent = [];
  final keepsakes = <String, String>{};
  Future<void> savePractice(
    String key,
    String marks, {
    required bool weekly,
  }) async {
    final progress = weekly ? training : practice;
    final target = switch (key) {
      'clear' => 3,
      'drop' || 'smash' => 2,
      _ => throw ArgumentError(key),
    };
    final prev = progress[key] ?? '';
    if (event != null ||
        !RegExp(r'^[01]{1,5}$').hasMatch(marks) ||
        marks.substring(0, marks.length - 1) !=
            (prev.length == 5 ? '' : prev)) {
      throw StateError('Invalid practice attempt');
    }
    final passed =
        mastered.contains(key) ||
        (marks.length == 5 && '1'.allMatches(marks).length >= target);
    final free = weekly && marks.length == 5 && freeCourts > 0;
    await db.transaction((t) async {
      final row = await t.rawQuery('SELECT revision FROM profile WHERE id=?', [
        id,
      ]);
      if (row.single['revision'] != p['revision']) {
        throw StateError('Reopen your profile');
      }
      final token = weekly ? 'training/$week/$key' : 'practice/$key';
      final prior = await t.query(
        'journal',
        where: 'owner=? AND token=?',
        whereArgs: [id, token],
      );
      if (prior.isNotEmpty &&
          jsonDecode(prior.single['payload_json'] as String)['marks'] != prev) {
        throw StateError('Practice progress changed');
      }
      if (weekly && marks.length == 5) {
        await t.rawUpdate('UPDATE profile SET revision=revision+1 WHERE id=?', [
          id,
        ]);
        await advance(
          t,
          chapter,
          resilience: trainingGain(resilience, free: free),
        );
      }
      final award =
          !weekly && passed && !mastered.contains(key) && mastered.length == 2;
      await t.insert('journal', {
        'owner': id,
        'week_no': week,
        'token': token,
        'kind': weekly ? 'Training' : 'First Night',
        'payload_json': jsonEncode({
          'key': key,
          'marks': marks,
          'passed': passed,
          if (free) 'free': true,
          'summary': weekly
              ? '$key  ·  ${marks.length}/5 played${marks.length == 5 ? "  ·  Stamina +${trainingGain(resilience, free: free)}${free ? '  Free court' : ''}" : ""}'
              : '$key  ·  ${marks.length}/5 played${passed ? "  ·  Mastered" : ""}',
        }),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      if (award) {
        await t.insert('journal', {
          'owner': id,
          'week_no': week,
          'token': 'reward/first-night',
          'kind': 'Practice reward',
          'payload_json': jsonEncode({'summary': 'Citrus Boost ×1'}),
        });
        await give(t, 'D0', 1);
      }
    });
    progress[key] = marks;
    if (free) freeCourts--;
    if (!weekly && passed) mastered.add(key);
  }

  /// The gifts taken and tasks done of the last days: see [Rewards].
  final gifts = <String, RowData>{};

  Future<void> read() async {
    await _readGifts();
    for (final row in await db.rawQuery(
      "SELECT payload_json FROM journal WHERE owner=? AND token LIKE ?",
      [id, 'training/$week/%'],
    )) {
      final data = jsonDecode(row.str('payload_json')) as RowData;
      training[data.str('key')] = data.str('marks');
    }
    for (final row in await db.rawQuery(
      "SELECT payload_json FROM journal WHERE owner=? AND token LIKE 'practice/%'",
      [id],
    )) {
      final data = jsonDecode(row.str('payload_json')) as RowData;
      practice[data.str('key')] = data.str('marks');
      if (data['passed'] == true) mastered.add(data.str('key'));
    }
    for (final row in await db.rawQuery(
      "SELECT token,payload_json FROM journal WHERE owner=? AND token LIKE 'h2h/%'",
      [id],
    )) {
      h2h[row.str('token').substring(4)] =
          jsonDecode(row.str('payload_json')) as RowData;
    }
    for (final row in await db.rawQuery(
      "SELECT token,payload_json FROM journal WHERE owner=? AND token LIKE 'keepsake/%' ORDER BY rowid",
      [id],
    )) {
      keepsakes[row.str('token').substring(9)] =
          jsonDecode(row.str('payload_json'))['summary'] as String;
    }
    recent = await db.rawQuery(
      "SELECT week_no,world,event FROM result WHERE owner=? AND athlete='SELF' AND world>0 AND week_no>? ORDER BY week_no",
      [id, week - 52],
    );
    for (final row in await db.rawQuery(
      "SELECT kind,payload_json FROM journal WHERE owner=? AND token LIKE ?",
      [id, 'selection/$year/%'],
    )) {
      invites[row.str('kind')] = List<String>.from(
        jsonDecode(row.str('payload_json'))['athletes'],
      );
    }
    freeCourts =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT (SELECT count(*) FROM journal WHERE owner=? AND kind='Free court') - (SELECT count(*) FROM journal WHERE owner=? AND token LIKE 'training/%' AND payload_json LIKE '%\"free\":true%')",
            [id, id],
          ),
        ) ??
        0;
    chapters = await db.query('chapter', orderBy: 'id');
    goal = (await db.query(
      'chapter',
      where: 'id=?',
      whereArgs: [min(chapters.length, chapter + 1)],
    )).single;
    // Chapters that share a tier take its events in catalog order.
    final scoped = _home(
      await db.rawQuery(
        "SELECT * FROM event WHERE scope IN ('ALL',?,?,?) ORDER BY id",
        [p['zone'], p['division'], 'N:${p['nation']}'],
      ),
    );
    roadEvents = [
      for (final c in chapters)
        () {
          final pool = scoped.where((e) => e['tier'] == c['tier']).toList();
          final nth = chapters
              .where(
                (o) => o.numAt('id') < c.numAt('id') && o['tier'] == c['tier'],
              )
              .length;
          return pool.isEmpty ? null : pool[nth % pool.length];
        }(),
    ];
    goalEvent = chapter < lastChapter ? roadEvents[goal.numAt('id') - 1] : null;
    items = await db.rawQuery(
      "SELECT i.*,coalesce(v.qty,0) owned,v.equipped FROM item i LEFT JOIN inventory v ON i.id=v.item AND v.owner=? WHERE i.category<>'Retired' ORDER BY tier,price",
      [id],
    );
    events = _home(
      await db.rawQuery(
        "SELECT * FROM event WHERE scope IN ('ALL',?,?,?) AND (?-offset)%period=0 ORDER BY week,id",
        [p['zone'], p['division'], 'N:${p['nation']}', year],
      ),
    );
    // The world title is not played for in a year of the World Games.
    if (year % 4 == 0) {
      events.removeWhere(
        (e) => e['tier'] == 'World' && e['id'] != goalEvent?['id'],
      );
    }
    milestones = await db.rawQuery(
      "SELECT * FROM journal WHERE owner=? AND kind LIKE 'Chapter % complete' ORDER BY rowid",
      [id],
    );
    table = await db.rawQuery(
      "SELECT s.*,o.hand,coalesce(l.height_cm,o.height_cm) height_cm,coalesce(l.look,o.face_seed) face_seed,o.rating,o.style,coalesce(l.alias,o.alias,?) name,coalesce(l.nation,o.nation,?) nation FROM standing s LEFT JOIN opponent o ON o.id=s.athlete LEFT JOIN lineup l ON l.owner=s.owner AND l.athlete=s.athlete WHERE s.owner=? ORDER BY rank",
      [p['display_name'], p['nation'], id],
    );
    final rows = await db.rawQuery(
      "SELECT e.*,x.bracket_json FROM entry x JOIN event e ON e.id=x.event WHERE owner=? AND week_no=? AND state='playing'",
      [id, week],
    );
    if (rows.isNotEmpty) {
      event = rows.single;
      draw = jsonDecode(event!.str('bracket_json'));
      _faces(draw);
    }
  }

  /// Gives the players of a draw made before the line-ups their new looks.
  void _faces(Object? part) {
    if (part is List) {
      part.forEach(_faces);
    } else if (part is Map) {
      final seed = part['face_seed'], of = '${part['id']}';
      if (seed is int && !Look.packed(seed)) {
        final id = of.startsWith('guest-') ? of.substring(6) : of;
        final now = table.where((r) => r['athlete'] == id).firstOrNull;
        part['face_seed'] = now?['face_seed'] ?? seed;
      }
      part.values.forEach(_faces);
    }
  }

  // Keep the first failure for the career planner, but let the calendar
  // show every requirement independently of the registration window.
  Iterable<({String key, String value, String? failure})> requirements(
    RowData e,
  ) sync* {
    for (final (key, have, message) in [
      ('chapter', chapter, "Complete chapter ${e['chapter']}"),
    ]) {
      final need = e.numAt(key);
      if (need > 0) {
        yield (
          key: key,
          value: '$have / $need',
          failure: have < need ? message : null,
        );
      }
    }
    // No ranking gate: entry follows the chapters, gear and money only.
    for (final k in ['racket', 'shoes', 'kit']) {
      final need = e.numAt(k), have = p.numAt(k);
      if (need > 0) {
        yield (
          key: k,
          value: '$have / $need',
          failure: have < need ? "Equip $k tier $need+" : null,
        );
      }
    }
    final fee = cost(e);
    if (fee > 0) {
      yield (
        key: 'fee',
        value: '${usd(money)} / ${usd(fee)}',
        failure: money < fee ? 'Need ${usd(fee)}' : null,
      );
    }
  }

  bool registrationOpen(RowData e) =>
      e['week'] == day ||
      e['id'] == 'T00-01' ||
      (goalEvent != null && e['id'] == goalEvent!['id']);

  String? gate(RowData e) {
    for (final check in requirements(e)) {
      if (check.failure != null) return check.failure;
    }
    return registrationOpen(e) ? null : 'Week ${e['week']}';
  }

  int cost(RowData e) => e.numAt('entry') + e.numAt('travel');
  Future<void> action(
    String kind,
    Future<String> Function(Transaction) run, {
    Map<String, Object?> Function()? extra,
  }) async {
    await db.transaction((t) async {
      final n = await t.rawUpdate(
        'UPDATE profile SET revision=revision+1 WHERE id=? AND revision=?',
        [id, p['revision']],
      );
      if (n != 1) throw StateError('Save changed. Please reopen your profile.');
      final summary = await run(t);
      await t.insert('journal', {
        'owner': id,
        'week_no': week,
        'token': 'v${p['revision']}',
        'kind': kind,
        'payload_json': jsonEncode({
          'summary': summary,
          if (kind == 'Match' || kind == 'Simulated match')
            'opponentId': rival['id'],
          ...?extra?.call(),
        }),
      });
    });
  }

  Future<void> cash(Transaction t, int amount, String reason) async {
    await t.insert('ledger', {
      'owner': id,
      'token': '$reason/${p['revision']}',
      'amount': amount,
      'reason': reason,
      'week_no': week,
    });
  }

  Future<void> give(Transaction t, String item, int qty) async {
    await t.rawInsert(
      'INSERT OR IGNORE INTO inventory(owner,item,qty) VALUES(?,?,0)',
      [id, item],
    );
    await t.rawUpdate(
      'UPDATE inventory SET qty=qty+? WHERE owner=? AND item=?',
      [qty, id, item],
    );
  }

  /// Buys [i], in main colour [dye], or equips one already owned.
  Future<void> purchase(RowData i, {int dye = 0}) {
    final drink = i['category'] == 'Drink';
    final buy = drink || i['owned'] == 0;
    // The item id marks a real purchase, so a tournament reset never takes
    // it away, even if the catalog renames the item later.
    return action(
      i.str('category'),
      extra: () => buy ? {'item': i['id']} : {},
      (t) async {
        if (buy) {
          final price = i.numAt('price') + dyeCost(i, dye);
          if (money < price) throw StateError('Insufficient funds');
          await cash(t, -price, 'Purchase');
          await give(t, i.str('id'), 1);
          if (!drink) await _keepLook(t, _dyed(i, dye));
        }
        // Accessories have no slot to fight for: see [wears].
        if (!drink && i['category'] != 'Accessory') {
          await _keepGear(t);
          await t.rawUpdate(
            'UPDATE inventory SET equipped=NULL WHERE owner=? AND equipped=?',
            [id, i['category']],
          );
          await t.rawUpdate(
            'UPDATE inventory SET equipped=? WHERE owner=? AND item=?',
            [i['category'], id, i['id']],
          );
        }
        return "${buy ? 'Bought' : 'Equipped'} ${i['name']}";
      },
    );
  }

  /// What the worn gear adds to a match: power, accuracy, speed, stamina.
  List<int> get gear => [
    stat('power'),
    stat('accuracy'),
    stat('speed'),
    stamina,
  ];

  /// A saved match plays its open rally again from the inputs, so that rally
  /// must keep the gear it was played with. Saves made before the gear was
  /// written down get it here, just before it changes.
  Future<void> _keepGear(Transaction t) async {
    if (event == null) return;
    final key = [id, week, gameId];
    const where = 'owner=? AND week_no=? AND match_id=?';
    for (final row in await t.query(
      'checkpoint',
      columns: ['seq', 'state_json'],
      where: where,
      whereArgs: key,
    )) {
      final RowData state;
      try {
        state = jsonDecode(row.str('state_json')) as RowData;
      } on FormatException {
        continue; // A damaged save is skipped when the match is loaded too.
      }
      final base = state['base'];
      if (base is! RowData || base['gear'] != null) continue;
      base['gear'] = gear;
      await t.update(
        'checkpoint',
        {'state_json': jsonEncode(state)},
        where: '$where AND seq=?',
        whereArgs: [...key, row['seq']],
      );
    }
  }

  /// A week working at the club for \$35. The planner uses it for weeks
  /// without an open event.
  Future<void> activity(String name) => action(name, (t) async {
    if (event != null) throw StateError('Finish the tournament first');
    if (name != 'Work') throw StateError('Unknown activity');
    await cash(t, 35, name);
    await advance(t, chapter);
    return '+\$35';
  });

  /// Drink one bottle during a match. Returns false when none is left.
  Future<bool> consumeDrink(String item) async {
    final changed = await db.rawUpdate(
      'UPDATE inventory SET qty=qty-1 WHERE owner=? AND item=? AND qty>0',
      [id, item],
    );
    return changed == 1;
  }

  /// Move to the next week. [resilience] is what a training week adds.
  Future<void> advance(Transaction t, int done, {int resilience = 0}) async {
    final rng = Random(seed);
    final batch = t.batch();
    final seasonStart = week - day + 1;
    // Simulate one result per active opponent. Keep the ranking window moving
    // even during weeks spent at the home club.
    for (final bot in table) {
      if (bot['athlete'] == 'SELF') continue;
      final r = bot.numAt('rank');
      if (rng.nextDouble() > .28) continue;
      final ceiling = r <= 8
          ? 13500
          : r <= 32
          ? 11000
          : r <= 60
          ? 8500
          : r <= 95
          ? 7000
          : r <= 160
          ? 5500
          : r <= 260
          ? 4000
          : r <= 400
          ? 2500
          : 1700;
      final strength = pow(1 - (r - 1) / 500, 4);
      final points =
          (ceiling * (.05 + .95 * rng.nextDouble()) * (.34 + .66 * strength))
              .round();
      batch.rawInsert("INSERT INTO result VALUES(?,?,?,NULL,'Tour',?,?)", [
        id,
        bot['athlete'],
        week,
        points,
        ceiling >= 5500 ? points : 0,
      ]);
    }
    await batch.commit(noResult: true);
    // Aggregate in Dart so the app also works on Android SQLite builds
    // that predate window functions. The original order breaks complete ties.
    final results = await t.rawQuery(
      'SELECT athlete,world,race,week_no,event FROM result WHERE owner=? AND week_no BETWEEN ? AND ? ORDER BY world DESC',
      [id, week - 51, week],
    );
    final top = <String, List<int>>{}, tour = <String, int>{};
    // Of a season the best 14 results count for the finals, at most three
    // of them from 100 events. The rows come best first.
    final counted = <String, int>{}, small = <String, int>{};
    final played = <String, int>{};
    for (final row in results) {
      final key = row.str('athlete');
      played[key] = (played[key] ?? 0) + 1;
      final list = top.putIfAbsent(key, () => []);
      if (list.length < 10) list.add(row.numAt('world'));
      if (row.numAt('week_no') >= seasonStart && row.numAt('race') > 0) {
        final low = '${row['event']}'.startsWith('T08-');
        if ((counted[key] ?? 0) >= 14 || low && (small[key] ?? 0) >= 3) {
          continue;
        }
        counted[key] = (counted[key] ?? 0) + 1;
        if (low) small[key] = (small[key] ?? 0) + 1;
        tour[key] = (tour[key] ?? 0) + row.numAt('race');
      }
    }
    final ranked = <RowData>[
      for (final bot in table)
        {
          'athlete': bot['athlete'],
          'rank': bot['rank'],
          'nation': bot['nation'],
          'total': (top[bot['athlete']] ?? <int>[]).fold<int>(
            0,
            (a, b) => a + b,
          ),
          'tour': tour[bot['athlete']] ?? 0,
        },
    ];
    ranked.sort((a, b) {
      final diff = b.numAt('total') - a.numAt('total');
      if (diff != 0) return diff;
      // BWF: on equal points, more tournaments played ranks higher.
      final more = (played[b['athlete']] ?? 0) - (played[a['athlete']] ?? 0);
      if (more != 0) return more;
      return a.numAt('rank') - b.numAt('rank');
    });
    if (day == 48 || (day == 26 && year % 4 == 0)) {
      final finals = day == 48;
      final kind = finals ? 'Finals' : 'Games';
      final selected = <String>[];
      if (finals) {
        final race = [...ranked]
          ..sort((a, b) => b.numAt('tour') - a.numAt('tour'));
        // The world champion of the year is asked too, if still in the top 20.
        final champion = await _worldChampion(t, seasonStart);
        final at = ranked.indexWhere((r) => r['athlete'] == champion);
        final quotas = <String, int>{};
        void ask(Iterable<RowData> from, int most) {
          for (final row in from) {
            if (selected.length == most) return;
            final country = row.str('nation'), who = row.str('athlete');
            if ((quotas[country] ?? 0) >= 2 || selected.contains(who)) continue;
            selected.add(who);
            quotas[country] = (quotas[country] ?? 0) + 1;
          }
        }

        ask(race, 7);
        if (at >= 0 && at < 20) ask([ranked[at]], 8);
        ask(race, 8);
      } else {
        final places = _Places('Games');
        final rows = [
          for (final (i, r) in ranked.indexed)
            {'id': r['athlete'], 'nation': r['nation'], 'rank': i + 1},
        ];
        selected.addAll([for (final r in places.pick(rows, 32)) r.str('id')]);
      }
      await t.insert('journal', {
        'owner': id,
        'week_no': week,
        'token': 'selection/$year/$kind',
        'kind': kind,
        'payload_json': jsonEncode({
          'summary': selected.contains('SELF')
              ? 'Qualified for $kind'
              : 'Missed the $kind cut',
          'athletes': selected,
        }),
      });
    }
    final update = t.batch();
    for (final (index, r) in ranked.indexed) {
      update.rawUpdate(
        'UPDATE standing SET rank=?,points=?,race=? WHERE owner=? AND athlete=?',
        [index + 1, r['total'], day == 52 ? 0 : r['tour'], id, r['athlete']],
      );
    }
    await update.commit(noResult: true);
    final rank = ranked.indexWhere((row) => row['athlete'] == 'SELF') + 1;
    final streak = rank == 1 ? (chapter >= 23 ? p.numAt('streak') + 1 : 1) : 0;
    await t.rawUpdate(
      'UPDATE profile SET world_rank=?,best_rank=min(best_rank,?),streak=? WHERE id=?',
      [rank, rank, streak, id],
    );
    await t.rawUpdate(
      'UPDATE profile SET week_no=week_no+1,resilience=min(26,resilience+?),completed=? WHERE id=?',
      [resilience, done, id],
    );
  }

  /// Who won the world title in the season from week [start], when the player
  /// was there to see it.
  Future<Object?> _worldChampion(Transaction t, int start) async {
    final rows = await t.rawQuery(
      "SELECT x.bracket_json FROM entry x JOIN event e ON e.id=x.event WHERE x.owner=? AND x.week_no>=? AND e.tier IN ('World','Games') AND x.state='paid' ORDER BY x.week_no DESC LIMIT 1",
      [id, start],
    );
    if (rows.isEmpty) return null;
    final rounds =
        (jsonDecode(rows.single.str('bracket_json')) as Map)['rounds']
            as List? ??
        [];
    for (final r in rounds.reversed) {
      if (r['stage'] != 'Knockout' || r['n'] != 2) continue;
      final m = (r['matches'] as List).first as Map;
      final sets = m['sets'] as List;
      final first = sets.where((v) => v[0] > v[1]).length > sets.length ~/ 2;
      return (m[first ? 'a' : 'b'] as Map?)?['id'];
    }
    return null;
  }

  /// How many play in a group of [e], and how many go through: three and the
  /// winner, or four and the best two. None in a knockout.
  static int groupWidth(RowData e) => switch (e['format']) {
    'KO' => 0,
    'GROUP48' => 3,
    _ => 4,
  };

  /// How many start the knockout rounds of [e].
  static int knockoutSize(RowData e) => switch (groupWidth(e)) {
    0 => e.numAt('draw'),
    3 => e.numAt('draw') ~/ 3,
    _ => e.numAt('draw') ~/ 2,
  };

  /// [prep] is the chapter 16 choice before the draw: 'video' studies the
  /// chapter rival, 'rest' sleeps on the train and packs a Citrus Boost.
  Future<void> enter(RowData e, {String? prep}) => action('Entered', (t) async {
    if (event != null || gate(e) != null) throw StateError('Not eligible');
    if (prep == 'rest') await give(t, 'D0', 1);
    final local = e.numAt('chapter') < 5;
    final random = Random(seed);
    final rivals = await t.rawQuery(
      'SELECT o.id,coalesce(l.alias,o.alias) alias,coalesce(l.nation,o.nation) nation,o.rating,o.style,o.hand,coalesce(l.look,o.face_seed) face_seed,coalesce(l.height_cm,o.height_cm) height_cm,s.rank FROM opponent o JOIN standing s ON s.athlete=o.id LEFT JOIN lineup l ON l.owner=s.owner AND l.athlete=o.id WHERE s.owner=? ORDER BY s.rank',
      [id],
    );
    final entrants = e.numAt('draw');
    final qualifier = e.numAt(woman ? 'q_ws' : 'q_ms');
    final group = e['format'] != 'KO';
    final width = groupWidth(e);
    // The last four places of a draw go through qualifying. Who has to play
    // there is decided by the place among those who entered, not by the
    // world rank itself.
    final extra = qualifier > 0 ? qualifier ~/ 4 - 1 : 0;
    var people = _field(e, rivals, entrants - 1 + extra, random);
    final better = people.where((r) => _ahead(e, r, self) < 0).length;
    final qualifying = qualifier > 0 && better >= entrants - 4;
    if (!qualifying) people = people.take(entrants - 1).toList();
    people.sort((a, b) => _ahead(e, b, a));
    if (group) people = _pots(e, people, entrants ~/ width, random);
    final q = qualifying ? extra : 0;
    if (q > 0) {
      // A wild card is a place in the main draw.
      people = [
        ...people.where((r) => r['wild'] != true),
        ...people.where((r) => r['wild'] == true),
      ];
    }
    final stage = q > 0
        ? 'Qualifier'
        : group
        ? 'Group'
        : 'Knockout';
    var initial = people
        .take(
          q > 0
              ? q
              : group
              ? width - 1
              : entrants - 1,
        )
        .toList();
    var rest = people.skip(initial.length).toList();
    // The chapter rival is the top seed of a knockout draw. In a group
    // event they close out the player's own group. Catalog rows are
    // read-only, so the styled rival is a copy in place of the original.
    if (e['tier'] == goal['tier'] && initial.isNotEmpty) {
      final star = group
          ? initial.last
          : people.lastWhere((r) => r['wild'] != true);
      final styled = {...star, 'style': goal['opponent']};
      for (final list in [initial, rest]) {
        final at = list.indexOf(star);
        if (at >= 0) list[at] = styled;
      }
    }
    if (!group) {
      initial = _seeded(e, initial, random);
      if (rest.isNotEmpty) rest = _seeded(e, rest, random);
    }
    final groups = <List<RowData>>[];
    if (group) {
      final participants = [self, ...initial, ...rest];
      for (int start = 0; start < entrants; start += width) {
        groups.add([
          for (int i = 0; i < width; i++)
            _Draw.member(participants[start + i], start + i),
        ]);
      }
    }
    final bracket = {
      'lesson': local ? e['tier'] : '',
      'groups': groups,
      'history': [],
      'stage': stage,
      'field': initial,
      'bench': rest,
      'next': initial.first,
      'results': [],
      'long': false,
      'wins': 0,
      'groupGames': 0,
      'prep': ?prep,
    };
    await cash(t, -cost(e), 'Entry');
    await t.insert('entry', {
      'owner': id,
      'week_no': week,
      'event': e['id'],
      'state': 'playing',
      'draw_seed': seed,
      'bracket_json': jsonEncode(bracket),
    });
    return e.str('name');
  });
  Future<List<RowData>> archives() => db.rawQuery(
    "SELECT x.week_no,e.id AS event_id,e.name,e.draw,e.format,e.tier,x.state,x.result,j.payload_json FROM entry x JOIN event e ON x.event=e.id LEFT JOIN journal j ON j.owner=x.owner AND j.token='settle/'||x.week_no WHERE x.owner=? AND x.state!='playing' ORDER BY x.week_no DESC",
    [id],
  );

  /// All the money won on court so far.
  Future<int> earned() async =>
      Sqflite.firstIntValue(
        await db.rawQuery(
          "SELECT sum(amount) FROM ledger WHERE owner=? AND reason IN ('Match','Prize')",
          [id],
        ),
      ) ??
      0;
  Future<RowData> archivedDraw(int forWeek) async {
    final rows = await db.query(
      'entry',
      columns: ['bracket_json'],
      where: 'owner=? AND week_no=?',
      whereArgs: [id, forWeek],
    );
    return jsonDecode(rows.single.str('bracket_json')) as RowData;
  }

  static List<RowData> standings(List members) => _Draw.standings(members);

  /// Simulated strength: the typical rating of athletes ranked around the
  /// player, plus one point per 20 Resilience.
  int get rating {
    final rank = p.numAt('world_rank');
    final near =
        table
            .where(
              (r) =>
                  r['athlete'] != 'SELF' && (r.numAt('rank') - rank).abs() <= 6,
            )
            .map((r) => r.numAt('rating'))
            .toList()
          ..sort();
    final base = near.isEmpty ? 40 : near[near.length ~/ 2];
    return min(98, base + resilience ~/ 5);
  }

  RowData get self => {
    'id': 'SELF',
    'alias': p['display_name'],
    'hand': leftHanded ? 'L' : 'R',
    'nation': p['nation'],
    'rating': rating,
  };
  List<List<RowData>> get groups => [
    for (final group in draw['groups'] ?? []) _Draw.standings(group),
  ];
  int get fieldSize => (draw['field'] as List).length + 1;
  String get round => switch (draw['stage']) {
    'Qualifier' => 'Qualifier • $fieldSize',
    'Group' => 'Group • ${draw['groupGames'] + 1}/3',
    'Bronze' => 'Bronze match',
    _ => switch (fieldSize) {
      2 => 'Final',
      4 => 'Semi-final',
      8 => 'Quarter-final',
      _ => 'Round of $fieldSize',
    },
  };
  Future<RowData?> checkpoint() async {
    final rows = await db.rawQuery(
      'SELECT state_json FROM checkpoint WHERE owner=? AND week_no=? AND match_id=? ORDER BY seq DESC LIMIT 3',
      [id, week, gameId],
    );
    for (final row in rows) {
      try {
        final data = jsonDecode(row.str('state_json'));
        if (data is! RowData ||
            data['base'] is! RowData ||
            data['long'] is! bool) {
          continue;
        }
        final base = data['base'] as RowData;
        bool score(dynamic v) => v is int && v >= 0 && v <= 21;
        if (!score(base['a']) ||
            !score(base['b']) ||
            base['serve'] is! bool ||
            base['clock'] is! double ||
            base['sets'] is! List ||
            !(base['sets'] as List).every(
              (v) => v is List && v.length == 2 && v.every(score),
            ) ||
            base['ai'] is! List ||
            (base['ai'] as List).length < 8 ||
            !(base['ai'] as List).every((v) => v is double)) {
          continue;
        }
        if (data['version'] != 1) {
          return {...data, 'a': base['a'], 'b': base['b']};
        }
        final end = data['frame'], commands = data['commands'];
        if (end is! int || end < 0 || end > 450000 || commands is! List) {
          continue;
        }
        int previous = 0;
        if (!commands.every((c) {
          if (c is! List ||
              c.length != 4 ||
              c[0] is! int ||
              c[0] < previous ||
              c[0] > end ||
              c[2] is! int) {
            return false;
          }
          previous = c[0];
          final v = c[3];
          return switch (c[1]) {
            'up' => v is bool,
            'shot' || 'tap' => v is int && v >= 0 && v < 4,
            'side' || 'aim' => v is double && v.abs() <= 1,
            'trick' => true,
            _ => false,
          };
        })) {
          continue;
        }
        return data;
      } on FormatException {
        continue;
      }
    }
    return null;
  }

  Future<void> save(String json) async {
    final key = [id, week, gameId];
    await db.transaction((t) async {
      final seq = Sqflite.firstIntValue(
        await t.rawQuery(
          'SELECT coalesce(max(seq),0)+1 FROM checkpoint WHERE owner=? AND week_no=? AND match_id=?',
          key,
        ),
      )!;
      final record = <String, Object>{
        'owner': id,
        'week_no': week,
        'match_id': gameId,
        'seq': seq,
        'engine_version': 1,
        'state_json': json,
        'created_ms': DateTime.now().millisecondsSinceEpoch,
      };
      await t.insert('checkpoint', record);
      final state = jsonDecode(json) as RowData;
      if (seq == 1 || state['frame'] < 8) {
        final base = state['base'] as RowData;
        await t.insert('checkpoint', {
          ...record,
          'seq': 0,
          'state_json': jsonEncode({
            ...state,
            'frame': 0,
            'commands': [],
            'a': base['a'],
            'b': base['b'],
          }),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await t.rawDelete(
        'DELETE FROM checkpoint WHERE owner=? AND week_no=? AND match_id=? AND seq>0 AND seq<?',
        [...key, seq - 1],
      );
    });
  }

  Future<void> finish(
    List<(int, int)> scores,
    bool long,
    List<String> lostPoints, {
    bool simulated = false,
    List<double>? memory,
    List<int>? times,
  }) => action(simulated ? 'Simulated match' : 'Match', (t) async {
    final won = scores.where((s) => s.$1 > s.$2).length == 2;
    final money = won ? 10 : 4;
    final e = event!;
    final summary =
        "${won ? 'W' : 'L'}  ${rival['alias']}  ${scores.map((s) => '${s.$1}–${s.$2}').join('   ')}";
    final random = Random(seed + gameNo);
    final b = jsonDecode(jsonEncode(draw)) as RowData;
    (b['results'] as List).add(summary);
    await cash(t, money, 'Match');
    if (!simulated) {
      await _note(t, 'did-match');
      if (won) await _note(t, 'did-win');
    }
    final other = rival['id'];
    if (!simulated && other is String) {
      final past = h2h[other] ?? {};
      final w = (past['w'] as int? ?? 0) + (won ? 1 : 0);
      final l = (past['l'] as int? ?? 0) + (won ? 0 : 1);
      await t.insert('journal', {
        'owner': id,
        'week_no': week,
        'token': 'h2h/$other',
        'kind': 'Head to head',
        'payload_json': jsonEncode({
          'summary': 'vs ${rival['alias']}  ·  $w–$l',
          'alias': rival['alias'],
          'w': w,
          'l': l,
          'ai': ?memory,
        }),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    if (lostPoints.isNotEmpty) {
      await t.insert('journal', {
        'owner': id,
        'week_no': week,
        'token': 'review/$week/$gameId',
        'kind': 'Match review  ·  ${rival['alias']}',
        'payload_json': jsonEncode({
          'opponentId': other,
          'summary': lostPoints.join('\n'),
        }),
      });
    }
    if (times != null) {
      await _keepTime(t, '$week/${p['revision']}', {
        'title': e['name'],
        'rival': rival['alias'],
        'won': won,
        'sets': times,
        'scores': [
          for (final s in scores) [s.$1, s.$2],
        ],
      });
    }
    final field = b['field'] as List;
    final bench = b['bench'] as List;
    String? place;
    final sim = _Draw(random, e['tier'] == 'Nations');
    final group = b['stage'] == 'Group';
    final score = sim.tie(self, rival, first: scores, group: group);
    final progress = _Draw.won(score);
    final rounds = b['rounds'] ??= [];
    rounds.add({
      'stage': b['stage'],
      'n': fieldSize,
      'day': b['groupGames'] + 1,
      'matches': sim.matches,
    });
    if (sim.team) {
      final wins = score.where((r) => r.$1 > r.$2).length;
      b['results'].add('Team $wins–${score.length - wins}');
    }
    if (group) {
      final pools = b['groups'] as List?;
      if (pools != null) {
        sim.groupRound(pools, b['groupGames'], score);
        // In a group of three the other two meet on the last day.
        if (pools.first.length == 3 && b['groupGames'] == 1) {
          final last = _Draw(random, sim.team)..lastDay(pools);
          rounds.add({
            'stage': 'Group',
            'n': pools.length * 2,
            'day': 3,
            'matches': last.matches,
          });
        }
      }
      field.removeAt(0);
      b['groupGames']++;
      if (progress) b['wins']++;
      if (field.isEmpty) {
        // Keep in-progress saves created before the full group stage.
        final qualified = pools != null
            ? sim.playoffs(pools)
            : b['wins'] >= 2
            ? bench.take(e.numAt('draw') ~/ 2 - 1).toList()
            : [];
        if (qualified.isEmpty) {
          place = 'GROUP';
          if (pools != null) {
            sim.complete(
              rounds,
              _Draw.pairGroups(pools).expand((pair) => pair).toList(),
            );
          }
        } else {
          b['stage'] = 'Knockout';
          field.addAll(qualified);
        }
      }
    } else if (b['stage'] == 'Bronze') {
      place = won ? 'BRONZE' : 'SF';
    } else if (!progress) {
      if (fieldSize == 4 && e['tier'] == 'Games') {
        b['stage'] = 'Bronze';
        final other = sim.tie(field[1], field[2]);
        final loser = field[_Draw.won(other) ? 2 : 1];
        sim.complete(rounds, [rival, field[_Draw.won(other) ? 1 : 2]]);
        field
          ..clear()
          ..add(loser);
      } else {
        final winners = <RowData>[rival];
        for (int i = 1; i + 1 < field.length; i += 2) {
          final a = field[i], c = field[i + 1];
          winners.add(_Draw.won(sim.tie(a, c)) ? a : c);
        }
        sim.complete(
          rounds,
          winners,
          mainDraw: b['stage'] == 'Qualifier' ? bench : null,
        );
        place = b['stage'] == 'Qualifier'
            ? 'QUAL'
            : switch (fieldSize) {
                2 => 'F',
                4 => 'SF',
                8 => 'QF',
                _ => 'R$fieldSize',
              };
      }
    } else {
      field.removeAt(0);
      final remaining = <dynamic>[];
      for (int i = 0; i < field.length; i += 2) {
        final a = field[i], c = field[i + 1];
        final result = sim.tie(a, c);
        remaining.add(_Draw.won(result) ? a : c);
        (b['history'] ??= []).add(
          "${a['alias']}  ${result.map((r) => '${r.$1}–${r.$2}').join('  ')}  ${c['alias']}",
        );
      }
      field
        ..clear()
        ..addAll(remaining);
      if (field.isEmpty) {
        if (b['stage'] == 'Qualifier') {
          b['stage'] = 'Knockout';
          b['qualifying'] = gameNo + 1;
          field.addAll(bench);
        } else {
          place = 'WIN';
        }
      }
    }
    if (place == null) {
      b['next'] = field.first;
    } else {
      final passed = await settle(t, e, place, b);
      if (!passed && e['tier'] == 'Trials' && goal.numAt('id') == 5) {
        await t.insert('journal', {
          'owner': id,
          'week_no': week,
          'token': 'report/$week',
          'kind': 'Counter-attack report  ·  ${rival['alias']}',
          'payload_json': jsonEncode({
            'summary': [
              '${rival['alias']} stays on court with you after the Trials.',
              if (lostPoints.isEmpty)
                'Their note: you won the rallies you started. Start more of them.'
              else ...[
                'Their note on your last lost points:',
                ...lostPoints,
                'Recover to the centre before their reply, then attack the second shot.',
              ],
            ].join('\n'),
          }),
        });
      }
    }
    await t.update(
      'entry',
      {
        'bracket_json': jsonEncode(b),
        'state': place == null ? 'playing' : 'paid',
        'result': place,
      },
      where: 'owner=? AND week_no=?',
      whereArgs: [id, week],
    );
    await t.rawDelete('DELETE FROM checkpoint WHERE owner=? AND week_no=?', [
      id,
      week,
    ]);
    return '$summary  +${usd(money)}';
  });

  Future<void> _keepTime(DatabaseExecutor t, String token, RowData match) =>
      t.insert('journal', {
        'owner': id,
        'week_no': week,
        'token': 'time/$token',
        'kind': 'Match time',
        'payload_json': jsonEncode(match),
      });

  /// Writes down how long a finished Quick Match took.
  Future<void> keepQuickTime(RowData match) => _keepTime(
    db,
    'quick/${DateTime.now().microsecondsSinceEpoch}',
    {...match, 'quick': true},
  );

  /// Every match that was timed, the latest first: title, rival, won, the
  /// seconds of each set and the scores; quick for a Quick Match.
  Future<List<RowData>> matchTimes() async => [
    for (final row in await db.rawQuery(
      "SELECT payload_json FROM journal WHERE owner=? AND kind='Match time' ORDER BY rowid DESC",
      [id],
    ))
      jsonDecode(row.str('payload_json')) as RowData,
  ];

  /// What leaving the current event costs: the fee already paid is gone, a
  /// fine of half of it (at least \$5, never more than the player has) and
  /// a tenth of the event's ranking points off the counted results.
  ({int fee, int fine, int points}) get withdrawal {
    final e = event;
    if (e == null) return (fee: 0, fine: 0, points: 0);
    final fee = cost(e);
    final held = recent.fold<int>(0, (sum, r) => sum + r.numAt('world'));
    return (
      fee: fee,
      fine: min(money, max(5, (fee * .5).round())),
      points: min(held, (e.numAt('points') * .1).round()),
    );
  }

  /// Leave the current tournament between matches. The fee is not refunded,
  /// a fine is paid and ranking points are lost (see [withdrawal]). The
  /// event stays open: enter again to replay it from the first round.
  Future<void> withdraw() => action('Withdrew', (t) async {
    final e = event;
    if (e == null) throw StateError('No tournament to leave');
    final cost = withdrawal;
    if (cost.fine > 0) await cash(t, -cost.fine, 'Withdrawal fine');
    // Take the points off the best counted results first.
    var left = cost.points;
    for (final row in await t.rawQuery(
      "SELECT rowid,world FROM result WHERE owner=? AND athlete='SELF' AND world>0 AND week_no>? ORDER BY world DESC",
      [id, week - 52],
    )) {
      if (left <= 0) break;
      final take = min(left, row.numAt('world'));
      await t.rawUpdate('UPDATE result SET world=world-? WHERE rowid=?', [
        take,
        row['rowid'],
      ]);
      left -= take;
    }
    await t.update(
      'entry',
      {'state': 'withdrawn', 'result': 'WD'},
      where: 'owner=? AND week_no=?',
      whereArgs: [id, week],
    );
    await t.rawDelete('DELETE FROM checkpoint WHERE owner=? AND week_no=?', [
      id,
      week,
    ]);
    await advance(t, chapter);
    return "${e['name']}  ·  Withdrew  -${usd(cost.fine)}  -${cost.points} pts";
  });

  /// Before the last group match, what each result of the player's match
  /// means for reaching the knockout stage. Null outside that moment.
  List<(String, String)>? groupOutlook() {
    final pools = draw['groups'] as List?;
    if (draw['stage'] != 'Group' || pools == null || pools.isEmpty) return null;
    final group = pools.first as List, last = group.length - 1;
    if (draw['groupGames'] != last - 1) return null;
    const outcomes = {
      'Win 2–0': [(15, 10), (15, 10)],
      'Win 2–1': [(15, 10), (10, 15), (15, 10)],
      'Lose 1–2': [(10, 15), (15, 10), (10, 15)],
      'Lose 0–2': [(10, 15), (10, 15)],
    };
    final x = group[1] as RowData, y = group[2] as RowData;
    final lines = <(String, String)>[];
    for (final MapEntry(key: label, value: mine) in outcomes.entries) {
      final through = <bool>[];
      final other = <String, bool>{};
      for (final MapEntry(key: side, value: theirs) in outcomes.entries) {
        final copy = jsonDecode(jsonEncode(group)) as List;
        final sim = _Draw(Random(0), false);
        sim.record(copy[0], copy[last], mine);
        sim.record(copy[1], copy[2], theirs);
        final top = _Draw.standings(
          copy,
        ).take(last == 2 ? 1 : 2).map((m) => m['id']);
        final ok = top.contains('SELF');
        through.add(ok);
        other[side] = ok;
      }
      final String verdict;
      if (through.every((v) => v)) {
        verdict = 'Through';
      } else if (through.every((v) => !v)) {
        verdict = 'Out';
      } else {
        final ok = {
          for (final o in other.entries)
            if (o.value) o.key,
        };
        verdict = ok.length == 2 && ok.every((k) => k.startsWith('Win'))
            ? 'Through if ${x['alias']} beats ${y['alias']}'
            : ok.length == 2 && ok.every((k) => k.startsWith('Lose'))
            ? 'Through if ${y['alias']} beats ${x['alias']}'
            : 'Depends on set and point difference';
      }
      lines.add((label, verdict));
    }
    return lines;
  }

  /// The next event at the current chapter's tier, searching up to eight
  /// seasons ahead so four-yearly events are found. Returns the row and
  /// its absolute week number.
  Future<(RowData, int)?> nextGoal() async =>
      goalEvent == null ? null : (goalEvent!, week);

  /// One protected week on the way to the next chapter event. The tour
  /// plays on, the player's ranking results move forward with the calendar
  /// so none expire. No money or points are earned.
  Future<void> skipWeek() async {
    if (event != null) throw StateError('Finish the tournament first');
    await db.transaction((t) async {
      final n = await t.rawUpdate(
        'UPDATE profile SET revision=revision+1 WHERE id=? AND revision=?',
        [id, p['revision']],
      );
      if (n != 1) throw StateError('Save changed. Please reopen your profile.');
      // Two steps avoid primary key clashes while every row moves one week.
      // Race points only count inside the season they were earned in.
      // The parking range sits far below the seed results' own negative
      // weeks, which stay where they are.
      await t.rawUpdate(
        "UPDATE result SET race=CASE WHEN (week_no-1)/52=week_no/52 THEN race ELSE 0 END, week_no=-(week_no+1)-1000000 WHERE owner=? AND athlete='SELF' AND week_no>0",
        [id],
      );
      await t.rawUpdate(
        "UPDATE result SET week_no=-week_no-1000000 WHERE owner=? AND athlete='SELF' AND week_no<-1000000",
        [id],
      );
      await advance(t, chapter);
    });
  }

  /// Reasons the chapter event could still refuse entry after a skip.
  /// Skipping protects ranking points but never raises rank.
  List<String> skipWarnings(RowData e) {
    final out = <String>[];
    final rank = p.numAt('world_rank');
    if (e['tier'] == 'Games') {
      if (rank > 16) {
        out.add('Games places go to the top 16 at the cut. You are #$rank.');
      }
    } else if (e.numAt('max_rank') > 0 && rank > e.numAt('max_rank')) {
      out.add('Top ${e['max_rank']} needed. You are #$rank.');
    }
    for (final k in ['racket', 'shoes', 'kit', 'accessory']) {
      if (p.numAt(k) < e.numAt(k)) {
        out.add('Equip $k tier ${e[k]}+ before you play.');
      }
    }
    if (money < cost(e)) out.add('Entry and travel cost ${usd(cost(e))}.');
    return out;
  }

  /// One step of Plan next cycle. Plays the best open non-chapter event
  /// with simulated matches, rests when tired and works when nothing is
  /// open. Chapter events are left for the player.
  Future<String> autoStep() async {
    if (event != null) {
      final sim = _Draw(Random(seed * 31 + gameNo), false);
      final scores = sim.simulate(self, rival);
      final won = _Draw.won(scores);
      await finish(scores, false, const [], simulated: true);
      return "${event!['name']}  ·  ${won ? 'W' : 'L'} ${rival['alias']}";
    }
    final open =
        events
            .where(
              (e) =>
                  e.numAt('week') == day &&
                  e['tier'] != goal['tier'] &&
                  e['id'] != 'T00-01' &&
                  gate(e) == null,
            )
            .toList()
          ..sort((a, b) {
            final pts = b.numAt('points') - a.numAt('points');
            return pts != 0 ? pts : b.numAt('prize') - a.numAt('prize');
          });
    if (open.isNotEmpty) {
      await enter(open.first);
      return 'Entered ${open.first['name']}';
    }
    await activity('Work');
    return 'Work';
  }

  Future<bool> settle(Transaction t, RowData e, String place, RowData b) async {
    const factors = {
      'QUAL': (1, 5),
      'R64': (2, 10),
      'R32': (4, 25),
      'R16': (8, 40),
      'GROUP': (8, 20),
      'QF': (16, 55),
      'SF': (30, 70),
      'BRONZE': (40, 75),
      'F': (55, 85),
      'WIN': (100, 100),
    };
    // Only the champion is paid. Any other finish pays nothing and the
    // event can be entered again from the first round.
    final won = place == 'WIN';
    final (pct, _) = factors[place]!;
    final passed =
        won &&
        chapter < lastChapter &&
        goalEvent != null &&
        goalEvent!['id'] == e['id'];
    final amount = won
        ? (e.numAt('prize') * pct / 100).round() +
              (passed ? goal.numAt('bonus') : 0)
        : 0;
    final points = won ? pointsFor(e, place) : 0;
    await cash(t, amount, 'Prize');
    String reward = '';
    if (won) {
      final first =
          Sqflite.firstIntValue(
            await t.rawQuery(
              "SELECT count(*) FROM entry WHERE owner=? AND event=? AND result='WIN'",
              [id, e['id']],
            ),
          ) ==
          0;
      final code = e.str(first ? 'first_item' : 'repeat_item');
      final item = items.firstWhere((i) => i['id'] == code);
      final qty = first ? 1 : e.numAt('qty');
      if (item['category'] != 'Drink' && item.numAt('owned') > 0) {
        final refund = (item.numAt('price') * .25).round();
        await cash(t, refund, 'Duplicate');
        reward = ' • Duplicate +${usd(refund)}';
      } else {
        await give(t, code, qty);
        reward = " • ${item['name']} ×$qty";
      }
    }
    await t.insert('result', {
      'owner': id,
      'athlete': 'SELF',
      'week_no': week,
      'event': e['id'],
      'place': place,
      'world': points,
      'race': e.str('tier').startsWith('Lift') || e['tier'] == 'Crown'
          ? points
          : 0,
    });
    var msg = "${e['name']}  ·  $place  +${usd(amount)}$reward  +$points pts";
    if (points > 0) {
      final drop = week + 52;
      msg += '  ·  drops Y${(drop - 1) ~/ 52 + 1} W${(drop - 1) % 52 + 1}';
    }
    if (b['qualifying'] case final int q) {
      final played = (b['results'] as List)
          .where((line) => !line.toString().startsWith('Team '))
          .length;
      msg += '  ·  $played matches, $q in qualifying';
    }
    await t.insert('journal', {
      'owner': id,
      'week_no': week,
      'token': 'settle/$week',
      'kind': passed ? 'Chapter ${chapter + 1} complete' : 'Tournament',
      'payload_json': jsonEncode({
        'summary': msg,
        if (passed) 'chapter': chapter + 1,
        'prize': amount,
        'points': points,
        'reward': reward,
      }),
    });
    await advance(t, chapter + (passed ? 1 : 0));
    return passed;
  }
}
