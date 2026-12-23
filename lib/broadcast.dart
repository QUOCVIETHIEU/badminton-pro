part of 'main.dart';

const _ice = Color(0xffe6eff9), _aqua = Color(0xff58ebff);
String _flag(String code) => code.length == 2
    ? String.fromCharCodes(code.codeUnits.map((v) => v + 0x1f1e6 - 65))
    : code;

Future<void> _profile(
  BuildContext context,
  Season s,
  RowData source, {
  Match? live,
}) {
  final id = source['athlete'] ?? source['id'];
  final mine = id == 'SELF';
  final active = s.event != null && s.rival['id'] == id;
  final rank = s.table.where((r) => r['athlete'] == id).firstOrNull;
  final r = <String, dynamic>{
    ...?rank,
    ...source,
    if (active) ...s.rival,
    if (mine) ...s.self,
  };
  final seed = mine ? s.lookId : r['face_seed'] as int? ?? 0;
  final left = r['hand'] == 'L';
  final body = pose(
    blue: mine,
    woman: s.woman,
    lookId: seed,
    time: 1,
    contact: const P(0, 0),
    shot: Shot.clear,
    detail: true,
    outfit: mine ? _outfit(s) : const {},
  ).body;
  final skill = mine
      ? null
      : _CareerMatch.scout(
          s,
          r,
          active ? s.gameNo : 0,
          active && s.draw['prep'] == 'video',
        );
  final h = s.h2h[id];
  final energy = live == null
      ? 100
      : (mine ? live.me : live.cpu).rallyEnergy.round();
  final stats = <String, String>{
    'Nationality': _country(r.str('nation')),
    'Age in game': '${(mine ? 17 : 18 + seed % 15) + s.year - 1}',
    if (r['height_cm'] != null) 'Height': "${r['height_cm']} cm",
    'World rank': rank == null ? '—' : "#${rank['rank']}",
    if (mine) 'Career best': "#${s.p['best_rank']}",
    if (rank != null) 'Points': "${rank['points']}",
    'Racket hand': left ? 'Left-handed' : 'Right-handed',
    'Rating': "${r['rating']} / 100",
    live == null ? 'Opening energy' : 'Rally energy': '$energy%',
    if (mine) ...{
      'Speed': "+${s.stat('speed')}",
      'Power': "+${s.stat('power')}",
      'Accuracy': "+${s.stat('accuracy')}",
      'Stamina': '${s.stamina} / 100',
    },
    if (skill != null) ...{
      'Style': skill.name,
      'Speed': '${skill.speed.toStringAsFixed(2)} m/s',
      'Reaction': '${(skill.reaction * 1000).round()} ms',
      'Block delay': '${(skill.block * 1000).round()} ms',
      'Accuracy': '${(skill.accuracy * 100).round()}%',
    },
    if (h != null) 'Your record': "${h['w']} – ${h['l']}",
  };
  double angle = left ? .28 : -.28;
  return showDialog<void>(
    context: context,
    builder: (ctx) => _sameLanguage(
      context,
      Dialog(
        backgroundColor: navy,
        insetPadding: const EdgeInsets.all(10),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 765, maxHeight: 480),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    StatefulBuilder(
                      builder: (_, set) => GestureDetector(
                        onHorizontalDragUpdate: (d) =>
                            set(() => angle += d.delta.dx * .016),
                        child: CustomPaint(
                          painter: Studio(body, angle, false, mirrored: left),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      top: 12,
                      child: _caption(
                        s.woman ? 'WS   /   PROFILE' : 'MS   /   PROFILE',
                      ),
                    ),
                    const Positioned(
                      bottom: 8,
                      left: 10,
                      child: Icon(Icons.threesixty, color: _muted),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 7,
                child: Column(
                  children: [
                    ColoredBox(
                      color: _ice,
                      child: Row(
                        children: [
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "${_flag(r.str('nation'))}  ${r['alias'] ?? r['name']}",
                              style: const TextStyle(
                                color: navy,
                                fontWeight: FontWeight.w900,
                                fontSize: 20,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          CloseButton(color: navy),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(10),
                        children: [
                          if (skill != null) ...[
                            _caption('MATCH PLAN'),
                            _T(switch (skill.name) {
                              'Counter' =>
                                'Vary your smash direction and cover the block.',
                              'Rush' =>
                                'Serve deep and take away the early drive.',
                              'Striker' =>
                                'Keep lifts deep. Block the smash across court.',
                              'Sculptor' =>
                                'Avoid tight net exchanges. Push to both rear corners.',
                              'Deceiver' =>
                                'Wait for contact before committing to a side.',
                              'Retriever' =>
                                'Move them diagonally before attacking.',
                              'Anchor' =>
                                'Draw them forward with a short drop.',
                              _ => 'Change pace and probe the backhand corner.',
                            }),
                            const SizedBox(height: 8),
                          ],
                          for (final bar in [
                            ('Rating', r.numAt('rating'), _aqua),
                            (
                              live != null ? 'Rally energy' : 'Opening energy',
                              energy,
                              lime,
                            ),
                          ]) ...[
                            Row(
                              children: [
                                Expanded(child: _caption(bar.$1, bar.$3)),
                                Text('${bar.$2} / 100'),
                              ],
                            ),
                            LinearProgressIndicator(
                              value: bar.$2 / 100,
                              color: bar.$3,
                              backgroundColor: _panel,
                              minHeight: 5,
                            ),
                            const SizedBox(height: 8),
                          ],
                          for (final (i, e) in stats.entries.indexed)
                            if (e.key != 'Rating' &&
                                e.key != 'Rally energy' &&
                                e.key != 'Opening energy')
                              Container(
                                color: i.isEven ? _panel : navy,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _T(
                                        e.key,
                                        style: const TextStyle(color: _muted),
                                      ),
                                    ),
                                    Expanded(
                                      child: _T(
                                        e.value,
                                        textAlign: TextAlign.end,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

RowData _pairs(String stage, int n, List players, {int day = 0}) => {
  'stage': stage,
  'n': n,
  'day': day,
  'matches': [
    for (int i = 0; i < n; i += 2)
      {
        'a': players.elementAtOrNull(i),
        'b': players.elementAtOrNull(i + 1),
        'sets': [],
      },
  ],
};
String _roundTitle(RowData r) => switch (r['stage']) {
  'Group' => "Group • ${r['day']}/3",
  'Qualifier' => "Qualifier • ${r['n']}",
  'Bronze' => 'Bronze match',
  _ => switch (r['n']) {
    2 => 'Final',
    4 => 'Semi-final',
    8 => 'Quarter-final',
    _ => "Round of ${r['n']}",
  },
};

void _broadcast(
  BuildContext context,
  Season s,
  RowData e, {
  RowData? archive,
  RowData? saved,
}) {
  final active = archive == null && s.event?['id'] == e['id'];
  final b = archive ?? (active ? s.draw : <String, dynamic>{});
  final rounds = <RowData>[...?(b['rounds'] as List?)?.cast<RowData>()];
  final groups = b['groups'] as List? ?? [];
  final groupSize = e['format'] == 'KO'
      ? e.numAt('draw')
      : e.numAt('draw') ~/ 2;
  final current = rounds.length;
  // Preserve unstructured scores from saves created before per-round capture.
  final legacyCount = max(
    0,
    ((b['results'] as List?)?.length ?? 0) -
        current * (e['tier'] == 'Nations' ? 2 : 1),
  );
  if (b.isEmpty && e['format'] != 'KO') {
    for (int d = 1; d <= 3; d++) {
      rounds.add(_pairs('Group', e.numAt('draw'), [], day: d));
    }
  }
  if (active && b['stage'] == 'Group' && groups.isEmpty) {
    rounds.add(_pairs('Group', 2, [s.self, s.rival], day: b['groupGames'] + 1));
  }
  if ((active || e['state'] == 'withdrawn') && b['stage'] != 'Group') {
    rounds.add(
      _pairs(b['stage'], (b['field'] as List).length + 1, [
        s.self,
        ...b['field'],
      ]),
    );
  }
  if (groups.isNotEmpty) {
    for (int d = b['groupGames']; d < 3; d++) {
      final rest = [1, 2, 3]..remove(d + 1);
      rounds.add(
        _pairs('Group', groups.length * 4, [
          for (final g in groups) ...[
            g[0],
            g[d + 1],
            g[rest.first],
            g[rest.last],
          ],
        ], day: d + 1),
      );
    }
  }
  if (active && saved != null && current < rounds.length) {
    rounds[current]['matches'][0]['live'] = "${saved['a']} – ${saved['b']}";
  }
  final ko = rounds.where((r) => r['stage'] == 'Knockout').toList();
  for (
    int n = ko.isEmpty ? groupSize : ko.last.numAt('n') ~/ 2;
    n >= 2;
    n ~/= 2
  ) {
    final next = _pairs(
      'Knockout',
      n,
      ko.isEmpty && b['stage'] == 'Qualifier' ? [null, ...b['bench']] : [],
    );
    ko.add(next);
    rounds.add(next);
  }
  final qualifiers = rounds.where((r) => r['stage'] == 'Qualifier').toList();
  for (
    int n = qualifiers.isEmpty ? 0 : qualifiers.last.numAt('n') ~/ 2;
    n >= 2;
    n ~/= 2
  ) {
    qualifiers.add(_pairs('Qualifier', n, []));
  }
  int mode = b.isEmpty ? 1 : 0,
      selected = active ? min(current, rounds.length - 1) : 0;
  Widget person(RowData? p, {bool end = false, bool winner = false}) {
    if (p == null) {
      return const Center(
        child: Text('—', style: TextStyle(color: _muted)),
      );
    }
    final self = p['id'] == 'SELF';
    return Material(
      color: self
          ? lime
          : winner
          ? _aqua
          : _ice,
      child: InkWell(
        onTap: () => _profile(context, s, p),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7),
          child: Row(
            textDirection: end ? TextDirection.rtl : TextDirection.ltr,
            children: [
              Text(
                _flag(p.str('nation')),
                style: const TextStyle(fontSize: 19),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  p.str('alias'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: end ? TextAlign.end : TextAlign.start,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: navy,
                    fontSize: 13,
                  ),
                ),
              ),
              if (p['rank'] != null && !p.str('id').startsWith('guest-'))
                Text(
                  " #${p['rank']}",
                  style: const TextStyle(color: navy, fontSize: 10),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget game(RowData m, bool tree) {
    final sets = m['sets'] as List;
    final a = sets.where((v) => v[0] > v[1]).length, z = sets.length - a;
    if (tree) {
      return Column(
        children: [
          for (int i = 0; i < 2; i++)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: person(
                      m[i == 0 ? 'a' : 'b'],
                      winner: i == 0 ? a > z : z > a,
                    ),
                  ),
                  Container(
                    width: 26,
                    alignment: Alignment.center,
                    color: _panel,
                    child: Text(sets.isEmpty ? '–' : '${i == 0 ? a : z}'),
                  ),
                ],
              ),
            ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          SizedBox(
            height: 42,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: person(m['a'], winner: a > z)),
                Container(
                  width: 74,
                  color: _panel,
                  alignment: Alignment.center,
                  child: Text(
                    m['live'] ?? (sets.isEmpty ? 'VS' : '$a – $z'),
                    style: const TextStyle(
                      color: lime,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Expanded(child: person(m['b'], end: true, winner: z > a)),
              ],
            ),
          ),
          if (sets.isNotEmpty)
            Container(
              alignment: Alignment.center,
              color: const Color(0xff27415d),
              padding: const EdgeInsets.all(4),
              child: Text(sets.map((v) => v.join('–')).join('     ')),
            ),
        ],
      ),
    );
  }

  Widget tree(List<RowData> stages) {
    const w = 224.0, step = 258.0;
    final h = stages.first.numAt('n') * 42.0;
    return InteractiveViewer(
      key: ValueKey(mode),
      constrained: false,
      minScale: .2,
      maxScale: 1.8,
      child: SizedBox(
        width: step * stages.length,
        height: h + 38,
        child: Stack(
          children: [
            for (final (i, r) in stages.indexed) ...[
              Positioned(
                left: i * step,
                top: 4,
                child: _caption(_roundTitle(r)),
              ),
              for (final (j, m) in (r['matches'] as List).indexed) ...[
                Positioned(
                  left: i * step,
                  top: 34 + h * (2 * j + 1) / r.numAt('n') - 34,
                  width: w,
                  height: 68,
                  child: game(m, true),
                ),
                if (i + 1 < stages.length && j.isEven)
                  Positioned(
                    left: i * step + w,
                    top: 34 + h * (2 * j + 1) / r.numAt('n'),
                    width: 34,
                    height: h * 2 / r.numAt('n'),
                    child: const CustomPaint(painter: _LinkPainter()),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog.fullscreen(
      backgroundColor: navy,
      child: SafeArea(
        child: StatefulBuilder(
          builder: (_, update) {
            final r = rounds[selected];
            final last = ko.last['matches'][0];
            final results = last['sets'] as List;
            final champ = results.isEmpty
                ? null
                : last[results.where((v) => v[0] > v[1]).length >
                          results.length ~/ 2
                      ? 'a'
                      : 'b'];
            return CustomPaint(
              painter: const _Stadium(),
              child: Column(
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 12),
                      Expanded(child: _heading(e.str('name'), 20)),
                      if (champ != null)
                        Flexible(
                          child: TextButton.icon(
                            onPressed: () => _profile(ctx, s, champ),
                            icon: const Icon(Icons.emoji_events, color: lime),
                            label: Text(
                              champ['alias'],
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      const CloseButton(),
                    ],
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final (i, title) in [
                          'Order of play',
                          'Draw',
                          'Groups',
                          'Qualifier',
                        ].indexed)
                          if (i < 2 ||
                              i == 2 && groups.isNotEmpty ||
                              i == 3 && qualifiers.isNotEmpty)
                            _cta(
                              title,
                              () => update(() => mode = i),
                              primary: mode == i,
                            ),
                      ],
                    ),
                  ),
                  if (mode == 0)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (i, v) in rounds.indexed)
                            TextButton(
                              onPressed: () => update(() => selected = i),
                              child: _caption(
                                _roundTitle(v),
                                selected == i ? lime : _muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (mode == 0 && e['tier'] == 'Nations')
                    _caption('TEAM SCORE'),
                  if (b.isEmpty)
                    _T(
                      e['format'] == 'KO'
                          ? 'Draw opens after entry'
                          : 'Group stage before knockout • Draw opens after entry',
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: switch (mode) {
                        1 => tree(ko),
                        3 => tree(qualifiers),
                        2 => ListView(
                          children: [
                            for (final (i, g) in groups.indexed) ...[
                              _caption(
                                'Group ${String.fromCharCode(65 + i)}   /   W   •   SET Δ   •   PTS Δ',
                              ),
                              for (final p in (Season.standings(g)))
                                SizedBox(
                                  height: 40,
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(child: person(p)),
                                      SizedBox(
                                        width: 140,
                                        child: Center(
                                          child: Text(
                                            "${p['wins']}      ${p['diff']}      ${p['points']}",
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 10),
                            ],
                          ],
                        ),
                        _ => ListView(
                          key: ValueKey(selected),
                          children: [
                            if (legacyCount > 0 && selected == 0)
                              for (final line in [
                                ...(b['results'] as List).take(legacyCount),
                                ...?b['history'],
                              ])
                                _T('$line'),
                            for (final (j, m)
                                in (r['matches'] as List).indexed) ...[
                              if (r['stage'] == 'Group' && j.isEven)
                                _caption(
                                  'Group ${String.fromCharCode(65 + j ~/ 2)}',
                                ),
                              game(m, false),
                            ],
                          ],
                        ),
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _LinkPainter extends CustomPainter {
  const _LinkPainter();
  @override
  void paint(Canvas c, Size s) {
    final x = s.width / 2, y = s.height / 2;
    c.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(x, 0)
        ..lineTo(x, s.height)
        ..lineTo(0, s.height)
        ..moveTo(x, y)
        ..lineTo(s.width, y),
      Paint()
        ..color = _aqua
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_LinkPainter old) => false;
}
