// Drives the real career store through every chapter with a bot that
// wins every match the player controls. It reports where the road stalls.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:badminton_pro/career_store.dart';
import 'package:badminton_pro/dye.dart';

const slots = {
  'racket': 'Racket',
  'shoes': 'Shoes',
  'kit': 'Kit',
  'accessory': 'Accessory',
};

class Route {
  final CareerStore store;
  final String id;
  final log = <String>[];
  final reached = <int, int>{};
  int matches = 0, trained = 0, worked = 0, attempts = 0, planned = 0;
  int outlooks = 0;
  final bool usePlanner, useSkip;
  int skipped = 0;

  Future<int> points() async =>
      (await store.db.rawQuery(
            "SELECT coalesce(sum(world),0) n FROM result WHERE owner=? AND athlete='SELF'",
            [id],
          )).single['n']
          as int;

  /// Skip & play: jump to the next chapter event when nothing else blocks it.
  Future<Season> skip(Season s) async {
    final next = await s.nextGoal();
    if (next == null || next.$2 - s.week <= 1) return s;
    if (s.skipWarnings(next.$1).isNotEmpty) return s;
    final before = await points();
    final chapter = s.chapter;
    while (s.week < next.$2) {
      await s.skipWeek();
      s = await load();
      skipped++;
    }
    expect(await points(), before, reason: 'Skip must protect points');
    expect(s.chapter, chapter);
    expect(s.day, next.$1.numAt('week'));
    return s;
  }

  final double skill; // Chance of winning each match the player controls.
  int lowCash = 1 << 30;
  Route(
    this.store,
    this.id, {
    this.usePlanner = false,
    this.useSkip = false,
    this.skill = 1,
  });

  /// Uses Plan next cycle the way a player would while waiting for the next
  /// chapter event. The planner must never clear a chapter by itself.
  Future<Season> plan(Season s) async {
    final next = await s.nextGoal();
    if (next == null || next.$2 - s.week <= 2) return s;
    final start = s.chapter;
    while (true) {
      s = await load();
      expect(s.chapter, start, reason: 'Planner cleared a chapter');
      if (s.event == null && (s.week >= next.$2 || s.money < 100)) break;
      await s.autoStep();
      planned++;
    }
    return s;
  }

  Future<Season> load() => store.load(id);

  /// Next event at the current chapter's tier, this year or the next.
  RowData? target(Season s) {
    final tier = s.goal['tier'];
    final pool = s.events
        .where((e) => tier == 'ANY' || e['tier'] == tier)
        .toList();
    return pool.where((e) => e.numAt('week') >= s.day).firstOrNull ??
        pool.firstOrNull;
  }

  // Equip the cheapest owned or affordable item for every missing tier.
  Future<Season> gear(Season s, RowData e) async {
    for (final MapEntry(key: k, value: category) in slots.entries) {
      final need = e.numAt(k);
      if ((s.p[k] as int? ?? 0) >= need) continue;
      final options =
          s.items
              .where(
                (i) => i['category'] == category && i.numAt('tier') >= need,
              )
              .toList()
            ..sort((a, b) {
              final owned = b.numAt('owned').compareTo(a.numAt('owned'));
              return owned != 0 ? owned : a.numAt('price') - b.numAt('price');
            });
      final pick = options.firstOrNull;
      if (pick == null) continue;
      final spare = s.money - s.cost(e);
      if (pick.numAt('owned') > 0 || pick.numAt('price') <= spare) {
        await s.purchase(pick);
        s = await load();
      }
    }
    return s;
  }

  Future<Season> play(Season s) async {
    while (s.event != null) {
      if (s.draw['stage'] == 'Group' && s.draw['groupGames'] == 2) {
        final outlook = s.groupOutlook();
        expect(outlook, hasLength(4));
        outlooks++;
      }
      final won = Random(s.week * 131 + matches * 7 + 3).nextDouble() < skill;
      await s.finish(
        won ? const [(15, 9), (15, 12)] : const [(12, 15), (13, 15)],
        false,
        const [],
      );
      matches++;
      s = await load();
    }
    return s;
  }

