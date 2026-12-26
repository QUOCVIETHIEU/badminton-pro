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

/// Names of the entry conditions, as the store reports them.
const _requirementLabels = {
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

/// The road's milestones as a rail of cards: those still to play on the
/// Calendar, the ones already won on Completed. Milestones unlock one after
/// another, so the cards carry no dates, only what each one takes.
class _Calendar extends StatefulWidget {
  const _Calendar({
    super.key,
    required this.menu,
    required this.season,
    this.done = false,
  });
  final _CareerMenuState menu;
  final Season season;

  /// Completed milestones instead of the ones ahead.
  final bool done;

  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  final scroll = ScrollController();

  /// Where the rail is scrolled to; drives the arrows.
  double before = 0, after = 0;

  /// One card plus its gap, and how many cards show at once.
  double step = 220;
  int perPage = 1;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  bool track(ScrollMetrics m) {
    if (m.axis != Axis.horizontal) return false;
    final b = m.extentBefore, a = m.extentAfter;
    final changed = (b > 1) != (before > 1) || (a > 1) != (after > 1);
    before = b;
    after = a;
    // Metrics can change during layout; rebuild after the frame.
    if (changed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
    return false;
  }

  /// Turns the rail by a page of whole cards, so none is left cut off.
  void slide(int direction) {
    if (!scroll.hasClients) return;
    final p = scroll.position;
    final card = (p.pixels / step).round() + direction * perPage;
    scroll.animateTo(
      (card * step).clamp(0, p.maxScrollExtent),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final s = widget.season;
    final last = min(_lastChapter, s.roadEvents.length);
    // Ahead: from the next milestone to the last. Done: latest first.
    final ids = widget.done
        ? [for (var id = min(s.chapter, last); id >= 1; id--) id]
        : [for (var id = s.chapter + 1; id <= last; id++) id];
    final cards = <Widget>[
      for (final id in ids)
        if (s.roadEvents[id - 1] != null)
          _Milestone(key: ValueKey(id), menu: widget.menu, season: s, id: id),
      if (ids.isEmpty)
        widget.done
            ? _Notice(
                text: 'No milestone completed yet',
                action: 'Calendar',
                onTap: () => widget.menu.go(1),
              )
            : _Notice(
                text: 'You completed the career road',
                action: 'Completed',
                onTap: () => widget.menu.go(7),
              ),
    ];

    final header = SizedBox(
      height: 26,
      child: Row(
        children: [
          Icon(
            widget.done ? Icons.task_alt_rounded : Icons.event_note_rounded,
            size: 16,
            color: _aqua,
          ),
          const SizedBox(width: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: _caption(
              widget.done
                  ? 'MILESTONES COMPLETED  ·  ${ids.length}'
                  : 'MILESTONES LEFT  ·  ${ids.length}',
              _aqua,
            ),
          ),
          const SizedBox(width: 12),
          // Road progress, the same count as the map's.
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 160,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: last == 0 ? 0 : s.chapter / last,
                    minHeight: 5,
                    color: lime,
                    backgroundColor: const Color(0x334ea8df),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${s.chapter}/$last',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: white,
            ),
          ),
        ],
      ),
    );

    final rail = LayoutBuilder(
      builder: (context, c) {
        const gap = 10.0;
        // As many cards as fit at about 210 wide, filling the row.
        final count = ((c.maxWidth + gap) / (210 + gap)).floor().clamp(1, 99);
        final width = (c.maxWidth - gap * (count - 1)) / count;
        step = width + gap;
        perPage = count;
        Widget arrow(int direction) => Align(
          alignment: direction < 0
              ? Alignment.centerLeft
              : Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Material(
              color: const Color(0xee0d2136),
              shape: _cut.copyWith(side: const BorderSide(color: lime)),
              elevation: 6,
              shadowColor: Colors.black,
              child: InkWell(
                customBorder: _cut,
                onTap: () => slide(direction),
                child: SizedBox(
                  width: 32,
                  height: 52,
                  child: Icon(
                    direction < 0
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    color: lime,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
        );
        // A soft fade where more cards sit off screen.
        Widget fade(bool left) => Positioned(
          top: 0,
          bottom: 0,
          left: left ? 0 : null,
          right: left ? null : 0,
          width: 42,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: left ? Alignment.centerLeft : Alignment.centerRight,
                  end: left ? Alignment.centerRight : Alignment.centerLeft,
                  colors: const [Color(0xcc06121f), Color(0x0006121f)],
                ),
              ),
            ),
          ),
        );
        return NotificationListener<ScrollMetricsNotification>(
          onNotification: (n) => track(n.metrics),
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) => track(n.metrics),
            child: Stack(
              children: [
                ListView.separated(
                  controller: scroll,
                  scrollDirection: Axis.horizontal,
                  physics: const ClampingScrollPhysics(),
                  itemCount: cards.length,
                  separatorBuilder: (_, _) => const SizedBox(width: gap),
                  itemBuilder: (_, i) =>
                      SizedBox(width: width, child: cards[i]),
                ),
                if (before > 1) ...[fade(true), arrow(-1)],
                if (after > 1) ...[fade(false), arrow(1)],
              ],
            ),
          ),
        );
      },
    );

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: 8),
          Expanded(child: rail),
        ],
      ),
    );
  }
}

