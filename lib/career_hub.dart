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
          Expanded(flex: portrait ? 28 : 32, child: player),
          Expanded(flex: portrait ? 26 : 31, child: stage),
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
    final rank = s.p.numAt('world_rank');
    int pointsAt(int r) =>
        s.table
            .where((row) => row.numAt('rank') == r)
            .firstOrNull
            ?.numAt('points') ??
        0;
    final mine = pointsAt(rank), above = rank > 1 ? pointsAt(rank - 1) : mine;
    final outfit = _outfit(s);
    Widget kit(String key) {
      final finish = outfit[key];
      final item = s.items.where((i) => i['equipped'] == key).firstOrNull;
      final title = key == 'Kit' && s.teamKit
          ? 'National shirt'
          : item?.str('name') ?? (key == 'Accessory' ? 'None' : 'Starter gear');
      final shape = _cut.copyWith(
        side: const BorderSide(color: Color(0x774ea8df)),
      );
      return Expanded(
        child: _Slab(
          child: Material(
            shape: shape,
            clipBehavior: Clip.antiAlias,
            color: Colors.transparent,
            child: InkWell(
              onTap: () => go(3, gear: key),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(7, 4, 7, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // What slot this is, so the tile reads without the art.
                    Expanded(
                      flex: 1,
                      // Clear of the bevelled top-left corner.
                      child: Padding(
                        padding: const EdgeInsets.only(left: 9),
                        child: _fit(_caption(key.toUpperCase(), _aqua)),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: finish == null
                          ? FittedBox(
                              fit: BoxFit.scaleDown,
                              child: _GearIcon(key, color: _muted),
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
                            fontSize: 10,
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
            _caption(s.woman ? "WOMEN'S SINGLES" : "MEN'S SINGLES", _aqua),
          ),
          Expanded(
            flex: 13,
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
          // Rank and stamina sit on a solid card so they never blend into
          // the arena behind them.
          Expanded(
            flex: 34,
            child: _hubPanel(raised: true, [
              Expanded(
                flex: 1,
                child: Tooltip(
                  message: _tr(
                    rank == 1
                        ? 'World No. 1. Best 10 results in the last 52 weeks.'
                        : 'Points needed to pass the player ranked one place above you. Best 10 results in the last 52 weeks.',
                  ),
                  child: InkWell(
                    onTap: () => go(4),
                    child: _rankMeter(
                      rank,
                      rank == 1 ? mine : max(1, above - mine + 1),
                      above == 0 ? 0 : (mine / above).clamp(0, 1).toDouble(),
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 1,
                child: Tooltip(
                  message: _tr(
                    'Stamina: the energy every rally starts with and how slowly it drains. Raise it with a better kit and weekly training.',
                  ),
                  child: InkWell(
                    onTap: () => run(weeklyTraining),
                    child: _staminaMeter(s.stamina),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 6),
          Expanded(
            flex: 24,
            child: Row(
              spacing: 6,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [kit('Racket'), kit('Kit')],
            ),
          ),
          const SizedBox(height: 5),
          Expanded(
            flex: 24,
            child: Row(
              spacing: 6,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [kit('Shoes'), kit('Accessory')],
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
    // The chapter event is always open; there is no week to wait for.
    final target = s.goalEvent;
    final e = target ?? choices.firstOrNull;
    final missing = e == null
        ? null
        : s.requirements(e).where((r) => r.failure != null).firstOrNull;
    final canWithdraw = active != null && saved == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: active != null ? 70 : 62,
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
                // The milestone reads as one sentence: Win the X.
                _slot(
                  14,
                  target != null
                      ? _goalHeading(s.goal.str('target'), e.str('name'))
                      : _heading(e.str('name'), 30),
                ),
                Expanded(
                  flex: 16,
                  child: Row(
                    spacing: 6,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _eventFact(
                        Icons.stadium_rounded,
                        'Event level',
                        _T(_tierLabel(e.str('tier'))),
                      ),
                      _eventFact(
                        Icons.confirmation_number_rounded,
                        'Entry fee',
                        s.cost(e) == 0
                            ? const _T('Free')
                            : Text('\$${s.cost(e)}'),
                      ),
                      _eventFact(
                        Icons.emoji_events_rounded,
                        'Prize',
                        Text('\$${e['prize']}'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                if (missing != null)
                  Expanded(
                    flex: 12,
                    child: InkWell(
                      onTap: () => prepareFor(missing.key),
                      child: _fit(
                        _T(
                          "${_requirementLabels[missing.key]}   ${missing.value}  ›",
                          style: const TextStyle(color: _gold),
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  flex: 24,
                  child: Padding(
                    padding: EdgeInsets.zero,
                    child: missing == null
                        ? _hubButton(
                            'Register now',
                            () => _enter(s, e),
                            primary: true,
                            kicker: 'Open now',
                          )
                        // Missing gear or money: the button fixes it.
                        : missing.key == 'fee'
                        ? _hubButton(
                            r'Work at the club  +$35',
                            () => change(() => s.activity('Work')),
                            primary: true,
                          )
                        : _hubButton(
                            switch (missing.key) {
                              'racket' => 'Buy a racket',
                              'shoes' => 'Buy shoes',
                              'kit' => 'Buy a kit',
                              final key => _prepLabel(key),
                            },
                            () => prepareFor(missing.key),
                            primary: true,
                          ),
                  ),
                ),
              ] else
                _slot(25, const _T('More events in the Calendar')),
            ],
          ], tint: const Color(0xff113f62)),
        ),
        // Training is its own card, apart from the competition panel.
        if (active == null) ...[
          const SizedBox(height: 5),
          Expanded(
            flex: 25,
            child: _trainButton(
              s.stamina,
              s.staminaAfterTraining(free: s.freeCourts > 0),
              s.resilience >= Season.trainingCap,
              s.freeCourts > 0,
              () => run(weeklyTraining),
            ),
          ),
          const SizedBox(height: 4),
        ],
        const SizedBox(height: 5),
        Expanded(
          flex: 17,
          child: InkWell(onTap: () => go(6), child: _journey(s.chapter)),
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
                "+\$${now.money - old.money}   ·   World #${old.p['world_rank']} → #${now.p['world_rank']}",
              ),
              if (row['payload_json'] != null) _T(_payout(row)),
              if (now.chapter > old.chapter)
                _caption('MILESTONE CLEARED  ·  ${now.chapter}/$_lastChapter')
              else if (row['result'] != 'WIN')
                // Only the title counts: say how to try again.
                const _T(
                  'Only the champion is paid. Enter again to replay the event from the first round.',
                  style: TextStyle(color: _muted),
                ),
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

/// The career road at a glance: milestones cleared out of 24, split into
/// the four acts, with the current act named under its stretch.
Widget _journey(int done) {
  final current = _acts.indexWhere((a) => done + 1 <= a.last);
  Widget segment(int id) {
    final cleared = id <= done, now = id == done + 1;
    return Expanded(
      child: Container(
        height: 6,
        decoration: BoxDecoration(
          color: cleared
              ? _gold
              : now
              ? lime
              : const Color(0xff2b4560),
          borderRadius: BorderRadius.circular(2),
          boxShadow: now
              ? [BoxShadow(color: lime.withValues(alpha: .7), blurRadius: 6)]
              : null,
        ),
      ),
    );
  }

  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        flex: 5,
        child: Row(
          children: [
            Expanded(
              child: _fit(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.route_rounded, size: 15, color: _gold),
                    const SizedBox(width: 5),
                    _caption(
                      done >= _lastChapter ? 'ENDLESS TOUR' : 'CAREER ROAD',
                      _gold,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '${min(done, 24)}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      color: _gold,
                    ),
                  ),
                  const Text(
                    ' / $_lastChapter ',
                    style: TextStyle(fontSize: 12, color: _muted),
                  ),
                  const _T(
                    'milestones',
                    style: TextStyle(fontSize: 12, color: _muted),
                  ),
                  const Icon(Icons.chevron_right, size: 16, color: _muted),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 3),
      Row(
        spacing: 6,
        children: [
          for (final act in _acts)
            Expanded(
              flex: act.last - act.first + 1,
              child: Row(
                spacing: 2,
                children: [
                  for (int id = act.first; id <= act.last; id++) segment(id),
                ],
              ),
            ),
        ],
      ),
      const SizedBox(height: 3),
      Expanded(
        flex: 4,
        child: Row(
          children: [
            if (current >= 0)
              Flexible(
                child: _fit(
                  // Already translated: plain Text avoids a second pass.
                  Text(
                    '${_acts[current].numeral}  ·  ${_tr(_acts[current].title)}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: lime,
                    ),
                  ),
                ),
              ),
            const Spacer(),
            if (current >= 0 && current + 1 < _acts.length)
              Flexible(
                child: _fit(
                  Text(
                    '${_tr('Next')}:  ${_acts[current + 1].numeral}  ·  ${_tr(_acts[current + 1].title)}',
                    style: const TextStyle(fontSize: 11, color: _muted),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

/// What the chapter asks of an event, said before its name.
const _goalVerbs = {
  'WIN': ('Win the', 'Vô địch'),
  'F': ('Reach the final of the', 'Vào chung kết'),
  'SF': ('Reach the semi-final of the', 'Vào bán kết'),
  'QF': ('Reach the quarter-final of the', 'Vào tứ kết'),
  'MEDAL': ('Win a medal at the', 'Giành huy chương'),
};

/// The milestone as a heading: Win the North Province Open. The verb is a
/// small spaced lime tag; the event name is big, heavy and carries the
/// weight.
Widget _goalHeading(String target, String name) {
  final verb = _goalVerbs[target];
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (verb != null) ...[
        Container(
          padding: const EdgeInsets.fromLTRB(9, 4, 11, 4),
          decoration: ShapeDecoration(
            gradient: const LinearGradient(colors: [Color(0xffe4ff5c), lime]),
            shape: const BeveledRectangleBorder(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(7),
                bottomRight: Radius.circular(7),
              ),
            ),
            shadows: [BoxShadow(color: lime.withAlpha(90), blurRadius: 10)],
          ),
          child: Text(
            // A tag, not a sentence: drop the trailing article.
            (_vi
                    ? verb.$2
                    : verb.$1.replaceFirst(
                        RegExp(r' (of the|at the|the)$'),
                        '',
                      ))
                .toUpperCase(),
            style: const TextStyle(
              color: navy,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.6,
              height: 1,
            ),
          ),
        ),
        const SizedBox(width: 10),
      ],
      Text(
        _tr(name).toUpperCase(),
        maxLines: 1,
        style: TextStyle(
          fontSize: 32,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w900,
          height: 1.05,
          letterSpacing: -.4,
          color: white,
          shadows: [
            Shadow(
              color: Colors.black.withAlpha(120),
              offset: const Offset(0, 2),
              blurRadius: 4,
            ),
          ],
        ),
      ),
    ],
  );
}

/// One labelled fact about an event: a small label over its value.
Widget _eventFact(IconData icon, String label, Widget value) => Expanded(
  child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: const Color(0x33193d5c),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: const Color(0x334ea8df)),
    ),
    child: _fit(
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: _aqua),
              const SizedBox(width: 3),
              _T(label, style: const TextStyle(fontSize: 11, color: _muted)),
            ],
          ),
          DefaultTextStyle.merge(
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _ice,
            ),
            child: value,
          ),
        ],
      ),
    ),
  ),
);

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

Widget _hubPanel(
  List<Widget> children, {
  Color tint = _panel,
  bool raised = false,
}) => raised
    ? _Slab(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      )
    : Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: ShapeDecoration(
          shape: _cut.copyWith(
            side: const BorderSide(color: Color(0x774ea8df)),
          ),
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

/// Enters weekly training. Says what finishing the drill pays: Stamina
/// now and after the week, doubled on a free court.
Widget _trainButton(
  int stamina,
  int after,
  bool maxed,
  bool freeCourt,
  VoidCallback? action,
) {
  const number = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w900,
    fontStyle: FontStyle.italic,
    height: 1,
  );
  Widget fit(Widget child, Alignment alignment) =>
      FittedBox(fit: BoxFit.scaleDown, alignment: alignment, child: child);
  final shape = _cut.copyWith(
    side: BorderSide(color: lime.withValues(alpha: .7), width: 1.3),
  );
  return Material(
    shape: shape,
    clipBehavior: Clip.antiAlias,
    color: Colors.transparent,
    child: Ink(
      decoration: ShapeDecoration(
        shape: shape,
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            lime.withValues(alpha: .26),
            const Color(0xe0102b45),
            const Color(0xf209172b),
          ],
          stops: const [0, .45, 1],
        ),
      ),
      child: InkWell(
        onTap: action,
        customBorder: shape,
        splashColor: lime.withValues(alpha: .2),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 7, 10, 6),
              child: Column(
                children: [
                  Expanded(
                    flex: 3,
                    child: Row(
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [lime, lime.withValues(alpha: .6)],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: lime.withValues(alpha: .35),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: const FittedBox(
                              child: Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(
                                  Icons.fitness_center_rounded,
                                  color: navy,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: fit(
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _caption('TRAINING', lime),
                                    if (freeCourt) ...[
                                      const SizedBox(width: 8),
                                      _caption('FREE COURT ×2', _gold),
                                    ],
                                  ],
                                ),
                                const _T(
                                  'Start training',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                            Alignment.centerLeft,
                          ),
                        ),
                        const SizedBox(width: 10),
                        AspectRatio(
                          aspectRatio: 1,
                          child: Container(
                            decoration: BoxDecoration(
                              color: lime,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: lime.withValues(alpha: .5),
                                  blurRadius: 14,
                                ),
                              ],
                            ),
                            child: const FittedBox(
                              child: Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.play_arrow_rounded,
                                  color: navy,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(height: 1, color: lime.withValues(alpha: .25)),
                  const SizedBox(height: 4),
                  Expanded(
                    flex: 2,
                    child: Row(
                      children: [
                        Expanded(
                          child: fit(
                            _T(
                              maxed
                                  ? 'Training at maximum'
                                  : 'Finish the drill',
                              style: const TextStyle(
                                fontSize: 13,
                                color: _muted,
                              ),
                            ),
                            Alignment.centerLeft,
                          ),
                        ),
                        fit(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.bolt_rounded,
                                size: 16,
                                color: lime,
                              ),
                              const SizedBox(width: 4),
                              const _T(
                                'Stamina',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: lime,
                                ),
                              ),
                              const SizedBox(width: 10),
                              if (maxed)
                                Text(
                                  '$stamina',
                                  style: number.copyWith(color: lime),
                                )
                              else ...[
                                Text(
                                  '$stamina',
                                  style: number.copyWith(color: _muted),
                                ),
                                const Icon(
                                  Icons.arrow_right_alt_rounded,
                                  size: 22,
                                  color: _muted,
                                ),
                                Text(
                                  '$after',
                                  style: number.copyWith(
                                    color: lime,
                                    shadows: [
                                      Shadow(
                                        color: lime.withValues(alpha: .6),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Alignment.centerRight,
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
  );
}

/// The line above a play button: which round, and against whom.
String _matchKicker(Season s) => '${s.round}  ·  vs ${s.rival['alias']}';

Widget _hubButton(
  String title,
  VoidCallback? action, {
  bool primary = false,
  String? kicker,
}) {
  final icon = switch (title) {
    'Journal' => Icons.emoji_events_outlined,
    'Locker' => Icons.checkroom,
    'Calendar' => Icons.calendar_month_outlined,
    'View draw' => Icons.account_tree_outlined,
    'Withdraw' => Icons.logout,
    _ => null,
  };
  return Padding(
    padding: const EdgeInsets.only(top: 2),
    child: TextButton(
      style: TextButton.styleFrom(
        shape: _cut,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: primary ? navy : _ice,
        backgroundColor: primary ? lime : const Color(0x56173553),
        side: primary ? null : const BorderSide(color: Color(0x384897c0)),
      ),
      onPressed: action,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 4.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: _aqua),
                const SizedBox(width: 6),
              ],
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // A small status line above the label, e.g. Open now.
                  if (kicker != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xff1f9d55),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        _T(
                          kicker,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: .5,
                            color: Color(0xb3061a2e),
                          ),
                        ),
                      ],
                    ),
                  // The arrow sits on the label's line, not centred on both.
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _T(
                        title,
                        style: TextStyle(
                          fontWeight: primary
                              ? FontWeight.w900
                              : FontWeight.w600,
                          fontSize: primary ? 21 : 13,
                          fontStyle: primary
                              ? FontStyle.italic
                              : FontStyle.normal,
                          height: kicker != null ? 1.1 : null,
                        ),
                      ),
                      if (primary) ...[
                        const SizedBox(width: 12),
                        const Icon(Icons.double_arrow_rounded, size: 23),
                      ],
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String _grouped(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

/// World rank on the left, points needed to climb one place on the right.
/// At No. 1 the right side shows the player's total instead.
/// A hub meter: a label on the left, a value on the right and a bar below.
/// The line scales as one, so on a wide panel both halves keep full size at
/// the edges and on a narrow one they shrink together.
Widget _meterLine(Widget left, Widget right, double progress, Color color) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 6,
          child: LayoutBuilder(
            builder: (context, c) {
              // A short line shrinks for height too; widen it by the same
              // factor so the value still reaches the right edge.
              const height = 34.0;
              final k = min(1.0, c.maxHeight / height);
              return FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  height: height,
                  child: IntrinsicWidth(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: c.maxWidth / k),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          left,
                          Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: right,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 3),
        LinearProgressIndicator(
          minHeight: 6,
          borderRadius: BorderRadius.circular(6),
          value: progress.clamp(0, 1),
          color: color,
          backgroundColor: const Color(0xff324e64),
        ),
        const Spacer(),
      ],
    );

/// Stamina from kit, out of 100.
Widget _staminaMeter(int stamina) =>
    _statMeter(Icons.bolt_rounded, 'Stamina', stamina, const Color(0xffffa94d));

Widget _statMeter(IconData icon, String label, int value, Color color) =>
    _meterLine(
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 5),
          _T(
            label,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ],
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              color: color,
            ),
          ),
          const Text(
            ' / 100',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _muted,
            ),
          ),
        ],
      ),
      value / 100,
      color,
    );

Widget _rankMeter(int rank, int points, double progress) {
  final top = rank == 1;
  final accent = top ? _gold : _aqua;
  final left = Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Text(
        '#$rank',
        style: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
        ),
      ),
      const SizedBox(width: 7),
      _T(
        'WORLD',
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: .6,
          color: _muted,
        ),
      ),
    ],
  );
  final right = Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Icon(
        top ? Icons.emoji_events_rounded : Icons.arrow_upward_rounded,
        size: 20,
        color: accent,
      ),
      const SizedBox(width: 3),
      Text(
        _grouped(points),
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w900,
          color: accent,
        ),
      ),
      const SizedBox(width: 5),
      _T(
        top ? 'pts' : 'pts to #${rank - 1}',
        style: const TextStyle(fontSize: 15, color: _muted),
      ),
    ],
  );
  return _meterLine(left, right, progress, accent);
}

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
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Expanded(flex: 10, child: _TrophyRoom(widget.s, list)),
          Expanded(flex: 11, child: _archive(ctx, list, titles)),
        ],
      );
    },
  );

  Widget _archive(
    BuildContext ctx,
    List<RowData> list,
    int titles,
  ) => ListView.builder(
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
                'TITLES  $titles    /    ${widget.s.chapter} / $_lastChapter MILESTONES',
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
}

/// Super Grand Slam: the career's biggest individual titles. Team cups are
/// not part of the singles career, so seven of the spec's nine remain.
class _TrophyRoom extends StatelessWidget {
  const _TrophyRoom(this.s, this.results);
  final Season s;
  final List<RowData> results;

  // Cup, how a result matches it, and the road milestone that asks for it.
  static final _cups = <(String?, bool Function(RowData), int)>[
    (null, (r) => r['tier'] == 'Games', 22),
    (null, (r) => r['tier'] == 'World', 21),
    (null, (r) => r['tier'] == 'Intercontinental', 20),
    (
      null,
      (r) => r['tier'] == 'Continental' && r.str('name').endsWith(' Games'),
      19,
    ),
    (
      null,
      (r) => r['tier'] == 'Continental' && r.str('name').endsWith(' Crown'),
      18,
    ),
    ('Royal Classic 1000', (r) => r['name'] == 'Royal Classic 1000', 16),
    (null, (r) => r['tier'] == 'Finals', 17),
  ];

  @override
  Widget build(BuildContext context) {
    final wins = results.where((r) => r['result'] == 'WIN').toList();
    final cups = [
      for (final (name, match, milestone) in _cups)
        () {
          final won = wins.where(match).map((r) => r.numAt('week_no')).toList()
            ..sort();
          final road = milestone - 1 < s.roadEvents.length
              ? s.roadEvents[milestone - 1]
              : null;
          return (
            name ?? road?.str('name') ?? '',
            won.isEmpty ? null : (won.first - 1) ~/ 52 + 1,
            milestone,
          );
        }(),
    ];
    final count = cups.where((c) => c.$2 != null).length;
    final legend = count == cups.length;
    Widget cup((String, int?, int) c) {
      final (name, year, milestone) = c;
      final won = year != null;
      return Container(
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: won
                ? [const Color(0x55ffcf64), const Color(0x22ffcf64)]
                : [const Color(0x33193d5c), const Color(0x22081627)],
          ),
          border: Border.all(
            color: won ? _gold.withAlpha(200) : const Color(0x334ea8df),
          ),
          boxShadow: won
              ? [BoxShadow(color: _gold.withAlpha(60), blurRadius: 10)]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.emoji_events_rounded,
              size: 30,
              color: won ? _gold : Colors.white.withAlpha(40),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 28,
              child: Center(
                child: _T(
                  name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    color: won ? white : _muted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            _T(
              won ? 'Year $year' : 'Milestone $milestone',
              maxLines: 1,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: won ? _gold : const Color(0x99acbfd4),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: ShapeDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xf7183656), Color(0xf209172b)],
          ),
          shape: _cut.copyWith(
            side: BorderSide(color: legend ? _gold : const Color(0x554ea8df)),
          ),
        ),
        child: _fit(
          SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 9,
              children: [
                Row(
                  children: [
                    const Icon(Icons.workspace_premium_rounded, color: _gold),
                    const SizedBox(width: 6),
                    Expanded(child: _caption('SUPER GRAND SLAM', _gold)),
                    Text(
                      '$count / ${cups.length}',
                      style: const TextStyle(
                        color: white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                for (final row in [cups.sublist(0, 4), cups.sublist(4)])
                  Row(
                    spacing: 7,
                    children: [
                      for (final c in row) Expanded(child: cup(c)),
                      if (row.length < 4) const Spacer(),
                    ],
                  ),
                _T(
                  legend
                      ? 'LEGEND  ·  Super Grand Slam Champion'
                      : 'Win every cup once to become a Legend',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: legend ? 13 : 11.5,
                    fontWeight: legend ? FontWeight.w900 : FontWeight.w600,
                    color: legend ? _gold : _muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A card raised off the arena like a block: a lit face with a glossy top
/// edge, a thick darker side below it and a soft shadow on the floor. The
/// child sits on the face.
class _Slab extends StatelessWidget {
  const _Slab({required this.child});
  final Widget child;
  static const depth = 3.0;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _SlabPainter(depth),
    child: Padding(
      padding: const EdgeInsets.only(bottom: depth),
      child: child,
    ),
  );
}

class _SlabPainter extends CustomPainter {
  const _SlabPainter(this.depth);
  final double depth;

  @override
  void paint(Canvas canvas, Size size) {
    final face = Rect.fromLTWH(0, 0, size.width, size.height - depth);
    final top = _cut.getOuterPath(face);
    final base = top.shift(Offset(0, depth));
    // Shadow on the floor, then the block's side.
    canvas.drawShadow(base, Colors.black, 3, false);
    final side = Path.combine(PathOperation.union, top, base);
    canvas.drawPath(
      side,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff123657), Color(0xff0a1d33)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      base,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = const Color(0x264ea8df),
    );
    // The face: lighter at the top, as if lit from above.
    canvas.drawPath(
      top,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff1b4a72), Color(0xff0f2a48), Color(0xff0a1b31)],
          stops: [0, .45, 1],
        ).createShader(face),
    );
    // Gloss over the top third and a bright bevel along the upper edge.
    canvas.save();
    canvas.clipPath(top);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, face.height * .38),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withAlpha(26), Colors.white.withAlpha(0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, face.height * .38)),
    );
    canvas.restore();
    canvas.drawPath(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xcc9fdcff), Color(0x774ea8df), Color(0x334ea8df)],
        ).createShader(face),
    );
  }

  @override
  bool shouldRepaint(_SlabPainter old) => old.depth != depth;
}

/// The icon for a gear slot. Material has no shoe, so shoes get a drawn
/// sneaker; the other slots use their Material icon.
class _GearIcon extends StatelessWidget {
  const _GearIcon(this.slot, {this.size = 24, this.color});
  final String slot;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? IconTheme.of(context).color ?? white;
    if (slot != 'Shoes') {
      return Icon(_gearIcons[slot], size: size, color: tint);
    }
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _SneakerPainter(tint)),
    );
  }
}

/// A side-view sneaker on a 24-unit grid: upper with a heel collar and a
/// toe cap, three lace marks, and a separate sole.
class _SneakerPainter extends CustomPainter {
  const _SneakerPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final fill = Paint()..color = color;
    final upper = Path()
      ..moveTo(2.5, 15.5)
      ..lineTo(2.5, 9.5)
      ..quadraticBezierTo(2.5, 8, 4, 8)
      ..lineTo(6.5, 8)
      ..quadraticBezierTo(7.5, 10, 9.5, 9.6)
      ..lineTo(10.8, 7)
      ..quadraticBezierTo(15, 10.5, 19, 11.2)
      ..quadraticBezierTo(21.8, 11.8, 21.8, 14)
      ..lineTo(21.8, 15.5)
      ..close();
    // The upper, with lace marks cut out of it.
    final cut = Paint()
      ..color = const Color(0xff000000)
      ..blendMode = BlendMode.dstOut
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    canvas.saveLayer(Offset.zero & const Size(24, 24), Paint());
    canvas.drawPath(upper, fill);
    for (final x in [11.6, 13.4, 15.2]) {
      canvas.drawLine(
        Offset(x, 9.6 + (x - 11.6) * .35),
        Offset(x - 1.2, 11.6 + (x - 11.6) * .35),
        cut,
      );
    }
    canvas.restore();
    // The sole, a rounded bar under a small gap.
    canvas.drawRRect(
      RRect.fromLTRBR(1.8, 16.5, 22.4, 19, const Radius.circular(1.2)),
      fill,
    );
  }

  @override
  bool shouldRepaint(_SneakerPainter old) => old.color != color;
}
