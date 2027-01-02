part of 'career_store.dart';

// Who plays where. Home events are for players of one country, amateurs and
// juniors first; the small events abroad for the lower ranks of their part of
// the world; the big ones for the top of the ranking; championships for a
// continent or the world, with a limit for each country.

/// Who may enter the events of a tier.
class _Entry {
  const _Entry({
    this.home = false,
    this.ranks,
    this.most = 999,
    this.sure = 0,
    this.each = 99,
    this.region = false,
    this.wild = 0,
    this.zone = false,
    required this.guests,
    this.crowd = 0,
  });

  /// Only players of the player's own country.
  final bool home;

  /// The best and the last world rank let in; null when nobody who has a
  /// world rank comes.
  final (int, int)? ranks;

  /// How many of them at most; those without a rank fill the draw.
  final int most;

  /// The first ones by rank always come; the rest are drawn by lot.
  final int sure;

  /// The limit for each country.
  final int each;

  /// Most come from the part of the world the event is in.
  final bool region;

  /// Places the hosts give to their best players who are not high enough.
  final int wild;

  /// Only players of the player's own continent.
  final bool zone;

  /// The weakest and the strongest of those without a rank.
  final (int, int) guests;

  /// Which people of the country those are: club players, juniors, seniors.
  final int crowd;

  static const all = {
    // At home. Whoever is out on the world tour does not come back for these.
    'Club': _Entry(home: true, guests: (40, 45)),
    'District': _Entry(home: true, guests: (43, 48)),
    'Province': _Entry(home: true, guests: (46, 51)),
    'ClubNationals': _Entry(
      home: true,
      ranks: (351, 500),
      most: 4,
      guests: (48, 53),
    ),
    'JuniorU17': _Entry(home: true, guests: (50, 55), crowd: 1),
    'JuniorU19': _Entry(home: true, guests: (52, 57), crowd: 1),
    'National': _Entry(
      home: true,
      ranks: (201, 500),
      guests: (54, 60),
      crowd: 2,
    ),
    'NationalGames': _Entry(
      home: true,
      ranks: (161, 500),
      guests: (55, 62),
      crowd: 2,
    ),
    // Abroad: each step up takes the next part of the ranking.
    'Future': _Entry(ranks: (201, 400), region: true, guests: (50, 58)),
    'Series': _Entry(ranks: (151, 300), region: true, guests: (54, 62)),
    'Challenge': _Entry(ranks: (101, 220), region: true, guests: (58, 66)),
    'Lift100': _Entry(
      ranks: (51, 160),
      region: true,
      wild: 1,
      guests: (58, 66),
    ),
    'Lift300': _Entry(ranks: (21, 95), wild: 1, guests: (62, 70)),
    'Lift500': _Entry(ranks: (1, 64), wild: 1, guests: (64, 72)),
    'Lift750': _Entry(ranks: (1, 48), sure: 16, wild: 1, guests: (66, 74)),
    'Crown': _Entry(ranks: (1, 60), sure: 32, wild: 2, guests: (68, 76)),
    // Championships: in the order of the ranking, a few from each country.
    'Finals': _Entry(ranks: (1, 16), sure: 16, each: 2, guests: (80, 88)),
    'Continental': _Entry(
      ranks: (1, 500),
      sure: 500,
      each: 4,
      zone: true,
      guests: (58, 68),
    ),
    'Intercontinental': _Entry(
      ranks: (1, 500),
      sure: 500,
      each: 3,
      guests: (60, 70),
    ),
    // By the places of [_Places].
    'World': _Entry(ranks: (1, 500), sure: 500, each: 4, guests: (60, 70)),
    'Games': _Entry(ranks: (1, 500), sure: 500, each: 2, guests: (60, 70)),
  };

  /// The places of each continent in the cup between them, out of 32.
  static const continents = {'AS': 11, 'EU': 9, 'PA': 5, 'AF': 4, 'OC': 3};