/// Header of the milestone card: the act plate, the act and the count,
/// as on the road map's card.
List<Widget> _milestoneHeader({
  required _Act act,
  required List<Color> metal,
  required int id,
  required String pill,
  required Color pillColor,
}) => [
  Padding(
    padding: const EdgeInsets.fromLTRB(11, 9, 11, 0),
    child: Row(
      children: [
        SizedBox(
          width: 27,
          height: 30,
          child: CustomPaint(
            painter: _HexPainter(
              fill: metal,
              edge: white.withAlpha(170),
              glow: metal[0],
              selected: false,
            ),
            child: Center(
              child: Text(
                act.numeral,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  color: Color(0xff0b1522),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${_tr('Act')} ${act.numeral}'.toUpperCase(),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                  color: metal[0].withAlpha(220),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _tr(act.title).toUpperCase(),
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.15,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    letterSpacing: .3,
                    color: white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: pillColor,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                _tr(pill).toUpperCase(),
                style: const TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .6,
                  color: navy,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${_tr('Milestone').toUpperCase()} ',
                    style: const TextStyle(
                      fontSize: 8,
                      letterSpacing: 1,
                      color: _muted,
                    ),
                  ),
                  TextSpan(
                    text: id.toString().padLeft(2, '0'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      color: white,
                    ),
                  ),
                  const TextSpan(
                    text: '/$_lastChapter',
                    style: TextStyle(fontSize: 9, color: _muted),
                  ),
                ],
              ),
              maxLines: 1,
              style: const TextStyle(fontWeight: FontWeight.w900, height: 1.1),
            ),
          ],
        ),
      ],
    ),
  ),
  // Metal rule fading out under the header.
  Container(
    height: 1.5,
    margin: const EdgeInsets.fromLTRB(11, 7, 11, 0),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          metal[0].withAlpha(200),
          metal[1].withAlpha(90),
          metal[1].withAlpha(0),
        ],
        stops: const [0, .45, 1],
      ),
    ),
  ),
];

/// Card frame shared by the calendar's cards: cut corners and a tinted edge.
Widget _fixtureFrame({
  required Color edge,
  required Widget body,
  Widget? footer,
  bool focus = false,
}) => Container(
  clipBehavior: Clip.antiAlias,
  decoration: ShapeDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: focus
          ? const [Color(0xf71a4560), Color(0xf2091729)]
          : const [Color(0xf2142c47), Color(0xf2091729)],
    ),
    shape: _cut.copyWith(side: BorderSide(color: edge)),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // Everything above the buttons; shrinks only when it cannot fit.
      Expanded(
        child: LayoutBuilder(
          builder: (_, c) => FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter,
            child: SizedBox(width: c.maxWidth, child: body),
          ),
        ),
      ),
      if (footer != null)
        Padding(padding: const EdgeInsets.fromLTRB(8, 6, 8, 8), child: footer)
      else
        const SizedBox(height: 8),
    ],
  ),
);

