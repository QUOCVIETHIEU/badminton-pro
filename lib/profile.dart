part of 'main.dart';

/// Another player this one is connected with online.
typedef _Friend = ({
  String name,
  String nation,
  int rank,
  bool online,
  int won,
  int lost,
});

/// The page of a rival, a deep violet beside the blue of the player's own.
const _rivalPage = Color(0xff6d3fd0);

/// Nobody yet: friends come with online play.
const _friends = <_Friend>[];

/// Shows the player [source] of the season [s]: the player's own page with
/// the gear and the friends, or what is known of a rival. During a match,
/// [live], only the facts.
Future<void> _profile(
  BuildContext context,
  Season s,
  RowData source, {
  Match? live,
  _CareerMenuState? menu,
}) {
  final id = source['athlete'] ?? source['id'];
  final owner = id == 'SELF' && live == null
      ? menu ?? context.findAncestorStateOfType<_CareerMenuState>()
      : null;
  return _showCase<void>(
    context,
    (ctx) => _fitCase(
      ctx,
      _ProfileCase.height,
      _ProfileCase(s, source, live: live, menu: owner),
    ),
  );
}

class _ProfileCase extends StatefulWidget {
  const _ProfileCase(this.season, this.source, {this.live, this.menu});
  final Season season;
  final RowData source;
  final Match? live;

  /// Where the gear is changed; null when it cannot be.
  final _CareerMenuState? menu;

  static const height = 372.0;

  @override
  State<_ProfileCase> createState() => _ProfileCaseState();
}

class _ProfileCaseState extends State<_ProfileCase> {
  static const _tabs = [
    (Icons.badge_rounded, 'General info'),
    (Icons.backpack_rounded, 'Owned gear'),
    (Icons.timer_outlined, 'Match times'),
    (Icons.group_rounded, 'Friends'),
  ];
  int tab = 0;
  String slot = 'Racket';

  /// What was worn when the shelf was opened stands first on it, and stays
  /// there while the player tries on the rest.
  late Set<Object?> first = _worn(slot);

  Set<Object?> _worn(String slot) => {
    for (final i in _owned(slot))
      if (i['equipped'] != null ||
          slot == 'Accessory' && _kindOf(i).slot != null && s.wears(i))
        i['id'],
  };

