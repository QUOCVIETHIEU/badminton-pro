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
  int owned(String id) =>
      s.items.firstWhere((i) => i['id'] == id).numAt('owned');

  setUp(() async {
    now = DateTime(2026, 12, 28, 9);
    Rewards.clock = () => now;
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
      final gift = s.dayGift(n);
      final drinks = gift.drink == null ? 0 : owned(gift.drink!);
      await s.takeGifts();
      await reload();
      expect(s.money, money + gift.cash);
      if (gift.drink != null) expect(owned(gift.drink!), drinks + 1);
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
    await s.finishRound(MiniGame.serve, 9);
    await reload();
    expect(s.giftsReady, ['match', 'win', 'game', 'all']);
    final (cash, drinks) = s.giftsWorth;
    final money = s.money;
    expect(drinks, ['D2']);
    await s.takeGifts();
    await reload();
    expect((s.money, s.giftsReady.join(',')), (money + cash, ''));
  });

  test('the best round of the day pays, a better one the rest', () async {
    const g = MiniGame.serve;
    for (final (score, today) in [(9, 9), (6, 9), (18, 18), (18, 18)]) {
      final money = s.money, before = s.paidToday(g);
      await s.finishRound(g, score);
      await reload();
      expect((s.bestToday(g), s.bestEver(g)), (today, today));
      expect(s.paidToday(g), s.gamePrize * today ~/ g.perfect);
      expect(s.money, money + s.paidToday(g) - before);
    }
    expect(s.paidToday(g), s.gamePrize);
    expect(s.paidToday(MiniGame.smash), 0);
    now = DateTime(2026, 12, 29, 9);
    await reload();
    expect((s.paidToday(g), s.bestToday(g), s.bestEver(g)), (0, 0, 18));
  });

  test('the wheel spins once a day and pays its slice', () async {
    for (var slot = 0; slot < s.wheel.length; slot++) {
      final gift = s.wheel[slot], money = s.money;
      final drinks = gift.drink == null ? 0 : owned(gift.drink!);
      expect(gift.cash > 0, gift.drink == null);
      expect(s.canSpin, isTrue);
      await s.spin(slot);
      await reload();
      expect((s.canSpin, s.money), (false, money + gift.cash));
      if (gift.drink != null) expect(owned(gift.drink!), drinks + 1);
      await expectLater(s.spin(slot), throwsStateError);
      now = DateTime(now.year, now.month, now.day + 1, 9);
      await reload();
    }
  });

  test('starting the road again gives nothing back to take', () async {
    await s.takeGifts();
    await reload();
    await s.finishRound(MiniGame.serve, 12);
    await reload();
    await s.spin(0);
    await reload();
    await s.takeGifts();
    await reload();
    final money = s.money;
    await reload(await store.restart(s.id));
    expect(
      (s.money, s.giftsReady.join(','), s.canSpin, s.bestToday(MiniGame.serve)),
      (money, '', false, 12),
    );
  });
}
