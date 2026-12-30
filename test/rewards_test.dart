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
    await s.shootTarget(s.today, [3]);
    await reload();
    expect(s.giftsReady, ['match', 'win']);
    await s.shootTarget(s.today, [3, 0, 2]);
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
    for (final (score, today) in [(9, 9), (6, 9), (20, 20), (20, 20)]) {
      final money = s.money, before = s.paidToday(g);
      await s.finishRound(g, score);
      await reload();
      expect((s.bestToday(g), s.bestEver(g)), (today, today));
      expect(s.paidToday(g), g.prize * today ~/ g.perfect);
      expect(s.money, money + s.paidToday(g) - before);
    }
    expect(s.paidToday(g), g.prize);
    expect(s.paidToday(MiniGame.corners), 0);
    now = DateTime(2026, 12, 29, 9);
    await reload();
    expect((s.paidToday(g), s.bestToday(g), s.bestEver(g)), (0, 0, 20));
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
    await s.shootTarget(day, [3]);
    await reload();
    expect((s.money, s.targetLeft), (money + 3, 2));
    await expectLater(s.shootTarget(day, [3]), throwsStateError);
    // Midnight passes during the round, which stays that of the first day.
    now = DateTime(2026, 12, 29, 0, 1);
    await s.shootTarget(day, [3, 0, 2]);
    await reload();
    expect((s.money, s.targetMarks(day).join(',')), (money + 5, '3,0,2'));
    await expectLater(s.shootTarget(day, [3, 0, 2, 3]), throwsStateError);
    expect(s.targetLeft, 3);
  });

  test('a build for development plays the daily games again', () async {
    Rewards.freePlay = true;
    final money = s.money, day = s.today;
    for (var round = 1; round <= 2; round++) {
      if (s.targetLeft == 0) await s.renewTarget();
      await reload();
      await s.shootTarget(day, [3, 3, 3]);
      await reload();
      await s.startGear(day);
      await reload();
      await s.payGear(day, 6);
      await reload();
      expect(
        (s.money, s.gearOpen, s.targetOpen),
        (money + 15 * round, true, true),
      );
    }
    Rewards.freePlay = false;
    expect((s.gearOpen, s.targetOpen), (false, false));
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
