part of 'main.dart';

const _gearCategory = {
  'racket': 'Racket',
  'shoes': 'Shoes',
  'kit': 'Kit',
  'accessory': 'Accessory',
};
String _prepLabel(String key) => _gearCategory.containsKey(key)
    ? 'Locker'
    : switch (key) {
        'chapter' => 'Road',
        'rank' || 'race' => 'Rankings',
        _ => 'Home',
      };

enum _Schedule { suggested, ready, all }

class _Calendar extends StatefulWidget {
  const _Calendar({super.key, required this.menu, required this.season});
  final _CareerMenuState menu;
  final Season season;

  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  _Schedule filter = _Schedule.suggested;
  late final next = widget.season.nextGoal();
  final scroll = ScrollController();

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final s = widget.season;
    final events = s.events
        .where((e) => e.numAt('week') >= s.day || s.registrationOpen(e))
        .toList();
    final goal = events
        .where((e) => e['tier'] == s.goal['tier'] && e.numAt('week') >= s.day)
        .firstOrNull;
    final ready =
        events.where((e) => s.event == null && s.gate(e) == null).toList()
          ..sort((a, b) => b.numAt('points').compareTo(a.numAt('points')));
    final featured = s.event ?? goal ?? ready.firstOrNull;
    final list = switch (filter) {
      _Schedule.ready => ready,
      _Schedule.all => events,
      _Schedule.suggested =>
        events
            .where(
              (e) =>
                  e['id'] != featured?['id'] &&
                  (s.registrationOpen(e) ||
                      e['tier'] == s.goal['tier'] ||
                      s.chapter >= e.numAt('chapter')),
            )
            .toList(),
    };
    // The repeatable practice event belongs to this week, even after week 1.
    int when(RowData e) => s.registrationOpen(e) ? s.day : e.numAt('week');
    list.sort((a, b) {
      final order = when(a).compareTo(when(b));
      if (order != 0) return order;
      int priority(RowData e) => e['id'] == s.event?['id']
          ? 0
          : ready.contains(e)
          ? 1
          : e['tier'] == s.goal['tier']
          ? 2
          : 3;
      return priority(a).compareTo(priority(b));
    });
    Widget fixture(RowData e, {bool focus = false}) => _Fixture(
      key: ValueKey(e['id']),
      menu: widget.menu,
      season: s,
      event: e,
      focus: focus,
    );
    return ListView.builder(
      controller: scroll,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: list.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 4,
                children: [
                  _heading('Year ${s.year}   /   Week ${s.day}', 22),
                  _caption(
                    s.event != null
                        ? 'IN COMPETITION'
                        : 'CAN ENTER NOW  ·  ${ready.length}',
                    s.event != null || ready.isNotEmpty ? lime : _muted,
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final (id, label) in [
                    (_Schedule.suggested, 'Recommended'),
                    (_Schedule.ready, 'Can enter now (${ready.length})'),
                    (_Schedule.all, 'Full schedule'),
                  ])
                    ChoiceChip(
                      label: _T(label),
                      selected: id == filter,
                      showCheckmark: false,
                      selectedColor: lime,
                      backgroundColor: _panel,
                      labelStyle: TextStyle(
                        color: id == filter ? navy : white,
                        fontWeight: FontWeight.w800,
                      ),
                      onSelected: (_) {
                        scroll.jumpTo(0);
                        setState(() => filter = id);
                      },
                    ),
                ],
              ),
              if (filter == _Schedule.suggested) ...[
                if (featured != null) fixture(featured, focus: true),
                if (goal == null && s.event == null && s.goal['tier'] != 'ANY')
                  FutureBuilder<(RowData, int)?>(
                    future: next,
                    builder: (_, snapshot) {
                      final result = snapshot.data;
                      if (result == null) return const SizedBox.shrink();
                      final (e, week) = result;
                      return _box([
                        _caption('NEXT CHAPTER EVENT', _aqua),
                        _heading(e.str('name'), 19),
                        _T(
                          'Year ${(week - 1) ~/ 52 + 1}   ·   Week ${e['week']}',
                        ),
                        if (s.event == null)
                          _cta(
                            'Advance to event',
                            () => widget.menu.advanceTo(s, e, week),
                            primary: false,
                          ),
                      ]);
                    },
                  ),
              ],
              if (list.isEmpty && filter == _Schedule.ready)
                _box([
                  _T(
                    s.event != null
                        ? 'Finish your current event before entering another.'
                        : 'No event is available to enter this week. Check the full schedule for requirements.',
                  ),
                  _cta(
                    s.event != null ? 'Back to competition' : 'Full schedule',
                    () {
                      if (s.event != null) {
                        widget.menu.prepareFor('home');
                      } else {
                        setState(() => filter = _Schedule.all);
                      }
                    },
                    primary: false,
                  ),
                ]),
            ],
          );
        }
        final e = list[i - 1];
        final w = when(e);
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (i == 1 || when(list[i - 2]) != w)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      _caption(w == s.day ? 'THIS WEEK' : 'WEEK $w', _aqua),
                      const SizedBox(width: 12),
                      const Expanded(child: Divider(color: Color(0x4041cfef))),
                    ],
                  ),
                ),
              fixture(e),
            ],
          ),
        );
      },
    );
  }
}