  Future<Season> train(Season s) async {
    for (int n = 1; n <= 5; n++) {
      await s.savePractice('clear', '1' * n, weekly: true);
    }
    trained++;
    return load();
  }

  Future<void> run(int weeks) async {
    var s = await load();
    for (int guard = 0; guard < weeks && s.chapter < s.lastChapter; guard++) {
      final before = s.chapter;
      if (usePlanner && s.chapter >= 5 && s.chapter < 22 && s.event == null) {
        s = await plan(s);
      }
      if (useSkip && s.chapter >= 5 && s.chapter < 22 && s.event == null) {
        s = await gear(s, (await s.nextGoal())?.$1 ?? s.goal);
        s = await skip(s);
      }
      // The chapter event is always open. Win it to move on; any other
      // finish or a withdrawal means entering it again from the start.
      final goal = s.goalEvent!;
      s = await gear(s, goal);
      final why = s.gate(goal);
      if (why == null) {
        await s.enter(
          goal,
          prep: s.chapter == 10
              ? 'borrow'
              : s.chapter == 15
              ? 'rest'
              : null,
        );
        attempts++;
        s = await play(await load());
      } else if (why.startsWith('Need') || why.startsWith('Equip')) {
        await s.activity('Work');
        worked++;
      } else {
        fail('Chapter ${s.chapter + 1} event ${goal['name']} blocked: $why');
      }
      s = await load();
      if (s.week > 20) lowCash = min(lowCash, s.money);
      if (s.chapter > before) {
        reached[s.chapter] = s.week;
        log.add(
          'Ch ${s.chapter.toString().padLeft(2)}  week ${s.week.toString().padLeft(3)}  '
          'Res ${s.resilience.toString().padLeft(3)}  #${s.p['world_rank']}  \$${s.money}',
        );
      }
    }
    if (s.chapter < s.lastChapter) {
      final goal = s.goalEvent;
      log.add(
        'STALLED at chapter ${s.chapter + 1} ${s.goal['tier']} ${s.goal['target']} '
        'week ${s.week}  Res ${s.resilience}  #${s.p['world_rank']}  \$${s.money}  '
        'gear ${s.p['racket']}/${s.p['shoes']}/${s.p['kit']}/${s.p['accessory']}  '
        'gate: ${goal == null ? 'no event' : s.gate(goal)} (${goal?['name']} W${goal?['week']})',
      );
    }
    log.add(
      'group outlooks $outlooks  h2h ${s.h2h.length}  milestones ${s.milestones.length}  keepsakes ${s.keepsakes.length}\n'
      'attempts $attempts  matches $matches  trained $trained  worked $worked  planner steps $planned  skipped weeks $skipped  lowest cash $lowCash',
    );
  }
}