  Season get s => widget.menu?.current ?? widget.season;
  late final Object? id = widget.source['athlete'] ?? widget.source['id'];
  late final bool mine = id == 'SELF';
  late final RowData? rank = widget.season.table
      .where((r) => r['athlete'] == id)
      .firstOrNull;
  late final bool active =
      widget.season.event != null && widget.season.rival['id'] == id;
  late final RowData r = {
    ...?rank,
    ...widget.source,
    if (active) ...widget.season.rival,
    if (mine) ...widget.season.self,
  };
  late final bool left = r['hand'] == 'L';
  late final int seed = mine ? s.lookId : r['face_seed'] as int? ?? 0;
  late double angle = left ? .28 : -.28;
  late final Body _own = pose(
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
  late final Future<(List<RowData>, int)>? record = mine
      ? (widget.season.archives(), widget.season.earned()).wait
      : null;

  late final Future<List<RowData>> times = widget.season.matchTimes();

  @override
  Widget build(BuildContext context) => widget.menu == null
      ? _page(context)
      : ListenableBuilder(
          listenable: widget.menu!.changes,
          builder: (context, _) => _page(context),
        );

  Widget _page(BuildContext context) {
    final tone = _Tone.of(mine ? _mineSide : _rivalPage);
    return _GameCase(
      tone: tone,
      width: double.infinity,
      height: _ProfileCase.height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 292, child: _athlete(tone)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 24, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _name(context, tone),
                  const SizedBox(height: 10),
                  if (widget.menu != null) ...[
                    _ProfileTabs(
                      tone: tone,
                      tabs: _tabs,
                      lit: tab,
                      onPick: (i) => setState(() => tab = i),
                    ),
                    const SizedBox(height: 11),
                  ],
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: KeyedSubtree(
                        key: ValueKey(tab),
                        child: switch (tab) {
                          1 => _gear(tone),
                          2 => _times(tone),
                          3 => _FriendList(_friends, tone),
                          _ => _facts(tone),
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The player, close for the portrait and whole while changing clothes.
  Widget _athlete(_Tone tone) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onHorizontalDragUpdate: (d) => setState(() => angle += d.delta.dx * .016),
    child: Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _HeroLight(tone.fill.$1)),
        ClipRect(
          child: AnimatedScale(
            scale: tab == 1 ? 1 : 1.42,
            alignment: const Alignment(-.3, -.86),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeInOutCubic,
            child: Padding(
              padding: const EdgeInsets.only(right: 30),
              child: CustomPaint(
                painter: Studio(
                  widget.menu?.model ?? _own,
                  angle,
                  false,
                  mirrored: left,
                  stage: true,
                  podium: false,
                ),
              ),
            ),
          ),
        ),
        const Positioned(
          bottom: 18,
          left: 18,
          child: Icon(Icons.threesixty, color: _ice, size: 20),
        ),
      ],
    ),
  );

  Widget _name(BuildContext context, _Tone tone) => Padding(
    // The close button rides on the frame at the right.
    padding: const EdgeInsets.only(right: 76),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 36,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${r['alias'] ?? r['name']}'.toUpperCase(),
              maxLines: 1,
              style: _sport(31).copyWith(height: 1.1),
            ),
          ),
        ),
        const SizedBox(height: 3),
        Row(
          spacing: 7,
          children: [
            Text(_flag(r.str('nation')), style: const TextStyle(fontSize: 14)),
            Text(
              _country(
                r.str('nation'),
                english: _English.of(context),
              ).toUpperCase(),
              maxLines: 1,
              style: _sport(12.5),
            ),
            _Blade(tone.light),
            _T(
              s.woman ? "WOMEN'S SINGLES" : "MEN'S SINGLES",
              maxLines: 1,
              style: _sport(12.5, tone.light),
            ),
          ],
        ),
      ],
    ),
  );

  // General info ------------------------------------------------------------

  Widget _facts(_Tone tone) {
    final live = widget.live, h = s.h2h[id];
    final age = '${(mine ? 17 : 18 + seed % 15) + s.year - 1}';
    final won = s.h2h.values.fold(0, (n, h) => n + h.numAt('w').toInt());
    final lost = s.h2h.values.fold(0, (n, h) => n + h.numAt('l').toInt());
    final skill = mine
        ? null
        : _CareerMatch.scout(
            s,
            r,
            active ? s.gameNo : 0,
            active && s.draw['prep'] == 'video',
          );
    double best(String key) =>
        s.items.fold(1, (m, i) => max(m, i.numAt(key).toDouble()));
    // Against the strongest rival there is.
    final top = difficulties.last;
    final bars = <(String, String, double, Color)>[
      if (live != null)
        () {
          final e = (mine ? live.me : live.cpu).rallyEnergy;
          return ('Rally energy', '${e.round()}%', e / 100, lime);
        }(),
      ('Rating', '${r['rating']}', r.numAt('rating') / 100, tone.light),
      if (skill == null) ...[
        for (final key in ['power', 'accuracy', 'speed'])
          (
            '${key[0].toUpperCase()}${key.substring(1)}',
            '+${s.stat(key)}',
            s.stat(key) / best(key),
            white,
          ),
        ('Stamina', '${s.stamina}', s.stamina / 100, lime),
      ] else ...[
        (
          'Speed',
          '${skill.speed.toStringAsFixed(1)} m/s',
          skill.speed / top.speed,
          white,
        ),
        (
          'Reaction',
          '${(skill.reaction * 1000).round()} ms',
          top.reaction / skill.reaction,
          white,
        ),
        (
          'Accuracy',
          '${(skill.accuracy * 100).round()}%',
          skill.accuracy.clamp(0, 1).toDouble(),
          white,
        ),
      ],
    ];
    return FutureBuilder(
      future: record,
      builder: (_, snap) {
        final (results, prize) = snap.data ?? (const <RowData>[], 0);
        final titles = results.where((e) => e['result'] == 'WIN').length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 74, child: _ranking(tone)),
            const SizedBox(height: 9),
            _strip(tone, [
              ('Age', age),
              if (r['height_cm'] != null) ('Height', '${r['height_cm']} cm'),
              ('Racket hand', left ? 'Left' : 'Right'),
              if (mine) ...[
                ('Won – lost', '$won – $lost'),
                ('Titles', '$titles'),
                ('Prize money', usd(prize)),
              ] else if (h != null)
                ('Your record', "${h['w']} – ${h['l']}"),
            ]),
            const SizedBox(height: 9),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 24,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final (label, value, share, color) in bars)
                          _ability(label, value, share, color),
                      ],
                    ),
                  ),
                  Expanded(
                    child: skill != null
                        ? _plan(tone, skill.name)
                        : _recent(tone, results, snap.hasData),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// The place in the world, as large as on the television boards.
  Widget _ranking(_Tone tone) {
    final (top, foot, ink) = tone.fill;
    Widget side(String label, String value) => Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _T(
          label.toUpperCase(),
          maxLines: 1,
          style: _sport(10, ink.withAlpha(190)),
        ),
        Text(value, maxLines: 1, style: _sport(22, ink)),
      ],
    );
    return CustomPaint(
      painter: _RankPlate(top, foot, tone.light),
      child: Padding(
        padding: const EdgeInsets.only(left: 32, right: 40),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _T(
                    'World rank'.toUpperCase(),
                    maxLines: 1,
                    style: _sport(10, ink.withAlpha(190)),
                  ),
                  SizedBox(
                    height: 46,
                    child: _fit(
                      Text(
                        rank == null ? '—' : '#${rank!['rank']}',
                        style: _sport(48, ink).copyWith(height: 1),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (rank != null) side('Points', parted(rank!.numAt('points'))),
            if (mine) ...[
              const SizedBox(width: 20),
              side('Career best', "#${s.p['best_rank']}"),
            ],
          ],
        ),
      ),
    );
  }

  /// A row of figures parted by blades.
  Widget _strip(_Tone tone, List<(String, String)> facts) => Row(
    children: [
      for (final (i, (label, value)) in facts.indexed) ...[
        if (i > 0)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9),
            child: _Blade(tone.light.withAlpha(150)),
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _fit(_T(label, maxLines: 1, style: _sport(10, _muted))),
              SizedBox(
                height: 21,
                child: _fit(_T(value, maxLines: 1, style: _sport(17))),
              ),
            ],
          ),
        ),
      ],
    ],
  );

  Widget _ability(String label, String value, double share, Color color) => Row(
    children: [
      SizedBox(
        width: 84,
        child: _fit(_T(label, maxLines: 1, style: _sport(11.5, _ice))),
      ),
      Expanded(
        child: CustomPaint(
          size: const Size.fromHeight(8),
          painter: _ShareBar(share.clamp(0, 1).toDouble(), color),
        ),
      ),
      SizedBox(
        width: 50,
        child: Text(
          value,
          maxLines: 1,
          textAlign: TextAlign.right,
          style: _sport(value.length > 5 ? 11.5 : 14),
        ),
      ),
    ],
  );

  Widget _recent(_Tone tone, List<RowData> results, bool loaded) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _T('Latest results', style: _sport(11.5, tone.light)),
      const SizedBox(height: 4),
      if (loaded && results.isEmpty)
        const Expanded(
          child: Align(
            alignment: Alignment(-1, -.5),
            child: _T(
              'No tournament played yet',
              style: TextStyle(color: _muted, fontSize: 12.5),
            ),
          ),
        ),
      for (final e in results.take(4))
        Expanded(
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: _T(
                  e.str('name'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _ice,
                  ),
                ),
              ),
              _T(
                switch (e['result']) {
                  final String p when p.startsWith('R') =>
                    'Round of ${p.substring(1)}',
                  final p => _place(p as String? ?? 'WD'),
                },
                maxLines: 1,
                style: _sport(12, switch (e['result']) {
                  'WIN' => _gold,
                  'F' || 'SF' || 'BRONZE' => white,
                  _ => _muted,
                }),
              ),
            ],
          ),
        ),
      // The rows keep their height, however few there are.
      if (results.isNotEmpty && results.length < 4)
        Spacer(flex: 4 - results.length),
    ],
  );

  Widget _plan(_Tone tone, String style) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _T('Style', style: _sport(11.5, tone.light)),
      _T(style, maxLines: 1, style: _sport(17)),
      const SizedBox(height: 8),
      _T('Match plan', style: _sport(11.5, tone.light)),
      const SizedBox(height: 2),
      Flexible(
        child: _T(switch (style) {
          'Counter' => 'Vary your smash direction and cover the block.',
          'Rush' => 'Serve deep and take away the early drive.',
          'Striker' => 'Keep lifts deep. Block the smash across court.',
          'Sculptor' => 'Avoid tight net exchanges. Push to both rear corners.',
          'Deceiver' => 'Wait for contact before committing to a side.',
          'Retriever' => 'Move them diagonally before attacking.',
          'Anchor' => 'Draw them forward with a short drop.',
          _ => 'Change pace and probe the backhand corner.',
        }, style: const TextStyle(fontSize: 12.5, height: 1.3, color: _ice)),
      ),
    ],
  );

  // Match times --------------------------------------------------------------

  /// How long matches take: on average, at the ends, and the latest ones.
  Widget _times(_Tone tone) => FutureBuilder(
    future: times,
    builder: (_, snap) {
      final all = snap.data;
      if (all == null) return const SizedBox();
      if (all.isEmpty) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Icon(Icons.timer_outlined, size: 34, color: tone.light),
              _T('No match timed yet', style: _sport(17)),
              const _T(
                'The clock starts with the first serve of your next match.',
                style: TextStyle(color: _muted, fontSize: 12.5),
              ),
            ],
          ),
        );
      }
      int length(RowData m) =>
          (m['sets'] as List).fold(0, (sum, t) => sum + (t as int));
      String mean(Iterable<int> of) => of.isEmpty
          ? '–'
          : clockOf((of.fold(0, (sum, t) => sum + t) / of.length).round());
      final lengths = all.map(length).toList();
      final longest = lengths.reduce(max);
      final (top, foot, ink) = tone.fill;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 74,
            child: CustomPaint(
              painter: _RankPlate(top, foot, tone.light),
              child: Padding(
                padding: const EdgeInsets.only(left: 32, right: 40),
                child: Row(
                  spacing: 20,
                  children: [
                    Expanded(
                      child: _plateFigure(
                        'Average match',
                        mean(lengths),
                        ink,
                        large: true,
                      ),
                    ),
                    _plateFigure(
                      'Average set',
                      mean(all.expand((m) => (m['sets'] as List).cast<int>())),
                      ink,
                    ),
                    _plateFigure('Matches', parted(all.length), ink),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 9),
          _strip(tone, [
            ('Longest', clockOf(longest)),
            ('Shortest', clockOf(lengths.reduce(min))),
            (
              'Tournaments',
              mean(all.where((m) => m['quick'] != true).map(length)),
            ),
            (
              'Quick Match',
              mean(all.where((m) => m['quick'] == true).map(length)),
            ),
            ('Time on court', clockOf(lengths.fold(0, (sum, t) => sum + t))),
          ]),
          const SizedBox(height: 9),
          _T('Latest matches', style: _sport(11.5, tone.light)),
          const SizedBox(height: 2),
          for (final m in all.take(4))
            Expanded(child: _timeRow(tone, m, length(m), longest)),
          if (all.length < 4) Spacer(flex: 4 - all.length),
        ],
      );
    },
  );

  Widget _timeRow(_Tone tone, RowData m, int seconds, int longest) => Row(
    spacing: 10,
    children: [
      SizedBox(
        width: 34,
        child: _fit(
          _T(
            m['won'] == true ? 'Match won' : 'Match lost',
            maxLines: 1,
            style: _sport(12, m['won'] == true ? lime : _muted),
          ),
        ),
      ),
      Expanded(
        flex: 5,
        child: Text(
          [
            _tr(m.str('title')),
            if (m['rival'] case final String r when r.isNotEmpty) r,
          ].join('  ·  '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _ice,
          ),
        ),
      ),
      // Room for three sets, so the bars below each other start in line.
      SizedBox(
        width: 120,
        child: Text(
          (m['scores'] as List).map((s) => '${s[0]}–${s[1]}').join('   '),
          maxLines: 1,
          style: _sport(11.5, _muted),
        ),
      ),
      Expanded(
        flex: 2,
        child: CustomPaint(
          size: const Size.fromHeight(8),
          painter: _ShareBar(seconds / max(1, longest), tone.light),
        ),
      ),
      SizedBox(
        width: 46,
        child: Text(
          clockOf(seconds),
          maxLines: 1,
          textAlign: TextAlign.right,
          style: _sport(13.5),
        ),
      ),
    ],
  );

  /// A figure on the broad plate under its name.
  Widget _plateFigure(
    String label,
    String value,
    Color ink, {
    bool large = false,
  }) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _T(
        label.toUpperCase(),
        maxLines: 1,
        style: _sport(10, ink.withAlpha(190)),
      ),
      if (large)
        SizedBox(
          height: 46,
          child: _fit(Text(value, style: _sport(48, ink).copyWith(height: 1))),
        )
      else
        Text(value, maxLines: 1, style: _sport(22, ink)),
    ],
  );

  // Owned gear ---------------------------------------------------------------

  List<RowData> _owned(String slot) => [
    for (final i in s.items)
      if (i['category'] == slot && i.numAt('owned') > 0) i,
  ];

  Widget _gear(_Tone tone) {
    final menu = widget.menu!;
    final own = _owned(slot);
    final items = [
      ...own.where((i) => first.contains(i['id'])),
      ...own.where((i) => !first.contains(i['id'])),
    ];
    final national = slot == 'Kit' && s.chapter >= Season.teamChapter;
    final (top, foot, _) = tone.fill;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              for (final key in _gearIcons.keys)
                _FilterTab(
                  label: key,
                  count: _owned(key).length,
                  on: key == slot,
                  onPressed: () => setState(() {
                    slot = key;
                    first = _worn(key);
                  }),
                  colors: (tone.light, top, foot),
                ),
            ],
          ),
        ),
        const SizedBox(height: 9),
        Expanded(
          child: items.isEmpty && !national
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 12,
                    children: [
                      _T('You own nothing of this kind yet', style: _sport(15)),
                      SizedBox(
                        height: 38,
                        width: 190,
                        child: _QuietButton('Open store', () {
                          Navigator.pop(context);
                          menu.go(3, gear: slot);
                        }, icon: Icons.shopping_bag_outlined),
                      ),
                    ],
                  ),
                )
              : _ShopRail(
                  key: ValueKey(slot),
                  count: items.length + (national ? 1 : 0),
                  stock: (_, _) {},
                  card: (i) => national && i == 0
                      ? _nationalTile(menu)
                      : _tile(menu, items[i - (national ? 1 : 0)]),
                ),
        ),
      ],
    );
  }

  Widget _tile(_CareerMenuState menu, RowData item) {
    final kind = item['category'];
    final extra = kind == 'Accessory', drink = kind == 'Drink';
    final covered = kind == 'Kit' && s.teamKit;
    final worn = extra
        ? _kindOf(item).slot != null && s.wears(item)
        : item['equipped'] != null && !covered;
    final wearable = !drink && (!extra || _kindOf(item).slot != null);
    // The national shirt cannot be taken off in the middle of an event.
    final fixed = covered && item['equipped'] != null && s.event != null;
    return _GearTile(
      key: ValueKey(item['id']),
      finish: _outfit(s, preview: item)['$kind']!,
      slot: '$kind',
      tier: _classOf(item),
      name: _gearName(item),
      stat: extra
          ? _kindOf(item).made
          : _itemStats(item).replaceAll('   ', '\n'),
      state: drink
          ? '×${item['owned']}'
          : !wearable
          ? 'In your bag'
          : worn
          ? 'Equipped'
          : fixed
          ? 'Stamina counts'
          : 'Equip',
      worn: worn,
      onLook: () => menu._tryItem(s, item),
      onTap: !wearable || worn && !extra || fixed
          ? null
          : () => _wear(menu, item),
    );
  }

  Future<void> _wear(_CareerMenuState menu, RowData item) async {
    if (menu.busy) return;
    if (item['category'] == 'Kit' && s.teamKit && s.event == null) {
      await menu.change(() => s.chooseTeamKit(false));
      final now = s.items.firstWhere((i) => i['id'] == item['id']);
      if (now['equipped'] != null) return;
      return menu._acquire(s, now);
    }
    await menu._acquire(s, item);
  }

  Widget _nationalTile(_CareerMenuState menu) => _GearTile(
    finish: _nationalKit(s),
    slot: 'Kit',
    tier: 7,
    name: _tr('National shirt'),
    stat: 'Style only',
    state: s.teamKit
        ? 'Equipped'
        : s.event != null
        ? 'After the event'
        : 'Equip',
    worn: s.teamKit,
    onTap: s.teamKit || s.event != null || menu.busy
        ? null
        : () => menu.change(() => s.chooseTeamKit(true)),
  );
}

