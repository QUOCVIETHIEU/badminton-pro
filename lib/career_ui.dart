part of 'main.dart';

const _panel = Color(0xff122941), _muted = Color(0xffacbfd4);
const _countries = {
  'VN': 'AS',
  'MY': 'AS',
  'JP': 'AS',
  'CN': 'AS',
  'KR': 'AS',
  'TW': 'AS',
  'ID': 'AS',
  'TH': 'AS',
  'IN': 'AS',
  'SG': 'AS',
  'PH': 'AS',
  'HK': 'AS',
  'DK': 'EU',
  'FR': 'EU',
  'DE': 'EU',
  'GB': 'EU',
  'ES': 'EU',
  'NL': 'EU',
  'SE': 'EU',
  'FI': 'EU',
  'IT': 'EU',
  'PL': 'EU',
  'US': 'PA',
  'CA': 'PA',
  'BR': 'PA',
  'MX': 'PA',
  'PE': 'PA',
  'AU': 'OC',
  'NZ': 'OC',
  'FJ': 'OC',
  'NG': 'AF',
  'ZA': 'AF',
  'EG': 'AF',
  'KE': 'AF',
};
Widget _caption(String s, [Color color = lime]) => Text(
  s,
  style: TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.45,
    color: color,
  ),
);
Widget _heading(String text, [double size = 24]) => Text(
  text,
  style: TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w900,
    height: 1.12,
    letterSpacing: -.6,
  ),
);
Widget _box(List<Widget> children, {Color color = _panel}) => Container(
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(18),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: 9,
    children: children,
  ),
);
Widget _cta(String title, VoidCallback? action, {bool primary = true}) =>
    FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: primary ? lime : const Color(0xff24445e),
        foregroundColor: primary ? navy : white,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 19),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
      ),
      onPressed: action,
      child: Text(title, textAlign: TextAlign.center),
    );
Widget _columns(Widget left, Widget right) => LayoutBuilder(
  builder: (ctx, c) => c.maxWidth < 550
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [left, right],
        )
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            Expanded(flex: 6, child: left),
            Expanded(flex: 5, child: right),
          ],
        ),
);

class CareerMenu extends StatefulWidget {
  const CareerMenu({super.key});
  @override
  State<CareerMenu> createState() => _CareerMenuState();
}