class _Fixture extends StatelessWidget {
  const _Fixture({
    super.key,
    required this.menu,
    required this.season,
    required this.event,
    this.focus = false,
  });
  final _CareerMenuState menu;
  final Season season;
  final RowData event;
  final bool focus;
  static const labels = {
    'chapter': 'Completed chapters',
    'rank': 'World ranking',
    'invite': 'Invitation',
    'race': 'Season race',
    'fee': 'Entry and travel cost',
    'racket': 'Racket tier',
    'kit': 'Kit tier',
    'shoes': 'Shoes tier',
    'accessory': 'Accessory tier',
  };

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final s = season, e = event;
    final active = s.event?['id'] == e['id'];
    final open = s.registrationOpen(e);
    final occupied = open && s.event != null && !active;
    final goal = e['tier'] == s.goal['tier'] && !active;
    final checks = s.requirements(e).toList();
    final missing = checks.where((c) => c.failure != null).toList();
    final allowed = open && s.event == null && missing.isEmpty;
    final wait = e.numAt('week') - s.day;
    const amber = Color(0xffffbf68);
    final tint = active || allowed
        ? lime
        : occupied
        ? _muted
        : open
        ? amber
        : _aqua;
    final status = active
        ? 'IN COMPETITION'
        : occupied
        ? 'WEEK BOOKED'
        : open
        ? 'REGISTRATION OPEN'
        : wait == 1
        ? 'OPENS NEXT WEEK'
        : 'OPENS IN $wait WEEKS';
    final fee = s.cost(e);
    final first = missing.firstOrNull;
    final blocker = switch (first?.key) {
      null => '',
      'chapter' || 'level' || 'invite' || 'rank' || 'race' => first!.failure!,
      'fee' => 'Short by \$${fee - s.money}',
      _ => '${labels[first!.key]}   ${first.value}',
    };
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (focus || (goal && menu.tab == 1) || active)
          _caption(
            active
                ? 'YOUR EVENT'
                : goal
                ? 'CHAPTER ${s.chapter + 1}   /   ${_goals[s.goal['target']]}'
                : 'PLAY THIS WEEK',
            lime,
          ),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: ShapeDecoration(color: tint, shape: _cut),
              child: _caption('WEEK ${open ? s.day : e['week']}', navy),
            ),
            const SizedBox(width: 10),
            Expanded(child: _caption(status, tint)),
          ],
        ),
        _heading(e.str('name'), focus ? 26 : 20),
        Wrap(
          spacing: 14,
          runSpacing: 5,
          children: [
            _T(
              _tierLabel(e.str('tier')),
              style: const TextStyle(color: _muted),
            ),
            if (!active) _T(fee == 0 ? 'Free' : 'Fee \$$fee'),
            _T("Winner \$${e['prize']}"),
            if (e.numAt('points') > 0) _T("+${e['points']} pts"),
          ],
        ),
      ],
    );
    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        if (active)
          _T('${s.round}   ·   ${s.rival['alias']}')
        else if (occupied)
          _T("Already entered this week   ·   ${s.event!['name']}")
        else
          Row(
            children: [
              Icon(
                missing.isEmpty
                    ? Icons.check_circle
                    : Icons.lock_outline_rounded,
                color: missing.isEmpty ? lime : amber,
                size: 17,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: _T(
                  missing.isEmpty
                      ? open
                            ? 'Eligible to enter'
                            : 'Currently eligible'
                      : blocker,
                  style: TextStyle(
                    color: missing.isEmpty ? lime : amber,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        if (!open && s.event == null && missing.isEmpty)
          _cta(
            'Advance to event',
            () => menu.advanceTo(s, e, s.week + wait),
            primary: false,
          ),
        if (allowed) _cta('Register now', () => menu._enter(s, e)),
        if (active)
          _cta(
            menu.saved == null ? 'Play match' : 'Continue match',
            () => menu.play(s),
          ),
        Wrap(
          alignment: WrapAlignment.start,
          children: [
            if (!active)
              TextButton.icon(
                icon: const Icon(Icons.fact_check_outlined, size: 19),
                label: _T(
                  missing.isEmpty
                      ? 'Entry requirements'
                      : 'Missing requirements (${missing.length})',
                  style: TextStyle(color: missing.isEmpty ? _aqua : amber),
                ),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    scrollable: true,
                    backgroundColor: navy,
                    title: _heading(e.str('name'), 21),
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        _caption(status, tint),
                        _T(
                          "${e['draw']} ENTRIES   ·   Entry fee \$${e['entry']}   ·   Travel cost \$${e['travel']}",
                        ),
                        _caption('CURRENT / REQUIRED', _muted),
                        for (final check in [
                          ...missing,
                          ...checks.where((c) => c.failure == null),
                        ])
                          Row(
                            children: [
                              Icon(
                                check.failure == null
                                    ? Icons.check_circle
                                    : Icons.remove_circle_outline,
                                color: check.failure == null ? lime : amber,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(child: _T(labels[check.key]!)),
                              _T(
                                check.value,
                                style: TextStyle(
                                  color: check.failure == null ? white : amber,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        if (occupied)
                          _T(
                            "Already entered this week   ·   ${s.event!['name']}",
                          ),
                        if (!open)
                          const _T(
                            'Eligibility is checked again when registration opens.',
                            style: TextStyle(color: _muted),
                          ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const _T('Close'),
                      ),
                      if (missing.isNotEmpty && s.event == null)
                        TextButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            menu.prepareFor(missing.first.key);
                          },
                          child: _T(_prepLabel(missing.first.key)),
                        ),
                      if (allowed)
                        _cta('Register now', () {
                          Navigator.pop(ctx);
                          menu._enter(s, e);
                        }),
                    ],
                  ),
                ),
              ),
            TextButton.icon(
              icon: const Icon(Icons.account_tree_outlined, size: 18),
              label: const _T('View draw'),
              onPressed: () => _broadcast(context, s, e, saved: menu.saved),
            ),
          ],
        ),
      ],
    );
    return _box([
      _columns(info, actions),
    ], color: focus ? const Color(0xff16445a) : _panel);
  }
}