/// One thing the player owns. A touch puts it on; the corner shows it close.
class _GearTile extends StatelessWidget {
  const _GearTile({
    super.key,
    required this.finish,
    required this.slot,
    required this.tier,
    required this.name,
    required this.stat,
    required this.state,
    required this.worn,
    required this.onTap,
    this.onLook,
  });
  final Finish finish;
  final String slot, name, stat, state;
  final int tier;
  final bool worn;
  final VoidCallback? onTap, onLook;

  @override
  Widget build(BuildContext context) {
    final metal = _classMetal(tier);
    return Material(
      color: const Color(0xff070d17),
      clipBehavior: Clip.antiAlias,
      shape: _cut.copyWith(
        side: BorderSide(
          color: worn ? lime : metal[1].withAlpha(170),
          width: worn ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  IgnorePointer(
                    // Drawn at the size it has in the purchase dialog,
                    // where the item fills its scene.
                    child: LayoutBuilder(
                      builder: (_, box) => FittedBox(
                        child: SizedBox.fromSize(
                          size: box.biggest * 1.8,
                          child: _Case(
                            finish: finish,
                            tier: tier,
                            tight: true,
                            slot: slot,
                            bare: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (onLook != null)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 40,
                          height: 40,
                        ),
                        onPressed: onLook,
                        iconSize: 17,
                        color: _ice,
                        tooltip: _tr('Close-up'),
                        icon: const Icon(Icons.threed_rotation),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 17,
                    child: _fit(Text(name, maxLines: 1, style: _sport(13))),
                  ),
                  _fit(
                    _T(
                      stat,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.25,
                        color: tier == 0 ? _ice : metal[2],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 25,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              color: worn ? lime : white.withAlpha(onTap == null ? 10 : 30),
              child: _fit(
                _T(
                  state,
                  maxLines: 1,
                  style: _sport(
                    12,
                    worn
                        ? navy
                        : onTap == null
                        ? _muted
                        : white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The friends of the player, or that there are none yet.
class _FriendList extends StatelessWidget {
  const _FriendList(this.friends, this.tone);
  final List<_Friend> friends;
  final _Tone tone;

  @override
  Widget build(BuildContext context) {
    if (friends.isNotEmpty) {
      return ListView.separated(
        itemCount: friends.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (_, i) => _row(friends[i]),
      );
    }
    return Stack(
      children: [
        // The places friends will take, fading out.
        Positioned.fill(
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x88ffffff), Color(0x00ffffff)],
            ).createShader(r),
            child: Column(
              spacing: 6,
              children: [for (var i = 0; i < 4; i++) _row(null)],
            ),
          ),
        ),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _T('No friends connected yet', style: _sport(21)),
              const SizedBox(height: 5),
              const _T(
                'Your friends will show here once online play opens.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: _ice),
              ),
              const SizedBox(height: 14),
              const SizedBox(
                width: 210,
                height: 38,
                child: Opacity(
                  opacity: .6,
                  child: _QuietButton(
                    'Add friend  ·  Coming soon',
                    null,
                    icon: Icons.person_add_alt_1_rounded,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(_Friend? f) => SizedBox(
    height: 46,
    child: _CaseRow(
      tone: tone,
      on: f?.online ?? false,
      child: f == null
          ? const Align(
              alignment: Alignment(-.93, 0),
              child: Icon(Icons.person_rounded, color: _muted, size: 24),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                spacing: 12,
                children: [
                  Text(_flag(f.nation), style: const TextStyle(fontSize: 16)),
                  Expanded(
                    child: Text(
                      f.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _sport(15),
                    ),
                  ),
                  Text('${f.won} – ${f.lost}', style: _sport(13, _ice)),
                  Text('#${f.rank}', style: _sport(15, tone.light)),
                  SizedBox(
                    width: 92,
                    child: _T(
                      f.online ? 'Online' : 'Offline',
                      maxLines: 1,
                      textAlign: TextAlign.right,
                      style: _sport(12, f.online ? lime : _muted),
                    ),
                  ),
                ],
              ),
            ),
    ),
  );
}

/// The pages of the profile, side by side: a lit plate glides to the open one.
class _ProfileTabs extends StatelessWidget {
  const _ProfileTabs({
    required this.tone,
    required this.tabs,
    required this.lit,
    required this.onPick,
  });
  final _Tone tone;
  final List<(IconData, String)> tabs;
  final int lit;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final (top, foot, ink) = tone.fill;
    return SizedBox(
      height: 34,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: const Color(0x66030812),
          shape: _Lean(side: BorderSide(color: tone.metal[1].withAlpha(110))),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              alignment: Alignment(-1 + 2 * lit / (tabs.length - 1), 0),
              child: FractionallySizedBox(
                widthFactor: 1 / tabs.length,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [top, foot],
                    ),
                    shape: const _Lean(),
                  ),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, (icon, label)) in tabs.indexed)
                  Expanded(
                    child: Semantics(
                      selected: i == lit,
                      button: true,
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          customBorder: const _Lean(),
                          onTap: () => onPick(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                spacing: 5,
                                children: [
                                  Icon(
                                    icon,
                                    size: 14,
                                    color: i == lit ? ink : _muted,
                                  ),
                                  _T(
                                    label,
                                    maxLines: 1,
                                    // One size for all: the longest label just fits.
                                    style: _sport(10.5, i == lit ? ink : _ice),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Slanted light behind the player, which ends in a clean leaning edge.
class _HeroLight extends CustomPainter {
  const _HeroLight(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, lean = h * .22;
    Path slab(double from, double to) => Path()
      ..addPolygon([
        Offset(from + lean, 0),
        Offset(to + lean, 0),
        Offset(to, h),
        Offset(from, h),
      ], true);
    canvas.drawPath(
      slab(-lean * 2, w - lean - 26),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(w * .5, h), [
          Color.lerp(color, navy, .30)!,
          Color.lerp(color, navy, .86)!,
        ]),
    );
    for (final (from, wide, alpha) in [(.10, .20, 40), (.44, .07, 34)]) {
      canvas.drawPath(
        slab(w * from, w * (from + wide)),
        Paint()..color = white.withAlpha(alpha ~/ 2),
      );
    }
    for (final (k, tint) in [white, color].indexed) {
      final x = w - lean - 21 + 8.0 * k;
      canvas.drawPath(slab(x, x + 4), Paint()..color = tint);
    }
  }

  @override
  bool shouldRepaint(_HeroLight old) => old.color != color;
}

/// The broad leaning plate under the world rank, with two blades cut off
/// its end.
class _RankPlate extends CustomPainter {
  const _RankPlate(this.top, this.foot, this.light);
  final Color top, foot, light;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, lean = h * .28;
    Path slab(double from, double to) => Path()
      ..addPolygon([
        Offset(from + lean, 0),
        Offset(to, 0),
        Offset(to - lean, h),
        Offset(from, h),
      ], true);
    final plate = slab(0, w - 20);
    canvas
      ..drawPath(
        plate,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(w, h), [top, foot]),
      )
      ..save()
      ..clipPath(plate)
      ..drawPath(slab(w * .52, w * .74), Paint()..color = white.withAlpha(22))
      ..restore();
    for (final (k, tint) in [light, light.withAlpha(120)].indexed) {
      final to = w - 10 + 10.0 * k;
      canvas.drawPath(slab(to - lean - 5, to), Paint()..color = tint);
    }
  }

  @override
  bool shouldRepaint(_RankPlate old) => old.top != top || old.light != light;
}

/// A leaning bar filled to [share].
class _ShareBar extends CustomPainter {
  const _ShareBar(this.share, this.color);
  final double share;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const shape = _Lean();
    final all = Offset.zero & size;
    canvas.drawPath(shape._path(all), Paint()..color = white.withAlpha(28));
    if (share <= 0) return;
    canvas.drawPath(
      shape._path(Rect.fromLTWH(0, 0, max(6, size.width * share), size.height)),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_ShareBar old) => old.share != share || old.color != color;
}

/// A button over the head of the player on the home page: a small plate, from
/// [deep] to [bright], that runs out in two blades like the close button of a
/// dialog.
class _HeadButton extends StatelessWidget {
  const _HeadButton(this.label, this.deep, this.bright, this.onTap);
  final String label;
  final Color deep, bright;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 8),
      child: CustomPaint(
        painter: _MarkPainter(deep, bright),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(11, 4.5, 22, 4.5),
          child: Text(
            _caps(context, label),
            maxLines: 1,
            style: _sport(9.5).copyWith(letterSpacing: .4),
          ),
        ),
      ),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.deep, this.bright);
  final Color deep, bright;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height, lean = h * .42, end = size.width - 13;
    Path slab(double from, double to) => Path()
      ..addPolygon([
        Offset(from + lean, 0),
        Offset(to, 0),
        Offset(to - lean, h),
        Offset(from, h),
      ], true);
    final plate = slab(0, end);
    canvas
      ..drawPath(
        plate.shift(const Offset(0, 2)),
        Paint()
          ..color = const Color(0x99000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawPath(
        plate,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(end, h), [
            deep,
            bright,
          ]),
      )
      // A lit upper edge.
      ..drawLine(
        Offset(lean, .5),
        Offset(end, .5),
        Paint()..color = Color.lerp(bright, white, .6)!,
      );
    for (final (k, color) in [
      Color.lerp(bright, white, .25)!,
      Color.lerp(bright, white, .25)!.withAlpha(128),
    ].indexed) {
      final x = end + 3 + 6.0 * k;
      canvas.drawPath(slab(x - lean, x + 3), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.deep != deep || old.bright != bright;
}
