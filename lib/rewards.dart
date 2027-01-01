part of 'career_store.dart';

/// The games of skill, each with the points that bring the whole [prize], in
/// dollars. Those played on the court have a number of
/// [tries] a day, each paid by itself.
enum MiniGame {
  target(9, 9, tries: 3),
  smash(20, 6),
  defence(6, 6, tries: 18),
  gear(6, 6);

  const MiniGame(this.perfect, this.prize, {this.tries = 0});
  final int perfect, prize, tries;
}

/// The gifts for coming back: one for each day in a row, three small tasks a
/// day, and the mini games. Every claim is a journal row named after its
/// date, so nothing can be claimed twice, not even by starting the road
/// again. The clock is the phone's own: there is no server to ask.
extension Rewards on Season {
  /// The time now; tests set their own.
  static DateTime Function() clock = DateTime.now;

  /// Builds for development play the once-a-day games again and again. Those
  /// for players never do, and tests of the daily rules turn it off.
  static bool freePlay = kDebugMode;

  static const tasks = ['match', 'win', 'game'];

  static String _date(int back) {
    final now = clock();
    return DateTime(
      now.year,
      now.month,
      now.day - back,
    ).toIso8601String().substring(0, 10);
  }

  RowData? _gift(String what, [int back = 0]) => gifts['${_date(back)}/$what'];

  /// Whether today's gift is taken.
  bool get dayTaken => _gift('day') != null;

  /// How many days in a row the player has come, today included.
  int get daysInRow =>
      (_gift('day') ?? const {})['run'] as int? ??
      ((_gift('day', 1) ?? const {})['run'] as int? ?? 0) + 1;

  /// Which of the seven gifts is today's, from 1.
  int get giftDay => (daysInRow - 1) % 7 + 1;

  /// The gifts of the week in dollars, the last the great one. All gifts are
  /// small sums, in step with the mini games, and stay the same along the
  /// whole road: the money is in winning matches.
  static const weekGifts = [2, 3, 3, 4, 5, 6, 15];

  /// What [task] pays, or doing `all` three.
  static int taskGift(String task) => task == 'all' ? 3 : 2;

  bool taskDone(String task) =>
      task == 'all' ? tasks.every(taskDone) : _gift('did-$task') != null;
  bool taskTaken(String task) => _gift('got-$task') != null;

  /// The gifts that can be taken now.
  List<String> get giftsReady => [
    if (!dayTaken) 'day',
    for (final task in [...tasks, 'all'])
      if (taskDone(task) && !taskTaken(task)) task,
  ];

  /// All that can be taken now, in dollars.
  int get giftsWorth => giftsReady.fold(
    0,
    (sum, g) => sum + (g == 'day' ? weekGifts[giftDay - 1] : taskGift(g)),
  );

  Future<void> _note(
    Transaction t,
    String what, [
    RowData payload = const {},
  ]) => _write(t, '${_date(0)}/$what', payload, ConflictAlgorithm.ignore);

  Future<void> _write(
    Transaction t,
    String token,
    RowData payload, [
    ConflictAlgorithm clash = ConflictAlgorithm.replace,
  ]) => t.insert('journal', {
    'owner': id,
    'week_no': week,
    'token': 'gift/$token',
    'kind': 'Gift',
    'payload_json': jsonEncode(payload),
  }, conflictAlgorithm: clash);

  /// Takes every gift that is ready.
  Future<void> takeGifts() {
    final ready = giftsReady, run = daysInRow, money = giftsWorth;
    return action('Daily gifts', (t) async {
      if (ready.isEmpty) throw StateError('No gift is ready');
      for (final g in ready) {
        await (g == 'day' ? _note(t, 'day', {'run': run}) : _note(t, 'got-$g'));
      }
      await cash(t, money, 'Daily gifts');
      return '+${usd(money)}';
    });
  }

  /// The slices of the lucky wheel in dollars: four sums, each on two slices
  /// that face each other. All are as wide as they look, so every sum has the
  /// same chance.
  static const wheel = [6, 1, 4, 3, 6, 1, 4, 3];

  /// One spin a day is free, and there are no others.
  bool get canSpin => freePlay || _gift('spin') == null;

  /// Pays slice [slot], drawn by the caller, and uses up today's spin.
  Future<void> spin(int slot) {
    final money = wheel[slot], ready = canSpin;
    return action('Lucky wheel', (t) async {
      if (!ready) throw StateError('No spin left today');
      await _note(t, 'spin', {'slot': slot});
      await _note(t, 'did-game');
      await cash(t, money, 'Lucky wheel');
      return '+${usd(money)}';
    });
  }

  String get today => _date(0);

  /// What each try at [g] already played on [day] brought, in dollars.
  List<int> triesOf(MiniGame g, [String? day]) => [
    ...?((gifts['${day ?? today}/${g.name}'] ?? const {})['marks'] as List?)
        ?.cast<int>(),
  ];