  /// The continent an event abroad is held on, by its name.
  static String? held(String name) => switch (name) {
    _ when name.contains('Asia') => 'AS',
    _ when name.contains('Europe') => 'EU',
    _ when name.contains('Africa') => 'AF',
    _ when name.contains('America') => 'PA',
    _ when name.contains('Oceania') || name.contains('Pacific') => 'OC',
    _ when name.contains('Royal') || name.contains('Nordic') => 'EU',
    _ when name.contains('Eastern') || name.contains('Grand') => 'AS',
    _ => null,
  };
}

/// Where the players of the world ranking come from.
abstract final class _Nations {
  // Country: its share of the top, and of the places from #250 down.
  static const _shares = {
    'CN': (10.0, 5.0), 'ID': (9.0, 6.0), 'JP': (8.0, 6.0), 'KR': (7.0, 4.0), //
    'MY': (7.0, 6.0), 'IN': (7.0, 8.0), 'DK': (7.0, 4.0), 'TW': (7.0, 6.0),
    'TH': (6.0, 5.0), 'FR': (4.0, 4.0), 'HK': (3.0, 2.0), 'SG': (3.0, 2.0),
    'VN': (2.0, 5.0), 'GB': (2.0, 4.0), 'DE': (2.0, 4.0), 'ES': (2.0, 3.0),
    'CA': (2.0, 4.0), 'US': (1.0, 4.0), 'NL': (1.0, 2.0), 'BR': (.6, 4.0),
    'AU': (.4, 5.0), 'NG': (.3, 4.0), 'BG': (.3, 2.0), 'SE': (.3, 2.0),
    'IE': (.3, 2.0), 'FI': (.3, 2.0), 'IL': (.3, 1.0), 'GT': (.3, 2.0),
    'UA': (.2, 2.0), 'CZ': (.2, 2.0), 'LK': (.2, 2.0), 'MX': (.2, 3.0),
    'AZ': (.2, 1.0), 'PL': (.0, 2.0), 'IT': (.0, 2.0), 'CH': (.0, 2.0),
    'AT': (.0, 2.0), 'BE': (.0, 2.0), 'NO': (.0, 1.0), 'EE': (.0, 1.0),
    'TR': (.0, 2.0), 'PE': (.0, 2.0), 'NZ': (.0, 4.0), 'EG': (.0, 3.0),
    'ZA': (.0, 3.0), 'MU': (.0, 2.0), 'UG': (.0, 2.0), 'DZ': (.0, 2.0),
    'NP': (.0, 1.0), 'PH': (.0, 2.0), 'MM': (.0, 1.0), 'IR': (.0, 1.0),
    'KZ': (.0, 1.0), 'MO': (.0, 1.0),
  };

  /// A country for each of [places], from #1 down.
  static List<String> ranking(Random dice, int places) => [
    for (var i = 0; i < places; i++)
      () {
        final t = min(1.0, i / 250);
        double share((double, double) s) => s.$1 + (s.$2 - s.$1) * t;
        var at =
            dice.nextDouble() *
            _shares.values.fold(0.0, (sum, s) => sum + share(s));
        for (final MapEntry(:key, :value) in _shares.entries) {
          at -= share(value);
          if (at < 0) return key;
        }
        return 'CN';
      }(),
  ];

  /// The countries of [zone], or of the world: those that play the most
  /// badminton first, in both parts by lot.
  static List<String> of(String? zone, Random dice) {
    final all = [
      for (final MapEntry(:key, :value) in zoneOf.entries)
        if (zone == null || value == zone) key,
    ];
    return [
      ...all.where(_shares.containsKey).toList()..shuffle(dice),
      ...all.where((n) => !_shares.containsKey(n)).toList()..shuffle(dice),
    ];
  }
}

