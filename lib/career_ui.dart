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
        elevation: primary ? 5 : 2,
        shadowColor: primary ? lime.withAlpha(96) : Colors.black54,
        side: BorderSide(
          color: primary ? const Color(0xffefffb4) : const Color(0xff377292),
        ),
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
  int slotIndex = 0;
  Season? current;
  RowData? saved;
  bool busy = false;
  bool creating = false;
  static const _chosenProfile = 'career.selectedProfile';
  String? error;
  String nation = 'VN', division = 'MS', category = 'Racket';
  final name = TextEditingController();
  int tab = 0;
  void go(int page, {String? gear}) => setState(() {
    tab = page;
    if (gear != null) category = gear;
  });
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
    slotIndex = 0;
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
    model = pose(
      blue: true,
      woman: s.woman,
      lookId: s.lookId,
      time: 1,
      contact: const P(0, 0),
      shot: Shot.clear,
      detail: true,
      outfit: _outfit(s),
    ).body;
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
    if (!mounted) return;
    await read(s.id);
    if (mounted && current!.week != s.week) {
      tab = 0;
      await _podium(s, current!);
    }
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

  Future<void> _enter(Season s, RowData e) =>
      change(() => s.enter(e), home: true);

  Future<void> advanceTo(Season s, RowData event, int week) async {
    if (busy || s.event != null || week <= s.week) return;
    final ok = await _choose(
      event.str('name'),
      'Year ${(week - 1) ~/ 52 + 1}   ·   Week ${event['week']}\n\nSkip ${week - s.week} weeks without competing. No XP or prize money. Check eligibility on arrival.',
      [('go', 'Advance to event')],
    );
    if (!mounted || ok != 'go' || current != s) return;
    await run(() async {
      var cur = s;
      while (cur.week < week && mounted) {
        await cur.skipWeek();
        cur = await store!.load(s.id);
      }
      if (mounted) {
        await read(s.id);
        tab = 1;
      }
    });
  }

  void prepareFor(String key) {
    setState(() {
      final gear = _gearCategory[key];
      if (gear != null) category = gear;
      tab = gear != null
          ? 3
          : switch (key) {
              'chapter' => 6,
              'rank' || 'race' => 4,
              _ => 0,
            };
    });
  }

  void toggleCrowd() {
    setState(() => _CareerMatch.crowdMuted = !_CareerMatch.crowdMuted);
    SharedPreferencesAsync().setBool('crowd_muted', _CareerMatch.crowdMuted);
  }

  void back() {
    if (busy) return;
    if (tab != 0) {
      go(0);
      return;
    }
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
        body: Stack(
          fit: StackFit.expand,
          children: [
            const RepaintBoundary(
              child: CustomPaint(painter: _Stadium(), isComplex: true),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Column(
                    children: [
                      if (!creating ||
                          MediaQuery.viewInsetsOf(context).bottom == 0)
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
                                    MaterialPageRoute(
                                      builder: (_) => const Game(),
                                    ),
                                  ),
                                  icon: const Icon(Icons.bolt),
                                  label: const _T('Quick Match'),
                                ),
                              ] else ...[
                                Expanded(child: _navigation()),
                                const SizedBox(width: 8),
                                _caption('\$${s.money}'),
                              ],
                              const _Languages(),
                            ],
                          ),
                        ),
                      if (busy)
                        const LinearProgressIndicator(
                          minHeight: 2,
                          color: lime,
                        ),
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
                            child: s == null ? _start() : _content(s),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _start() => LayoutBuilder(
    builder: (context, c) {
      final portrait = c.maxWidth < 470 && c.maxHeight > c.maxWidth;
      final form = creating ? _creationForm() : _resumeForm();
      final preview = Column(
        children: [
          Expanded(
            child: Material(
              shape: _cut,
              clipBehavior: Clip.antiAlias,
              child: GestureDetector(
                onHorizontalDragUpdate: (d) =>
                    setState(() => angle += d.delta.dx * .015),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: Studio(
                    model,
                    angle,
                    creating && zoom,
                    mirrored: leftHanded,
                  ),
                ),
              ),
            ),
          ),
          if (creating)
            SizedBox(
              height: c.maxHeight < 300 ? 38 : 46,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => _cycleLook(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _caption('LOOK   $look / 12'),
                    ),
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => _cycleLook(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => setState(() => zoom = !zoom),
                    icon: Icon(zoom ? Icons.zoom_out : Icons.zoom_in),
                  ),
                ],
              ),
            ),
        ],
      );
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: portrait ? 900 : 510,
            maxWidth: 980,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: c.maxHeight < 310 ? 4 : 10),
            child: Flex(
              direction: portrait ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: c.maxWidth < 710 ? 12 : 26,
              children: [
                Expanded(flex: 55, child: form),
                Expanded(flex: 45, child: preview),
              ],
            ),
          ),
        ),
      );
    },
  );

  void _cycleLook(int delta) => setState(() {
    look = (look - 1 + delta) % 12 + 1;
    model = character();
  });

  Widget _creationForm() => LayoutBuilder(
    builder: (context, c) {
      final short = c.maxHeight < 320;
      final typing =
          MediaQuery.viewInsetsOf(context).bottom > 0 && c.maxHeight < 220;
      Widget choice(String label, bool selected, VoidCallback select) =>
          Expanded(
            child: TextButton(
              style: TextButton.styleFrom(
                shape: _cut,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                backgroundColor: selected ? _aqua : _panel,
                foregroundColor: selected ? navy : _ice,
                padding: const EdgeInsets.symmetric(horizontal: 5),
              ),
              onPressed: select,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (selected) const Icon(Icons.check_rounded, size: 16),
                    _T(
                      label,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
          );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: short ? 5 : 10,
        children: [
          if (!typing) ...[
            _slot(12, _caption('SINGLES')),
            _slot(23, _heading('Your player', 36)),
            _slot(
              13,
              const _T(
                'World #500   /   \$100   /   24 milestones',
                style: TextStyle(color: _muted),
              ),
            ),
          ],
          SizedBox(
            key: const ValueKey('playerName'),
            height: min(c.maxHeight, short ? 42.0 : 55.0),
            child: TextField(
              controller: name,
              maxLength: 18,
              textInputAction: TextInputAction.done,
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              style: TextStyle(
                fontSize: short ? 15 : 18,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                labelText: _tr('Player name'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                counterText: '',
                suffixText: '${name.text.characters.length}/18',
                suffixStyle: const TextStyle(fontSize: 11, color: _muted),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (!typing) ...[
            Expanded(
              flex: 26,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  Expanded(
                    flex: 2,
                    child: DropdownButton<String>(
                      isExpanded: true,
                      isDense: true,
                      value: nation,
                      items: [
                        for (final code in _countries.keys)
                          DropdownMenuItem(
                            value: code,
                            child: _T(
                              '${_flag(code)}  ${_country(code)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => nation = v!),
                    ),
                  ),
                  for (final (id, title) in [('MS', 'Men'), ('WS', 'Women')])
                    choice(
                      title,
                      division == id,
                      () => setState(() {
                        division = id;
                        model = character();
                      }),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 26,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  for (final left in [false, true])
                    choice(
                      left ? 'Left-handed' : 'Right-handed',
                      leftHanded == left,
                      () => setState(() {
                        if (leftHanded != left) angle = -angle;
                        leftHanded = left;
                      }),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 31,
              child: _hubButton(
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
                      }),
                primary: true,
              ),
            ),
          ] else
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  onPressed: () => FocusScope.of(context).unfocus(),
                  icon: const Icon(Icons.keyboard_hide),
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget _resumeForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 10,
    children: [
      _fit(_caption('OFFLINE CAREER   /   01')),
      _fit(_heading('RALLY COURT', 36)),
      if (slots.length > 1) ...[
        const _T('Choose one player to keep using for your career.'),
        DropdownButton<String>(
          isExpanded: true,
          value: slots[slotIndex].str('id'),
          items: [
            for (final slot in slots)
              DropdownMenuItem(
                value: slot.str('id'),
                child: _playerName(slot.str('display_name')),
              ),
          ],
          onChanged: (id) => setState(
            () => slotIndex = slots.indexWhere((r) => r['id'] == id),
          ),
        ),
      ],
      if (slots.isNotEmpty)
        _box([
          _caption(
            "${slots[slotIndex]['nation']}   /   ${slots[slotIndex]['division']}     •     #${slots[slotIndex]['world_rank']}",
          ),
          if (slots.length == 1) _playerName(slots.single.str('display_name')),
          _cta(
            "Continue   ·   Week ${slots[slotIndex]['week_no']}",
            () => run(() => read(slots[slotIndex].str('id'))),
          ),
        ]),
    ],
  );

  Widget _navigation() {
    final section = switch (tab) {
      0 => 0,
      2 || 3 => 3,
      _ => 6,
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 4,
        children: [
          for (final (i, label, icon) in [
            (0, 'Home', Icons.person_rounded),
            (6, 'Road', Icons.route_rounded),
            (3, 'Store', Icons.shopping_bag_rounded),
          ])
            _nav(label, icon, section == i, () => go(i)),
          const SizedBox(width: 4),
          _nav(
            'Rankings',
            Icons.leaderboard_rounded,
            tab == 4,
            () => go(4),
            minor: true,
          ),
        ],
      ),
    );
  }

  Widget _nav(
    String title,
    IconData icon,
    bool on,
    VoidCallback tap, {
    bool minor = false,
  }) => TextButton.icon(
    style: TextButton.styleFrom(
      backgroundColor: on ? const Color(0xff134260) : Colors.transparent,
      foregroundColor: on ? _aqua : _muted,
      shape: _cut,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      textStyle: TextStyle(
        fontWeight: FontWeight.w900,
        fontStyle: FontStyle.italic,
        fontSize: minor ? 13 : 15,
      ),
    ),
    icon: Icon(icon, size: 17),
    label: _T(title),
    onPressed: tap,
  );

  Widget _content(Season s) {
    if (tab == 0) return _home(s);
    if (tab == 2 || tab == 3) return _shop(s);
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 5,
            children: [
              for (final (i, label, icon) in [
                (6, 'Tour map', Icons.map_rounded),
                (1, 'Calendar', Icons.calendar_month),
                (5, 'Journal', Icons.emoji_events_rounded),
              ])
                _nav(label, icon, tab == i, () => go(i), minor: true),
              if (tab == 1)
                _nav(
                  'Locker',
                  Icons.checkroom,
                  false,
                  () => go(2),
                  minor: true,
                ),
            ],
          ),
        ),
        Expanded(
          child: switch (tab) {
            1 => _Calendar(key: ValueKey(s.week), menu: this, season: s),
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
              onCalendar: () => go(1),
            ),
            _ => _History(s),
          },
        ),
      ],
    );
  }

  Future<void> _withdraw(Season s, RowData e) async {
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
  }

  Future<void> weeklyTraining() async {
    if (!mounted) return;
    final s = current!;
    final progress = s.training;
    String label(_Drill drill) {
      final count = progress[drill.name]?.length ?? 0;
      final detail = count > 0 && count < 5
          ? 'Resume  ·  $count/5 played'
          : 'Goal  ${drill.target} of 5';
      return '${drill.title}   ·   $detail';
    }

    final choice = await showDialog<_Drill>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: navy,
        child: SingleChildScrollView(
          child: SizedBox(
            width: 450,
            child: _box([
              _caption('WEEK ${s.day}    /    +60 XP'),
              _heading('Weekly training', 24),
              _T(
                "Finish five feeds to spend one week${s.freeCourts > 0 ? ' on your free court' : ' and 8 Fitness'} for 60 XP. Paused drills expire at the end of this week.",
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
                child: const _T("Back to career"),
              ),
            ]),
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => Game._practiceGame(s, choice, true)),
    );
    if (!mounted) return;
    await read(s.id);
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
                  child: const _T('Drag to rotate    ·    Close'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