  /// What [marks] are worth together in dollars. Smashes returned count one
  /// or two points, and every three points are a dollar.
  static int worthOf(MiniGame g, List<int> marks) {
    final sum = marks.fold(0, (a, b) => a + b);
    return g == MiniGame.defence ? min(g.prize, sum ~/ 3) : sum;
  }

  int triesLeft(MiniGame g) => max(0, g.tries - triesOf(g).length);

  /// Whether [g] can be played: with tries left, or a new round where
  /// [freePlay] allows one after [renewTries].
  bool triesOpen(MiniGame g) => freePlay || triesLeft(g) > 0;
  Future<void> renewTries(MiniGame g) => action('Mini game', (t) async {
    if (!freePlay) throw StateError('No round left today');
    await t.delete(
      'journal',
      where: 'owner=? AND token=?',
      whereArgs: [id, 'gift/$today/${g.name}'],
    );
    return 'Mini game';
  });

  /// Writes down all the [marks] of [day] so far and pays the new ones. The
  /// day is that of the first try, so midnight never opens a second round,
  /// and a try that could not be saved is paid with the next.
  Future<void> payTries(MiniGame g, String day, List<int> marks) {
    final all = [...marks];
    final paid = min(all.length, triesOf(g, day).length);
    final money = worthOf(g, all) - worthOf(g, all.sublist(0, paid));
    return action('Mini game', (t) async {
      if (all.length <= paid || all.length > g.tries) {
        throw StateError('No try left today');
      }
      await _write(t, '$day/${g.name}', {'marks': all});
      if (all.length == g.tries) await _note(t, 'did-game');
      if (money > 0) await cash(t, money, 'Mini game');
      return '+${usd(money)}';
    });
  }

  /// The one round of gear pairs a day has. It is used up when it starts, so
  /// leaving a bad one brings no second.
  bool get gearOpen => freePlay || _gift('gear') == null;

  Future<void> startGear(String day) {
    final played = !freePlay && gifts['$day/gear'] != null;
    return action('Mini game', (t) async {
      if (played) throw StateError('No round left today');
      await _write(t, '$day/gear', {'score': 0});
      await _note(t, 'did-game');
      return 'Gear pairs';
    });
  }

  /// Pays a dollar for each of the [pairs] found so far that is not yet paid.
  Future<void> payGear(String day, int pairs) async {
    final paid = gifts['$day/gear']?['score'] as int?;
    if (paid == null || pairs > MiniGame.gear.perfect) {
      throw StateError('No such round');
    }
    if (pairs <= paid) return;
    final record = pairs > bestEver(MiniGame.gear);
    await action('Mini game', (t) async {
      await _write(t, '$day/gear', {'score': pairs});
      if (record) await _write(t, 'best-gear', {'score': pairs});
      await cash(t, pairs - paid, 'Mini game');
      return '+${usd(pairs - paid)}';
    });
  }

  /// The best round of the day counts, so a better one pays only the
  /// difference to it.
  int paidToday(MiniGame g) =>
      (_gift('best-${g.name}') ?? const {})['paid'] as int? ?? 0;
  int bestToday(MiniGame g) =>
      (_gift('best-${g.name}') ?? const {})['score'] as int? ?? 0;
  int bestEver(MiniGame g) =>
      (gifts['best-${g.name}'] ?? const {})['score'] as int? ?? 0;

  /// The fastest smash ever in Smash power, in km/h; 0 before the first.
  int get topSpeed => (gifts['best-smash'] ?? const {})['speed'] as int? ?? 0;

  /// What a round of [g] with [score] points pays now.
  int roundPay(MiniGame g, int score) =>
      max(0, min(g.prize, g.prize * score ~/ g.perfect) - paidToday(g));

  /// Writes down a finished round, with its fastest smash, and pays for it.
  Future<void> finishRound(MiniGame g, int score, {int speed = 0}) {
    final pay = roundPay(g, score), paid = paidToday(g);
    final today = bestToday(g), ever = bestEver(g);
    final fastest = topSpeed;
    return action('Mini game', (t) async {
      await _note(t, 'did-game');
      if (score > today) {
        await _write(t, '${_date(0)}/best-${g.name}', {
          'score': score,
          'paid': paid + pay,
        });
      }
      if (score > ever || speed > fastest) {
        await _write(t, 'best-${g.name}', {
          'score': max(score, ever),
          if (g == MiniGame.smash) 'speed': max(speed, fastest),
        });
      }
      if (pay > 0) await cash(t, pay, 'Mini game');
      return '$score/${g.perfect}  ·  +${usd(pay)}';
    });
  }

  Future<void> _readGifts() async {
    for (final row in await db.rawQuery(
      "SELECT token,payload_json FROM journal WHERE owner=? AND token>=? AND token<'gift0'",
      [id, 'gift/${_date(2)}'],
    )) {
      gifts[row.str('token').substring(5)] =
          jsonDecode(row.str('payload_json')) as RowData;
    }
  }
}
