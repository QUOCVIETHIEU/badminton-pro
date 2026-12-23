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
Widget _caption(String s, [Color color = lime]) => _T(
  s,
  style: TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.45,
    color: color,
  ),
);
Widget _heading(String text, [double size = 24]) => _T(
  text,
  style: TextStyle(
    fontSize: size,
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w900,
    height: 1.12,
    letterSpacing: -.6,
  ),
);
Widget _box(List<Widget> children, {Color color = _panel}) => Container(
  padding: const EdgeInsets.all(16),
  decoration: ShapeDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [color.withAlpha(247), const Color(0xf209172b)],
    ),
    shape: _cut.copyWith(side: const BorderSide(color: Color(0x554ea8df))),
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
        shape: _cut,
        backgroundColor: primary ? lime : const Color(0xff24445e),
        foregroundColor: primary ? navy : white,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 19),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          fontSize: 14,
        ),
      ),
      onPressed: action,
      child: _T(title, textAlign: TextAlign.center),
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
  bool busy = false;
  bool creating = false;
  static const _chosenProfile = 'career.selectedProfile';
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
    SharedPreferencesAsync().getBool('crowd_muted').then((v) {
      if (v != null && mounted) setState(() => _CareerMatch.crowdMuted = v);
    });
  }

  // The chapter 13 planner: what each of the next four weeks offers, which
  // points drop and what the main activities do to Fitness.
  Widget _fourWeeks(Season s) {
    return _box([
      _caption('NEXT FOUR WEEKS'),
      for (int w = 0; w < 4; w++)
        () {
          final at = s.week + w, day = (s.day + w - 1) % 52 + 1;
          final open = day < s.day
              ? <RowData>[]
              : s.events
                    .where(
                      (e) =>
                          e.numAt('week') == day &&
                          e.numAt('points') > 0 &&
                          (s.gate(e) ?? 'Week').startsWith('Week'),
                    )
                    .toList();
          final drop = s.recent
              .where((r) => r.numAt('week_no') + 52 == at)
              .fold<int>(0, (a, r) => a + r.numAt('world'));
          return _T(
            "W$day   ${open.isEmpty ? 'No open event' : open.take(2).map((e) => e['name']).join('  ·  ')}"
            "${drop > 0 ? '   ·   −$drop pts drop' : ''}",
            style: TextStyle(color: w == 0 ? white : _muted),
          );
        }(),
      _T(
        'Fitness ${s.fitness}   ·   Rest +45   ·   Work +18   ·   Train −8   ·   A match −5, +3 between rounds, +16 after the event',
        style: const TextStyle(color: _muted, fontSize: 12),
      ),
    ]);
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> load() => run(_loadProfiles);

  Future<void> _loadProfiles() async {
    store ??= await CareerStore.open();
    var profiles = await store!.profiles();
    creating = profiles.isEmpty;
    // Legacy installs can have several saves. Keep them intact and bind
    // the menu to the first one the player chooses to continue.
    if (profiles.length > 1) {
      final id = await SharedPreferencesAsync().getString(_chosenProfile);
      final selected = profiles.where((p) => p['id'] == id).toList();
      if (selected.isNotEmpty) profiles = selected;
    }
    slots = profiles;
    if (slots.length == 1) {
      final player = slots.single;
      final appearance = jsonDecode(player.str('appearance')) as RowData;
      division = player.str('division');
      look = appearance['look'] ?? 0;
      leftHanded = appearance['hand'] == 'L';
      model = character();
    }
  }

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
    if (current == null && slots.length > 1) {
      await SharedPreferencesAsync().setString(_chosenProfile, owner);
    }
    if (!mounted) return;
    if (current?.id != owner) model = portrait(true, woman: s.woman);
    setState(() {
      current = s;
      saved = checkpoint;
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
  Future<String?> _choose(
    String title,
    String body,
    List<(String, String)> options,
  ) => showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: navy,
      title: _T(title),
      content: _T(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const _T('Not yet'),
        ),
        for (final (i, (key, label)) in options.indexed)
          i == options.length - 1
              ? FilledButton(
                  onPressed: () => Navigator.pop(ctx, key),
                  child: _T(label),
                )
              : TextButton(
                  onPressed: () => Navigator.pop(ctx, key),
                  child: _T(label),
                ),
      ],
    ),
  );

  // Chapters 11 and 16 ask for a decision before the draw is made.
  Future<void> _enter(Season s, RowData r) async {
    final chapterEvent = r['tier'] == s.goal['tier'];
    String? prep;
    if (chapterEvent && s.chapter == 10) {
      prep = await _choose(
        'New Strings',
        'A string snaps in the warm-up hall. The draw locks in an hour. '
            'Nothing you own is damaged.',
        [
          ('locker', 'Change racket first'),
          ('borrow', 'Borrow one with the same balance'),
        ],
      );
      if (prep == null) return;
      if (prep == 'locker') {
        setState(() {
          tab = 2;
          category = 'Racket';
        });
        return;
      }
    }
    if (chapterEvent && s.chapter == 15) {
      prep = await _choose(
        'The Last Train',
        'The delay leaves time for one thing before the draw.',
        [
          ('rest', 'Sleep  ·  Fitness +5'),
          ('video', 'Watch the top seed on tape'),
        ],
      );
      if (prep == null) return;
    }
    await change(() => s.enter(r, prep: prep), home: true);
  }

  // Offer the planner when the next chapter event is more than two weeks
  // away. Ranking chapters 23 and 24 are always played week by week.
  bool _planAhead(Season s) {
    if (s.event != null || s.chapter >= 22 || s.goal['tier'] == 'ANY') {
      return false;
    }
    final soon = s.events.where(
      (e) =>
          e['tier'] == s.goal['tier'] &&
          e.numAt('week') >= s.day &&
          e.numAt('week') - s.day <= 2,
    );
    return soon.isEmpty;
  }

  // Jump straight to the next chapter event and play it. The weeks between
  // pass with protected ranking points and full recovery.
  Future<void> skipTo(Season s) async {
    final next = await s.nextGoal();
    if (next == null || !mounted) return;
    final (e, at) = next;
    final weeks = at - s.week;
    final warnings = s.skipWarnings(e);
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: navy,
        title: _T("Skip to ${e['name']}"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            _T(
              "Chapter ${s.chapter + 1}  ·  ${e['tier']}  ·  year ${(at - 1) ~/ 52 + 1}, week ${e['week']}  ·  $weeks weeks away.",
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const _T(
              'The tour plays on while you are away. Your ranking points are protected and you arrive fully rested. '
              'You earn no XP, money or points in those weeks. When you arrive you enter the event and go straight to your first match.',
            ),
            for (final w in warnings)
              _T('•  $w', style: const TextStyle(color: Color(0xffffb347))),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const _T('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'plan'),
            child: const _T('Play the weeks instead'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'skip'),
            child: const _T('Skip & play'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'plan') return run(() => planCycle(s));
    var progress = .0;
    StateSetter? refresh;
    final dialog = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          refresh = set;
          return AlertDialog(
            backgroundColor: navy,
            title: _T("Travelling to ${e['name']}"),
            content: LinearProgressIndicator(value: progress, color: lime),
          );
        },
      ),
    );
    String? failure;
    await run(() async {
      Season cur = s;
      try {
        while (cur.week < at) {
          await cur.skipWeek();
          cur = await store!.load(s.id);
          progress = ((cur.week - s.week) / max(1, weeks)).clamp(.0, 1.0);
          refresh?.call(() {});
        }
      } catch (err) {
        failure = err.toString();
      }
      if (mounted) Navigator.of(context).pop();
      await dialog;
      if (mounted) await read(s.id);
    });
    if (!mounted) return;
    final here = current;
    if (here == null || !mounted) return;
    final reason = failure ?? here.gate(e);
    if (reason != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: _T("Arrived at ${e['name']}   ·   $reason")),
      );
      return;
    }
    await _enter(here, e);
    final entered = current;
    if (mounted && entered?.event != null) play(entered!);
  }

  Future<void> planCycle(Season s) async {
    final next = await s.nextGoal();
    if (next == null || !mounted) return;
    final (e, at) = next;
    final weeks = at - s.week;
    final year = (at - 1) ~/ 52 + 1;
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: navy,
        title: const _T('Plan next cycle'),
        content: _T(
          "Simulate $weeks weeks to ${e['name']} (year $year, week ${e['week']}).\n\n"
          'Your agent enters the best open tournament each week for ranking points, rests below 50 Fitness and works when nothing is open. '
          'Matches are simulated from your level and still cost Fitness. They earn no spin tickets. '
          "Chapter ${s.chapter + 1} events are left for you to play.\n\n"
          'Stops at that week, when cash drops below \$100, or when you press Stop.'
          "${e['tier'] == 'Games' ? '\n\nGames places are fixed at week 26 of a Games year from the world ranking: top 16, at most two per nation. You are #${s.p['world_rank']} now.' : ''}",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const _T('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const _T('Start'),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    var stop = false;
    var status = 'Starting';
    var progress = .0;
    StateSetter? refresh;
    final dialog = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          refresh = set;
          return AlertDialog(
            backgroundColor: navy,
            title: _T('To ${e['name']}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                LinearProgressIndicator(value: progress, color: lime),
                _T(status, maxLines: 2),
              ],
            ),
            actions: [
              TextButton(
                onPressed: stop ? null : () => set(() => stop = true),
                child: _T(stop ? 'Stopping after this event' : 'Stop'),
              ),
            ],
          );
        },
      ),
    );
    var reason = 'Arrived at ${e['name']}';
    try {
      while (true) {
        final cur = await store!.load(s.id);
        if (cur.chapter != s.chapter) {
          reason = 'Chapter ${cur.chapter} complete';
          break;
        }
        if (cur.event == null) {
          if (cur.week >= at) break;
          if (cur.money < 100) {
            reason = 'Stopped. Cash is below \$100';
            break;
          }
          if (stop) {
            reason = 'Stopped in week ${cur.day}';
            break;
          }
        }
        final line = await cur.autoStep();
        progress = ((cur.week - s.week) / max(1, weeks)).clamp(.0, 1.0);
        status = 'Year ${cur.year}  ·  Week ${cur.day}\n$line';
        refresh?.call(() {});
      }
    } catch (err) {
      reason = err.toString();
    }
    if (mounted) Navigator.of(context).pop();
    await dialog;
    if (!mounted) return;
    await read(s.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: _T(reason)));
    }
  }

  void prepareFor(String key) {
    setState(() {
      final gear = _gearCategory[key];
      if (gear != null) category = gear;
      tab = gear != null
          ? 2
          : switch (key) {
              'chapter' => 6,
              'rank' || 'race' => 4,
              _ => 0,
            };
    });
  }

  void back() {
    if (busy) return;
    if (current != null) {
      setState(() {
        current = null;
        tab = 0;
      });
      load();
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
        body: CustomPaint(
          painter: const _Stadium(),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 4, 14, 4),
                      child: Row(
                        children: [
                          if (s != null)
                            IconButton(
                              onPressed: back,
                              icon: const Icon(Icons.arrow_back_rounded),
                            ),
                          if (s == null) ...[
                            const Icon(
                              Icons.sports_tennis_rounded,
                              color: lime,
                            ),
                            const SizedBox(width: 10),
                            _caption('RALLY COURT'),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const Game()),
                              ),
                              icon: const Icon(Icons.bolt),
                              label: const _T('Quick Match'),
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
                                          backgroundColor: tab == i
                                              ? lime
                                              : null,
                                          foregroundColor: tab == i
                                              ? navy
                                              : _muted,
                                        ),
                                        onPressed: () =>
                                            setState(() => tab = i),
                                        icon: Icon(icons[i], size: 17),
                                        label: _T(title),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _caption('\$${s.money}'),
                          ],
                          const _Languages(),
                        ],
                      ),
                    ),
                    if (busy)
                      const LinearProgressIndicator(minHeight: 2, color: lime),
                    if (error != null)
                      MaterialBanner(
                        content: _T(error!, maxLines: 2),
                        actions: [
                          TextButton(
                            onPressed: () => run(() async {
                              if (current != null) {
                                await read(current!.id);
                              } else {
                                await _loadProfiles();
                              }
                            }),
                            child: const _T('Retry'),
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
      ),
    );
  }

  Widget _start() => _columns(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _caption(creating ? 'SINGLES' : 'OFFLINE CAREER   /   01'),
        _heading(creating ? 'Your player' : 'The Last Court', 36),
        if (creating) ...[
          const _T(
            'Start at world no. 500 with \$100 and a borrowed racket. Earn a national shirt and fight for the top spot.',
            style: TextStyle(color: _muted, height: 1.5),
          ),
          TextField(
            controller: name,
            maxLength: 18,
            decoration: InputDecoration(
              labelText: _tr('Player name'),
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
                        child: _T(
                          '${_flag(c)}  ${_country(c)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => nation = v!),
                ),
              ),
              const SizedBox(width: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'MS', label: _T('Men')),
                  ButtonSegment(value: 'WS', label: _T('Women')),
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
              ButtonSegment(value: false, label: _T('Right-handed')),
              ButtonSegment(value: true, label: _T('Left-handed')),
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
                    creating = false;
                    await _loadProfiles();
                    await read(owner);
                    name.clear();
                    if (mounted) await firstNight();
                  }),
          ),
        ] else ...[
          if (slots.length > 1)
            const _T('Choose one player to keep using for your career.'),
          for (final slot in slots)
            _box([
              _caption(
                "${slot['nation']}   /   ${slot['division']}     •     #${slot['world_rank']}",
              ),
              Text(
                slot.str('display_name'),
                style: const TextStyle(
                  fontSize: 24,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w900,
                ),
              ),
              _cta(
                "Continue   ·   Week ${slot['week_no']}",
                () => run(() => read(slot.str('id'))),
              ),
            ]),
        ],
      ],
    ),
    _portrait(),
  );
  Widget _portrait() => Material(
    shape: _cut,
    clipBehavior: Clip.antiAlias,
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
    return switch (tab) {
      0 => ListView(
        key: ValueKey('home${s.week}'),
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [_home(s)],
      ),
      1 => _Calendar(key: ValueKey(s.week), menu: this, season: s),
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
                    label: _T(cat),
                    selected: category == cat,
                    onSelected: (_) => setState(() => category = cat),
                  ),
              ],
            ),
          ),
          if (s.chapter >= 5 && tab == 2 && category == 'Kit')
            SwitchListTile(
              title: const _T('National shirt'),
              subtitle: const _T(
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
                mainAxisExtent: 286,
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
            onTap: () => _profile(context, s, r),
            tileColor: r['athlete'] == 'SELF'
                ? const Color(0xff12617a)
                : i.isEven
                ? _panel
                : navy,
            leading: _caption("#${r['rank']}"),
            title: Text("${_flag(r.str('nation'))}   ${r['name']}"),
            subtitle: _T("Race  ${r['race']}"),
            trailing: _T("${r['points']} pts"),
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
          _cta('Tournament archive', () => _archives(s), primary: false),
          const SizedBox(height: 12),
          _keepsakes(s),
          const SizedBox(height: 18),
          _caption('RECENT ACTIVITY'),
          if (s.logs.isEmpty) const _T('Your first tournament awaits.'),
          for (final r in s.logs)
            ListTile(
              onTap: _logAction(s, r),
              title: _T("Week ${r['week_no']}   ·   ${r['kind']}"),
              subtitle: _T(_log(r)),
            ),
        ],
      ),
    };
  }

  static const _rewards = [
    (Icons.key_rounded, 'Court six key'),
    (Icons.confirmation_number_outlined, 'Return ticket'),
    (Icons.assignment_outlined, 'Scout’s notes'),
    (Icons.mail_outline, 'Trials invitation'),
    (Icons.checkroom, 'National shirt & passport'),
    (Icons.flight_takeoff, 'The misspelled sign'),
    (Icons.event_seat_outlined, 'Volunteer’s tally sheet'),
    (Icons.back_hand_outlined, 'Spare grip'),
    (Icons.watch_outlined, 'Qualifier wristband'),
    (Icons.photo_camera_outlined, 'Team photo'),
    (Icons.sports_tennis, 'Practice racket'),
    (Icons.flag_outlined, 'Team bench towel'),
    (Icons.calendar_view_week, 'Four-week planner'),
    (Icons.menu_book_outlined, 'Rival’s notebook'),
    (Icons.leaderboard_outlined, 'Cut-line clipping'),
    (Icons.train_outlined, 'Late train ticket'),
    (Icons.shield_outlined, 'World Crest'),
    (Icons.dry_cleaning_outlined, 'White jacket'),
    (Icons.lightbulb_outline, 'Floodlight pass'),
    (Icons.military_tech_outlined, 'Games medal'),
    (Icons.emoji_events_outlined, 'Crown trophy'),
    (Icons.crop_portrait, 'Framed draw sheet'),
    (Icons.directions_bus_outlined, 'Tuesday bus video'),
    (Icons.vpn_key_outlined, 'The key, handed on'),
  ];

  Widget _keepsakes(Season s) {
    RowData? milestone(int id) {
      for (final r in s.milestones) {
        if (jsonDecode(r.str('payload_json'))['chapter'] == id) return r;
      }
      return null;
    }

    return _box([
      for (final (i, a) in _acts.indexed) ...[
        _caption('ACT ${a.numeral}   /   ${a.title.toUpperCase()}'),
        for (int id = a.first; id <= a.last; id++)
          () {
            final reward = _rewards[id - 1];
            final done = id <= s.chapter;
            final row = milestone(id);
            final chapter = s.chapters[id - 1];
            return ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(
                done ? reward.$1 : Icons.lock_outline,
                color: done ? lime : _muted,
              ),
              title: _T(
                id == 22 && !done && s.chapter >= 18
                    ? 'Empty frame'
                    : reward.$2,
              ),
              subtitle: _T(
                row != null
                    ? _log(row)
                    : "Chapter $id   ·   ${chapter['title']}",
              ),
              trailing: id == 5 && s.chapter >= 5
                  ? IconButton(
                      tooltip: _tr('Open kit'),
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: () => setState(() {
                        tab = 2;
                        category = 'Kit';
                      }),
                    )
                  : null,
            );
          }(),
        if (i < _acts.length - 1) const SizedBox(height: 6),
      ],
      if (s.keepsakes.isNotEmpty) ...[
        _caption('FOUND ALONG THE WAY'),
        for (final text in s.keepsakes.values)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: const Icon(Icons.star_outline, color: lime),
            title: _T(text),
          ),
      ],
    ]);
  }

  VoidCallback? _logAction(Season s, RowData row) {
    final token = row.str('token');
    final body = jsonDecode(row.str('payload_json'));
    final id = token.startsWith('h2h/')
        ? token.substring(4)
        : body['opponentId'];
    if (id == null) return null;
    final athlete = s.table.where((r) => r['athlete'] == id).firstOrNull;
    if (athlete != null) return () => _profile(context, s, athlete);
    return null;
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
                const _T(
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
                  child: const _T('Close'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _draw(Season s) => _broadcast(context, s, s.event!, saved: saved);
  Future<void> _archives(Season s) async {
    final entries = await s.archives();
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const _T('Tournament archive'),
        content: SizedBox(
          width: 460,
          child: ListView(
            shrinkWrap: true,
            children: [
              if (entries.isEmpty) const _T('Your first tournament awaits.'),
              for (final e in entries)
                ListTile(
                  title: _T(e.str('name')),
                  subtitle: _T("Week ${e['week_no']}"),
                  trailing: const Icon(Icons.account_tree),
                  onTap: () async {
                    final draw = await s.archivedDraw(e.numAt('week_no'));
                    if (ctx.mounted) _broadcast(ctx, s, e, archive: draw);
                  },
                ),
            ],
          ),
        ),
        actions: [const CloseButton()],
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
                _T(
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
                  _T(drill.tip, style: const TextStyle(color: _muted)),
                ],
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: _T(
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
      final missing = Season.xpFor(event.numAt('level')) - s.p.numAt('xp');
      widgets.add(
        _T('Level ${event["level"]} required   ·   $missing XP to go'),
      );
    }
    if (s.gate(event) case final String why when why.startsWith('Reach top')) {
      final options =
          s.events
              .where(
                (e) =>
                    e.numAt('week') >= s.day &&
                    e.numAt('week') < event.numAt('week') &&
                    e.numAt('points') > 0 &&
                    (s.gate(e) ?? 'Week').startsWith('Week'),
              )
              .toList()
            ..sort((a, b) => b.numAt('points') - a.numAt('points'));
      widgets.add(
        _T(
          options.isEmpty
              ? '$why   ·   No open event before the cut. Defend your points next window.'
              : '$why   ·   Points still in reach: ${options.take(2).map((e) => "${e['name']} W${e['week']}").join('  ·  ')}',
        ),
      );
    }
    if (s.fitness < event.numAt('fitness')) {
      widgets.add(
        _T('Fitness ${event["fitness"]} required   ·   Rest or use a drink'),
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
        _T(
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
              _athleteBanner(context, s, s.rival),
              _T(
                "${s.rival['nation']}   ·   ${s.rival['style']}   ·   Rating ${s.rival['rating']}   ·   ${s.rival['hand'] == 'L' ? 'Left-handed' : 'Right-handed'}",
              ),
              if (s.h2h[s.rival['id']] case final RowData h)
                _T(
                  "Head to head   ${h['w']}–${h['l']}${h['ai'] != null ? '   ·   They remember your last match' : ''}",
                  style: const TextStyle(color: _muted),
                ),
              if (s.draw['prep'] == 'video' &&
                  s.rival['style'] == s.goal['opponent'])
                _T(
                  "You studied them on tape. Their ${s.rival['style']} pattern holds no surprise.",
                  style: const TextStyle(color: lime),
                ),
              if (s.groupOutlook()
                  case final List<(String, String)> outlook) ...[
                _caption('BEFORE THE LAST GROUP MATCH', _muted),
                for (final (result, verdict) in outlook)
                  _T('$result   ·   $verdict'),
              ],
              if (s.draw['lesson'] case final String lesson
                  when lesson.isNotEmpty)
                _T(switch (lesson) {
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
                _T("Saved score   ${saved!['a']} – ${saved!['b']}"),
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
                        child: InkWell(
                          onTap: () => _profile(context, s, r),
                          child: _T(
                            r.str('alias'),
                            style: TextStyle(
                              color: r['id'] == 'SELF' ? lime : white,
                            ),
                          ),
                        ),
                      ),
                      _T(
                        "${r['wins']} W    Δ ${r['diff']}    ${r['points']} pts",
                      ),
                    ],
                  ),
              ],
              _cta('View draw', () => _draw(s), primary: false),
              if (saved == null && e['tier'] != 'Nations')
                TextButton(
                  onPressed: () async {
                    final ok = await _choose(
                      'Withdraw from ${e['name']}?',
                      s.gameNo == 0
                          ? 'You leave before your first match. The fee is not refunded and nothing is paid.'
                          : 'The fee is not refunded. You keep the last completed round, at most the round of 32 share, and this cannot complete a chapter.',
                      [('leave', 'Withdraw')],
                    );
                    if (ok == 'leave') {
                      await change(s.withdraw, home: true);
                    }
                  },
                  child: const _T('Withdraw'),
                ),
              if (s.draw['stage'] == 'Knockout')
                _T('${(log(s.fieldSize) / ln2).round()} wins to the title'),
              for (final (i, line) in (s.draw['results'] as List).indexed)
                Builder(
                  builder: (_) {
                    final rounds = s.draw['rounds'] as List?;
                    final linesPerRound = e['tier'] == 'Nations' ? 2 : 1;
                    final resultCount = (s.draw['results'] as List).length;
                    final legacy =
                        resultCount ~/ linesPerRound - (rounds?.length ?? 0);
                    final j = i ~/ linesPerRound - legacy;
                    final opponent = j < 0
                        ? null
                        : rounds?.elementAtOrNull(j)?['matches'][0]['b'];
                    return InkWell(
                      onTap: opponent == null
                          ? null
                          : () => _profile(context, s, opponent),
                      child: _T('$line'),
                    );
                  },
                ),
            ])
          else ...[
            _box([
              _caption(
                s.chapter == 24
                    ? 'ENDLESS TOUR'
                    : "CHAPTER ${s.chapter + 1}    /    ${goal['tier'] == 'ANY' ? 'RANKING' : goal['tier']}",
              ),
              _heading(
                s.chapter == 24 ? 'Endless Tour' : goal.str('title'),
                28,
              ),
              LinearProgressIndicator(value: s.chapter / 24, color: lime),
              _T(
                '${s.chapter} / 24 milestones complete',
                style: const TextStyle(color: _muted),
              ),
              _T(
                s.chapter == 24
                    ? 'The key has a new keeper. Every chapter is complete. Your locker, titles and ranking carry on.'
                    : goal.str('scene'),
                style: const TextStyle(height: 1.38, color: _muted),
              ),
              if (s.chapter < 24)
                _T(
                  "Goal   ·   ${_goals[goal['target']] ?? goal['target']}${goal['tier'] == 'ANY' ? '' : ' at ${goal['tier']}'}      Bonus   ·   \$${goal['bonus']}",
                ),
              if (s.chapter == 23)
                _T(
                  'Weeks at #1   ·   ${s.p['streak']} / 13',
                  style: const TextStyle(color: lime),
                ),
              if (upcoming != null) ...[
                _T("Next   ·   ${upcoming['name']}   W${upcoming['week']}"),
                ..._prepare(s, upcoming),
              ] else if (s.chapter < 22 && goal['tier'] != 'ANY')
                _T(
                  "No ${goal['tier']} event is left this season. Skip ahead or play other events for points.",
                  style: const TextStyle(color: _muted),
                ),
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
            if (_planAhead(s)) ...[
              _cta(
                'Skip to the next chapter event',
                busy ? null : () => skipTo(s),
                primary: today.every((row) => s.gate(row) != null),
              ),
              _cta(
                'Plan next cycle',
                () => run(() => planCycle(s)),
                primary: false,
              ),
            ],
            if (!today.any((r) => r['id'] == 'T00-01'))
              () {
                final night = s.events.firstWhere((r) => r['id'] == 'T00-01');
                final why = s.gate(night);
                return _cta(
                  why == null
                      ? 'Rematch Night   ·   Free'
                      : 'Rematch Night   ·   $why',
                  why == null
                      ? () => change(() => s.enter(night), home: true)
                      : null,
                  primary:
                      why == null && today.every((row) => s.gate(row) != null),
                );
              }(),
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
            _athleteBanner(context, s, s.self),
            _T(
              "${s.leftHanded ? 'Left-handed' : 'Right-handed'}   ·   World #${s.p['world_rank']}   ·   Lv. ${s.level}   ·   ${s.p['xp']} XP",
            ),
            LinearProgressIndicator(value: s.fitness / 100, color: lime),
            _T(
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
          if (e == null && s.chapter >= 6) _fourWeeks(s),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
            title: const _T('Crowd noise'),
            subtitle: const _T('Applause and sighs in career matches'),
            value: !_CareerMatch.crowdMuted,
            onChanged: (on) {
              setState(() => _CareerMatch.crowdMuted = !on);
              SharedPreferencesAsync().setBool('crowd_muted', !on);
            },
          ),
          _box([
            _caption('LUCKY SPIN    /    ${s.tickets} TICKETS'),
            _T('${3 - s.matchCount % 3} more matches for a ticket'),
            _cta('Spin wheel', () => _wheel(s), primary: false),
          ]),
          if (review != null)
            _box([
              _caption('LAST POINTS LOST'),
              InkWell(
                onTap: _logAction(s, review),
                child: _T(review.str('kind')),
              ),
              _T(_log(review)),
            ]),
          if (last != null)
            _box([_caption(last.str('kind').toUpperCase()), _T(_log(last))]),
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

  Widget _event(Season s, RowData r) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: _Fixture(menu: this, season: s, event: r),
  );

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
                  child: const _T('Drag to rotate    ·    Close'),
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
      _T(
        item.str('name'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: _T(
          drink
              ? "Fitness +${item['recovery']}"
              : "P +${item['power']}    A +${item['accuracy']}    E +${item['endurance']}",
          maxLines: 1,
        ),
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
