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
      final compact = c.maxWidth < 640;
      final h = c.maxHeight;
      final stage = _Turntable(model, s.leftHanded);
      Widget side(List<Widget> children) => ListView(
        padding: const EdgeInsets.symmetric(vertical: 10),
        children: children,
      );
      final player = _player(s);
      final tour = _tour(s);
      if (compact) {
        return side([player, SizedBox(height: 290, child: stage), tour]);
      }
      return Row(
        children: [
          Expanded(flex: 30, child: side([player])),
          Expanded(
            flex: 33,
            child: Column(
              children: [
                Expanded(child: stage),
                if (h > 390)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 22),
                    child: _caption('DRAG TO ROTATE', _aqua),
                  ),
              ],
            ),
          ),
          Expanded(flex: 37, child: side([tour])),
        ],
      );
    },
  );

  Widget _player(Season s) {
    final level = s.level;
    final xp = s.p.numAt('xp');
    final start = Season.xpFor(level);
    final end = Season.xpFor(level + 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _box([
          _caption(
            'WORLD #${s.p['world_rank']}   /   ${s.woman ? "WOMEN" : "MEN"}',
            _aqua,
          ),
          InkWell(
            onTap: () => _profile(context, s, s.self),
            child: Row(
              children: [
                Text(_flag(s.p.str('nation'))),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    s.p.str('display_name'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: _aqua),
              ],
            ),
          ),
          _meter(
            'Level $level',
            level == 60 ? 'MAX' : '${xp - start}/${end - start} XP',
            level == 60 ? 1 : (xp - start) / (end - start),
            _aqua,
          ),
          _meter(
            'Fitness',
            '${s.fitness}%',
            s.fitness / 100,
            s.fitness >= 40 ? lime : _gold,
          ),
          if (s.fitness < 100)
            TextButton.icon(
              onPressed: () => go(3, gear: 'Drink'),
              icon: const Icon(Icons.local_drink_outlined),
              label: const _T('Recovery'),
            ),
        ]),
        _box([
          _caption('ON COURT'),
          for (final key in _gearIcons.keys.where((k) => k != 'Drink'))
            () {
              final item = s.items
                  .where((it) => it['equipped'] == key)
                  .firstOrNull;
              return InkWell(
                onTap: () => go(3, gear: key),
                child: Row(
                  children: [
                    Icon(_gearIcons[key], size: 21, color: _aqua),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _T(
                            key,
                            style: const TextStyle(fontSize: 11, color: _muted),
                          ),
                          _T(
                            key == 'Kit' && s.teamKit
                                ? 'National shirt'
                                : item?.str('name') ??
                                      (key == 'Accessory'
                                          ? 'None'
                                          : 'Starter gear'),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 16, color: _muted),
                  ],
                ),
              );
            }(),
          _cta('Locker', () => go(2), primary: false),
        ]),
        IconButton(
          tooltip: _tr('Crowd noise'),
          icon: Icon(
            _CareerMatch.crowdMuted ? Icons.volume_off : Icons.volume_up,
          ),
          onPressed: toggleCrowd,
        ),
      ],
    );
  }

  Widget _tour(Season s) {
    final choices =
        s.events
            .where((e) => s.registrationOpen(e) && s.gate(e) == null)
            .toList()
          ..sort((a, b) => b.numAt('points').compareTo(a.numAt('points')));
    final target = s.events
        .where((e) => e['tier'] == s.goal['tier'] && e.numAt('week') >= s.day)
        .firstOrNull;
    final e = target ?? choices.firstOrNull;
    final active = s.event;
    final open = e != null && s.gate(e) == null;
    final wait = e == null ? 0 : e.numAt('week') - s.day;
    final missing = e != null
        ? s.requirements(e).where((r) => r.failure != null).firstOrNull
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _caption('YEAR ${s.year}    /    WEEK ${s.day}', _aqua),
        if (active != null)
          _matchPanel(s, active)
        else
          _box([
            _caption(target != null ? 'NEXT MILESTONE' : 'PLAY THIS WEEK'),
            if (e != null) ...[
              _heading(e.str('name'), 25),
              _T(
                "${e['tier']}   ·   ${s.cost(e) == 0 ? 'Free' : 'Fee \$${s.cost(e)}'}   ·   Winner \$${e['prize']}",
              ),
              if (target != null)
                _T(
                  _goals[s.goal['target']]!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _gold,
                  ),
                ),
              if (wait > 0)
                _caption(
                  wait == 1 ? 'OPENS NEXT WEEK' : 'OPENS IN $wait WEEKS',
                  _aqua,
                ),
              if (missing != null) ...[
                _T(
                  "${_Fixture.labels[missing.key]}   ${missing.value}",
                  style: const TextStyle(color: _gold),
                ),
                if (_gearCategory.containsKey(missing.key))
                  _cta('Store', () => prepareFor(missing.key)),
              ],
              if (open)
                _cta('Register now', () => _enter(s, e))
              else if (wait > 0 && missing == null)
                _cta('Advance to event', () => advanceTo(s, e, s.week + wait))
              else if (choices.isNotEmpty)
                _cta(
                  "Enter ${choices.first['name']}",
                  () => _enter(s, choices.first),
                ),
            ] else
              const _T('Rest before competing'),
            _nav('Calendar', Icons.calendar_month_rounded, false, () => go(1)),
          ], color: const Color(0xff15496b)),
        if (active != null)
          _nav('Calendar', Icons.calendar_month_rounded, false, () => go(1)),
        _box([
          InkWell(
            onTap: () => go(6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                _caption(
                  s.chapter >= 24
                      ? 'ENDLESS TOUR'
                      : 'CHAPTER ${s.chapter + 1}    /    24',
                  _gold,
                ),
                _T(
                  s.chapter == 24
                      ? 'All milestones complete'
                      : "${s.goal['tier'] == 'ANY' ? 'Rankings' : s.goal['tier']}   ·   ${_goals[s.goal['target']]}",
                ),
                if (s.chapter == 23)
                  _T("Weeks at #1   ·   ${s.p['streak']} / 13"),
                Row(
                  spacing: 2,
                  children: [
                    for (int i = 0; i < 24; i++)
                      Expanded(
                        child: Container(
                          height: 7,
                          color: i < s.chapter
                              ? _gold
                              : i == s.chapter
                              ? lime
                              : const Color(0xff32506b),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          _nav(
            'Tournament archive',
            Icons.emoji_events_outlined,
            false,
            () => go(5),
            minor: true,
          ),
        ]),
        if (active == null)
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(
                onPressed: () => change(() => s.activity('Rest')),
                child: const _T('Rest one week (+45)'),
              ),
              TextButton(
                onPressed: s.fitness < 8 && s.freeCourts == 0
                    ? null
                    : () => run(weeklyTraining),
                child: const _T('Train +60 XP'),
              ),
            ],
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

Widget _meter(String label, String value, double progress, Color color) =>
    Column(
      spacing: 5,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          children: [
            _T(label, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
                fontSize: 13,
              ),
            ),
          ],
        ),
        LinearProgressIndicator(
          value: progress.clamp(0, 1),
          color: color,
          minHeight: 6,
          backgroundColor: const Color(0xff324e64),
        ),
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