class _CareerMenuState extends State<CareerMenu> {
  CareerStore? store;
  List<RowData> slots = [];
  Season? current;
  RowData? saved;
  bool busy = false, creating = false;
  String? error;
  String nation = 'VN', division = 'MS', category = 'Racket';
  final name = TextEditingController();
  int tab = 0;
  static const pages = [
    'Home',
    'Calendar',
    'Locker',
    'Store',
    'Rankings',
    'Journal',
    'Road',
  ];
  static const icons = [
    Icons.home_rounded,
    Icons.calendar_month,
    Icons.checkroom,
    Icons.shopping_bag_outlined,
    Icons.leaderboard,
    Icons.auto_stories_outlined,
    Icons.route_rounded,
  ];
  int look = 1;
  double angle = -.28;
  bool zoom = false;
  bool leftHanded = false;
  Body character() => pose(
    blue: true,
    woman: division == 'WS',
    lookId: look,
    time: 1,
    contact: const P(0, 0),
    shot: Shot.clear,
    detail: true,
    outfit: const {},
  ).body;
  late Body model = character();
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> load() => run(() async {
    store ??= await CareerStore.open();
    slots = await store!.profiles();
  });
  Future<void> run(Future<void> Function() fn) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await fn();
    } catch (e, stack) {
      debugPrint('$e\n$stack');
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> read(String owner) async {
    final s = await store!.load(owner);
    final checkpoint = s.event == null ? null : await s.checkpoint();
    if (!mounted) return;
    if (current?.id != owner) model = portrait(true, woman: s.woman);
    setState(() {
      current = s;
      saved = checkpoint;
      creating = false;
    });
  }

  Future<void> change(Future<void> Function() fn, {bool home = false}) =>
      run(() async {
        final owner = current!.id;
        await fn();
        await read(owner);
        if (home) tab = 0;
      });
  void play(Season s) => run(() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Game(season: s, saved: saved),
      ),
    );
    if (mounted) await read(s.id);
  });
  void back() {
    if (busy) return;
    if (current != null) {
      setState(() {
        current = null;
        tab = 0;
        creating = false;
        model = character();
      });
      load();
    } else {
      setState(() => creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = current;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) back();
      },
      child: Scaffold(
        backgroundColor: navy,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 4, 14, 4),
                    child: Row(
                      children: [
                        if (s != null || creating)
                          IconButton(
                            onPressed: back,
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        if (s == null) ...[
                          const Icon(Icons.sports_tennis_rounded, color: lime),
                          const SizedBox(width: 10),
                          _caption('RALLY COURT'),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const Game()),
                            ),
                            icon: const Icon(Icons.bolt),
                            label: const Text('Quick Match'),
                          ),
                        ] else ...[
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (final (i, title) in pages.indexed)
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        foregroundColor: tab == i
                                            ? lime
                                            : _muted,
                                      ),
                                      onPressed: () => setState(() => tab = i),
                                      icon: Icon(icons[i], size: 17),
                                      label: Text(title),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _caption('\$${s.money}'),
                        ],
                      ],
                    ),
                  ),
                  if (busy)
                    const LinearProgressIndicator(minHeight: 2, color: lime),
                  if (error != null)
                    MaterialBanner(
                      content: Text(error!, maxLines: 2),
                      actions: [
                        TextButton(
                          onPressed: () => run(() async {
                            if (current != null) {
                              await read(current!.id);
                            } else {
                              store ??= await CareerStore.open();
                              slots = await store!.profiles();
                            }
                          }),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  Expanded(
                    child: AbsorbPointer(
                      absorbing: busy,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: s == null
                            ? ListView(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                children: [_start()],
                              )
                            : _content(s),
                      ),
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

  Widget _start() => _columns(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _caption(
          creating ? 'NEW CAREER   /   SINGLES' : 'OFFLINE CAREER   /   01',
        ),
        _heading(creating ? 'Your player' : 'The Last Court', 36),
        if (creating) ...[
          TextField(
            controller: name,
            maxLength: 18,
            decoration: const InputDecoration(
              labelText: 'Player name',
              filled: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
          Row(
            children: [
              Expanded(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: nation,
                  items: [
                    for (final c in _countries.keys)
                      DropdownMenuItem(
                        value: c,
                        child: Text('$c   ·   ${_countries[c]}'),
                      ),
                  ],
                  onChanged: (v) => setState(() => nation = v!),
                ),
              ),
              const SizedBox(width: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'MS', label: Text('Men')),
                  ButtonSegment(value: 'WS', label: Text('Women')),
                ],
                selected: {division},
                onSelectionChanged: (v) => setState(() {
                  division = v.first;
                  model = character();
                }),
              ),
            ],
          ),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Right-handed')),
              ButtonSegment(value: true, label: Text('Left-handed')),
            ],
            selected: {leftHanded},
            onSelectionChanged: (v) => setState(() {
              if (leftHanded != v.first) angle = -angle;
              leftHanded = v.first;
            }),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => setState(() {
                  look = (look + 10) % 12 + 1;
                  model = character();
                }),
                icon: const Icon(Icons.chevron_left),
              ),
              _caption("LOOK   $look / 12"),
              IconButton(
                onPressed: () => setState(() {
                  look = look % 12 + 1;
                  model = character();
                }),
                icon: const Icon(Icons.chevron_right),
              ),
              IconButton(
                onPressed: () => setState(() => zoom = !zoom),
                icon: Icon(zoom ? Icons.zoom_out : Icons.zoom_in),
              ),
            ],
          ),
          _cta(
            'Begin career',
            name.text.trim().isEmpty
                ? null
                : () => run(() async {
                    final owner = await store!.create(
                      name.text,
                      nation,
                      _countries[nation]!,
                      division,
                      look,
                      leftHanded: leftHanded,
                    );
                    await read(owner);
                    name.clear();
                    if (mounted) await firstNight();
                  }),
          ),
        ] else ...[
          const Text(
            'Start at world no. 500 with \$100 and a borrowed racket. Earn a national shirt and fight for the top spot.',
            style: TextStyle(color: _muted, height: 1.5),
          ),
          for (final slot in slots)
            _box([
              _caption(
                "${slot['nation']}   /   ${slot['division']}     •     #${slot['world_rank']}",
              ),
              _heading(slot.str('display_name')),
              _cta(
                "Continue   ·   Week ${slot['week_no']}",
                () => run(() => read(slot.str('id'))),
              ),
            ]),
          _cta(
            'New Career',
            store == null ? null : () => setState(() => creating = true),
            primary: slots.isEmpty,
          ),
        ],
      ],
    ),
    _portrait(),
  );
  Widget _portrait() => ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height.clamp(245, 420) * .90,
      child: GestureDetector(
        onHorizontalDragUpdate: (d) =>
            setState(() => angle += d.delta.dx * .015),
        child: CustomPaint(
          painter: Studio(model, angle, creating && zoom, mirrored: leftHanded),
        ),
      ),
    ),
  );
  Widget _content(Season s) {
    final list = s.items
        .where((i) => i['category'] == category && (tab == 3 || i['owned'] > 0))
        .toList();
    final rows = s.events.where((e) => e['week'] >= s.day).toList();
    return switch (tab) {
      0 => ListView(
        key: ValueKey('home${s.week}'),
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [_home(s)],
      ),
      1 => ListView.builder(
        key: ValueKey(s.week),
        itemCount: rows.length,
        itemBuilder: (_, i) => _event(s, rows[i]),
      ),
      2 || 3 => Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 6,
              children: [
                for (final cat in [
                  'Racket',
                  'Shoes',
                  'Kit',
                  'Accessory',
                  'Drink',
                ])
                  ChoiceChip(
                    label: Text(cat),
                    selected: category == cat,
                    onSelected: (_) => setState(() => category = cat),
                  ),
              ],
            ),
          ),
          if (s.chapter >= 5 && tab == 2 && category == 'Kit')
            SwitchListTile(
              title: const Text('National shirt'),
              subtitle: const Text(
                'Appearance only. Equipped bonuses stay active.',
              ),
              value: s.teamKit,
              onChanged: s.event == null
                  ? (v) => change(() => s.chooseTeamKit(v))
                  : null,
            ),
          Expanded(
            child: GridView.builder(
              key: ValueKey('$tab$category'),
              padding: const EdgeInsets.symmetric(vertical: 10),
              itemCount: list.length,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 360,
                mainAxisExtent: 255,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
              ),
              itemBuilder: (_, i) => _item(s, list[i]),
            ),
          ),
        ],
      ),
      4 => ListView.builder(
        itemCount: s.table.length,
        itemBuilder: (_, i) {
          final r = s.table[i];
          return ListTile(
            tileColor: r['athlete'] == 'SELF' ? _panel : null,
            leading: _caption("#${r['rank']}"),
            title: Text("${r['name']}   ·   ${r['nation']}"),
            subtitle: Text("Race  ${r['race']}"),
            trailing: Text("${r['points']} pts"),
          );
        },
      ),
      6 => CareerRoadMap(
        s,
        key: ValueKey('road${s.week}'),
        onCalendar: () => setState(() => tab = 1),
      ),
      _ => ListView(
        children: [
          _heading('Career journal'),
          const SizedBox(height: 12),
          _keepsakes(s),
          const SizedBox(height: 18),
          _caption('RECENT ACTIVITY'),
          if (s.logs.isEmpty) const Text('Your first tournament awaits.'),
          for (final r in s.logs)
            ListTile(
              title: Text("Week ${r['week_no']}   ·   ${r['kind']}"),
              subtitle: Text(_log(r)),
            ),
        ],
      ),
    };
  }

  Widget _keepsakes(Season s) {
    const rewards = [
      (Icons.key_rounded, 'Court six key', 'Win a Club tournament'),
      (
        Icons.confirmation_number_outlined,
        'Return ticket',
        'Reach a District semifinal',
      ),
      (Icons.assignment_outlined, 'Scout’s notes', 'Reach a Province final'),
      (
        Icons.mail_outline,
        'Trials invitation',
        'Reach a National quarter-final',
      ),
      (
        Icons.checkroom,
        'National shirt & passport',
        'Reach a Trials semifinal',
      ),
    ];
    return _box([
      _caption('THE ROAD TO THE NATIONAL TEAM'),
      for (final (i, reward) in rewards.indexed)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            i < s.chapter ? reward.$1 : Icons.lock_outline,
            color: i < s.chapter ? lime : _muted,
          ),
          title: Text(reward.$2),
          subtitle: Text(
            i < s.milestones.length ? _log(s.milestones[i]) : reward.$3,
          ),
          trailing: i == 4 && s.chapter >= 5
              ? IconButton(
                  tooltip: 'Open kit',
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: () {
                    setState(() {
                      tab = 2;
                      category = 'Kit';
                    });
                  },
                )
              : null,
        ),
    ]);
  }

  String _log(RowData r) {
    final body = jsonDecode(r.str('payload_json'));
    return [
      body['summary'],
      body['line'],
    ].whereType<String>().where((x) => x.isNotEmpty).join('\n');
  }

  Future<void> _wheel(Season s) async {
    bool spinning = false;
    double turns = 0;
    String? prize;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => Dialog(
          backgroundColor: navy,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                _heading('Lucky spin'),
                const Icon(Icons.arrow_drop_down, color: lime),
                AnimatedRotation(
                  turns: turns,
                  duration: const Duration(milliseconds: 2300),
                  curve: Curves.easeOutCubic,
                  onEnd: () {
                    if (ctx.mounted) refresh(() => spinning = false);
                  },
                  child: const CustomPaint(
                    size: Size.square(206),
                    painter: _PrizeWheel(),
                  ),
                ),
                if (!spinning && prize != null) _heading(prize!, 18),
                const Text(
                  '\$15  35%    •    Citrus  25%    •    \$40  18%    •    Berry  12%\nTier 1–2  8%    •    Tier 3  1.8%    •    Tier 4  0.2%',
                  textAlign: TextAlign.center,
                ),
                _cta(
                  s.tickets < 1
                      ? 'No tickets'
                      : prize == null
                      ? 'Spin   ·   1 ticket'
                      : 'Claimed',
                  spinning || s.tickets < 1 || prize != null
                      ? null
                      : () async {
                          refresh(() => spinning = true);
                          await change(s.spin);
                          if (!ctx.mounted) return;
                          if (error != null) {
                            Navigator.pop(ctx);
                            return;
                          }
                          refresh(() {
                            turns = 5 - s.wheelIndex / 7;
                            prize = _log(current!.logs.first);
                          });
                        },
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _draw(Season s) {
    final field = [s.self, ...s.draw['field']];
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: navy,
        title: Text(s.event!.str('name')),
        content: SizedBox(
          width: 430,
          child: ListView(
            shrinkWrap: true,
            children: [
              _caption(s.round.toUpperCase()),
              if (s.draw['stage'] != 'Group')
                for (int i = 0; i + 1 < field.length; i += 2)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      "${field[i]['alias']}  vs  ${field[i + 1]['alias']}",
                    ),
                    subtitle: Text(
                      "${field[i]['nation']}   /   ${field[i + 1]['nation']}",
                    ),
                  ),
              for (final (i, group) in s.groups.indexed) ...[
                const SizedBox(height: 12),
                _caption(
                  'GROUP ${String.fromCharCode(65 + i)}    /    W     SET Δ     PTS Δ',
                ),
                for (final r in group)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(r.str('alias')),
                    trailing: Text(
                      "${r['wins']}       ${r['diff']}       ${r['points']}",
                    ),
                  ),
              ],
              if ((s.draw['history'] ?? []).isNotEmpty)
                _caption('OTHER RESULTS'),
              for (final text in s.draw['history'] ?? []) Text(text),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> firstNight({bool weekly = false}) async {
    while (true) {
      if (!mounted) return;
      final s = current!;
      final progress = weekly ? s.training : s.practice;
      String label(_Drill drill) {
        final count = progress[drill.name]?.length ?? 0;
        final tick = !weekly && s.mastered.contains(drill.name) ? '✓  ' : '';
        final detail = count > 0 && count < 5
            ? 'Resume  ·  $count/5 played'
            : 'Goal  ${drill.target} of 5';
        return '$tick${drill.title}   ·   $detail';
      }

      final choice = await showDialog<_Drill>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: navy,
          child: SingleChildScrollView(
            child: SizedBox(
              width: 450,
              child: _box([
                _caption(
                  weekly
                      ? 'COURT 06    /    WEEK ${s.day}'
                      : 'COURT 06    /    FREE TRAINING',
                ),
                _heading(weekly ? 'Weekly training' : 'First Night', 30),
                Text(
                  weekly
                      ? "Finish five feeds to spend one week${s.freeCourts > 0 ? ' on your free court' : ' and 8 Fitness'} for 60 XP. Paused drills expire at the end of this week."
                      : s.mastered.length == 3
                      ? 'All drills mastered. Citrus Boost added to your locker.'
                      : 'Master all three for a Citrus Boost. Training costs no weeks or fitness.',
                ),
                for (final drill in _Drill.values) ...[
                  _cta(
                    label(drill),
                    () => Navigator.pop(ctx, drill),
                    primary:
                        drill ==
                        _Drill.values
                            .where((d) => !s.mastered.contains(d.name))
                            .firstOrNull,
                  ),
                  Text(drill.tip, style: const TextStyle(color: _muted)),
                ],
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    !weekly && s.practice.isEmpty
                        ? 'Skip training'
                        : 'Back to career',
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
      if (!mounted || choice == null) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Game._practiceGame(s, choice, weekly),
        ),
      );
      if (!mounted) return;
      await read(s.id);
      if (weekly) return;
    }
  }

  // Prefer an owned reward. Only suggest buying when the locker cannot meet
  // the gate, and reserve the entry fee in the displayed budget.
  List<Widget> _prepare(Season s, RowData event) {
    final widgets = <Widget>[];
    int budget = s.cost(event);
    if (s.level < event.numAt('level')) {
      final missing = (event.numAt('level') - 1) * 200 - s.p.numAt('xp');
      widgets.add(
        Text('Level ${event["level"]} required   ·   $missing XP to go'),
      );
    }
    if (s.fitness < event.numAt('fitness')) {
      widgets.add(
        Text('Fitness ${event["fitness"]} required   ·   Rest or use a drink'),
      );
    }
    for (final slot in ['Racket', 'Shoes', 'Kit', 'Accessory']) {
      final key = slot.toLowerCase(), needed = event.numAt(key);
      if (s.p.numAt(key) >= needed) continue;
      final options =
          s.items
              .where((i) => i['category'] == slot && i.numAt('tier') >= needed)
              .toList()
            ..sort((a, b) => a.numAt('price').compareTo(b.numAt('price')));
      if (options.isEmpty) continue;
      final item =
          options.where((r) => r.numAt('owned') > 0).firstOrNull ??
          options.first;
      final owned = item.numAt('owned') > 0, price = item.numAt('price');
      if (!owned) budget += price;
      widgets.add(
        _cta(
          owned
              ? "Equip ${item['name']}"
              : "Buy & equip ${item['name']}   ·   \$$price",
          owned || s.money >= price
              ? () => change(() => s.purchase(item))
              : null,
          primary: false,
        ),
      );
    }
    if (budget > s.money) {
      widgets.add(
        Text(
          'Gear and entry   ·   \$${budget - s.money} short. Work at the club for +\$35.',
        ),
      );
    }
    return widgets;
  }

  Widget _home(Season s) {
    final e = s.event;
    final goal = s.goal;
    final today = s.events.where((r) => r['week'] == s.day).toList();
    final upcoming = s.events
        .where((r) => r['tier'] == goal['tier'] && r.numAt('week') >= s.day)
        .firstOrNull;
    final review = s.logs
        .where((r) => r.str('token').startsWith('review/'))
        .firstOrNull;
    final last = s.logs
        .where((r) => r.str('token').startsWith('settle/'))
        .firstOrNull;
    return _columns(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (e != null)
            _box([
              _caption("${e['name']}   /   ${s.round}".toUpperCase()),
              _heading("vs ${s.rival['alias']}", 30),
              Text(
                "${s.rival['nation']}   ·   ${s.rival['style']}   ·   Rating ${s.rival['rating']}   ·   ${s.rival['hand'] == 'L' ? 'Left-handed' : 'Right-handed'}",
              ),
              if (s.draw['lesson'] case final String lesson
                  when lesson.isNotEmpty)
                Text(switch (lesson) {
                  'Club' =>
                    'They return down the middle. Push deep, then play a drop.',
                  'District' =>
                    'Expect a drive off a short serve. Mix in a long serve.',
                  'Province' =>
                    'Cover your ${s.leftHanded ? "right" : "left"} backhand corner. Switch your returns from one side to the other.',
                  'National' =>
                    'Win the first two rounds to earn a place at trials.',
                  _ =>
                    'Finish in the top two of your group to earn the national shirt.',
                }, style: const TextStyle(color: _muted)),
              if (saved != null)
                Text("Saved score   ${saved!['a']} – ${saved!['b']}"),
              _cta(
                saved == null ? 'Play match' : 'Continue match',
                () => play(s),
              ),
              if (s.draw['stage'] == 'Group') ...[
                _caption('GROUP A    /    TOP TWO ADVANCE'),
                for (final r in s.groups.firstOrNull ?? <RowData>[])
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          r.str('alias'),
                          style: TextStyle(
                            color: r['id'] == 'SELF' ? lime : white,
                          ),
                        ),
                      ),
                      Text(
                        "${r['wins']} W    Δ ${r['diff']}    ${r['points']} pts",
                      ),
                    ],
                  ),
              ],
              _cta('View draw', () => _draw(s), primary: false),
              if (s.draw['stage'] == 'Knockout')
                Text('${(log(s.fieldSize) / ln2).round()} wins to the title'),
              for (final line in s.draw['results']) Text('$line'),
            ])
          else ...[
            _box([
              _caption(
                s.chapter == 24
                    ? 'ENDLESS TOUR'
                    : "CHAPTER ${s.chapter + 1}    /    ${goal['tier']}",
              ),
              _heading(goal.str('title'), 28),
              LinearProgressIndicator(value: s.chapter / 24, color: lime),
              Text(
                '${s.chapter} / 24 milestones complete',
                style: const TextStyle(color: _muted),
              ),
              Text(
                goal.str('scene'),
                style: const TextStyle(height: 1.38, color: _muted),
              ),
              Text(
                "Goal   ·   ${goal['target']}      Bonus   ·   \$${goal['bonus']}",
              ),
              if (upcoming != null) ...[
                Text("Next   ·   ${upcoming['name']}   W${upcoming['week']}"),
                ..._prepare(s, upcoming),
              ],
            ]),
            _cta(
              'Road map   ·   ${s.chapter}/24 milestones',
              () => setState(() => tab = 6),
              primary: false,
            ),
            _cta(
              'First Night   ·   ${s.mastered.length}/3 drills',
              () => run(firstNight),
              primary: false,
            ),
            if (!today.any((r) => r['id'] == 'T00-01'))
              _cta(
                'Rematch Night   ·   Free',
                () => change(
                  () =>
                      s.enter(s.events.firstWhere((r) => r['id'] == 'T00-01')),
                  home: true,
                ),
                primary: today.every((row) => s.gate(row) != null),
              ),
            for (final row in today.where((row) => s.gate(row) == null))
              _event(s, row),
            for (final row in today.where((row) => s.gate(row) != null))
              _event(s, row),
          ],
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          _box([
            _caption(
              "YEAR ${s.year}   /   WEEK ${s.day}     •     ${s.p['nation']}   ${s.p['division']}",
            ),
            _heading(s.p.str('display_name')),
            Text(
              "${s.leftHanded ? 'Left-handed' : 'Right-handed'}   ·   World #${s.p['world_rank']}   ·   Lv. ${s.level}   ·   ${s.p['xp']} XP",
            ),
            LinearProgressIndicator(value: s.fitness / 100, color: lime),
            Text(
              "Fitness ${s.fitness}   ·   Power +${s.p['power']}   Aim +${s.p['accuracy']}   Energy +${s.p['endurance']}",
            ),
            if (e == null) ...[
              _caption('SPEND ONE WEEK', _muted),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final a in ['Work', 'Train', 'Rest'])
                    _cta(
                      {
                        'Work': 'Work +\$35',
                        'Train': s.freeCourts > 0
                            ? 'Train +60 XP  ·  Free court'
                            : 'Train +60 XP',
                        'Rest': 'Rest +45',
                      }[a]!,
                      a == 'Train' && s.fitness < 8 && s.freeCourts < 1
                          ? null
                          : a == 'Train'
                          ? () => run(() => firstNight(weekly: true))
                          : () => change(() => s.activity(a)),
                      primary: false,
                    ),
                ],
              ),
            ],
          ]),
          _box([
            _caption('LUCKY SPIN    /    ${s.tickets} TICKETS'),
            Text('${3 - s.matchCount % 3} more matches for a ticket'),
            _cta('Spin wheel', () => _wheel(s), primary: false),
          ]),
          if (review != null)
            _box([
              _caption('LAST POINTS LOST'),
              Text(review.str('kind')),
              Text(_log(review)),
            ]),
          if (last != null)
            _box([_caption(last.str('kind').toUpperCase()), Text(_log(last))]),
          if (e != null)
            _cta('Locker   ·   Recovery', () {
              setState(() {
                tab = 2;
                category = 'Drink';
              });
            }, primary: false),
        ],
      ),
    );
  }

  Widget _event(Season s, RowData r) {
    final reason = s.gate(r);
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: _box([
        _caption(
          "W${r['week']}    /    ${r['tier']}    •    ${r['draw']} ENTRIES",
        ),
        _heading(r.str('name'), 20),
        Text(
          "Winner \$${r['prize']}   ·   ${r['points']} pts   ·   Fee \$${s.cost(r)}",
        ),
        if (tab == 1)
          Text(
            "Lv. ${r['level']}   ·   Fitness ${r['fitness']}   ·   Gear R${r['racket']} S${r['shoes']} K${r['kit']} A${r['accessory']}",
          ),
        if (reason == null && s.event == null)
          _cta("Enter ${r['name']}", () => change(() => s.enter(r), home: true))
        else
          Text(
            reason ?? 'Already entered this week',
            style: const TextStyle(color: _muted),
          ),
      ]),
    );
  }

  void _tryItem(Season s, RowData i) {
    final outfit = _outfit(s, preview: i);
    final body = pose(
      blue: true,
      time: 1,
      contact: const P(0, 0),
      shot: Shot.clear,
      detail: true,
      woman: s.woman,
      lookId: s.lookId,
      outfit: outfit,
    ).body;
    var angle = s.leftHanded ? .28 : -.28;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: navy,
        child: StatefulBuilder(
          builder: (ctx, refresh) => SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: _heading(i.str('name'), 19),
                ),
                Flexible(
                  child: GestureDetector(
                    onHorizontalDragUpdate: (d) =>
                        refresh(() => angle += d.delta.dx * .015),
                    child: CustomPaint(
                      painter: Studio(
                        body,
                        angle,
                        false,
                        mirrored: s.leftHanded,
                      ),
                      size: const Size(420, 440),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Drag to rotate    ·    Close'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(Season s, RowData item) {
    final drink = category == 'Drink',
        owned = item.numAt('owned') > 0,
        use = drink && tab == 2;
    final tint = Color(
      int.parse('ff${item.str('colors').split('/').last}', radix: 16),
    );
    final locked =
        (!drink && (s.event != null || item['equipped'] != null)) ||
        (use
            ? s.fitness == 100 || saved != null
            : (drink || !owned) && s.money < item.numAt('price'));
    return _box([
      _caption(
        "T${item['tier']}   /   ${item['rarity']}   ×${item['owned']}",
        tint,
      ),
      InkWell(
        onTap: drink ? null : () => _tryItem(s, item),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              switch (category) {
                'Shoes' => Icons.directions_run,
                'Racket' => Icons.sports_tennis,
                'Kit' => Icons.checkroom,
                'Drink' => Icons.local_drink,
                _ => Icons.watch,
              },
              size: 48,
              color: tint,
            ),
            if (!drink)
              const Align(
                alignment: Alignment.centerRight,
                child: Icon(Icons.threed_rotation, size: 19, color: _muted),
              ),
          ],
        ),
      ),
      Text(
        item.str('name'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      Text(
        drink
            ? "Fitness +${item['recovery']}"
            : "P +${item['power']}    A +${item['accuracy']}    E +${item['endurance']}",
      ),
      const Spacer(),
      _cta(
        use
            ? (saved != null ? 'Match in progress' : 'Drink')
            : item['equipped'] != null
            ? 'Equipped'
            : owned && !drink
            ? 'Equip'
            : "Buy  \$${item['price']}",
        locked ? null : () => change(() => s.purchase(item, use: use)),
      ),
    ]);
  }
}

class _PrizeWheel extends CustomPainter {
  const _PrizeWheel();
  @override
  void paint(Canvas c, Size size) {
    const prizes = ['\$15', 'Citrus', '\$40', 'Berry', 'T1–2', 'T3', 'T4'];
    final center = size.center(Offset.zero);
    const sweep = 2 * pi / 7;
    c.translate(center.dx, center.dy);
    for (int i = 0; i < 7; i++) {
      c.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: 100),
        -pi / 2 - sweep / 2,
        sweep - .012,
        true,
        Paint()
          ..color = const [
            0xff24445e,
            0xff138681,
            0xff36577c,
            0xff8a3863,
            0xff215487,
            0xff674f9e,
            0xffb16e2c,
          ].map((v) => Color(v)).elementAt(i),
      );
      final text = TextPainter(
        text: TextSpan(
          text: prizes[i],
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: white,
            fontSize: 13,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(c, Offset(-text.width / 2, -78));
      c.rotate(sweep);
    }
    c.drawCircle(Offset.zero, 21, Paint()..color = lime);
  }

  @override
  bool shouldRepaint(_PrizeWheel old) => false;
}