/// Who plays at [e] and how it is played, in one short line.
String entryNote(RowData e) {
  final entry = _Entry.all[e['tier']];
  if (entry == null) return '';
  final who = switch (e['tier']) {
    _ when entry.home => 'Home players only',
    'Continental' => 'Players of your continent',
    'Finals' => 'Best of the season',
    'Intercontinental' => 'All five continents',
    'World' || 'Games' => 'Best of every country',
    _ => 'Opponents ranked ${entry.ranks!.$1}–${entry.ranks!.$2}',
  };
  final draw = e.numAt('draw'), width = Season.groupWidth(e);
  return '$who  ·  $draw players  ·  ${switch (width) {
    0 => 'Knockout',
    3 => '${draw ~/ 3} groups, winners go on',
    _ => '${draw ~/ 4} groups, top two go on',
  }}';
}

extension _Fields on Season {
  /// The [count] players who meet the player at [e], chosen from the
  /// [rivals] of the world ranking, which are in its order.
  List<RowData> _field(
    RowData e,
    List<RowData> rivals,
    int count,
    Random random,
  ) {
    final entry = _Entry.all[e['tier']]!;
    final nation = p.str('nation'), home = zoneOf[nation] ?? p.str('zone');
    final people = <RowData>[], taken = <Object?>{};
    final perNation = {nation: 1}, perZone = {home: 1};
    final cup = e['tier'] == 'Intercontinental';
    final places = _Places(e.str('tier'))..add(nation, p.numAt('world_rank'));
    // Games of a continent take two from each country, as the World Games.
    final each = entry.zone && e.str('name').contains('Games') ? 2 : entry.each;

    bool room(String from, int? rank) {
      if ((perNation[from] ?? 0) >= each) return false;
      if (!places.room(from, rank)) return false;
      if (!cup) return true;
      final zone = zoneOf[from];
      return (perZone[zone] ?? 0) < (_Entry.continents[zone] ?? 0);
    }

    void add(RowData r) {
      final from = r.str('nation'), zone = zoneOf[from] ?? '';
      people.add(r);
      places.add(from, r['rank'] as int? ?? 9999);
      taken.addAll([r['id'], r['alias']]);
      perNation[from] = (perNation[from] ?? 0) + 1;
      perZone[zone] = (perZone[zone] ?? 0) + 1;
    }

    void invite(Iterable<RowData> from, int upTo) {
      for (final r in from) {
        if (people.length >= upTo) return;
        // Neighbours share names, but no two in one draw have the same.
        if (taken.contains(r['id']) || taken.contains(r['alias'])) continue;
        if (room(r.str('nation'), r['rank'] as int?)) add(r);
      }
    }

    if (entry.ranks case (final best, final last)) {
      final open = [
        for (final r in rivals)
          if (r.numAt('rank') >= best && r.numAt('rank') <= last)
            if (!entry.home || r['nation'] == nation)
              if (!entry.zone || zoneOf[r['nation']] == home) r,
      ];
      final near = entry.region || entry.wild > 0
          ? _Entry.held(e.str('name'))
          : null;
      // The best of the hosts who are too low in the ranking to enter.
      if (near != null && entry.wild > 0) {
        for (final r
            in rivals
                .where(
                  (r) => r.numAt('rank') > last && zoneOf[r['nation']] == near,
                )
                .take(entry.wild)) {
          add({...r, 'wild': true});
        }
      }
      final full = min(count, entry.most);
      // The championships keep places for every continent.
      if (_Places.sure.containsKey(e['tier'])) {
        final plan = _Places(e.str('tier'))..add(nation, p.numAt('world_rank'));
        plan.pick(open, count).forEach(add);
      }
      // Those who earned their place over the season come first.
      final earned = invites[e['tier']] ?? const [];
      invite(open.where((r) => earned.contains(r['id'])), full);
      invite(open.take(entry.sure), full);
      final others = open.skip(entry.sure).toList()..shuffle(random);
      if (near != null && entry.region) {
        invite(others.where((r) => zoneOf[r['nation']] == near), full * 3 ~/ 5);
      }
      invite(others, full);
    }
    if (people.length < count) {
      final more = entry.home
          ? _countrymen(rivals, entry.crowd)
          : _wildCards(rivals, entry.zone ? home : null);
      if (entry.home) more.shuffle(random);
      final (low, high) = entry.guests;
      invite([
        for (final r in more)
          {...r, 'rating': low + random.nextInt(high - low + 1)},
      ], count);
    }
    return people;
  }

