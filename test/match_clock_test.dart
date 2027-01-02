import 'dart:io';

import 'package:badminton_pro/career_store.dart';
import 'package:badminton_pro/motion.dart';
import 'package:badminton_pro/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('a match clock reads like a clock', () {
    expect(clockOf(0), '0:00');
    expect(clockOf(245), '4:05');
    expect(clockOf(3729), '1:02:09');
  });

  test('a stroke called for late hurries, and skips nothing', () {
    for (final lead in [.12, .25, .54]) {
      final p = Player(1)..lead = lead;
      var last = p.preparationClock(lead);
      expect(last, closeTo(-p.preparationDuration, .001));
      for (var left = lead - .005; left > 0; left -= .005) {
        final now = p.preparationClock(left);
        expect(now, greaterThan(last));
        last = now;
      }
      // The swing itself is as fast as any other.
      expect(p.preparationClock(.01), closeTo(-.01, .006));
      expect(p.preparationClock(0), 0);
    }
  });

  test('the clock runs from the first serve and stops with the match', () {
    final g = Match((_) {});
    void run(double seconds) {
      for (var t = .0; t < seconds; t += .008) {
        g.tick(.008);
      }
    }

    run(5);
    expect(g.matchSeconds, 0, reason: 'nobody has served yet');
    g.play(Shot.clear);
    run(1.5);
    final before = g.matchSeconds;
    g.paused = true;
    run(30);
    expect(g.matchSeconds, before, reason: 'paused');
    g.paused = false;

    // The player serves and never returns anything: two sets to the bot.
    var inBreak = -1;
    for (var i = 0; i < 400000 && g.phase != Phase.over; i++) {
      if (g.phase == Phase.ready && g.server == g.me) g.play(Shot.clear);
      g.tick(.008);
      if (g.phase == Phase.setBreak) {
        if (inBreak < 0) inBreak = g.matchSeconds;
        expect(g.matchSeconds, inBreak, reason: 'the break is not play');
      }
    }
    expect(g.phase, Phase.over);
    expect(g.setTimes.length, g.setScores.length);
    expect(g.setTimes.every((t) => t > 10), true);
    final total = g.matchSeconds;
    expect(total, g.setTimes.reduce((a, b) => a + b));
    run(3);
    expect(g.matchSeconds, total);
    g.reset();
    expect((g.matchSeconds, g.setTimes.length), (0, 0));
  });

  test('finished matches keep their times, simulated ones have none', () async {
    final dir = await Directory.systemTemp.createTemp('clock');
    await databaseFactory.setDatabasesPath(dir.path);
    final store = await CareerStore.open();
    final id = await store.create('A', 'VN', 'AS', 'MS', 0, leftHanded: false);
    var s = await store.load(id);
    expect(await s.matchTimes(), isEmpty);
    await s.keepQuickTime({
      'title': 'Quick Match',
      'rival': 'B',
      'won': false,
      'sets': [100, 120],
      'scores': [
        [3, 15],
        [5, 15],
      ],
    });
    await s.enter(s.goalEvent!);
    s = await store.load(id);
    const scores = [(15, 9), (15, 12)];
    await s.finish(scores, false, const [], times: const [200, 210]);
    s = await store.load(id);
    await s.finish(scores, false, const [], simulated: true);
    final all = await s.matchTimes();
    expect(all.length, 2);
    expect(all.first['sets'], [200, 210]);
    expect(all.first['won'], true);
    expect(all.last['sets'], [100, 120]);
    expect(all.last['quick'], true);
    await store.db.close();
    await dir.delete(recursive: true);
  });
}