void main() {
  test('Money has its thousands parted', () {
    expect([0, 100, 1234, 999999, 1234567].map(usd), [
      '\$0',
      '\$100',
      '\$1,234',
      '\$999,999',
      '\$1,234,567',
    ]);
  });
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final cases = (Platform.environment['ROUTE_CASES'] ?? 'VN:AS:MS')
      .split(',')
      .map((c) => c.split(':'));
  final weeks = int.parse(Platform.environment['ROUTE_WEEKS'] ?? '520');
  final planner = Platform.environment['ROUTE_PLANNER'] == '1';
  final skipping = Platform.environment['ROUTE_SKIP'] == '1';
  final skill = double.parse(Platform.environment['ROUTE_SKILL'] ?? '1');

  test('version 1 saves migrate to the current catalog', () async {
    final dir = await Directory.systemTemp.createTemp('migrate');
    await databaseFactory.setDatabasesPath(dir.path);
    var store = await CareerStore.open();
    final id = await store.create(
      'Old Save',
      'VN',
      'AS',
      'MS',
      0,
      leftHanded: false,
    );
    final crown = (await store.db.rawQuery(
      "SELECT prize FROM event WHERE id='T12-01'",
    )).single['prize'];
    // Recreate a version 1 save with the old catalog prize.
    await store.db.execute("UPDATE event SET prize=8800 WHERE id='T12-01'");
    // Version 1 and 2 saves predate the Form and Resilience columns.
    await store.db.execute('ALTER TABLE profile DROP COLUMN form');
    await store.db.execute('ALTER TABLE profile DROP COLUMN resilience');
    await store.db.execute('PRAGMA user_version=1');
    await store.db.close();
    store = await CareerStore.open();
    expect(await store.db.getVersion(), CareerStore.catalogVersion);
    expect(
      (await store.db.rawQuery(
        "SELECT prize FROM event WHERE id='T12-01'",
      )).single['prize'],
      crown,
    );
    final s = await store.load(id);
    expect(s.money, 100);
    expect(s.resilience, 0);
    expect(
      await databaseExists('${dir.path}/rally-career.sqlite.v1.bak'),
      isTrue,
    );
    await store.db.close();
    await dir.delete(recursive: true);
  });

  test('training builds stamina that never fades', () async {
    final dir = await Directory.systemTemp.createTemp('resilience');
    await databaseFactory.setDatabasesPath(dir.path);
    final store = await CareerStore.open();
    final id = await store.create(
      'Trainer',
      'VN',
      'AS',
      'MS',
      0,
      leftHanded: false,
    );
    var s = await store.load(id);
    expect(s.p.numAt('speed'), 0);
    for (var i = 0; i < 3; i++) {
      for (int n = 1; n <= 5; n++) {
        await s.savePractice('clear', '1' * n, weekly: true);
        s = await store.load(id);
      }
    }
    // One stamina point per training week, on top of 50 and the kit.
    expect(s.resilience, 3);
    expect(s.stamina, 50 + 2 * s.stat('endurance') + 3);
    await s.activity('Work');
    s = await store.load(id);
    expect(s.resilience, 3);
    expect(Season.trainingGain(25), 1);
    expect(Season.trainingGain(Season.trainingCap), 0);
    expect(Season.trainingGain(0, free: true), 2);
    expect(Season.trainingGain(25, free: true), 1);
    await store.db.close();
    await dir.delete(recursive: true);
  });

  test('each pair of shoes keeps its laces or dials', () async {
    final dir = await Directory.systemTemp.createTemp('dials');
    await databaseFactory.setDatabasesPath(dir.path);
    final store = await CareerStore.open();
    final id = await store.create(
      'Dialled',
      'VN',
      'AS',
      'MS',
      3,
      leftHanded: true,
    );
    var s = await store.load(id);
    final [a, b, ...] = [
      for (final i in s.items)
        if (i['category'] == 'Shoes') i.str('id'),
    ];
    expect(s.hasDials(a), isFalse);
    await s.chooseDials(a, true);
    await s.chooseDials(b, true);
    await s.chooseDials(b, false);
    expect(s.hasDials(a), isTrue);
    final revision = s.p['revision'];
    s = await store.load(id);
    expect([s.hasDials(a), s.hasDials(b)], [true, false]);
    // Nothing else about the player changed.
    expect([s.lookId, s.leftHanded, s.p['revision']], [3, true, revision]);
    await store.db.close();
    await dir.delete(recursive: true);
  });

  test('a main colour costs 8% more and stays paid for', () async {
    final dir = await Directory.systemTemp.createTemp('dyes');
    await databaseFactory.setDatabasesPath(dir.path);
    var store = await CareerStore.open();
    final id = await store.create(
      'Dyed',
      'VN',
      'AS',
      'MS',
      3,
      leftHanded: true,
    );
    await store.db.insert('ledger', {
      'owner': id,
      'token': 'test',
      'amount': 900 - (await store.load(id)).money,
      'reason': 'test',
      'week_no': 1,
    });
    var s = await store.load(id);
    RowData item(String code) => s.items.firstWhere((i) => i['id'] == code);
    final [ruby, amber, gold, ...] = [for (final d in dyes) d.$2];
    // The club's loan racket has no price, so its colours have none.
    expect(s.dyeCost(item('R00'), ruby), 0);
    await s.chooseDye(item('R00'), ruby);
    expect(s.dyeOf(item('R00')), ruby);
    // The first racket is $750: in its own colours at that, else 8% more.
    final racket =
        s.items.firstWhere(
              (i) => i['category'] == 'Racket' && i['price'] == 750,
            )['id']!
            as String;
    expect(s.dyeCost(item(racket), 0), 0);
    expect(s.dyeCost(item(racket), ruby), 60);
    await expectLater(s.chooseDye(item(racket), ruby), throwsStateError);
    await s.purchase(item(racket), dye: ruby);
    s = await store.load(id);
    expect([s.money, s.dyeOf(item(racket))], [90, ruby]);
    // Another colour is paid for once; those paid for go back and forth.
    await s.chooseDye(item(racket), amber);
    s = await store.load(id);
    expect([s.money, s.dyeOf(item(racket))], [30, amber]);
    await s.chooseDye(item(racket), 0);
    await s.chooseDye(item(racket), ruby);
    // Too little left for a third: nothing changes.
    await expectLater(s.chooseDye(item(racket), gold), throwsStateError);
    await store.db.close();
    store = await CareerStore.open();
    s = await store.load(id);
    expect([s.money, s.dyeOf(item(racket))], [30, ruby]);
    expect(s.dyeCost(item(racket), amber), 0);
    expect(s.dyeCost(item(racket), gold), 60);
    expect([s.lookId, s.leftHanded], [3, true]);
    await store.db.close();
    await dir.delete(recursive: true);
  });

  test('a dye brings the main colour and leaves black and white', () {
    for (final (name, to) in dyes) {
      final dye = Dye.of(0x0a3f86, 0x35c2ff, to);
      expect(dye(0xffffff), 0xffffff, reason: name);
      expect(dye(0x000000), 0x000000, reason: name);
      final got = shadeOf(dye(0x0a3f86)), want = shadeOf(to);
      if (want.strong < .05) {
        expect(got.strong, lessThan(.06), reason: name);
      } else {
        expect(cos(got.hue - want.hue), greaterThan(.99), reason: name);
      }
    }
  });

  test('old accessories are paid back and leave the bag', () async {
    final dir = await Directory.systemTemp.createTemp('accessories');
    await databaseFactory.setDatabasesPath(dir.path);
    var store = await CareerStore.open();
    Future<String> player(String name) =>
        store.create(name, 'VN', 'AS', 'MS', 0, leftHanded: false);
    final rich = await player('Rich'), plain = await player('Plain');
    // A version 16 save: one item given at the start, others bought or won.
    for (final (id, tier, price) in [
      ('A00', 0, 0),
      ('A10', 1, 25),
      ('A32', 3, 640),
    ]) {
      await store.db.rawInsert(
        "INSERT INTO item VALUES(?,'Accessory',?,?,'Rare',?,0,0,0,0,'Band','334155/E2E8F0','Arc',1,0)",
        [id, 'Old $id', tier, price],
      );
    }
    for (final (owner, id, on) in [
      (rich, 'A00', null),
      (rich, 'A10', null),
      (rich, 'A32', 'Accessory'),
      (plain, 'A00', 'Accessory'),
    ]) {
      await store.db.rawInsert('INSERT INTO inventory VALUES(?,?,1,?)', [
        owner,
        id,
        on,
      ]);
    }
    // An event of an old result may still name one as its prize.
    await store.db.execute(
      "INSERT INTO event SELECT 'OLD','Club','Old Cup',week,period,offset,'RETIRED',format,draw,q_ms,q_ws,chapter,level,max_rank,racket,shoes,kit,accessory,fitness,entry,travel,prize,points,'A32',repeat_item,qty,venue FROM event LIMIT 1",
    );
    await store.db.execute('PRAGMA user_version=16');
    await store.db.close();
    store = await CareerStore.open();
    var s = await store.load(rich);
    expect(s.money, 100 + 25 + 640);
    expect((await store.load(plain)).money, 100);
    final extras = s.items.where((i) => i['category'] == 'Accessory').toList();
    expect(extras.length, 13);
    expect(extras.map((i) => i['shape']).toSet().length, 13);
    expect(extras.every((i) => i['owned'] == 0), isTrue);
    expect(s.items.any((i) => i.str('id').startsWith('A')), isFalse);
    expect(await store.db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    // The three pieces of gear are still on, and a new player can start.
    expect(s.items.where((i) => i['equipped'] != null).length, 3);
    await player('New');
    // It is paid back once only.
    await store.db.close();
    store = await CareerStore.open();
    expect((await store.load(rich)).money, 765);
    await store.db.close();
    await dir.delete(recursive: true);
  });

  test('accessories are worn together until taken off', () async {
    final dir = await Directory.systemTemp.createTemp('worn');
    await databaseFactory.setDatabasesPath(dir.path);
    final store = await CareerStore.open();
    final id = await store.create(
      'Dressed',
      'VN',
      'AS',
      'MS',
      0,
      leftHanded: false,
    );
    var s = await store.load(id);
    RowData of(String shape) => s.items.firstWhere((i) => i['shape'] == shape);
    expect(s.wears(of('headband')), isFalse);
    await store.db.insert('ledger', {
      'owner': id,
      'token': 'test',
      'week_no': 1,
      'amount': 5000,
      'reason': 'Test',
    });
    for (final shape in ['headband', 'wristband', 'knee']) {
      s = await store.load(id);
      await s.purchase(of(shape));
    }
    s = await store.load(id);
    expect(s.money, 5100 - 340 - 230 - 890);
    expect(
      ['headband', 'wristband', 'knee'].every((k) => s.wears(of(k))),
      isTrue,
    );
    await s.chooseWorn(of('knee').str('id'), false);
    s = await store.load(id);
    expect([s.wears(of('knee')), s.wears(of('headband'))], [false, true]);
    // Starting over keeps what was bought and how it is worn.
    s = await store.load(await store.restart(id));
    expect([s.wears(of('knee')), s.wears(of('headband'))], [false, true]);
    expect(of('knee')['owned'], 1);
    await s.chooseWorn(of('knee').str('id'), true);
    expect(s.wears(of('knee')), isTrue);
    await store.db.close();
    await dir.delete(recursive: true);
  });

  test('tour events pay BWF ranking points', () {
    RowData e(String tier) => {'tier': tier, 'points': 0};
    expect(Season.pointsFor(e('Crown'), 'WIN'), 12000);
    expect(Season.pointsFor(e('Lift500'), 'QF'), 5040);
    expect(Season.pointsFor(e('Future'), 'R32'), 350);
    expect(Season.pointsFor(e('Games'), 'BRONZE'), 11500);
    expect(Season.pointsFor(e('Games'), 'SF'), 10500);
    expect(Season.pointsFor(e('World'), 'R64'), 1450);
    expect(Season.pointsFor({'tier': 'National', 'points': 500}, 'F'), 425);
  });

  test('withdrawing costs a fine and the event can be replayed', () async {
    final dir = await Directory.systemTemp.createTemp('withdraw');
    await databaseFactory.setDatabasesPath(dir.path);
    final store = await CareerStore.open();
    final id = await store.create(
      'Leaver',
      'VN',
      'AS',
      'MS',
      0,
      leftHanded: false,
    );
    var s = await store.load(id);
    final e = s.goalEvent!;
    expect(s.gate(e), isNull, reason: 'the chapter event is always open');
    await s.enter(e);
    s = await store.load(id);
    final money = s.money;
    final week = s.week;
    await s.finish(const [(15, 9), (15, 12)], false, const []);
    s = await store.load(id);
    expect(s.event, isNotNull, reason: 'one win should keep the player in');
    final paid = s.money - money;
    final cost = s.withdrawal;
    expect(cost.fine, greaterThanOrEqualTo(5), reason: 'a minimum fine');
    await s.withdraw();
    s = await store.load(id);
    expect(s.event, isNull);
    expect(s.chapter, 0);
    expect(s.week, week + 1);
    expect(
      s.money - money,
      paid - cost.fine,
      reason: 'withdrawing pays no prize and charges the fine',
    );
    expect(
      (await store.db.rawQuery(
        'SELECT state FROM entry WHERE owner=? AND week_no=?',
        [id, week],
      )).single['state'],
      'withdrawn',
    );
    // Enter again: the same event, from the first round.
    expect(s.goalEvent!['id'], e['id']);
    expect(s.gate(e), isNull);
    await s.enter(e);
    s = await store.load(id);
    expect(s.gameNo, 0);
    // Losing pays nothing and leaves the chapter where it was.
    final before = s.money;
    while (s.event != null) {
      await s.finish(const [(12, 15), (13, 15)], false, const []);
      s = await store.load(id);
    }
    final prize = (await store.db.rawQuery(
      "SELECT coalesce(sum(amount),0) n FROM ledger WHERE owner=? AND reason='Prize'",
      [id],
    )).single['n'];
    expect(prize, 0);
    expect(s.chapter, 0);
    expect(s.money, greaterThanOrEqualTo(before));
    expect(s.goalEvent!['id'], e['id']);
    await store.db.close();
    await dir.delete(recursive: true);
  });

  test(
    'resetting tournaments keeps the player, money and bought items',
    () async {
      final dir = await Directory.systemTemp.createTemp('restart');
      await databaseFactory.setDatabasesPath(dir.path);
      var store = await CareerStore.open();
      final id = await store.create(
        'Again',
        'VN',
        'AS',
        'MS',
        3,
        leftHanded: true,
      );
      var s = await store.load(id);
      // Buy and equip a tier 1 racket, then play the first milestone.
      final racket = s.items.firstWhere(
        (i) =>
            i['category'] == 'Racket' &&
            i['tier'] == 1 &&
            i['id'] != s.goalEvent!['first_item'],
      );
      await store.db.insert('ledger', {
        'owner': id,
        'token': 'Gift/1',
        'amount': 1000,
        'reason': 'Gift',
        'week_no': s.week,
      });
      s = await store.load(id);
      await s.purchase(racket);
      // Buy three bottles; the first purchase looks like an old save that
      // logged only the name.
      final drink = s.items.firstWhere((i) => i['id'] == 'D0');
      for (var n = 0; n < 3; n++) {
        s = await store.load(id);
        await s.purchase(drink);
      }
      final logged = await store.db.rawQuery(
        "SELECT rowid,payload_json FROM journal WHERE owner=? AND payload_json LIKE '%Bought Citrus%' ORDER BY rowid",
        [id],
      );
      expect(logged, hasLength(3));
      expect(jsonDecode(logged.first.str('payload_json'))['item'], 'D0');
      await store.db.update(
        'journal',
        {
          'payload_json': jsonEncode({'summary': 'Bought Citrus Boost'}),
        },
        where: 'rowid=?',
        whereArgs: [logged.first['rowid']],
      );
      // Four bottles won at an event, all drunk before the reset.
      await store.db.insert('journal', {
        'owner': id,
        'token': 'test/won',
        'week_no': 1,
        'kind': 'Tournament',
        'payload_json': jsonEncode({
          'summary': 'Test',
          'reward': ' • Citrus Boost ×4',
        }),
      });
      await store.db.rawUpdate(
        "UPDATE inventory SET qty=qty+4 WHERE owner=? AND item='D0'",
        [id],
      );
      s = await store.load(id);
      for (var n = 0; n < 4; n++) {
        expect(await s.consumeDrink('D0'), isTrue);
      }
      s = await store.load(id);
      final bottles = s.items.firstWhere((i) => i['id'] == 'D0')['owned'];
      expect(bottles, 5, reason: '2 welcome + 3 bought');
      await s.enter(s.goalEvent!);
      s = await store.load(id);
      while (s.event != null) {
        await s.finish(const [(15, 9), (15, 12)], false, const []);
        s = await store.load(id);
      }
      expect(s.chapter, 1);
      expect(
        s.items.where(
          (i) =>
              i['category'] != 'Drink' &&
              i['tier'] != 0 &&
              i['id'] != racket['id'] &&
              i.numAt('owned') > 0,
        ),
        isNotEmpty,
        reason: 'the milestone gave a gear reward to take back',
      );
      final money = s.money;
      final fresh = await store.restart(id);
      expect(await store.profiles(), hasLength(1));
      s = await store.load(fresh);
      expect(s.chapter, 0);
      expect(s.week, 1);
      expect(s.money, money);
      expect(s.p.str('display_name'), 'Again');
      expect(s.lookId, 3);
      expect(s.leftHanded, isTrue);
      expect(
        s.items.firstWhere((i) => i['id'] == racket['id'])['owned'],
        1,
        reason: 'bought gear stays',
      );
      expect(s.p['racket'], 1, reason: 'and stays equipped');
      expect(
        s.items.firstWhere((i) => i['id'] == 'D0')['owned'],
        greaterThanOrEqualTo(3),
        reason: 'bought bottles stay even when the won ones were drunk',
      );
      // The milestone's gear reward goes; bought gear and starter gear stay.
      for (final item in s.items) {
        if (item['category'] == 'Drink' || item['tier'] == 0) continue;
        expect(
          item['owned'],
          item['id'] == racket['id'] ? 1 : 0,
          reason: '${item['name']}',
        );
      }
      expect(
        (await store.db.rawQuery("SELECT count(*) n FROM entry WHERE owner=?", [
          fresh,
        ])).single['n'],
        0,
      );
      // A second reset still knows the racket was bought.
      final again = await store.restart(fresh);
      s = await store.load(again);
      expect(s.items.firstWhere((i) => i['id'] == racket['id'])['owned'], 1);
      expect(
        s.items.firstWhere((i) => i['id'] == 'D0')['owned'],
        greaterThanOrEqualTo(3),
      );
      // Deleting everything leaves a fresh save with no players.
      await CareerStore.wipe(store);
      store = await CareerStore.open();
      expect(await store.profiles(), isEmpty);
      await store.db.close();
      await dir.delete(recursive: true);
    },
  );

  for (final [nation, zone, division] in cases) {
    test(
      'career road $nation $division',
      () async {
        final dir = await Directory.systemTemp.createTemp('route');
        await databaseFactory.setDatabasesPath(dir.path);
        final store = await CareerStore.open();
        final id = await store.create(
          'Route Bot',
          nation,
          zone,
          division,
          Random(1).nextInt(12),
          leftHanded: false,
        );
        final route = Route(
          store,
          id,
          usePlanner: planner,
          useSkip: skipping,
          skill: skill,
        );
        await route.run(weeks);
        // ignore: avoid_print
        print('--- $nation $zone $division\n${route.log.join('\n')}');
        if (skill == 1) {
          final s = await store.load(id);
          expect(
            route.reached[s.lastChapter],
            isNotNull,
            reason: route.log.last,
          );
          expect(s.milestones, hasLength(s.lastChapter));
          expect(s.h2h, isNotEmpty);
          expect(route.outlooks, greaterThan(0));
        }
        await store.db.close();
        await dir.delete(recursive: true);
      },
      timeout: const Timeout(Duration(minutes: 30)),
    );
  }
}
