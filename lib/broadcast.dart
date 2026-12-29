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
    outfit: mine
        ? _outfit(s)
        : _plainKit(
            r.str('nation'),
            name: '${r['alias'] ?? r['name'] ?? ''}',
            against: _outfit(s)['Kit'],
          ),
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
    if (rank != null) 'Points': parted(rank.numAt('points')),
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
  final tone = _Tone.of(mine ? _mineSide : _rivalSide);
  return showDialog<void>(
    context: context,
    builder: (ctx) => _sameLanguage(
      context,
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 440),
          child: _GameCase(
            tone: tone,
            width: min(765, MediaQuery.sizeOf(context).width - 20),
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
                        left: 0,
                        top: 22,
                        child: _CaseTag(
                          tone,
                          s.woman ? 'WS   /   PROFILE' : 'MS   /   PROFILE',
                        ),
                      ),
                      const Positioned(
                        bottom: 16,
                        left: 18,
                        child: Icon(Icons.threesixty, color: _muted),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 7,
                  child: Column(
                    children: [
                      Padding(
                        // The close button rides on the frame at the right.
                        padding: const EdgeInsets.fromLTRB(12, 20, 96, 6),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              "${_flag(r.str('nation'))}  ${(r['alias'] ?? r['name']).toString().toUpperCase()}",
                              maxLines: 1,
                              style: _sport(25),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(12, 4, 24, 6),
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
                                  _ =>
                                    'Change pace and probe the backhand corner.',
                                }),
                                const SizedBox(height: 8),
                              ],
                              for (final bar in [
                                ('Rating', r.numAt('rating'), _aqua),
                                (
                                  live != null
                                      ? 'Rally energy'
                                      : 'Opening energy',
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
                                ClipPath(
                                  clipper: const ShapeBorderClipper(
                                    shape: _Lean(),
                                  ),
                                  child: LinearProgressIndicator(
                                    value: bar.$2 / 100,
                                    color: bar.$3,
                                    backgroundColor: white.withAlpha(28),
                                    minHeight: 8,
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              for (final (i, e) in stats.entries.indexed)
                                if (e.key != 'Rating' &&
                                    e.key != 'Rally energy' &&
                                    e.key != 'Opening energy')
                                  Container(
                                    color: i.isEven
                                        ? white.withAlpha(14)
                                        : Colors.transparent,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _T(
                                            e.key,
                                            style: const TextStyle(
                                              color: _muted,
                                            ),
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
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
  // One player's line in a match card: flag, name, rank and set points.
  Widget line(RowData? p, List sets, int side, bool won) {
    if (p == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 10),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text('—', style: TextStyle(color: _muted)),
        ),
      );
    }
    final self = p['id'] == 'SELF';
    final done = sets.isNotEmpty;
    final color = self
        ? lime
        : done && !won
        ? _muted
        : white;
    return InkWell(
      onTap: () => _profile(context, s, p),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            Text(_flag(p.str('nation')), style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                p.str('alias'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: won || self ? FontWeight.w900 : FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            if (p['rank'] != null && !p.str('id').startsWith('guest-'))
              Padding(
                padding: const EdgeInsets.only(left: 4, right: 6),
                child: Text(
                  '#${p['rank']}',
                  style: const TextStyle(fontSize: 9.5, color: _muted),
                ),
              ),
            if (won)
              const Icon(Icons.play_arrow_rounded, size: 12, color: lime),
            for (final v in sets)
              SizedBox(
                width: 20,
                child: Text(
                  '${v[side]}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: v[side] > v[1 - side]
                        ? FontWeight.w900
                        : FontWeight.w500,
                    color: v[side] > v[1 - side] ? white : _muted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  const cardWidth = 236.0, cardHeight = 76.0;
  // A match as a small card: a label strip, then the two players.
  Widget card(RowData m, String label, [double width = cardWidth]) {
    final sets = m['sets'] as List;
    final a = sets.where((v) => v[0] > v[1]).length, z = sets.length - a;
    final mine =
        (m['a'] as RowData?)?['id'] == 'SELF' ||
        (m['b'] as RowData?)?['id'] == 'SELF';
    final live = m['live'] as String?;
    final edge = mine
        ? lime
        : live != null
        ? _aqua
        : const Color(0xff2c5679);
    return Container(
      width: width,
      height: cardHeight,
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(const Color(0xff16304d), edge, mine ? .12 : 0)!,
            const Color(0xff0b1a2e),
          ],
        ),
        shape: _chip.copyWith(
          side: BorderSide(color: edge.withAlpha(mine ? 210 : 150)),
        ),
        shadows: [
          if (mine) BoxShadow(color: lime.withAlpha(50), blurRadius: 12),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 20,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            color: edge.withAlpha(mine ? 46 : 26),
            child: Row(
              children: [
                Expanded(
                  child: _T(
                    label.toUpperCase(),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      color: mine ? lime : _muted,
                    ),
                  ),
                ),
                if (live != null) ...[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xffff5468),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    live,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: _aqua,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(child: line(m['a'], sets, 0, sets.isNotEmpty && a > z)),
          Container(height: 1, color: const Color(0x1a8fc8ff)),
          Expanded(child: line(m['b'], sets, 1, sets.isNotEmpty && z > a)),
        ],
      ),
    );
  }

  Widget tree(List<RowData> stages) {
    const link = 44.0, pad = 6.0, side = 16.0;
    final h = stages.first.numAt('n') / 2 * (cardHeight + 12);
    // The draw fills the screen: scaled to its height, the cards widened
    // to its width. A long draw still pans sideways.
    return LayoutBuilder(
      builder: (_, c) {
        final k = min(1.35, (c.maxHeight - 2 * pad) / h);
        final w =
            (((c.maxWidth - 2 * side) / k - link * (stages.length - 1)) /
                    stages.length)
                .clamp(cardWidth, 360.0);
        final width = w * stages.length + link * (stages.length - 1);
        final dx = max(side, (c.maxWidth - width * k) / 2);
        return InteractiveViewer(
          key: ValueKey(mode),
          constrained: false,
          minScale: k,
          maxScale: 2,
          transformationController: TransformationController(
            Matrix4.translationValues(dx, pad, 0)..scaleByDouble(k, k, 1, 1),
          ),
          child: SizedBox(
            width: width,
            height: h,
            child: Stack(
              children: [
                for (final (i, r) in stages.indexed)
                  for (final (j, m) in (r['matches'] as List).indexed) ...[
                    Positioned(
                      left: i * (w + link),
                      top: h * (2 * j + 1) / r.numAt('n') - cardHeight / 2,
                      width: w,
                      height: cardHeight,
                      // With no column headings, each card names its round.
                      child: card(
                        m,
                        r.numAt('n') == 2
                            ? _roundTitle(r)
                            : '${_roundTitle(r)} · ${j + 1}',
                        w,
                      ),
                    ),
                    if (i + 1 < stages.length && j.isEven)
                      Positioned(
                        left: i * (w + link) + w,
                        top: h * (2 * j + 1) / r.numAt('n'),
                        width: link,
                        height: h * 2 / r.numAt('n'),
                        child: const CustomPaint(painter: _LinkPainter()),
                      ),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }

  // Cards fill even columns, as many rows as fit; more columns scroll
  // sideways. Few columns stretch their cards to use the width.
  Widget columns(List<Widget Function(double)> cards) => LayoutBuilder(
    builder: (_, c) {
      const gap = 8.0, runGap = 12.0, pad = 14.0;
      final fit = max(
        1,
        ((c.maxHeight - 12 + gap) / (cardHeight + gap)).floor(),
      );
      final cols = max(1, (cards.length / fit).ceil());
      final rows = max(1, (cards.length / cols).ceil());
      final width = ((c.maxWidth - 2 * pad - runGap * (cols - 1)) / cols).clamp(
        cardWidth,
        330.0,
      );
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(pad, 4, pad, 8),
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: c.maxWidth - 2 * pad),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: runGap,
            children: [
              for (var col = 0; col < cols; col++)
                Column(
                  spacing: gap,
                  children: [
                    for (
                      var i = col * rows;
                      i < min(cards.length, (col + 1) * rows);
                      i++
                    )
                      cards[i](width),
                  ],
                ),
            ],
          ),
        ),
      );
    },
  );

  // One group: its standings in a card.
  Widget group(int i, List g) => Container(
    width: 260,
    margin: const EdgeInsets.only(right: 12),
    clipBehavior: Clip.antiAlias,
    decoration: ShapeDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xff16304d), Color(0xff0b1a2e)],
      ),
      shape: _chip.copyWith(side: const BorderSide(color: Color(0xff2c5679))),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 24,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          color: const Color(0x1a2c5679),
          child: Row(
            children: [
              Expanded(
                child: _T(
                  'Group ${String.fromCharCode(65 + i)}'.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    color: lime,
                  ),
                ),
              ),
              for (final h in ['W', 'Set Δ', 'Pts Δ'])
                SizedBox(
                  width: 38,
                  child: Text(
                    h,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 9, color: _muted),
                  ),
                ),
            ],
          ),
        ),
        for (final (k, p) in Season.standings(g).indexed)
          SizedBox(
            height: 34,
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: Text(
                    '${k + 1}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: k < 2 ? lime : _muted,
                    ),
                  ),
                ),
                Expanded(child: line(p, const [], 0, false)),
                for (final v in [p['wins'], p['diff'], p['points']])
                  SizedBox(
                    width: 38,
                    child: Text(
                      '$v',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    ),
  );

  // A tab of the page: an icon and a word, lit when chosen.
  Widget tab(String title, IconData icon, bool on, VoidCallback onTap) =>
      Padding(
        padding: const EdgeInsets.only(left: 6),
        child: Material(
          color: on ? lime : const Color(0x33173553),
          shape: _chip.copyWith(
            side: BorderSide(color: on ? lime : const Color(0x554ea8df)),
          ),
          child: InkWell(
            customBorder: _chip,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 14, color: on ? navy : _aqua),
                  const SizedBox(width: 6),
                  _T(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      color: on ? navy : _ice,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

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
            final matches = (r['matches'] as List).cast<RowData>();
            return Material(
              type: MaterialType.transparency,
              child: CustomPaint(
                painter: const _Stadium(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top bar: the event, its champion, the tabs and close.
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xfa081324), Color(0xf00b1a2e)],
                        ),
                        border: Border(
                          bottom: BorderSide(color: Color(0x334ea8df)),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _caption(_tierLabel(e.str('tier')), _aqua),
                                _T(
                                  e.str('name'),
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (champ != null)
                            Flexible(
                              child: TextButton.icon(
                                onPressed: () => _profile(ctx, s, champ),
                                icon: const Icon(
                                  Icons.emoji_events,
                                  color: _gold,
                                  size: 18,
                                ),
                                label: Text(
                                  champ['alias'],
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _gold,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          for (final (i, title, icon) in [
                            (0, 'Order of play', Icons.view_week_rounded),
                            (1, 'Draw', Icons.account_tree_rounded),
                            (2, 'Groups', Icons.grid_view_rounded),
                            (3, 'Qualifier', Icons.filter_alt_rounded),
                          ])
                            if (i < 2 ||
                                i == 2 && groups.isNotEmpty ||
                                i == 3 && qualifiers.isNotEmpty)
                              tab(
                                title,
                                icon,
                                mode == i,
                                () => update(() => mode = i),
                              ),
                          const SizedBox(width: 4),
                          _CaseClose(_Tone.info),
                        ],
                      ),
                    ),
                    // The rounds, as a strip of steps.
                    if (mode == 0)
                      SizedBox(
                        height: 32,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            for (final (i, v) in rounds.indexed)
                              InkWell(
                                onTap: () => update(() => selected = i),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: selected == i
                                            ? lime
                                            : const Color(0x224ea8df),
                                        width: selected == i ? 2.5 : 1,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      if (active && i == current) ...[
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: const BoxDecoration(
                                            color: lime,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                      ],
                                      _T(
                                        _roundTitle(v),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                          fontStyle: FontStyle.italic,
                                          color: selected == i
                                              ? lime
                                              : i < current
                                              ? _muted
                                              : _ice,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    if (mode == 0 && e['tier'] == 'Nations')
                      Center(child: _caption('TEAM SCORE')),
                    if (b.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Center(
                          child: _T(
                            e['format'] == 'KO'
                                ? 'Draw opens after entry'
                                : 'Group stage before knockout • Draw opens after entry',
                            style: const TextStyle(fontSize: 11, color: _muted),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: switch (mode) {
                        1 => tree(ko),
                        3 => tree(qualifiers),
                        2 => SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final (i, g) in groups.indexed) group(i, g),
                            ],
                          ),
                        ),
                        _ => KeyedSubtree(
                          key: ValueKey(selected),
                          child: columns([
                            if (legacyCount > 0 && selected == 0)
                              for (final line in [
                                ...(b['results'] as List).take(legacyCount),
                                ...?b['history'],
                              ])
                                (w) => SizedBox(
                                  width: w,
                                  child: _T(
                                    '$line',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                            for (final (j, m) in matches.indexed)
                              (w) => card(
                                m,
                                r['stage'] == 'Group'
                                    ? 'Group ${String.fromCharCode(65 + j ~/ 2)}'
                                    : 'Match ${j + 1}',
                                w,
                              ),
                          ]),
                        ),
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

/// Small cut corners for the cards and tabs of the draw page.
const _chip = BeveledRectangleBorder(
  borderRadius: BorderRadius.only(
    topLeft: Radius.circular(8),
    bottomRight: Radius.circular(8),
  ),
);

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