/// A cup on a lit stand.
Widget _showcase(Trophy t, double height, {bool dim = false}) => SizedBox(
  height: height,
  child: Stack(
    children: [
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, .35),
              radius: .7,
              colors: [
                t.metal[1].withAlpha(dim ? 30 : 80),
                t.metal[2].withAlpha(0),
              ],
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 1,
        child: Center(
          child: Container(
            width: height * 1.4,
            height: 12,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              gradient: RadialGradient(
                colors: [
                  t.metal[0].withAlpha(dim ? 25 : 60),
                  t.metal[1].withAlpha(0),
                ],
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: 3,
        bottom: 5,
        child: TrophyView(t, dim: dim),
      ),
    ],
  ),
);

/// One milestone of the road: its event, cup, costs and what unlocks it.
class _Milestone extends StatelessWidget {
  const _Milestone({
    super.key,
    required this.menu,
    required this.season,
    required this.id,
  });
  final _CareerMenuState menu;
  final Season season;
  final int id;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final s = season, e = s.roadEvents[id - 1]!;
    final row = s.chapters[id - 1];
    final won = id <= s.chapter, next = id == s.chapter + 1;
    final locked = !won && !next;
    final active = next && s.event?['id'] == e['id'];
    final busy = next && s.event != null && !active;
    const amber = Color(0xffffbf68);

    // Entry conditions. Milestones open in order, so a later one first
    // asks for the one before it; then gear and money, as the store checks.
    final store = s.requirements(e).where((c) => c.key != 'chapter');
    final checks = [
      if (!won && id > 1)
        (
          key: 'chapter',
          value: '${id - 1}',
          failure: s.chapter < id - 1 ? 'Win milestone ${id - 1}' : null,
        ),
      if (!won) ...store,
    ];
    final missing = checks.where((c) => c.failure != null).toList();
    final allowed = next && s.event == null && missing.isEmpty;

    final act = max(0, _acts.indexWhere((a) => id >= a.first && id <= a.last));
    final metal = _metals[act];
    final trophy = Trophy.of(e.str('id'), e.str('tier'));
    const rule = Color(0x264ea8df);
    final target = _goals[row['target']] ?? 'Win the title';
    final aim = won
        ? 'You won this title'
        : id >= _lastChapter
        ? '$target to finish the road'
        : '$target to unlock milestone ${id + 1}';
    final aimColor = won ? _gold : (locked ? _muted : lime);
    final tint = active || allowed
        ? lime
        : won
        ? _gold
        : next
        ? metal[0]
        : _muted;

    Widget stat(String label, String value, {Color color = white}) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _T(
              label,
              maxLines: 1,
              overflow: TextOverflow.fade,
              style: const TextStyle(fontSize: 9.5, color: _muted),
            ),
            const SizedBox(height: 1),
            Text(
              value,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.fade,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
    String money(int v) => v == 0 ? _tr('Free') : '\$$v';

    // Costs and rewards, always on the card.
    final costs = Container(
      margin: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: const Color(0x330a1626),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: rule),
      ),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                stat('Entry fee', money(e.numAt('entry'))),
                const VerticalDivider(width: 1, color: rule),
                stat('Travel cost', money(e.numAt('travel'))),
              ],
            ),
          ),
          const Divider(height: 1, color: rule),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                stat('Prize', '\$${e['prize']}', color: _gold),
                const VerticalDivider(width: 1, color: rule),
                stat('Milestone bonus', '\$${row['bonus']}', color: _gold),
              ],
            ),
          ),
        ],
      ),
    );

    // Each condition as a chip: what the player has / what it needs.
    Widget chip(({String key, String value, String? failure}) c) {
      final ok = c.failure == null;
      final color = ok ? lime : amber;
      final (icon, label) = switch (c.key) {
        'chapter' => (Icons.emoji_events_rounded, 'Win milestone ${c.value}'),
        'racket' => (Icons.sports_tennis_rounded, 'Racket ${c.value}'),
        'shoes' => (Icons.directions_run_rounded, 'Shoes ${c.value}'),
        'kit' => (Icons.checkroom_rounded, 'Kit ${c.value}'),
        'fee' => (Icons.payments_rounded, 'Fee ${c.value}'),
        _ => (Icons.rule_rounded, '${c.key} ${c.value}'),
      };
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
        decoration: BoxDecoration(
          color: color.withAlpha(22),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: color.withAlpha(90)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ok ? icon : Icons.lock_rounded, size: 11, color: color),
            const SizedBox(width: 4),
            Text(
              _tr(label.replaceAll(' / ', '/')),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: ok ? _ice : amber,
              ),
            ),
          ],
        ),
      );
    }

    final showChecks = !won && !active && !allowed && checks.isNotEmpty;
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._milestoneHeader(
          act: _acts[act],
          metal: metal,
          id: id,
          pill: active
              ? 'IN COMPETITION'
              : won
              ? 'Won'
              : next
              ? 'Required'
              : 'Locked',
          pillColor: active
              ? lime
              : won
              ? _gold
              : next
              ? metal[0]
              : const Color(0xff5d7088),
        ),
        _showcase(trophy, 48, dim: locked),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(
            children: [
              _T(
                e.str('name'),
                maxLines: 2,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.12,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  color: locked ? _ice : white,
                ),
              ),
              const SizedBox(height: 1),
              _T(
                _tierLabel(e.str('tier')),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10.5,
                  fontStyle: FontStyle.italic,
                  color: metal[0].withAlpha(200),
                ),
              ),
              const SizedBox(height: 5),
              // What this milestone asks of the player.
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: aimColor.withAlpha(24),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: aimColor.withAlpha(80)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      won ? Icons.emoji_events_rounded : Icons.flag_rounded,
                      size: 12,
                      color: aimColor,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: _T(
                        aim,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: aimColor == _muted ? _ice : aimColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 7),
        costs,
        if (showChecks) ...[
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                _T(
                  next ? 'MISSING REQUIREMENTS' : 'UNLOCK REQUIREMENTS',
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                    color: next ? amber : _muted,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final c in [
                      ...missing,
                      ...checks.where((c) => c.failure == null),
                    ])
                      chip(c),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (busy) ...[
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: _T(
              'Finish your current event before entering another.',
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(fontSize: 11, color: _muted),
            ),
          ),
        ],
        const SizedBox(height: 4),
      ],
    );

    // Only the next milestone has a button; the rest say what they need.
    final fix = missing.where((c) => c.key != 'chapter').firstOrNull;
    final Widget? footer = !next
        ? null
        : SizedBox(
            height: 52,
            child: active
                ? _hubButton(
                    menu.saved == null ? 'Play match' : 'Continue match',
                    () => menu.play(s),
                    primary: true,
                  )
                : allowed
                ? _hubButton(
                    'Register now',
                    () => menu._enter(s, e),
                    primary: true,
                    kicker: 'Open now',
                  )
                : busy
                ? _hubButton(
                    'Back to competition',
                    () => menu.prepareFor('home'),
                  )
                // Missing gear or money: the button goes where to fix it.
                : fix != null
                ? _hubButton(
                    _prepLabel(fix.key),
                    () => menu.prepareFor(fix.key),
                  )
                : _hubButton('Not eligible', null),
          );
    return _fixtureFrame(
      edge: tint.withAlpha(next ? 190 : 80),
      focus: next,
      body: body,
      footer: footer,
    );
  }
}

/// A message card for an empty rail.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.text,
    required this.action,
    required this.onTap,
  });
  final String text, action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _fixtureFrame(
    edge: const Color(0x554ea8df),
    body: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.event_busy_rounded, color: _muted, size: 30),
          const SizedBox(height: 8),
          _T(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: _ice),
          ),
        ],
      ),
    ),
    footer: SizedBox(height: 40, child: _hubButton(action, onTap)),
  );
}
