part of 'career_store.dart';

/// What a gift holds: money, and maybe a drink.
typedef Gift = ({int cash, String? drink});

/// The games of skill, each with the points of a perfect round.
enum MiniGame {
  serve(18),
  smash(20),
  corners(20),
  pairs(20);

  const MiniGame(this.perfect);
  final int perfect;
}

/// The gifts for coming back: one for each day in a row, three small tasks a
/// day, and the mini games. Every claim is a journal row named after its
/// date, so nothing can be claimed twice, not even by starting the road
/// again. The clock is the phone's own: there is no server to ask.
extension Rewards on Season {
  /// The time now; tests set their own.
  static DateTime Function() clock = DateTime.now;

  static const tasks = ['match', 'win', 'game'];

  static String _date(int back) {
    final now = clock();
    return DateTime(
      now.year,
      now.month,
      now.day - back,
    ).toIso8601String().substring(0, 10);
  }

  /// What gifts are measured in. It grows with the prize of the next
  /// milestone, so gifts help all along the road and never replace winning.
  int get giftUnit {
    final prize = (goalEvent ?? roadEvents.last)?.numAt('prize') ?? 0;
    return (prize / 100).round().clamp(2, 40) * 5;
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

  static Gift _worth(int unit, double times, [String? drink]) =>
      (cash: (unit * times / 5).round() * 5, drink: drink);

  /// The gift of day [n] of the week, from 1. The last is the great one.
  Gift dayGift(int n) => switch (n) {
    1 => _worth(giftUnit, 1),
    2 => _worth(giftUnit, 1.5),
    3 => _worth(giftUnit, 0, 'D1'),
    4 => _worth(giftUnit, 2),
    5 => _worth(giftUnit, 0, 'D3'),
    6 => _worth(giftUnit, 3),
    _ => _worth(giftUnit, 6, 'D4'),
  };

  Gift taskGift(String task) => switch (task) {
    'match' || 'game' => _worth(giftUnit, 1),
    'win' => _worth(giftUnit, 1.5),
    _ => _worth(giftUnit, 0, 'D2'), // All three done.
  };

  bool taskDone(String task) =>
      task == 'all' ? tasks.every(taskDone) : _gift('did-$task') != null;
  bool taskTaken(String task) => _gift('got-$task') != null;

  /// The gifts that can be taken now.
  List<String> get giftsReady => [
    if (!dayTaken) 'day',
    for (final task in [...tasks, 'all'])
      if (taskDone(task) && !taskTaken(task)) task,
  ];

  /// All that can be taken now, as one sum and its drinks.
  (int, List<String>) get giftsWorth {
    final all = [
      for (final g in giftsReady) g == 'day' ? dayGift(giftDay) : taskGift(g),
    ];
    return (
      all.fold(0, (sum, g) => sum + g.cash),
      [for (final g in all) ?g.drink],
    );
  }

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
    final ready = giftsReady, run = daysInRow;
    final (money, drinks) = giftsWorth;
    return action('Daily gifts', (t) async {
      if (ready.isEmpty) throw StateError('No gift is ready');
      for (final g in ready) {
        await (g == 'day' ? _note(t, 'day', {'run': run}) : _note(t, 'got-$g'));
      }
      if (money > 0) await cash(t, money, 'Daily gifts');
      for (final d in drinks) {
        await give(t, d, 1);
      }
      return '+${usd(money)}';
    });
  }

  /// The slices of the lucky wheel. All are as wide as they look: each has
  /// the same chance.
  List<Gift> get wheel => [
    for (final (times, drink) in const [
      (3.0, null), (.3, null), (0.0, 'D0'), (.5, null), //
      (1.0, null), (.3, null), (0.0, 'D1'), (.5, null),
    ])
      (cash: (giftUnit * times).round(), drink: drink),
  ];

  /// One spin a day is free, and there are no others.
  bool get canSpin => _gift('spin') == null;

  /// Pays slice [slot], drawn by the caller, and uses up today's spin.
  Future<void> spin(int slot) {
    final gift = wheel[slot], ready = canSpin;
    return action('Lucky wheel', (t) async {
      if (!ready) throw StateError('No spin left today');
      await _note(t, 'spin', {'slot': slot});
      await _note(t, 'did-game');
      if (gift.cash > 0) await cash(t, gift.cash, 'Lucky wheel');
      if (gift.drink case final String drink) await give(t, drink, 1);
      return gift.cash > 0 ? '+${usd(gift.cash)}' : 'Drink ×1';
    });
  }

  /// What a perfect round of one game brings in a day. The best round of the
  /// day counts, so a better one pays only the difference.
  int get gamePrize => (giftUnit * .6).round();
  int paidToday(MiniGame g) =>
      (_gift('best-${g.name}') ?? const {})['paid'] as int? ?? 0;
  int bestToday(MiniGame g) =>
      (_gift('best-${g.name}') ?? const {})['score'] as int? ?? 0;
  int bestEver(MiniGame g) =>
      (gifts['best-${g.name}'] ?? const {})['score'] as int? ?? 0;

  /// What a round of [g] with [score] points pays now.
  int roundPay(MiniGame g, int score) =>
      max(0, gamePrize * score ~/ g.perfect - paidToday(g));

  /// Writes down a finished round and pays for it.
  Future<void> finishRound(MiniGame g, int score) {
    final pay = roundPay(g, score), paid = paidToday(g);
    final today = bestToday(g), ever = bestEver(g);
    return action('Mini game', (t) async {
      await _note(t, 'did-game');
      if (score > today) {
        await _write(t, '${_date(0)}/best-${g.name}', {
          'score': score,
          'paid': paid + pay,
        });
      }
      if (score > ever) await _write(t, 'best-${g.name}', {'score': score});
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