  /// Players of the country who have no world rank. They are made up once
  /// for a career, so an id always stands for the same person; each [crowd]
  /// has people of its own.
  List<RowData> _countrymen(List<RowData> rivals, int crowd) {
    final nation = p.str('nation');
    final others = rivals.where((r) => r['nation'] != nation).toList()
      ..sort((a, b) => a.str('id').compareTo(b.str('id')));
    final locals = drawLineup(
      Random(p.numAt('seed')),
      List.filled(64 * (crowd + 1), nation),
      woman: woman,
      besides: [
        for (final r in rivals)
          if (r['nation'] == nation) r.str('alias'),
      ],
    );
    return [
      for (var i = 64 * crowd; i < 64 * (crowd + 1); i++)
        // Told apart from the ranked player whose style they have.
        _guest(others[i], 'guest-${others[i]['id']}', locals[i]),
    ];
  }

  /// The champions of countries with nobody high enough in the ranking, of
  /// [zone] or of the whole world: one from each,
  /// then a second, and so on.
  List<RowData> _wildCards(List<RowData> rivals, String? zone) {
    final nations = _Nations.of(zone, Random(p.numAt('seed')));
    final styles = [...rivals]
      ..sort((a, b) => a.str('id').compareTo(b.str('id')));
    final teams = {
      for (final code in nations)
        code: drawLineup(
          Random(p.numAt('seed') + _mark(code)),
          List.filled(_Entry.all['World']!.each, code),
          woman: woman,
          besides: [
            for (final r in rivals)
              if (r['nation'] == code) r.str('alias'),
          ],
        ),
    };
    return [
      for (var n = 0; n < _Entry.all['World']!.each; n++)
        for (final MapEntry(key: code, value: team) in teams.entries)
          _guest(
            styles[(_mark(code) + 97 * n) % styles.length],
            'guest-$code$n',
            team[n],
          ),
    ];
  }

  static int _mark(String code) => code.codeUnits.fold(7, (h, c) => h * 31 + c);

  RowData _guest(RowData style, String id, Athlete who) => {
    for (final MapEntry(:key, :value) in style.entries)
      if (key != 'rank') key: value,
    'id': id,
    'alias': who.name,
    'nation': who.nation,
    'face_seed': who.look.id,
    'height_cm': who.look.height,
  };

  /// The order of the entry list: by world rank, those without one last. At
  /// home, where hardly anybody has one, by strength.
  int _ahead(RowData e, RowData a, RowData b) {
    int rank(RowData r) =>
        r['id'] == 'SELF' ? p.numAt('world_rank') : r['rank'] as int? ?? 9999;
    if (!_Entry.all[e['tier']]!.home) {
      final diff = rank(a) - rank(b);
      if (diff != 0) return diff;
    }
    return b.numAt('rating') - a.numAt('rating');
  }

  /// The line of each seed in a draw of [n]: the first two at the two ends,
  /// three and four in the other quarters, five to eight in the other
  /// eighths and so on, each of these sets by lot.
  static List<int> _lines(int n, int seeds, Random random) {
    final lines = [0];
    for (var step = n ~/ 2; lines.length < seeds; step ~/= 2) {
      lines.addAll(
        [for (var at = step; at < n; at += 2 * step) at]..shuffle(random),
      );
    }
    return lines;
  }

