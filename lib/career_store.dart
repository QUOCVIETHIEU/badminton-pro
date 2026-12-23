import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

part 'career_draw.dart';

typedef RowData = Map<String, dynamic>;

extension Fields on RowData {
  int numAt(String key) => this[key] as int;
  String str(String key) => this[key] as String;
}

class CareerStore {
  CareerStore._(this.db);
  final Database db;
  static Future<CareerStore> open() async {
    final path = '${await getDatabasesPath()}/rally-career.sqlite';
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

  static const catalogVersion = 2;
  static const _catalog = {
    'item': [
      'category', 'name', 'tier', 'rarity', 'price', 'power', 'accuracy', //
      'endurance', 'recovery', 'shape', 'colors', 'motif', 'detail',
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
        await t.execute('PRAGMA user_version=$catalogVersion');
      });
    } finally {
      await db.execute('DETACH DATABASE seed');
      await databaseFactory.deleteDatabase(seedPath);
    }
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
    });
    return owner;
  }

  Future<Season> load(String owner) async {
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

  /// Total XP needed to reach [level]. Each level costs 50 XP more than the
  /// one before, so the cap of 60 is a long-term goal rather than week 40.
  static int xpFor(int level) => 25 * (level - 1) * (level + 6);
  int get level {
    final xp = p.numAt('xp');
    int l = 1;
    while (l < 60 && xp >= xpFor(l + 1)) {
      l++;
    }
    return l;
  }

  int get money => p.numAt('dollars');
  int get chapter => p.numAt('completed');
  int get fitness => p.numAt('fitness');
  int get seed => p.numAt('seed') + week * 131;
  late final RowData appearance = jsonDecode(p.str('appearance')) as RowData;
  late final int lookId = appearance['look'] ?? 0;
  bool get leftHanded => appearance['hand'] == 'L';
  bool get teamKit => chapter >= 5 && appearance['teamKit'] == true;
  Future<void> chooseTeamKit(bool wear) => action('National team', (t) async {
    if (chapter < 5 || event != null) throw StateError('Kit locked');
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
  bool get woman => p['division'] == 'WS';
  late List<RowData> items, events, logs, table, chapters;
  late RowData goal;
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
  // Court passes from a missed District goal. Each covers one weekly
  // training session without the Fitness cost.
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
    if (weekly && fitness < 8 && freeCourts < 1) {
      throw StateError('Rest before training');
    }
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
        await advance(t, 60, free ? 0 : -8, chapter);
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
              ? '$key  ·  ${marks.length}/5 played${marks.length == 5 ? "  ·  +60 XP  ${free ? 'Free court' : '−8 Fitness'}" : ""}'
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

  Future<void> read() async {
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
    final counts = await db.rawQuery(
      "SELECT kind,count(*) n FROM journal WHERE owner=? AND kind IN ('Match','Lucky spin') GROUP BY kind",
      [id],
    );
    final totals = {for (final r in counts) r['kind']: r.numAt('n')};
    freeCourts =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT (SELECT count(*) FROM journal WHERE owner=? AND kind='Free court') - (SELECT count(*) FROM journal WHERE owner=? AND token LIKE 'training/%' AND payload_json LIKE '%\"free\":true%')",
            [id, id],
          ),
        ) ??
        0;
    matchCount = totals['Match'] ?? 0;
    tickets = matchCount ~/ 3 - (totals['Lucky spin'] ?? 0);
    chapters = await db.query('chapter', orderBy: 'id');
    goal = (await db.query(
      'chapter',
      where: 'id=?',
      whereArgs: [min(24, chapter + 1)],
    )).single;
    items = await db.rawQuery(
      'SELECT i.*,coalesce(v.qty,0) owned,v.equipped FROM item i LEFT JOIN inventory v ON i.id=v.item AND v.owner=? ORDER BY tier,price',
      [id],
    );
    events = await db.rawQuery(
      "SELECT * FROM event WHERE scope IN ('ALL',?,?) AND (?-offset)%period=0 ORDER BY week,id",
      [p['zone'], p['division'], year],
    );
    milestones = await db.rawQuery(
      "SELECT * FROM journal WHERE owner=? AND kind LIKE 'Chapter % complete' ORDER BY rowid",
      [id],
    );
    logs = await db.rawQuery(
      'SELECT * FROM journal WHERE owner=? ORDER BY rowid DESC LIMIT 80',
      [id],
    );
    table = await db.rawQuery(
      "SELECT s.*,o.hand,o.height_cm,o.face_seed,o.rating,o.style,coalesce(o.alias,?) name,coalesce(o.nation,?) nation FROM standing s LEFT JOIN opponent o ON o.id=s.athlete WHERE owner=? ORDER BY rank",
      [p['display_name'], p['nation'], id],
    );
    final rows = await db.rawQuery(
      "SELECT e.*,x.bracket_json FROM entry x JOIN event e ON e.id=x.event WHERE owner=? AND week_no=? AND state='playing'",
      [id, week],
    );
    if (rows.isNotEmpty) {
      event = rows.single;
      draw = jsonDecode(event!.str('bracket_json'));
    }
  }

  // Keep the first failure for the career planner, but let the calendar
  // show every requirement independently of the registration window.
  Iterable<({String key, String value, String? failure})> requirements(
    RowData e,
  ) sync* {
    for (final (key, have, message) in [
      ('chapter', chapter, "Complete chapter ${e['chapter']}"),
      ('level', level, "Reach level ${e['level']}"),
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
    final special = e['tier'] == 'Games' || e['tier'] == 'Finals';
    if (special && invites.containsKey(e['tier'])) {
      final invited = invites[e['tier']]!.contains('SELF');
      yield (
        key: 'invite',
        value: '',
        failure: invited ? null : 'Missed qualifying cut',
      );
    } else if (e.numAt('max_rank') > 0) {
      final rank = p.numAt('world_rank'), limit = e.numAt('max_rank');
      yield (
        key: 'rank',
        value: '#$rank / Top $limit',
        failure: rank > limit ? "Reach top $limit" : null,
      );
    }
    for (final k in ['racket', 'shoes', 'kit', 'accessory']) {
      final need = e.numAt(k), have = p.numAt(k);
      if (need > 0) {
        yield (
          key: k,
          value: '$have / $need',
          failure: have < need ? "Equip $k tier $need+" : null,
        );
      }
    }
    final minimum = e.numAt('fitness'), fee = cost(e);
    if (minimum > 0) {
      yield (
        key: 'fitness',
        value: '$fitness / $minimum',
        failure: fitness < minimum ? "Fitness $minimum needed" : null,
      );
    }
    if (fee > 0) {
      yield (
        key: 'fee',
        value: '\$$money / \$$fee',
        failure: money < fee ? 'Need \$$fee' : null,
      );
    }
    if (!invites.containsKey('Finals') && e['tier'] == 'Finals') {
      final race = table.toList()
        ..sort((a, b) => b.numAt('race').compareTo(a.numAt('race')));
      final place = race.indexWhere((r) => r['athlete'] == 'SELF') + 1;
      yield (
        key: 'race',
        value: '#$place / Top 8',
        failure: place > 0 && place <= 8 ? null : 'Top 8 in Race needed',
      );
    }
  }

  bool registrationOpen(RowData e) => e['week'] == day || e['id'] == 'T00-01';

  String? gate(RowData e) {
    for (final check in requirements(e)) {
      if (check.failure != null) return check.failure;
    }
    return registrationOpen(e) ? null : 'Week ${e['week']}';
  }

  int cost(RowData e) => e.numAt('entry') + e.numAt('travel');
  Future<void> action(
    String kind,
    Future<String> Function(Transaction) run,
  ) async {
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

  Future<void> purchase(RowData i, {bool use = false}) =>
      action(i.str('category'), (t) async {
        final drink = i['category'] == 'Drink';
        if (event != null && !drink) {
          throw StateError('Equipment locked during competition');
        }
        if (use) {
          if (!drink || fitness == 100 || i['owned'] == 0) {
            throw StateError('Cannot use this item');
          }
          await give(t, i.str('id'), -1);
          await t.rawUpdate(
            'UPDATE profile SET fitness=min(100,fitness+?) WHERE id=?',
            [i['recovery'], id],
          );
          return "Used ${i['name']}";
        }
        final buy = drink || i['owned'] == 0;
        if (buy) {
          if (money < i.numAt('price')) throw StateError('Insufficient funds');
          await cash(t, -i.numAt('price'), 'Purchase');
          await give(t, i.str('id'), 1);
        }
        if (!drink) {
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
      });
  int tickets = 0, matchCount = 0;
  int wheelIndex = 0;
  Future<void> spin() => action('Lucky spin', (t) async {
    if (tickets < 1) throw StateError('No tickets');
    final rand = Random.secure();
    final n = rand.nextInt(10000);
    wheelIndex = const [
      3500,
      6000,
      7800,
      9000,
      9800,
      9980,
      10000,
    ].indexWhere((limit) => n < limit);
    if (n < 3500 || (n >= 6000 && n < 7800)) {
      final amount = n < 3500 ? 15 : 40;
      await cash(t, amount, 'Lucky spin');
      return '+\$$amount';
    }
    final pool = items.where((i) {
      if (n < 9000) return i['id'] == (n < 6000 ? 'D0' : 'D2');
      if (i['category'] == 'Drink') return false;
      final tier = i.numAt('tier');
      return n < 9800 ? tier == 1 || tier == 2 : tier == (n < 9980 ? 3 : 4);
    }).toList();
    final prize = pool[rand.nextInt(pool.length)];
    if (prize['category'] != 'Drink' && prize.numAt('owned') > 0) {
      final refund = (prize.numAt('price') * .25).round();
      await cash(t, refund, 'Lucky spin');
      return "${prize['name']}   ·   Duplicate +\$$refund";
    }
    await give(t, prize.str('id'), 1);
    return prize.str('name');
  });

  Future<void> activity(String name) => action(name, (t) async {
    if (event != null) throw StateError('Finish the tournament first');
    final (delta, xp, amount) = switch (name) {
      'Work' => (18, 0, 35),
      'Rest' => (45, 0, 0),
      _ => throw StateError('Unknown activity'),
    };
    if (fitness + delta < 0) throw StateError('Rest before training');
    if (amount > 0) await cash(t, amount, name);
    await advance(t, xp, delta, chapter);
    return "${xp > 0 ? '+$xp XP  ' : ''}${amount > 0 ? '+\$$amount  ' : ''}Fitness ${min(100, fitness + delta)}";
  });
  Future<void> advance(Transaction t, int xp, int delta, int done) async {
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
          ? 12000
          : r <= 32
          ? 10000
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
      'SELECT athlete,world,race,week_no FROM result WHERE owner=? AND week_no BETWEEN ? AND ? ORDER BY world DESC',
      [id, week - 51, week],
    );
    final top = <String, List<int>>{}, tour = <String, int>{};
    for (final row in results) {
      final key = row.str('athlete');
      final list = top.putIfAbsent(key, () => []);
      if (list.length < 10) list.add(row.numAt('world'));
      if (row.numAt('week_no') >= seasonStart) {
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
      final x = top[a['athlete']] ?? [], y = top[b['athlete']] ?? [];
      for (int i = 0; i < min(x.length, y.length); i++) {
        if (x[i] != y[i]) return y[i] - x[i];
      }
      return a.numAt('rank') - b.numAt('rank');
    });
    if (day == 48 || (day == 26 && year % 4 == 0)) {
      final finals = day == 48;
      final kind = finals ? 'Finals' : 'Games';
      final contenders = ranked.take(16).toList();
      if (finals) contenders.sort((a, b) => b.numAt('tour') - a.numAt('tour'));
      final selected = <String>[];
      final quotas = <String, int>{};
      for (final row in contenders) {
        final country = row.str('nation');
        if ((quotas[country] ?? 0) >= 2) continue;
        selected.add(row.str('athlete'));
        quotas[country] = (quotas[country] ?? 0) + 1;
        if (finals && selected.length == 8) break;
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
    if ((chapter == 22 && rank == 1) || (chapter == 23 && streak >= 13)) {
      done = chapter + 1;
      await cash(t, goal.numAt('bonus'), 'Milestone');
      await t.insert('journal', {
        'owner': id,
        'week_no': week,
        'token': 'milestone/$done',
        'kind': 'Chapter $done complete',
        'payload_json': jsonEncode({
          'summary': done == 23
              ? 'World #1 at the weekly update  +\$${goal['bonus']}'
              : '13 weeks at world #1  +\$${goal['bonus']}',
          'chapter': done,
          'line': goal['win_line'],
        }),
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await t.rawUpdate(
      'UPDATE profile SET week_no=week_no+1,xp=xp+?,fitness=min(100,max(0,fitness+?)),completed=? WHERE id=?',
      [xp, delta, done, id],
    );
  }

  /// [prep] is the chapter 16 choice before the draw: 'video' studies the
  /// chapter rival, 'rest' recovers 5 Fitness.
  Future<void> enter(RowData e, {String? prep}) => action('Entered', (t) async {
    if (event != null || gate(e) != null) throw StateError('Not eligible');
    if (prep == 'rest') {
      await t.rawUpdate(
        'UPDATE profile SET fitness=min(100,fitness+5) WHERE id=?',
        [id],
      );
    }
    final local = e.numAt('chapter') < 5;
    final random = Random(seed);
    final rivals = await t.rawQuery(
      'SELECT o.id,o.alias,o.nation,o.rating,o.style,o.hand,o.face_seed,o.height_cm,s.rank FROM opponent o JOIN standing s ON s.athlete=o.id WHERE s.owner=? ORDER BY s.rank',
      [id],
    );
    final pool = rivals
        .where((r) => !local || r['nation'] == p['nation'])
        .toList();
    final entrants = e.numAt('draw');
    final qualifier = e.numAt(woman ? 'q_ws' : 'q_ms');
    final qualifying = qualifier > 0 && p.numAt('world_rank') > 28;
    final group = e['format'] != 'KO';
    final width = group ? 4 : 0;
    final count = entrants - 1 + (qualifying ? qualifier ~/ 4 - 1 : 0);
    final rating = [40, 43, 46, 49, 52];
    final people = <RowData>[];
    if (local) {
      pool.shuffle(random);
      final extras = rivals.where((r) => r['nation'] != p['nation']).toList()
        ..shuffle(random);
      for (int i = 0; i < count; i++) {
        final guest = i < pool.length ? pool[i] : extras[i - pool.length];
        people.add({
          ...guest,
          // Borrowed foreign entrants are local stand-ins, not the real pro
          // with that id, so head-to-head records stay separate.
          if (i >= pool.length) 'id': 'guest-${guest['id']}',
          'nation': p['nation'],
          'rating': rating[e.numAt('chapter')] + random.nextInt(6),
        });
      }
    } else {
      final eligible =
          pool.take(max(entrants, e.numAt('max_rank')) + qualifier).toList()
            ..shuffle(random);
      final reserved = invites[e['tier']] ?? [];
      final chosen = pool.where((r) => reserved.contains(r['id']));
      people.addAll(
        [
          ...chosen,
          ...eligible.where((r) => !reserved.contains(r['id'])),
        ].take(count),
      );
    }
    people.sort((a, b) => a.numAt('rating').compareTo(b.numAt('rating')));
    if (group) people.shuffle(random);
    final q = qualifying ? qualifier ~/ 4 - 1 : 0;
    final stage = q > 0
        ? 'Qualifier'
        : group
        ? 'Group'
        : 'Knockout';
    final initial =
        people
            .take(
              q > 0
                  ? q
                  : group
                  ? width - 1
                  : count,
            )
            .toList()
          ..shuffle(random);
    // Keep the top seeds in separate halves. The human occupies slot zero.
    if (!qualifying && !group && initial.length >= 7) {
      final seeds = people.reversed.take(3).toList();
      final positions = [
        entrants ~/ 2 - 1,
        entrants ~/ 4 - 1,
        3 * entrants ~/ 4 - 1,
      ];
      for (int i = 0; i < 3; i++) {
        final from = initial.indexOf(seeds[i]), to = positions[i];
        initial[from] = initial[to];
        initial[to] = seeds[i];
      }
    }
    final rest = people.skip(initial.length).toList()..shuffle(random);
    // The chapter rival is the top seed of a knockout draw. In a group
    // event they close out the player's own group. Catalog rows are
    // read-only, so the styled rival is a copy in place of the original.
    if (e['tier'] == goal['tier'] && initial.isNotEmpty) {
      final star = group ? initial.last : people.last;
      final styled = {...star, 'style': goal['opponent']};
      for (final list in [initial, rest]) {
        final at = list.indexOf(star);
        if (at >= 0) list[at] = styled;
      }
    }
    final groups = <List<RowData>>[];
    if (group) {
      final participants = [self, ...initial, ...rest];
      for (int start = 0; start < entrants; start += 4) {
        groups.add([
          for (int i = 0; i < 4; i++)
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
    if (prep != null) {
      await t.insert('journal', {
        'owner': id,
        'week_no': week,
        'token': 'prep/$week',
        'kind': 'Before the draw',
        'payload_json': jsonEncode({
          'summary': switch (prep) {
            'video' => 'Watched the tape of the top seed on the late train.',
            'rest' => 'Slept on the late train. Fitness +5.',
            _ =>
              'A string broke in warm-up. Borrowed a racket with the same balance.',
          },
        }),
      });
    }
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
    "SELECT x.week_no,e.name,e.draw,e.format,e.tier,x.state FROM entry x JOIN event e ON x.event=e.id WHERE x.owner=? AND x.state!='playing' ORDER BY x.week_no DESC",
    [id],
  );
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
  RowData get self => {
    'id': 'SELF',
    'alias': p['display_name'],
    'hand': leftHanded ? 'L' : 'R',
    'nation': p['nation'],
    'rating': min(98, 40 + level),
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
  }) => action(simulated ? 'Simulated match' : 'Match', (t) async {
    final won = scores.where((s) => s.$1 > s.$2).length == 2;
    final xp = won ? 100 : 45;
    final money = won ? 10 : 4;
    final delta = -5 - (scores.length == 3 ? 2 : 0) - (long ? 2 : 0);
    final e = event!;
    final summary =
        "${won ? 'W' : 'L'}  ${rival['alias']}  ${scores.map((s) => '${s.$1}–${s.$2}').join('   ')}";
    final random = Random(seed + gameNo);
    final b = jsonDecode(jsonEncode(draw)) as RowData;
    (b['results'] as List).add(summary);
    await cash(t, money, 'Match');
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
      if (won &&
          (past['l'] as int? ?? 0) >= 2 &&
          (past['w'] as int? ?? 0) == 0) {
        await keep(t, 'revenge/$other', 'Revenge on ${rival['alias']}');
      }
      if (won && e['tier'] == 'Series' && rival['style'] == 'Sculptor') {
        await keep(t, 'tape', 'Tape of the net player ${rival['alias']}');
      }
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
      if (pools != null) sim.groupRound(pools, b['groupGames'], score);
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
      await t.rawUpdate(
        'UPDATE profile SET xp=xp+?,fitness=max(0,fitness+?) WHERE id=?',
        [xp, delta + 3, id],
      );
    } else {
      final passed = await settle(t, e, place, xp, delta, b);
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
    return '$summary  +\$$money  +$xp XP';
  });

  /// Leave the current tournament between matches. The fee is not refunded.
  /// The last completed round is paid, never more than the R32 share, and a
  /// chapter goal cannot be met by withdrawing.
  Future<void> withdraw() => action('Withdrew', (t) async {
    final e = event;
    if (e == null) throw StateError('No tournament to leave');
    if (e['tier'] == 'Nations') {
      throw StateError('The team needs you until the tie is over');
    }
    final played = gameNo > 0 && e['tier'] != 'Club';
    final reached = draw['stage'] == 'Qualifier'
        ? 'QUAL'
        : draw['stage'] == 'Group'
        ? 'GROUP'
        : switch (fieldSize) {
            2 => 'F',
            4 => 'SF',
            8 => 'QF',
            _ => 'R$fieldSize',
          };
    const share = {'QUAL': (1, 5), 'R64': (2, 10)};
    final (pct, pts) = !played ? (0, 0) : share[reached] ?? (4, 25);
    final amount = (e.numAt('prize') * pct / 100).round();
    final points = (e.numAt('points') * pts / 100).round();
    if (amount > 0) await cash(t, amount, 'Prize');
    if (points > 0) {
      await t.insert('result', {
        'owner': id,
        'athlete': 'SELF',
        'week_no': week,
        'event': e['id'],
        'place': 'WD',
        'world': points,
        'race': e.str('tier').startsWith('Lift') || e['tier'] == 'Crown'
            ? points
            : 0,
      });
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
    await advance(t, 0, 16, chapter);
    return "${e['name']}  ·  Withdrew${amount > 0 ? '  +\$$amount' : ''}${points > 0 ? '  +$points pts' : ''}";
  });

  Future<void> keep(Transaction t, String key, String summary) async {
    await t.insert('journal', {
      'owner': id,
      'week_no': week,
      'token': 'keepsake/$key',
      'kind': 'Keepsake',
      'payload_json': jsonEncode({'summary': summary}),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  /// Before the last group match, what each result of the player's match
  /// means for reaching the knockout stage. Null outside that moment.
  List<(String, String)>? groupOutlook() {
    if (draw['stage'] != 'Group' || draw['groupGames'] != 2) return null;
    final pools = draw['groups'] as List?;
    if (pools == null || pools.isEmpty) return null;
    final group = pools.first as List;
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
        sim.record(copy[0], copy[3], mine);
        sim.record(copy[1], copy[2], theirs);
        final top = _Draw.standings(copy).take(2).map((m) => m['id']);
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
  Future<(RowData, int)?> nextGoal() async {
    final tier = goal['tier'];
    if (tier == 'ANY') return null;
    final rows = await db.rawQuery(
      "SELECT * FROM event WHERE tier=? AND scope IN ('ALL',?,?) ORDER BY week",
      [tier, p['zone'], p['division']],
    );
    for (int y = year; y < year + 8; y++) {
      for (final e in rows) {
        if ((y - e.numAt('offset')) % e.numAt('period') != 0) continue;
        final at = (y - 1) * 52 + e.numAt('week');
        if (at >= week) return (e, at);
      }
    }
    return null;
  }

  /// One protected week on the way to the next chapter event. The tour
  /// plays on, the player's ranking results move forward with the calendar
  /// so none expire, and Fitness recovers. No XP, money or points are earned.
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
      await t.rawUpdate(
        "UPDATE result SET race=CASE WHEN (week_no-1)/52=week_no/52 THEN race ELSE 0 END, week_no=-(week_no+1) WHERE owner=? AND athlete='SELF' AND week_no>0",
        [id],
      );
      await t.rawUpdate(
        "UPDATE result SET week_no=-week_no WHERE owner=? AND athlete='SELF' AND week_no<0",
        [id],
      );
      await advance(t, 0, 45, chapter);
    });
  }

  /// Reasons the chapter event could still refuse entry after a skip.
  /// Skipping protects ranking points but never raises level or rank.
  List<String> skipWarnings(RowData e) {
    final out = <String>[];
    if (level < e.numAt('level')) {
      out.add(
        'Level ${e['level']} needed. You are Lv $level and skipping earns no XP.',
      );
    }
    final rank = p.numAt('world_rank');
    if (e['tier'] == 'Games') {
      if (rank > 16) {
        out.add('Games places go to the top 16 at the cut. You are #$rank.');
      }
    } else if (e['tier'] == 'Finals') {
      out.add(
        'Finals take the top 8 in the Race of that season. A skip past a new season starts the Race at 0.',
      );
    } else if (e.numAt('max_rank') > 0 && rank > e.numAt('max_rank')) {
      out.add('Top ${e['max_rank']} needed. You are #$rank.');
    }
    for (final k in ['racket', 'shoes', 'kit', 'accessory']) {
      if (p.numAt(k) < e.numAt(k)) {
        out.add('Equip $k tier ${e[k]}+ before you play.');
      }
    }
    if (money < cost(e)) out.add('Entry and travel cost \$${cost(e)}.');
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
    if (fitness >= 50 && open.isNotEmpty) {
      await enter(open.first);
      return 'Entered ${open.first['name']}';
    }
    final name = fitness < 70 ? 'Rest' : 'Work';
    await activity(name);
    return name;
  }

  Future<bool> settle(
    Transaction t,
    RowData e,
    String place,
    int xp,
    int delta,
    RowData b,
  ) async {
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
    final (pct, pts) = factors[place]!;
    final passed =
        chapter < 24 &&
        goal['tier'] == e['tier'] &&
        (goal['target'] == 'MEDAL'
            ? ['BRONZE', 'F', 'WIN'].contains(place)
            : pct >= factors[goal['target']]!.$1);
    final firstExit = e['tier'] == 'Club' && place == 'QF';
    final amount =
        (firstExit ? 0 : (e.numAt('prize') * pct / 100).round()) +
        (passed ? goal.numAt('bonus') : 0);
    final points = (e.numAt('points') * pts / 100).round();
    await cash(t, amount, 'Prize');
    String reward = '';
    if (place == 'WIN' || place == 'F') {
      final first =
          Sqflite.firstIntValue(
            await t.rawQuery(
              "SELECT count(*) FROM entry WHERE owner=? AND event=? AND result='WIN'",
              [id, e['id']],
            ),
          ) ==
          0;
      final code = place == 'F'
          ? 'D1'
          : e.str(first ? 'first_item' : 'repeat_item');
      final item = items.firstWhere((i) => i['id'] == code);
      final qty = first || place == 'F' ? 1 : e.numAt('qty');
      if (item['category'] != 'Drink' && item.numAt('owned') > 0) {
        final refund = (item.numAt('price') * .25).round();
        await cash(t, refund, 'Duplicate');
        reward = ' • Duplicate +\$$refund';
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
    var msg = "${e['name']}  ·  $place  +\$$amount$reward  +$points pts";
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
    final chapterEvent = goal['tier'] == e['tier'];
    var line = chapterEvent ? goal.str(passed ? 'win_line' : 'loss_line') : '';
    if (chapterEvent && !passed) line += await setback(t, e);
    await t.insert('journal', {
      'owner': id,
      'week_no': week,
      'token': 'settle/$week',
      'kind': passed ? 'Chapter ${chapter + 1} complete' : 'Tournament',
      'payload_json': jsonEncode({
        'summary': msg,
        if (passed) 'chapter': chapter + 1,
        'line': line,
      }),
    });
    await advance(t, xp, delta + 16, chapter + (passed ? 1 : 0));
    return passed;
  }

  // What a missed chapter goal leaves behind. Returns text for the result line.
  Future<String> setback(Transaction t, RowData e) async {
    switch (goal.numAt('id')) {
      case 2:
        if (freeCourts > 0) return '';
        await t.insert('journal', {
          'owner': id,
          'week_no': week,
          'token': 'perk/court/$week',
          'kind': 'Free court',
          'payload_json': jsonEncode({
            'summary':
                'Court six is yours for one training week. No Fitness cost.',
          }),
        });
        return '\nFree court: your next weekly training costs no Fitness.';
      case 4:
        final next =
            events
                .where((r) => r['tier'] == e['tier'] && r.numAt('week') > day)
                .firstOrNull ??
            events.where((r) => r['tier'] == e['tier']).firstOrNull;
        if (next == null) return '';
        final later = next.numAt('week') > day;
        return "\nNext draw: ${next['name']}, week ${next['week']}${later ? '' : ' next year'}.";
      default:
        return '';
    }
  }
}
