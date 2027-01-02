part of 'career_store.dart';

/// Bracket state is stored in entry.bracket_json, including the other groups.
/// The UI reads it without advancing the simulation or consuming random draws.
class _Draw {
  _Draw(this.random, this.team);
  final Random random;
  final bool team;
  final matches = <RowData>[];
  List<(int, int)> capture(RowData a, RowData b, List<(int, int)> scores) {
    matches.add({
      'a': a,
      'b': b,
      'sets': [
        for (final (x, y) in scores) [x, y],
      ],
    });
    return scores;
  }

  List<(int, int)> simulate(RowData a, RowData b) {
    final chance =
        1 / (1 + pow(10, (b.numAt('rating') - a.numAt('rating')) / 55));
    int won = 0, lost = 0;
    final scores = <(int, int)>[];
    while (won < 2 && lost < 2) {
      int x = 0, y = 0;
      while (max(x, y) < 15 || ((x - y).abs() < 2 && max(x, y) < 21)) {
        if (random.nextDouble() < chance) {
          x++;
        } else {
          y++;
        }
      }
      if (x > y) {
        won++;
      } else {
        lost++;
      }
      scores.add((x, y));
    }
    return scores;
  }

  // Singles takes the first rubber in a team tie. Other rubbers have a
  // smaller strength gap to account for the rest of the national squad.
  List<(int, int)> tie(
    RowData a,
    RowData b, {
    List<(int, int)>? first,
    bool group = false,
  }) {
    final singles = first ?? simulate(a, b);
    if (!team) return capture(a, b, singles);
    final games = <(int, int)>[];
    int wins = 0;
    for (int i = 0; i < 5; i++) {
      final match = i == 0
          ? singles
          : simulate({...a, 'rating': squad(a)}, {...b, 'rating': squad(b)});
      final sets = match.where((s) => s.$1 > s.$2).length;
      games.add((sets, match.length - sets));
      if (sets == 2) wins++;
      if (!group && (wins == 3 || games.length - wins == 3)) break;
    }
    return capture(a, b, games);
  }

  // The player's teammates are a fixed national squad. Their strength must
  // not follow the player's own level, or early Nations ties are hopeless.
  static int squad(RowData side) =>
      side['id'] == 'SELF' ? 82 : (side.numAt('rating') + 70) ~/ 2;

  static bool won(List<(int, int)> scores) =>
      scores.where((s) => s.$1 > s.$2).length > scores.length ~/ 2;
  static RowData member(RowData person, int seed) => {
    ...person,
    'seed': seed,
    'played': 0,
    'wins': 0,
    'diff': 0,
    'points': 0,
    'beat': <String>[],
  };
  void record(RowData a, RowData b, List<(int, int)> scores) {
    final wins = won(scores);
    final winner = wins ? a : b;
    winner['wins']++;
    winner['beat'].add((wins ? b : a)['id']);
    a['played']++;
    b['played']++;
    for (final (x, y) in scores) {
      a['diff'] += (x - y).sign;
      b['diff'] -= (x - y).sign;
      a['points'] += x - y;
      b['points'] -= x - y;
    }
  }

  static List<RowData> standings(List members) {
    final sorted = members.cast<RowData>().toList();
    final counts = <int, int>{};
    for (final m in sorted) {
      final w = m.numAt('wins');
      counts[w] = (counts[w] ?? 0) + 1;
    }
    sorted.sort((a, b) {
      final diff = b.numAt('wins') - a.numAt('wins');
      if (diff != 0) return diff;
      if (counts[a['wins']] == 2) {
        if (a['beat'].contains(b['id'])) return -1;
        if (b['beat'].contains(a['id'])) return 1;
      }
      for (final key in ['diff', 'points']) {
        final value = b.numAt(key) - a.numAt(key);
        if (value != 0) return value;
      }
      return a.numAt('seed') - b.numAt('seed');
    });
    return sorted;
  }

  void groupRound(List groups, int round, List<(int, int)> playerResult) {
    for (final (i, g) in groups.indexed) {
      record(
        g[0],
        g[round + 1],
        i == 0 ? playerResult : tie(g[0], g[round + 1], group: true),
      );
      if (g.length == 3) continue;
      final other = [1, 2, 3]..remove(round + 1);
      record(
        g[other.first],
        g[other.last],
        tie(g[other.first], g[other.last], group: true),
      );
    }
  }

  /// The third day of groups of three: the two who have not met.
  void lastDay(List groups) {
    for (final g in groups) {
      record(g[1], g[2], tie(g[1], g[2], group: true));
    }
  }

  static List<List<RowData>> pairGroups(List groups) {
    final ranks = [for (final group in groups) standings(group)];
    final games = <List<RowData>>[];
    // Of a group of three the winner goes through, and the groups stand in
    // the order of the draw.
    if ((groups.first as List).length == 3) {
      return [
        for (int i = 0; i < ranks.length; i += 2)
          [ranks[i].first, ranks[i + 1].first],
      ];
    }
    final half = ranks.length ~/ 2;
    for (int i = 0; i < ranks.length; i++) {
      games.add([ranks[i][0], ranks[(i + half) % ranks.length][1]]);
    }
    return games;
  }

  List<RowData> playoffs(List groups) {
    final games = pairGroups(groups);
    // Put the player's match first without changing other pairings.
    final at = games.indexWhere((pair) => pair.any((m) => m['id'] == 'SELF'));
    if (at < 0) return [];
    final first = games.removeAt(at);
    return [
      first.firstWhere((m) => m['id'] != 'SELF'),
      ...games.expand((p) => p),
    ];
  }

  // Only simulate these matches after elimination. They don't affect the
  // player's head-to-head memory, rewards or future match seeds.
  void complete(List rounds, List<RowData> field, {List? mainDraw}) {
    while (field.length >= 2 || mainDraw != null) {
      if (field.length == 1 && mainDraw != null) {
        field = [field.single, ...mainDraw.cast<RowData>()];
        mainDraw = null;
      }
      if (field.length < 2 || field.length.isOdd) return;
      final sim = _Draw(random, team);
      final winners = <RowData>[];
      for (int i = 0; i < field.length; i += 2) {
        final a = field[i], b = field[i + 1];
        winners.add(won(sim.tie(a, b)) ? a : b);
      }
      rounds.add({
        'stage': mainDraw == null ? 'Knockout' : 'Qualifier',
        'n': field.length,
        'matches': sim.matches,
      });
      field = winners;
    }
  }
}