  /// Draws [others] and the player, and gives the others in the order they
  /// stand behind the player, who is always first. Turning a draw round its
  /// middle changes nobody's way to the final.
  List<RowData> _seeded(RowData e, List<RowData> others, Random random) {
    final all = [...others, self]..sort((a, b) => _ahead(e, a, b));
    final n = all.length;
    if (n < 4 || n & (n - 1) != 0) return [...others]..shuffle(random);
    // BWF: 16 seeds from 64 entries, 8 from 32, 4 from 16, otherwise 2.
    final seeds = n >= 64
        ? 16
        : n >= 32
        ? 8
        : n >= 16
        ? 4
        : 2;
    final lines = _lines(n, seeds, random);
    final free = [
      for (var i = 0; i < n; i++)
        if (!lines.contains(i)) i,
    ]..shuffle(random);
    lines.addAll(free);
    // The player and the first seed only meet in the final: a lot that puts
    // them in one half changes places with an equal one in the other.
    final own = all.indexWhere((r) => r['id'] == 'SELF');
    if (own > 1 && lines[own] < n ~/ 2) {
      final (from, to) = own >= seeds
          ? (seeds, n)
          : own >= 8
          ? (8, 16)
          : own >= 4
          ? (4, 8)
          : (2, 4);
      final other = [
        for (var i = from; i < to; i++)
          if (lines[i] >= n ~/ 2) i,
      ][0];
      final line = lines[own];
      lines[own] = lines[other];
      lines[other] = line;
    }
    final drawn = List<RowData?>.filled(n, null);
    for (final (i, r) in all.indexed) {
      drawn[lines[i] ^ lines[own]] = r;
    }
    return drawn.skip(1).cast<RowData>().toList();
  }

  /// Puts [people] in the order of a draw with [groups] groups, the player's
  /// own first: the best of the ranking in different groups, then the next
  /// best, and so on, the player counted among them.
  List<RowData> _pots(
    RowData e,
    List<RowData> people,
    int groups,
    Random random,
  ) {
    final all = [...people, self]..sort((a, b) => _ahead(e, a, b));
    final drawn = List.generate(groups, (_) => <RowData>[]);
    final heads = _lines(groups, groups, random);
    for (var at = 0; at < all.length; at += groups) {
      final pot = all.sublist(at, at + groups);
      if (at > 0) pot.shuffle(random);
      for (final (i, r) in pot.indexed) {
        drawn[heads[i]].add(r);
      }
    }
    final own = drawn.indexWhere((g) => g.any((r) => r['id'] == 'SELF'));
    return [
      // The strongest of the player's own group comes last.
      ...drawn[own].reversed.where((r) => r['id'] != 'SELF'),
      for (var i = 1; i < groups; i++) ...drawn[i ^ own],
    ];
  }
}

/// The places of a championship: how many each country may take, by the ranks
/// of its players, and those kept for every continent.
class _Places {
  _Places(this.tier);
  final String tier;
  final taken = <String, List<int>>{};

  void add(String nation, int rank) => (taken[nation] ??= []).add(rank);

  bool room(String nation, int? rank) {
    final own = taken[nation] ?? const <int>[];
    final r = rank ?? 9999;
    return own.length <
        switch (tier) {
          // Two only when both are among the best 16.
          'Games' => r <= 16 && own.every((o) => o <= 16) ? 2 : 1,
          'World' =>
            r <= 8
                ? 4
                : r <= 24
                ? 3
                : r <= 150
                ? 2
                : 1,
          _ => 99,
        };
  }

  /// How many of each continent are sure of a place, and down to what rank.
  static const sure = {'Games': (2, 250), 'World': (1, 500)};

  /// The first [count] of [rows], which are in the order of the ranking, that
  /// the rules let in. The places of the continents are kept free for them.
  List<RowData> pick(List<RowData> rows, int count) {
    final (least, last) = sure[tier] ?? (0, 0);
    final kept = <RowData>[];
    final seen = <String, int>{
      for (final n in taken.keys) zoneOf[n] ?? '': taken[n]!.length,
    };
    for (final r in rows) {
      final nation = r.str('nation'), zone = zoneOf[nation] ?? '';
      if (r.numAt('rank') > last || (seen[zone] ?? 0) >= least) continue;
      if (!room(nation, r.numAt('rank'))) continue;
      add(nation, r.numAt('rank'));
      seen[zone] = (seen[zone] ?? 0) + 1;
      kept.add(r);
    }
    for (final r in rows) {
      if (kept.length >= count) break;
      if (kept.contains(r) || !room(r.str('nation'), r.numAt('rank'))) continue;
      add(r.str('nation'), r.numAt('rank'));
      kept.add(r);
    }
    return kept;
  }
}
