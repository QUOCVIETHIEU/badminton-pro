// The daily gifts and the target game: what they pay, and that nothing can be
// taken twice.
import 'dart:io';
import 'package:badminton_pro/career_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  late Directory dir;
  late CareerStore store;
  late Season s;
  var now = DateTime(2026, 12, 28, 9);

  Future<void> reload([String? id]) async => s = await store.load(id ?? s.id);

  setUp(() async {
    now = DateTime(2026, 12, 28, 9);
    Rewards.clock = () => now;
    Rewards.freePlay = false;
    dir = await Directory.systemTemp.createTemp('gifts');
    await databaseFactory.setDatabasesPath(dir.path);
    store = await CareerStore.open();
    final id = await store.create('A', 'VN', 'AS', 'MS', 0, leftHanded: false);
    await reload(id);
  });
  tearDown(() async {
    Rewards.clock = DateTime.now;
    await store.db.close();
    await dir.delete(recursive: true);
  });

  test('seven days in a row, then from the start; a missed day too', () async {
    for (var day = 1; day <= 8; day++) {
      final n = (day - 1) % 7 + 1, money = s.money;
      expect((s.daysInRow, s.giftDay, s.giftsReady.join(',')), (day, n, 'day'));
      await s.takeGifts();
      await reload();
      expect(s.money, money + Rewards.weekGifts[n - 1]);
      expect((s.daysInRow, s.giftDay, s.giftsReady.join(',')), (day, n, ''));
      await expectLater(s.takeGifts(), throwsStateError);
      now = DateTime(now.year, now.month, now.day + 1, 9);
      await reload();
    }
    now = DateTime(now.year, now.month, now.day + 1, 9);
    await reload();
    expect((s.daysInRow, s.giftDay), (1, 1));
  });

  test('a page left open over midnight cannot take a gift twice', () async {
    await s.takeGifts();
    await reload();
    now = DateTime(2026, 12, 29, 0, 1);
    expect(s.giftsReady, ['day']);
    await s.takeGifts();
    await reload();
    expect((s.daysInRow, s.giftsReady.join(',')), (2, ''));
  });

  test('tasks follow real matches and the target game', () async {
    await s.takeGifts();
    await reload();
    await s.enter(s.goalEvent!);
    await reload();
    await s.finish(const [(15, 9), (15, 12)], false, const []);
    await reload();
    expect(s.giftsReady, ['match', 'win']);
    await s.payTries(MiniGame.target, s.today, [3]);
    await reload();
    expect(s.giftsReady, ['match', 'win']);
    await s.payTries(MiniGame.target, s.today, [3, 0, 2]);
    await reload();
    expect(s.giftsReady, ['match', 'win', 'game', 'all']);
    final money = s.money;
    expect(s.giftsWorth, 9); // Three tasks at $2, and $3 for them all.
    await s.takeGifts();
    await reload();
    expect((s.money, s.giftsReady.join(',')), (money + 9, ''));
  });

  test('the best round of the day pays, a better one the rest', () async {
    const g = MiniGame.smash;
    for (final (score, today) in [(9, 9), (6, 9), (20, 20), (24, 24)]) {
      final money = s.money, before = s.paidToday(g);
      await s.finishRound(g, score);
      await reload();
      expect((s.bestToday(g), s.bestEver(g)), (today, today));
      // More points than the prize takes are a record and nothing more.
      expect(s.paidToday(g), today < g.perfect ? 2 : g.prize);
      expect(s.money, money + s.paidToday(g) - before);
    }
    expect(s.paidToday(g), g.prize);
    expect(s.paidToday(MiniGame.gear), 0);
    now = DateTime(2026, 12, 29, 9);
    await reload();
    expect((s.paidToday(g), s.bestToday(g), s.bestEver(g)), (0, 0, 24));
  });

  test('the fastest smash is kept apart from the points', () async {
    const g = MiniGame.smash;
    expect(s.topSpeed, 0);
    for (final (score, speed, best, top) in [
      (9, 401, 9, 401),
      (12, 390, 12, 401),
      (3, 433, 12, 433),
      (12, 433, 12, 433),
    ]) {
      await s.finishRound(g, score, speed: speed);
      await reload();
      expect((s.bestEver(g), s.topSpeed), (best, top));
    }
    await s.finishRound(g, 24);
    await reload(await store.restart(s.id));
    expect((s.bestEver(g), s.topSpeed), (24, 433));
  });

  test('gear pairs has one round a day and pays each pair once', () async {
    final day = s.today, money = s.money;
    await expectLater(s.payGear(day, 1), throwsStateError);
    await s.startGear(day);
    await reload();
    expect((s.gearOpen, s.money), (false, money));
    await expectLater(s.startGear(day), throwsStateError);
    await s.payGear(day, 1);
    await reload();
    expect(s.money, money + 1);
    // Midnight passes during the round, which stays that of the first day.
    now = DateTime(2026, 12, 29, 0, 1);
    for (final pairs in [3, 3]) {
      await s.payGear(day, pairs);
      await reload();
      expect((s.money, s.bestEver(MiniGame.gear)), (money + 3, 3));
    }
    await expectLater(s.payGear(day, 7), throwsStateError);
    expect(s.gearOpen, isTrue);
  });

  test('each shot at the target pays once, three a day', () async {
    final day = s.today, money = s.money;
    await s.payTries(MiniGame.target, day, [3]);
    await reload();
    expect((s.money, s.triesLeft(MiniGame.target)), (money + 3, 2));
    await expectLater(s.payTries(MiniGame.target, day, [3]), throwsStateError);
    // Midnight passes during the round, which stays that of the first day.
    now = DateTime(2026, 12, 29, 0, 1);
    await s.payTries(MiniGame.target, day, [3, 0, 2]);
    await reload();
    expect(
      (s.money, s.triesOf(MiniGame.target, day).join(',')),
      (money + 5, '3,0,2'),
    );
    await expectLater(
      s.payTries(MiniGame.target, day, [3, 0, 2, 3]),
      throwsStateError,
    );
    expect(s.triesLeft(MiniGame.target), 3);
  });

  test('three points of smash defence pay a dollar, up to six', () async {
    const g = MiniGame.defence;
    final day = s.today, money = s.money;
    for (final (marks, paid) in [
      ([1, 1], 0),
      ([1, 1, 0, 2, 1], 1),
      ([1, 1, 0, 2, 1, 1], 2),
      ([1, 1, 0, 2, 1, 1, for (var i = 0; i < 12; i++) 2], 6),
    ]) {
      await s.payTries(g, day, marks);
      await reload();
      expect(s.money, money + paid);
      expect(s.triesOf(g, day), marks);
      expect(s.triesLeft(g), 18 - marks.length);
      expect(s.taskDone('game'), marks.length == 18);
    }
    expect(s.triesOpen(g), isFalse);
    expect(s.triesLeft(MiniGame.target), 3);
    await expectLater(s.payTries(g, day, List.filled(19, 1)), throwsStateError);
    now = DateTime(2026, 12, 29, 9);
    await reload();
    expect(s.triesLeft(g), 18);
  });

  test('a build for development plays the daily games again', () async {
    Rewards.freePlay = true;
    final money = s.money, day = s.today;
    for (var round = 1; round <= 2; round++) {
      if (s.triesLeft(MiniGame.target) == 0) {
        await s.renewTries(MiniGame.target);
      }
      await reload();
      await s.payTries(MiniGame.target, day, [3, 3, 3]);
      await reload();
      await s.startGear(day);
      await reload();
      await s.payGear(day, 6);
      await reload();
      expect(
        (s.money, s.gearOpen, s.triesOpen(MiniGame.target)),
        (money + 15 * round, true, true),
      );
    }
    Rewards.freePlay = false;
    expect((s.gearOpen, s.triesOpen(MiniGame.target)), (false, false));
  });

  test('the wheel spins once a day and pays its slice', () async {
    for (final (slot, won) in Rewards.wheel.indexed) {
      final money = s.money;
      expect(won, Rewards.wheel[(slot + 4) % 8]); // Its twin faces it.
      expect(s.canSpin, isTrue);
      await s.spin(slot);
      await reload();
      expect((s.canSpin, s.money), (false, money + won));
      await expectLater(s.spin(slot), throwsStateError);
      now = DateTime(now.year, now.month, now.day + 1, 9);
      await reload();
    }
  });

  test('starting the road again gives nothing back to take', () async {
    await s.takeGifts();
    await reload();
    await s.finishRound(MiniGame.smash, 12);
    await reload();
    await s.spin(0);
    await reload();
    await s.takeGifts();
    await reload();
    final money = s.money;
    await reload(await store.restart(s.id));
    expect(
      (s.money, s.giftsReady.join(','), s.canSpin, s.bestToday(MiniGame.smash)),
      (money, '', false, 12),
    );
  });
}
