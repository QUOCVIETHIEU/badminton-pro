part of 'main.dart';

const _gold = Color(0xffffcf64);
const _gearIcons = {
  'Racket': Icons.sports_tennis,
  'Kit': Icons.checkroom,
  'Shoes': Icons.directions_run,
  'Accessory': Icons.watch_outlined,
  'Drink': Icons.local_drink_outlined,
};

String _place(String? result) => switch (result) {
  'WIN' => 'Champion',
  'F' => 'Runner-up',
  'BRONZE' => 'Bronze medal',
  'GROUP' => 'Group stage',
  'QUAL' => 'Qualifier',
  'WD' => 'Withdrawn',
  'SF' => 'Semifinal',
  'QF' => 'Quarterfinal',
  _ => result ?? '',
};

extension _Hub on _CareerMenuState {
  Widget _home(Season s) => LayoutBuilder(
    builder: (context, c) {
      final portrait = c.maxHeight > c.maxWidth * 1.18;
      final stage = _Turntable(model, s.leftHanded);
      final player = _player(s);
      final tour = _tour(s);
      final left = Row(
        children: [
          Expanded(flex: 28, child: player),
          Expanded(flex: portrait ? 26 : 35, child: stage),
        ],
      );
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: portrait ? 900 : 560),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: portrait
                ? Column(
                    spacing: 8,
                    children: [
                      Expanded(child: left),
                      Expanded(child: tour),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(flex: 63, child: left),
                      Expanded(flex: 37, child: tour),
                    ],
                  ),
          ),
        ),
      );
    },
  );

  Widget _player(Season s) {
    final level = s.level;
    final start = Season.xpFor(level), end = Season.xpFor(level + 1);
    final earned = s.p.numAt('xp') - start;
    final outfit = _outfit(s);
    Widget kit(String key) {
      final finish = outfit[key];
      final item = s.items.where((i) => i['equipped'] == key).firstOrNull;
      final title = key == 'Kit' && s.teamKit
          ? 'National shirt'
          : item?.str('name') ?? (key == 'Accessory' ? 'None' : 'Starter gear');
      return Expanded(
        child: Material(
          color: const Color(0xb907192e),
          shape: _cut.copyWith(
            side: const BorderSide(color: Color(0x444ba6c8)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => go(3, gear: key),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(5, 4, 5, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 3,
                    child: finish == null
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Icon(_gearIcons[key], color: _muted),
                          )
                        : RepaintBoundary(
                            child: CustomPaint(
                              painter: _ProductMesh(key, finish, _aqua),
                            ),
                          ),
                  ),
                  Expanded(
                    flex: 2,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _T(
                        title,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _ice,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _slot(
            7,
            _caption(
              'WORLD #${s.p['world_rank']}   /   ${s.woman ? "WOMEN" : "MEN"}',
              _aqua,
            ),
          ),
          Expanded(
            flex: 14,
            child: InkWell(
              onTap: () => _profile(context, s, s.self),
              child: Row(
                children: [
                  Text(_flag(s.p.str('nation'))),
                  const SizedBox(width: 5),
                  Expanded(child: _playerName(s.p.str('display_name'))),
                  const Icon(Icons.chevron_right, color: _aqua, size: 16),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 12,
            child: _meter(
              'Level $level',
              level == 60 ? 'MAX' : '$earned/${end - start} XP',
              level == 60 ? 1 : earned / (end - start),
              _aqua,
            ),
          ),
          Expanded(
            flex: 13,
            child: Tooltip(
              message: _tr('Recovery'),
              child: InkWell(
                onTap: () => go(3, gear: 'Drink'),
                child: _meter(
                  'Fitness',
                  '${s.fitness}%  +',
                  s.fitness / 100,
                  s.fitness >= 40 ? lime : _gold,
                ),
              ),
            ),
          ),
          const Spacer(flex: 2),
          Expanded(
            flex: 23,
            child: Row(
              spacing: 6,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [kit('Racket'), kit('Kit')],
            ),
          ),
          const SizedBox(height: 5),
          Expanded(
            flex: 23,
            child: Row(
              spacing: 6,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [kit('Shoes'), kit('Accessory')],
            ),
          ),
          Expanded(
            flex: 15,
            child: Row(
              spacing: 5,
              children: [
                Expanded(child: _hubButton('Locker', () => go(2))),
                Tooltip(
                  message: _tr('Crowd noise'),
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      _CareerMatch.crowdMuted
                          ? Icons.volume_off
                          : Icons.volume_up,
                      size: 19,
                    ),
                    onPressed: toggleCrowd,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tour(Season s) {
    final active = s.event;
    final choices =
        s.events
            .where((e) => s.registrationOpen(e) && s.gate(e) == null)
            .toList()
          ..sort((a, b) => b.numAt('points').compareTo(a.numAt('points')));
    final target = s.events
        .where((e) => e['tier'] == s.goal['tier'] && e.numAt('week') >= s.day)
        .firstOrNull;
    final e = target ?? choices.firstOrNull;
    final wait = e == null ? 0 : e.numAt('week') - s.day;
    final missing = e == null
        ? null
        : s.requirements(e).where((r) => r.failure != null).firstOrNull;
    final canWithdraw =
        active != null && saved == null && active['tier'] != 'Nations';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 70,
          child: _hubPanel([
            Expanded(
              flex: 9,
              child: Row(
                children: [
                  Expanded(
                    child: _fit(
                      _caption(
                        active != null
                            ? 'IN COMPETITION'
                            : target != null
                            ? 'NEXT MILESTONE'
                            : 'PLAY THIS WEEK',
                        _aqua,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: _fit(
                      _T(
                        'Year ${s.year}  /  Week ${s.day}',
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (active != null) ...[
              _slot(14, _heading(active.str('name'), 30)),
              Expanded(
                flex: 10,
                child: Row(
                  children: [
                    Expanded(
                      child: _fit(
                        _T(
                          s.round,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _ice,
                          ),
                        ),
                      ),
                    ),
                    if (saved != null)
                      Flexible(
                        child: _fit(
                          Text(
                            "${saved!['a']}  –  ${saved!['b']}",
                            style: const TextStyle(
                              color: lime,
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Expanded(flex: 22, child: _athleteBanner(context, s, s.rival)),
              const SizedBox(height: 4),
              Expanded(
                flex: 16,
                child: _hubButton(
                  saved == null ? 'Play match' : 'Continue match',
                  () => play(s),
                  primary: true,
                ),
              ),
              Expanded(
                flex: 14,
                child: Row(
                  spacing: 5,
                  children: [
                    Expanded(
                      child: _hubButton(
                        'View draw',
                        () => _broadcast(context, s, active, saved: saved),
                      ),
                    ),
                    if (canWithdraw)
                      Expanded(
                        child: _hubButton(
                          'Withdraw',
                          () => _withdraw(s, active),
                        ),
                      ),
                  ],
                ),
              ),
            ] else ...[
              if (e != null) ...[
                _slot(14, _heading(e.str('name'), 30)),
                _slot(
                  9,
                  _T(
                    "${e['tier']}   ·   ${s.cost(e) == 0 ? 'Free' : 'Fee \$${s.cost(e)}'}   ·   Winner \$${e['prize']}",
                  ),
                ),
                _slot(
                  8,
                  _caption(
                    wait > 0
                        ? wait == 1
                              ? 'OPENS NEXT WEEK'
                              : 'OPENS IN $wait WEEKS'
                        : 'REGISTRATION OPEN',
                    wait > 0 ? _aqua : lime,
                  ),
                ),
                if (missing != null)
                  Expanded(
                    flex: 12,
                    child: InkWell(
                      onTap: () => prepareFor(missing.key),
                      child: _fit(
                        _T(
                          "${_Fixture.labels[missing.key]}   ${missing.value}  ›",
                          style: const TextStyle(color: _gold),
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  flex: 17,
                  child: missing == null
                      ? wait > 0
                            ? _hubButton(
                                'Advance to event',
                                () => advanceTo(s, e, s.week + wait),
                                primary: true,
                              )
                            : _hubButton(
                                'Register now',
                                () => _enter(s, e),
                                primary: true,
                              )
                      : choices.isNotEmpty
                      ? _hubButton(
                          "Enter ${choices.first['name']}",
                          () => _enter(s, choices.first),
                          primary: true,
                        )
                      : _hubButton(
                          _prepLabel(missing.key),
                          () => prepareFor(missing.key),
                        ),
                ),
              ] else
                _slot(25, const _T('Rest before competing')),
              Expanded(
                flex: 14,
                child: Row(
                  spacing: 5,
                  children: [
                    Expanded(
                      child: _hubButton(
                        'Rest  +45',
                        () => change(() => s.activity('Rest')),
                      ),
                    ),
                    Expanded(
                      child: _hubButton(
                        'Train +60 XP',
                        s.fitness < 8 && s.freeCourts == 0
                            ? null
                            : () => run(weeklyTraining),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ], tint: const Color(0xff113f62)),
        ),
        const SizedBox(height: 5),
        Expanded(
          flex: 19,
          child: InkWell(
            onTap: () => go(6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _slot(
                  4,
                  _caption(
                    s.chapter >= 24
                        ? 'ENDLESS TOUR'
                        : 'CHAPTER ${s.chapter + 1}    /    24',
                    _gold,
                  ),
                ),
                _slot(
                  5,
                  _T(
                    s.chapter == 24
                        ? 'All milestones complete'
                        : "${s.goal['tier'] == 'ANY' ? 'Rankings' : s.goal['tier']}   ·   ${_goals[s.goal['target']]}${s.chapter == 23 ? '   ${s.p['streak']}/13' : ''}",
                  ),
                ),
                Expanded(
                  child: Row(
                    spacing: 2,
                    children: [
                      for (int i = 0; i < 24; i++)
                        Expanded(
                          child: Container(
                            height: 4,
                            color: i < s.chapter
                                ? _gold
                                : i == s.chapter
                                ? lime
                                : const Color(0xff32506b),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 15,
          child: Row(
            spacing: 5,
            children: [
              Expanded(child: _hubButton('Calendar', () => go(1))),
              Expanded(child: _hubButton('Journal', () => go(5))),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _podium(Season old, Season now) async {
    final row = (await now.archives())
        .where((r) => r['week_no'] == old.week)
        .firstOrNull;
    if (row == null || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: navy,
        child: SingleChildScrollView(
          child: SizedBox(
            width: 410,
            child: _box([
              const Icon(Icons.emoji_events_rounded, size: 52, color: _gold),
              _heading(row.str('name')),
              _caption(_place(row['result']).toUpperCase(), _gold),
              _T(
                "+${now.p.numAt('xp') - old.p.numAt('xp')} XP   ·   +\$${now.money - old.money}   ·   World #${now.p['world_rank']}",
              ),
              if (row['payload_json'] != null) _T(_payout(row)),
              if (now.chapter > old.chapter)
                _caption('MILESTONE CLEARED  ·  ${now.chapter}/24'),
              _cta('Continue', () => Navigator.pop(ctx)),
            ]),
          ),
        ),
      ),
    );
  }
}

String _payout(RowData e, {bool showPrize = false}) {
  final data = jsonDecode(e.str('payload_json')) as RowData;
  if (data['points'] == null) return data.str('summary');
  final prize = showPrize ? "+\$${data['prize']}  ·  " : '';
  return "$prize+${data['points']} pts ${data['reward'] ?? ''}";
}

Widget _fit(Widget child) => FittedBox(
  fit: BoxFit.scaleDown,
  alignment: Alignment.centerLeft,
  child: child,
);
Widget _slot(int units, Widget child) =>
    Expanded(flex: units, child: _fit(child));

Widget _playerName(String name) => SizedBox(
  height: 34,
  child: _fit(
    Text(
      name,
      maxLines: 1,
      softWrap: false,
      style: const TextStyle(
        fontWeight: FontWeight.w900,
        fontSize: 27,
        fontStyle: FontStyle.italic,
      ),
    ),
  ),
);

Widget _hubPanel(List<Widget> children, {Color tint = _panel}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  decoration: ShapeDecoration(
    shape: _cut.copyWith(side: const BorderSide(color: Color(0x774ea8df))),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [tint, const Color(0xf209172b)],
    ),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  ),
);

Widget _hubButton(String title, VoidCallback? action, {bool primary = false}) {
  final icon = switch (title) {
    'Journal' => Icons.emoji_events_outlined,
    'Locker' => Icons.checkroom,
    'Calendar' => Icons.calendar_month_outlined,
    'View draw' => Icons.account_tree_outlined,
    'Withdraw' => Icons.logout,
    _ => null,
  };
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: TextButton(
      style: TextButton.styleFrom(
        shape: _cut,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 5),
        foregroundColor: primary ? navy : _ice,
        backgroundColor: primary ? lime : const Color(0x56173553),
        side: primary ? null : const BorderSide(color: Color(0x384897c0)),
      ),
      onPressed: action,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: _aqua),
              const SizedBox(width: 6),
            ],
            _T(
              title,
              style: TextStyle(
                fontWeight: primary ? FontWeight.w900 : FontWeight.w600,
                fontSize: primary ? 18 : 13,
                fontStyle: primary ? FontStyle.italic : FontStyle.normal,
              ),
            ),
            if (primary) ...[
              const SizedBox(width: 12),
              const Icon(Icons.double_arrow_rounded, size: 20),
            ],
          ],
        ),
      ),
    ),
  );
}

Widget _meter(String label, String value, double progress, Color color) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 4,
          child: Row(
            children: [
              Expanded(
                child: _fit(
                  _T(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: color,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: LinearProgressIndicator(
            borderRadius: BorderRadius.circular(6),
            value: progress.clamp(0, 1),
            color: color,
            backgroundColor: const Color(0xff324e64),
          ),
        ),
        const Spacer(),
      ],
    );

class _Turntable extends StatefulWidget {
  final Body model;
  final bool left;
  const _Turntable(this.model, this.left);
  @override
  State<_Turntable> createState() => _TurntableState();
}

class _TurntableState extends State<_Turntable> {
  double angle = -.24;
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (d) => setState(() => angle += d.delta.dx * .016),
      onDoubleTap: () => setState(() => angle = -.24),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -.32),
            radius: .73,
            colors: [Color(0xc941a5d1), Color(0x560d598f), Colors.transparent],
          ),
        ),
        child: ClipRect(
          child: CustomPaint(
            painter: Studio(
              widget.model,
              angle,
              false,
              mirrored: widget.left,
              stage: true,
            ),
            size: Size.infinite,
          ),
        ),
      ),
    ),
  );
}

class _History extends StatefulWidget {
  const _History(this.s);
  final Season s;
  @override
  State<_History> createState() => _HistoryState();
}

class _HistoryState extends State<_History> {
  late final rows = widget.s.archives();
  @override
  Widget build(BuildContext context) => FutureBuilder<List<RowData>>(
    future: rows,
    builder: (ctx, snap) {
      if (snap.hasError) {
        return const Center(child: _T('Could not load results'));
      }
      if (!snap.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final list = snap.data!;
      final titles = list.where((r) => r['result'] == 'WIN').length;
      return ListView.builder(
        itemCount: list.length + 1,
        itemBuilder: (_, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  _heading('Tournament archive'),
                  _caption(
                    'TITLES  $titles    /    ${widget.s.chapter} / 24 MILESTONES',
                    _gold,
                  ),
                  if (list.isEmpty) const _T('Your first tournament awaits.'),
                ],
              ),
            );
          }
          final r = list[i - 1], week = r.numAt('week_no');
          final win = r['result'] == 'WIN';
          return Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Material(
              shape: _cut,
              color: win ? const Color(0xff3e3827) : _panel,
              child: ListTile(
                onTap: () async {
                  final draw = await widget.s.archivedDraw(week);
                  if (ctx.mounted) _broadcast(ctx, widget.s, r, archive: draw);
                },
                leading: Icon(
                  win ? Icons.emoji_events : Icons.sports_tennis,
                  color: win ? _gold : _aqua,
                ),
                title: _T(
                  "${r['name']}    /    ${_place(r['result'])}",
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                subtitle: _T(
                  "Year ${(week - 1) ~/ 52 + 1}  ·  Week ${(week - 1) % 52 + 1}${r['payload_json'] == null ? '' : '    ${_payout(r, showPrize: true)}'}",
                ),
                trailing: const Icon(Icons.account_tree_outlined, color: _aqua),
              ),
            ),
          );
        },
      );
    },
  );
}
