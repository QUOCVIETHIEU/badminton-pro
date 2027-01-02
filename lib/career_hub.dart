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
      final player = _player(s);
      final tour = _tour(s);
      final (info, body) = portrait ? (28, 26) : (32, 31);
      final left = LayoutBuilder(
        builder: (context, box) {
          final stage = box.maxWidth * body / (info + body);
          // Where [Studio] draws the top of the head.
          final metre = min(stage / 1.25, box.maxHeight / 2.13);
          final head = box.maxHeight / 2 - .83 * metre;
          return Stack(
            children: [
              Row(
                children: [
                  Expanded(flex: info, child: player),
                  Expanded(
                    flex: body,
                    child: SizedBox.expand(
                      child: _Turntable(model, s.leftHanded),
                    ),
                  ),
                ],
              ),
              // Over the head. On a phone the row is wider than the stage and
              // reaches left, into the free end of the line above the name.
              Positioned(
                right: 0,
                width: stage + (portrait ? 0 : 84),
                bottom: box.maxHeight - head,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomRight,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: stage),
                    child: _headButtons(s),
                  ),
                ),
              ),
            ],
          );
        },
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

  /// The ways to play and the profile.
  Widget _headButtons(Season s) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _HeadButton(
        'Quick Match',
        const Color(0xff08704a),
        const Color(0xff1fbf74),
        () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                Game(me: _quickProfile(s), onTimed: s.keepQuickTime),
          ),
        ),
      ),
      _HeadButton(
        'Online',
        const Color(0xff5a1fc4),
        const Color(0xff9d5cff),
        () => _online(context, s),
      ),
      _HeadButton(
        'Profile',
        const Color(0xff1546a8),
        const Color(0xff2f86ff),
        () => _profile(context, s, s.self, menu: this),
      ),
    ],
  );

  /// Opens the training of the week; a tournament has to be finished first.
  void _train(Season s) {
    if (s.event == null) {
      run(weeklyTraining);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          width: 330,
          backgroundColor: const Color(0xff14406e),
          shape: const _Lean(side: BorderSide(color: _aqua)),
          content: Center(
            heightFactor: 1,
            child: _T('Finish the tournament first', style: _sport(13)),
          ),
        ),
      );
  }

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
      final mine = [
        for (final i in s.items)
          if (i['category'] == key && i.numAt('owned') > 0) i,
      ];
      // Of the accessories, the finest one owned stands for them all.
      final extra = key == 'Accessory';
      final item = extra
          ? mine.lastOrNull
          : mine.where((i) => i['equipped'] != null).firstOrNull;
      final finish = extra && item != null
          ? _outfit(s, preview: item)[key]
          : outfit[key];
      final title = key == 'Kit' && s.teamKit
          ? 'National shirt'
          : item == null
          ? (extra ? 'None' : 'Starter gear')
          : _gearName(item);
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
                        child: _fit(
                          _caption(
                            '${_tr(key.toUpperCase())}'
                            '${extra && mine.isNotEmpty ? '   ${mine.length}/${_Kind.values.length}' : ''}',
                            _aqua,
                          ),
                        ),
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
          // The way to the profile stands over the player's head; the name
          // keeps the whole row.
          _slot(
            7,
            _caption(s.woman ? "WOMEN'S SINGLES" : "MEN'S SINGLES", _aqua),
          ),
          Expanded(
            flex: 13,
            child: InkWell(
              onTap: () => _profile(context, s, s.self, menu: this),
              child: Row(
                children: [
                  Text(_flag(s.p.str('nation'))),
                  const SizedBox(width: 5),
                  Expanded(child: _playerName(s.p.str('display_name'))),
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
                    onTap: () => _train(s),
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
                  // The round as a badge, with the live score if any.
                  if (active != null) _roundBadge(s.round, saved),
                ],
              ),
            ),
            if (active != null) ...[
              _slot(14, _heading(active.str('name'), 30)),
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
              const SizedBox(height: 4),
              Expanded(
                flex: 14,
                child: Row(
                  spacing: 5,
                  children: [
                    Expanded(
                      child: _sideAction(
                        Icons.account_tree_rounded,
                        'View draw',
                        s.round,
                        _aqua,
                        () => _broadcast(context, s, active, saved: saved),
                      ),
                    ),
                    if (canWithdraw)
                      Expanded(
                        child: _sideAction(
                          Icons.logout_rounded,
                          'Withdraw',
                          _withdrawCost(s),
                          const Color(0xffff8a8a),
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
                        Text(usd(e['prize'])),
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
    final won = row['result'] == 'WIN';
    final id = row.str('event_id'), tier = row.str('tier');
    // The cup, a medal, or the cup that got away.
    final prize = Trophy.won(id, tier, row['result']);
    await _gameConfirm(
      context,
      accent: won ? _gold : _aqua,
      icon: Icons.emoji_events_rounded,
      kicker: _place(row['result']),
      title: row.str('name'),
      subtitle: row['payload_json'] == null ? null : _payout(row),
      trophy: prize ?? Trophy.of(id, tier),
      dimTrophy: prize == null,
      figures: [
        (
          Icons.payments_rounded,
          'Prize',
          '+${usd(now.money - old.money)}',
          now.money > old.money ? lime : _muted,
        ),
        (
          Icons.leaderboard_rounded,
          'World ranking',
          "#${old.p['world_rank']} → #${now.p['world_rank']}",
          _aqua,
        ),
      ],
      goal: now.chapter > old.chapter
          ? 'Milestone cleared  ·  ${now.chapter}/$_lastChapter'
          : null,
      // Only the title counts: say how to try again.
      story: won || now.chapter > old.chapter
          ? null
          : 'Only the champion is paid. Enter again to replay the event from the first round.',
      action: 'Continue',
      cancel: false,
    );
  }
}

String _payout(RowData e, {bool showPrize = false}) {
  final data = jsonDecode(e.str('payload_json')) as RowData;
  if (data['points'] == null) return data.str('summary');
  final prize = showPrize ? "+${usd(data['prize'])}  ·  " : '';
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
    side: BorderSide(color: _aqua.withValues(alpha: .7), width: 1.3),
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
            _aqua.withValues(alpha: .26),
            const Color(0xe0102b45),
            const Color(0xf209172b),
          ],
          stops: const [0, .45, 1],
        ),
      ),
      child: InkWell(
        onTap: action,
        customBorder: shape,
        splashColor: _aqua.withValues(alpha: .2),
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
                                colors: [_aqua, _aqua.withValues(alpha: .6)],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: _aqua.withValues(alpha: .35),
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
                                    _caption('TRAINING', _aqua),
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
                              color: _aqua,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: _aqua.withValues(alpha: .5),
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
                  Container(height: 1, color: _aqua.withValues(alpha: .25)),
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
                                color: _aqua,
                              ),
                              const SizedBox(width: 4),
                              const _T(
                                'Stamina',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: _aqua,
                                ),
                              ),
                              const SizedBox(width: 10),
                              if (maxed)
                                Text(
                                  '$stamina',
                                  style: number.copyWith(color: _aqua),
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
                                    color: _aqua,
                                    shadows: [
                                      Shadow(
                                        color: _aqua.withValues(alpha: .6),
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

/// A small lime badge naming the round, and the live score when a match
/// was left half played.
Widget _roundBadge(String round, RowData? saved) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
  decoration: BoxDecoration(
    color: lime,
    borderRadius: BorderRadius.circular(4),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _T(
        round.toUpperCase(),
        style: const TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
          letterSpacing: .6,
          color: navy,
        ),
      ),
      if (saved != null) ...[
        const SizedBox(width: 5),
        Text(
          "${saved['a']}–${saved['b']}",
          style: const TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w900,
            color: navy,
          ),
        ),
      ],
    ],
  ),
);

/// The line above a play button: which round, and against whom.
String _matchKicker(Season s) => '${s.round}  ·  vs ${s.rival['alias']}';

/// What withdrawing costs, leaving out what is nothing.
String _withdrawCost(Season s) {
  final w = s.withdrawal;
  final parts = [
    if (w.fine > 0) '-\$${w.fine}',
    if (w.points > 0) '-${w.points} pts',
  ];
  return parts.isEmpty ? 'Free' : parts.join('  ·  ');
}

/// A secondary action beside the play button: a tinted icon tile, the
/// label with what it shows or costs beneath, and an arrow, in one tone.
Widget _sideAction(
  IconData icon,
  String title,
  String detail,
  Color tone,
  VoidCallback action,
) => Padding(
  padding: const EdgeInsets.only(top: 2),
  child: Material(
    shape: _cut.copyWith(side: BorderSide(color: tone.withAlpha(70))),
    clipBehavior: Clip.antiAlias,
    color: Colors.transparent,
    child: Ink(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [tone.withAlpha(38), const Color(0x66091a2e)],
          stops: const [0, .7],
        ),
      ),
      child: InkWell(
        onTap: action,
        splashColor: tone.withAlpha(40),
        highlightColor: tone.withAlpha(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 4, 6, 4),
          // One fixed layout for every card, so side by side they scale
          // alike: same icon, same type, whatever the label's length. A wide
          // card keeps its words on the left and its arrow at the right edge.
          child: LayoutBuilder(
            builder: (_, c) => FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: max(146, c.maxWidth / min(1, c.maxHeight / 32)),
                height: 32,
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [tone.withAlpha(70), tone.withAlpha(25)],
                        ),
                        border: Border.all(color: tone.withAlpha(110)),
                      ),
                      child: Icon(icon, size: 17, color: tone),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _T(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: white,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                          _T(
                            detail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: tone.withAlpha(200),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: .3,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: tone.withAlpha(150),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

Widget _hubButton(
  String title,
  VoidCallback? action, {
  bool primary = false,
  String? kicker,
}) {
  final icon = switch (title) {
    'Journal' => Icons.emoji_events_outlined,
    'Store' => Icons.shopping_bag_outlined,
    'Calendar' => Icons.calendar_month_outlined,
    'View draw' => Icons.account_tree_outlined,
    'Withdraw' => Icons.logout,
    'Register now' => Icons.how_to_reg_rounded,
    'Buy a racket' || 'Buy shoes' || 'Buy a kit' => Icons.shopping_bag_rounded,
    _ => null,
  };
  final match = title == 'Play match' || title == 'Continue match';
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
      child: _toEdge(
        primary,
        Padding(
          padding: EdgeInsets.only(bottom: primary ? 2 : 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (match) ...[
                const CustomPaint(size: Size(34, 29), painter: _DuelIcon()),
                const SizedBox(width: 11),
              ] else if (icon != null) ...[
                Icon(
                  icon,
                  size: primary ? 25 : 15,
                  color: primary ? navy : _aqua,
                ),
                SizedBox(width: primary ? 9 : 6),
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
                  _T(
                    title,
                    style: TextStyle(
                      fontWeight: primary ? FontWeight.w900 : FontWeight.w600,
                      fontSize: primary ? 21 : 13,
                      fontStyle: primary ? FontStyle.italic : FontStyle.normal,
                      height: kicker != null ? 1.1 : null,
                    ),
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

/// What a button says, in its middle; a [primary] one has its arrows out at
/// the right edge.
Widget _toEdge(bool primary, Widget child) {
  final words = FittedBox(fit: BoxFit.scaleDown, child: child);
  if (!primary) return words;
  const arrows = 25.0;
  return Row(
    children: [
      // The icon is lighter than the words: a little left of the middle
      // looks centred, and leaves the arrows room.
      const SizedBox(width: 12),
      Expanded(child: Center(child: words)),
      const SizedBox(width: 12),
      const Icon(Icons.double_arrow_rounded, size: arrows, color: navy),
    ],
  );
}

/// Two rackets crossed over a shuttle: a match.
class _DuelIcon extends CustomPainter {
  const _DuelIcon();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 34, size.height / 29);
    Paint pen(double wide) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = wide
      ..strokeCap = StrokeCap.round
      ..color = navy;
    for (final side in [-1.0, 1.0]) {
      canvas
        ..save()
        ..translate(17, 17.5)
        ..rotate(side * .80);
      final head = Rect.fromCenter(
        center: const Offset(0, -12.2),
        width: 9.6,
        height: 12.4,
      );
      canvas
        ..save()
        ..clipPath(Path()..addOval(head));
      for (final o in [-2.4, 0.0, 2.4]) {
        canvas
          ..drawLine(Offset(o, -20), Offset(o, -5), pen(.7))
          ..drawLine(Offset(-6, -12.2 + o), Offset(6, -12.2 + o), pen(.7));
      }
      canvas
        ..restore()
        ..drawOval(head, pen(2))
        ..drawLine(const Offset(0, -6), const Offset(0, 6), pen(1.6))
        ..drawLine(const Offset(0, 7.4), const Offset(0, 13.4), pen(3.4))
        ..restore();
    }
    // The shuttle between the two heads, cork down.
    final ink = Paint()..color = navy;
    canvas
      ..drawPath(
        Path()..addPolygon(const [
          Offset(13.6, 1.2), Offset(15.4, 2.2), Offset(17, 1.2), //
          Offset(18.6, 2.2), Offset(20.4, 1.2), Offset(18.5, 6.8),
          Offset(15.5, 6.8),
        ], true),
        ink,
      )
      ..drawCircle(const Offset(17, 8.6), 1.7, ink);
  }

  @override
  bool shouldRepaint(_DuelIcon old) => false;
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
      // Two clear parts: the cups of the road, then the Super Grand Slam.
      return Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Expanded(flex: 13, child: _RoadCups(widget.s, list)),
            Expanded(flex: 10, child: _TrophyRoom(widget.s, list)),
          ],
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
            road == null
                ? Trophy.of('', 'World')
                : Trophy.of(road.str('id'), road.str('tier')),
          );
        }(),
    ];
    final count = cups.where((c) => c.$2 != null).length;
    final legend = count == cups.length;
    return _cabinet(
      gold: legend,
      icon: Icons.workspace_premium_rounded,
      title: 'Super Grand Slam',
      count: '$count / ${cups.length}',
      footer: legend
          ? 'LEGEND  ·  Super Grand Slam Champion'
          : 'Legend collection',
      rows: [cups.sublist(0, 4), cups.sublist(4)],
      perRow: 4,
      tile: (c) {
        final (name, year, milestone, trophy) = c;
        return _cupTile(
          trophy,
          name,
          year != null ? 'Year $year' : 'Milestone $milestone',
          won: year != null,
        );
      },
    );
  }
}

/// The road's cups before the Super Grand Slam, one column per act: won,
/// best result so far, or still ahead.
class _RoadCups extends StatelessWidget {
  const _RoadCups(this.s, this.results);
  final Season s;
  final List<RowData> results;

  static const _order = ['WIN', 'F', 'BRONZE', 'SF', 'QF', 'GROUP', 'QUAL'];

  @override
  Widget build(BuildContext context) {
    var won = 0;
    final tiles = <Widget>[];
    for (var id = 1; id < _grandSlam; id++) {
      final e = id - 1 < s.roadEvents.length ? s.roadEvents[id - 1] : null;
      if (e == null) continue;
      final played = results.where((r) => r['event_id'] == e['id']).toList();
      RowData? best;
      for (final r in played) {
        final rank = _order.indexOf(r['result']);
        if (rank >= 0 &&
            (best == null || rank < _order.indexOf(best['result']))) {
          best = r;
        }
      }
      final win = best?['result'] == 'WIN';
      if (win) won++;
      final first = played
          .where((r) => r['result'] == 'WIN')
          .map((r) => r.numAt('week_no'))
          .fold<int?>(null, (m, w) => m == null ? w : min(m, w));
      final act = max(
        0,
        _acts.indexWhere((a) => id >= a.first && id <= a.last),
      );
      tiles.add(
        _cupTile(
          // The best taken home so far: the cup, or a medal till then.
          Trophy.won(e.str('id'), e.str('tier'), best?['result']) ??
              Trophy.of(e.str('id'), e.str('tier')),
          e.str('name'),
          win
              ? 'Year ${(first! - 1) ~/ 52 + 1}'
              : best != null
              ? _place(best['result'])
              : 'Milestone $id',
          won: win,
          played: best != null,
          tag: (_acts[act].numeral, _metals[act][0]),
        ),
      );
    }
    // Milestone order, five to a row, so the road reads left to right.
    return _cabinet<Widget>(
      gold: false,
      icon: Icons.emoji_events_rounded,
      title: 'Titles conquered',
      count: '$won / ${tiles.length}',
      rows: [
        for (var i = 0; i < tiles.length; i += 5)
          tiles.sublist(i, min(i + 5, tiles.length)),
      ],
      perRow: 5,
      tile: (t) => t,
    );
  }
}

/// One cup in a cabinet: a dark niche with a lamp on the 3D cup, its event
/// and a status line. The cup takes all the height the words leave. A tap
/// shows it from close by.
Widget _cupTile(
  Trophy trophy,
  String name,
  String status, {
  required bool won,
  bool played = false,
  (String, Color)? tag,
}) {
  final metal = trophy.metal, home = won || trophy.place > 0;
  final edge = won
      ? _gold.withAlpha(210)
      : home
      ? metal[1].withAlpha(120)
      : const Color(0x334ea8df);
  return Builder(
    builder: (context) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _showCup(context, trophy, name, status, won: home),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(4, 5, 4, 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: RadialGradient(
                center: const Alignment(0, -.25),
                radius: .85,
                colors: [
                  Color.lerp(
                    const Color(0xff0b1828),
                    metal[1],
                    won
                        ? .46
                        : home
                        ? .26
                        : .07,
                  )!,
                  const Color(0xff081320),
                ],
              ),
              border: Border.all(color: edge),
              boxShadow: won
                  ? [BoxShadow(color: _gold.withAlpha(50), blurRadius: 10)]
                  : null,
            ),
            child: LayoutBuilder(
              builder: (context, box) => FittedBox(
                child: SizedBox(
                  width: 96,
                  // As tall as the niche is for its width.
                  height: (96 * box.maxHeight / box.maxWidth).clamp(84, 150),
                  child: Column(
                    children: [
                      Expanded(
                        child: SizedBox(
                          width: 88,
                          child: TrophyView(trophy, dim: !home),
                        ),
                      ),
                      const SizedBox(height: 3),
                      SizedBox(
                        height: 25,
                        child: Center(
                          child: _T(
                            name,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                              color: home ? white : _muted,
                            ),
                          ),
                        ),
                      ),
                      _T(
                        status,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: won
                              ? _gold
                              : played
                              ? _aqua
                              : const Color(0x99acbfd4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // The act this cup belongs to, in that act's metal.
          if (tag != null)
            Positioned(
              left: 4,
              top: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: tag.$2.withAlpha(60),
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: tag.$2.withAlpha(150), width: .8),
                ),
                child: Text(
                  tag.$1,
                  style: TextStyle(
                    fontSize: 7.5,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    color: tag.$2,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// A trophy cabinet panel: a heading with a count, rows of tiles and an
/// optional footer line. Tiles share
/// the panel evenly, so it neither scrolls nor leaves empty margins.
Widget _cabinet<C>({
  required bool gold,
  required IconData icon,
  required String title,
  required String count,
  Widget? action,
  String? footer,
  List<List<C>> rows = const [],
  int perRow = 4,
  Widget Function(C)? tile,
}) {
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: ShapeDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xf7183656), Color(0xf209172b)],
      ),
      shape: _cut.copyWith(
        side: BorderSide(color: gold ? _gold : const Color(0x554ea8df)),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        SizedBox(
          height: 26,
          child: Row(
            children: [
              Icon(icon, color: _gold, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _fit(_caption(title.toUpperCase(), _gold)),
                ),
              ),
              ?action,
              const SizedBox(width: 10),
              Text(
                count,
                style: const TextStyle(
                  color: white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Column(
            spacing: 7,
            children: [
              for (final row in rows)
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 7,
                    children: [
                      for (final c in row) Expanded(child: tile!(c)),
                      for (var i = row.length; i < perRow; i++) const Spacer(),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (footer != null)
          Center(
            child: _fit(
              _T(
                footer,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: gold ? 13 : 11.5,
                  fontWeight: gold ? FontWeight.w900 : FontWeight.w600,
                  color: gold ? _gold : _muted,
                ),
              ),
            ),
          ),
      ],
    ),
  );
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

/// The icon for a gear slot. Material has no shoe and no energy drink, so
/// those get a drawn sneaker and can; the other slots use their Material icon.
class _GearIcon extends StatelessWidget {
  const _GearIcon(this.slot, {this.size = 24, this.color});
  final String slot;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? IconTheme.of(context).color ?? white;
    if (slot != 'Shoes' && slot != 'Drink') {
      return Icon(_gearIcons[slot], size: size, color: tint);
    }
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: slot == 'Shoes' ? _SneakerPainter(tint) : _CanPainter(tint),
      ),
    );
  }
}

/// A can of energy drink, leaning, with a bolt cut out of it.
class _CanPainter extends CustomPainter {
  const _CanPainter(this.tint);
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 24, size.height / 24)
      ..translate(12, 12)
      ..rotate(.16);
    final can = Path()
      ..moveTo(-4.6, -9.2)
      ..lineTo(4.6, -9.2)
      ..lineTo(7, -6.2)
      ..lineTo(7, 7.6)
      ..lineTo(4.8, 10.2)
      ..lineTo(-4.8, 10.2)
      ..lineTo(-7, 7.6)
      ..lineTo(-7, -6.2)
      ..close();
    final bolt = Path()
      ..addPolygon(const [
        Offset(1.9, -6), Offset(-4.2, 1.9), Offset(-.7, 1.9), //
        Offset(-1.9, 7.4), Offset(4.2, -.9), Offset(.7, -.9),
      ], true);
    final paint = Paint()..color = tint;
    canvas
      ..drawPath(Path.combine(PathOperation.difference, can, bolt), paint)
      // The lid.
      ..drawRRect(
        RRect.fromLTRBR(-4.8, -11.9, 4.8, -10.2, const Radius.circular(.8)),
        paint,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_CanPainter old) => old.tint != tint;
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

/// The world ranking: the player's own standing and the world's top three
/// on the left, the full table on the right, opened at the player's row.
class _Rankings extends StatefulWidget {
  const _Rankings(this.s);
  final Season s;
  @override
  State<_Rankings> createState() => _RankingsState();
}

class _RankingsState extends State<_Rankings> {
  static const _rowHeight = 38.0;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    // Open the table with the player's own row in view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scroll.hasClients) return;
      final i = _table.indexWhere((r) => r['athlete'] == 'SELF');
      if (i < 0) return;
      final target =
          i * _rowHeight - scroll.position.viewportDimension / 2 + _rowHeight;
      scroll.jumpTo(target.clamp(0, scroll.position.maxScrollExtent));
    });
  }

  List<RowData> get _table => widget.s.table;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Widget _row(RowData r, int i) {
    final self = r['athlete'] == 'SELF';
    final rank = r.numAt('rank');
    return InkWell(
      onTap: () => _profile(context, widget.s, r),
      child: Container(
        height: _rowHeight,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: self
              ? lime.withAlpha(34)
              : i.isEven
              ? const Color(0x14ffffff)
              : Colors.transparent,
          border: Border(
            left: BorderSide(color: self ? lime : Colors.transparent, width: 3),
          ),
        ),
        child: Row(
          children: [
            SizedBox(width: 40, child: Center(child: _placeBadge(rank))),
            const SizedBox(width: 8),
            Text(_flag(r.str('nation')), style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                r.str('name'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: self ? FontWeight.w900 : FontWeight.w700,
                  color: self ? lime : white,
                ),
              ),
            ),
            SizedBox(
              width: 84,
              child: Text(
                _grouped(r.numAt('points')),
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: self ? lime : _ice,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }

  static const _goldLeaf = [Color(0xfffff3c4), _gold, Color(0xffb07a22)];

  /// The honour board: the player's rank in gold leaf, then the podium.
  Widget _honour(
    BuildContext context,
    int rank,
    RowData? me,
    int? gap,
    List<RowData> table,
  ) {
    final s = widget.s;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: ShapeDecoration(
        gradient: const RadialGradient(
          center: Alignment(0, -1.1),
          radius: 1.25,
          colors: [Color(0xff2c3a45), Color(0xf2152a44), Color(0xf709172b)],
          stops: [0, .45, 1],
        ),
        shape: _cut.copyWith(side: BorderSide(color: _gold.withAlpha(150))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.leaderboard_rounded, color: _gold, size: 17),
              const SizedBox(width: 6),
              Expanded(child: _fit(_caption('WORLD RANKING', _gold))),
              Flexible(
                child: _fit(
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _gold.withAlpha(110)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        _T(
                          'Career best',
                          style: const TextStyle(fontSize: 9, color: _muted),
                        ),
                        Text(
                          "#${s.p['best_rank']}",
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: _gold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          // The rank in gold leaf, the name engraved beside it.
          Expanded(
            flex: 5,
            child: _fit(
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ShaderMask(
                    shaderCallback: (r) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: _goldLeaf,
                      stops: [.05, .55, 1],
                    ).createShader(r),
                    child: Text(
                      '#$rank',
                      style: TextStyle(
                        fontSize: 54,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        color: white,
                        letterSpacing: -1,
                        height: 1.05,
                        shadows: [
                          Shadow(color: _gold.withAlpha(90), blurRadius: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(width: 1.5, height: 40, color: _gold.withAlpha(90)),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _flag(s.p.str('nation')),
                        style: const TextStyle(fontSize: 18),
                      ),
                      Text(
                        s.p.str('display_name').toUpperCase(),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          color: white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Row(
            spacing: 6,
            children: [
              _rankStat(
                'Current points',
                _grouped(me?.numAt('points') ?? 0),
                _ice,
              ),
              if (gap != null)
                _rankStat(
                  'Points to reach #${rank - 1}',
                  '+${_grouped(gap)}',
                  lime,
                )
              else
                _rankStat('Career best', "#${s.p['best_rank']}", _gold),
            ],
          ),
          // A gilded rule naming the podium.
          Padding(
            padding: const EdgeInsets.only(top: 9, bottom: 2),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.transparent, _gold.withAlpha(150)],
                      ),
                    ),
                  ),
                ),
                Icon(
                  Icons.diamond_rounded,
                  size: 8,
                  color: _gold.withAlpha(200),
                ),
                Flexible(
                  flex: 3,
                  child: _fit(_caption('TOP 3 IN THE WORLD', _gold)),
                ),
                Icon(
                  Icons.diamond_rounded,
                  size: 8,
                  color: _gold.withAlpha(200),
                ),
                Expanded(
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_gold.withAlpha(150), Colors.transparent],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 7,
            child: LayoutBuilder(
              builder: (context, box) {
                final pillar = box.maxHeight * .42;
                final top = box.maxHeight - pillar - 2;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 5,
                  children: [
                    for (final (place, rise) in [(2, .7), (1, 1.0), (3, .48)])
                      if (table.length >= place)
                        Expanded(
                          flex: place == 1 ? 12 : 10,
                          child: _step(
                            context,
                            table[place - 1],
                            place,
                            top,
                            pillar * rise,
                          ),
                        ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// One podium step: the player above, the numbered block below.
  Widget _step(
    BuildContext context,
    RowData r,
    int place,
    double top,
    double height,
  ) {
    final medal = _rankMedals[place - 1];
    final light = Color.lerp(medal, white, .45)!;
    return InkWell(
      onTap: () => _profile(context, widget.s, r),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          SizedBox(
            height: top,
            child: FittedBox(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                width: 100,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 30,
                      height: 30,
                      child: TrophyView(Trophy.medal(place)),
                    ),
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xff0b1a2e),
                        border: Border.all(color: medal, width: 2),
                        boxShadow: [
                          BoxShadow(color: medal.withAlpha(90), blurRadius: 10),
                        ],
                      ),
                      child: Text(
                        _flag(r.str('nation')),
                        style: const TextStyle(fontSize: 17),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      r.str('name'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: white,
                      ),
                    ),
                    Text(
                      _grouped(r.numAt('points')),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: light.withAlpha(200),
                      ),
                    ),
                    const SizedBox(height: 3),
                  ],
                ),
              ),
            ),
          ),
          Container(
            height: height,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 3),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(6),
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [medal.withAlpha(170), medal.withAlpha(20)],
              ),
              border: Border(top: BorderSide(color: light, width: 2)),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(6),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [white.withAlpha(45), Colors.transparent],
                stops: const [0, .45],
              ),
            ),
            child: FittedBox(
              child: Text(
                '$place',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  color: white,
                  shadows: [Shadow(color: medal, blurRadius: 8)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final table = _table;
    final i = table.indexWhere((r) => r['athlete'] == 'SELF');
    final me = i < 0 ? null : table[i];
    final rank = me == null ? s.p.numAt('world_rank') : me.numAt('rank');
    final above = i > 0 ? table[i - 1] : null;
    final gap = me == null || above == null
        ? null
        : above.numAt('points') - me.numAt('points');
    Widget head(
      String text, {
      double? width,
      TextAlign align = TextAlign.start,
    }) {
      final t = _T(
        text.toUpperCase(),
        textAlign: align,
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.1,
          color: _muted,
        ),
      );
      return width == null
          ? Expanded(child: t)
          : SizedBox(width: width, child: t);
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          // The player's standing, then the world's top three on a podium.
          Expanded(flex: 9, child: _honour(context, rank, me, gap, table)),
          // The full table.
          Expanded(
            flex: 14,
            child: _rankPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(11, 0, 14, 6),
                    child: Row(
                      children: [
                        head('#', width: 48),
                        const SizedBox(width: 31),
                        head('Player'),
                        head('Points', width: 84, align: TextAlign.end),
                      ],
                    ),
                  ),
                  Container(height: 1, color: const Color(0x334ea8df)),
                  Expanded(
                    child: ListView.builder(
                      controller: scroll,
                      itemExtent: _rowHeight,
                      itemCount: table.length,
                      itemBuilder: (_, i) => _row(table[i], i),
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
}

const _rankMedals = [_gold, Color(0xffd7e2ec), Color(0xffe09a5f)];

Widget _rankPanel({
  required Widget child,
  Color edge = const Color(0x554ea8df),
}) => Container(
  padding: const EdgeInsets.all(12),
  decoration: ShapeDecoration(
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xf7183656), Color(0xf209172b)],
    ),
    shape: _cut.copyWith(side: BorderSide(color: edge)),
  ),
  child: child,
);

Widget _rankStat(String label, String value, Color color) => Expanded(
  child: Container(
    padding: const EdgeInsets.fromLTRB(9, 5, 8, 6),
    decoration: ShapeDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withAlpha(36), color.withAlpha(6)],
      ),
      shape: BeveledRectangleBorder(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(7),
          bottomRight: Radius.circular(7),
        ),
        side: BorderSide(color: color.withAlpha(80)),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _fit(_T(label, style: const TextStyle(fontSize: 9.5, color: _muted))),
        _fit(
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              color: color,
            ),
          ),
        ),
      ],
    ),
  ),
);

/// The rank as a badge: medal colours for the top three.
Widget _placeBadge(int rank, {double size = 26}) {
  final medal = rank >= 1 && rank <= 3 ? _rankMedals[rank - 1] : null;
  return Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: medal == null
          ? null
          : RadialGradient(colors: [Color.lerp(medal, white, .35)!, medal]),
      border: medal == null ? null : Border.all(color: white.withAlpha(120)),
    ),
    child: Text(
      rank == 0 ? '–' : '$rank',
      style: TextStyle(
        fontSize: rank >= 100 ? size * .38 : size * .46,
        fontWeight: FontWeight.w900,
        fontStyle: FontStyle.italic,
        color: medal == null ? _ice : navy,
      ),
    ),
  );
}

/// One player's run in the event in progress.
class _Run {
  _Run(this.p);
  final RowData p;
  int won = 0, lost = 0, sets = 0, reached = 0;
  String? out;
  bool champion = false;
  bool get self => p['id'] == 'SELF';
}

/// The standings of the event being played: everyone in its draw, the
/// players still in first, then the rest by how far they went.
class _EventStandings extends StatelessWidget {
  const _EventStandings(this.s);
  final Season s;
  static const _rowHeight = 38.0;

  List<_Run> _runs() {
    final b = s.draw;
    final runs = <String, _Run>{};
    _Run run(RowData p) => runs.putIfAbsent(p.str('id'), () => _Run(p));
    run(s.self);
    for (final g in b['groups'] as List? ?? []) {
      for (final m in g) {
        run(m as RowData);
      }
    }
    final played = (b['rounds'] as List? ?? []).cast<RowData>();
    for (final (i, r) in played.indexed) {
      for (final m in (r['matches'] as List).cast<RowData>()) {
        final sets = [
          for (final x in m['sets'] as List)
            ((x as List)[0] as int, x[1] as int),
        ];
        if (sets.isEmpty || m['a'] == null || m['b'] == null) continue;
        final a = run(m['a']), c = run(m['b']);
        final first = sets.where((x) => x.$1 > x.$2).length > sets.length ~/ 2;
        final winner = first ? a : c, loser = first ? c : a;
        for (final (x, y) in sets) {
          a.sets += (x - y).sign;
          c.sets -= (x - y).sign;
        }
        winner.won++;
        loser.lost++;
        a.reached = c.reached = i + 1;
        if (r['stage'] != 'Group') loser.out = _roundTitle(r);
        if (r['stage'] == 'Knockout' && r.numAt('n') == 2) {
          winner.champion = true;
        }
      }
    }
    // Waiting for their next match: one round further than played.
    final waiting = [
      s.self,
      ...b['field'] as List? ?? [],
      if (b['stage'] == 'Qualifier') ...b['bench'] as List? ?? [],
    ].cast<RowData>();
    for (final p in waiting) {
      final r = run(p);
      if (r.out == null) r.reached = played.length + 1;
    }
    // After the groups, whoever did not go through is out in the groups.
    if (b['stage'] != 'Group' && (b['groups'] as List? ?? []).isNotEmpty) {
      final through = {
        for (final r in played.where((r) => r['stage'] != 'Group'))
          for (final m in r['matches'] as List) ...[
            (m['a'] as RowData?)?['id'],
            (m['b'] as RowData?)?['id'],
          ],
        for (final p in waiting) p['id'],
      };
      for (final r in runs.values) {
        if (!through.contains(r.p['id'])) r.out ??= 'Group stage';
      }
    }
    final world = {for (final r in s.table) r['athlete']: r.numAt('rank')};
    int rank(_Run r) => world[r.p['id']] ?? 9999;
    return runs.values.toList()..sort((a, b) {
      for (final v in [
        (b.champion ? 1 : 0) - (a.champion ? 1 : 0),
        (a.out == null ? 0 : 1) - (b.out == null ? 0 : 1),
        b.reached - a.reached,
        b.won - a.won,
        b.sets - a.sets,
      ]) {
        if (v != 0) return v;
      }
      return rank(a) - rank(b);
    });
  }

  Widget _status(_Run r) {
    final (icon, label, color) = r.champion
        ? (Icons.emoji_events_rounded, 'Champion', _gold)
        : r.out == null
        ? (Icons.play_arrow_rounded, 'In competition', lime)
        : (Icons.close_rounded, r.out!, _muted);
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      spacing: 4,
      children: [
        Icon(icon, size: 14, color: color),
        Flexible(
          child: _T(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, _Run r, int i) {
    final self = r.self;
    final athlete = s.table.where((t) => t['athlete'] == r.p['id']);
    return InkWell(
      onTap: athlete.isEmpty ? null : () => _profile(context, s, athlete.first),
      child: Container(
        height: _rowHeight,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: self
              ? lime.withAlpha(34)
              : i.isEven
              ? const Color(0x14ffffff)
              : Colors.transparent,
          border: Border(
            left: BorderSide(color: self ? lime : Colors.transparent, width: 3),
          ),
        ),
        child: Opacity(
          opacity: r.out == null || self ? 1 : .6,
          child: Row(
            children: [
              SizedBox(width: 40, child: Center(child: _placeBadge(i + 1))),
              const SizedBox(width: 8),
              Text(
                _flag(r.p.str('nation')),
                style: const TextStyle(fontSize: 15),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  r.p.str('alias'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: self ? FontWeight.w900 : FontWeight.w700,
                    color: self ? lime : white,
                  ),
                ),
              ),
              SizedBox(
                width: 54,
                child: Text(
                  '${r.won}–${r.lost}',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: self ? lime : _ice,
                  ),
                ),
              ),
              SizedBox(
                width: 50,
                child: Text(
                  r.sets > 0 ? '+${r.sets}' : '${r.sets}',
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontSize: 12, color: _muted),
                ),
              ),
              SizedBox(width: 128, child: _status(r)),
              const SizedBox(width: 6),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = s.event;
    if (e == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            const Icon(Icons.emoji_events_outlined, color: _aqua, size: 30),
            _T(
              'No event in progress',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: _ice,
              ),
            ),
            _T(
              'Enter an event from the calendar to see its standings here.',
              style: const TextStyle(fontSize: 12, color: _muted),
            ),
          ],
        ),
      );
    }
    final runs = _runs();
    final at = runs.indexWhere((r) => r.self);
    final me = runs[at];
    final left = runs.where((r) => r.out == null).length;
    Widget head(String text, {double? width, TextAlign? align}) {
      final t = _T(
        text.toUpperCase(),
        textAlign: align ?? (width == null ? TextAlign.start : TextAlign.end),
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.1,
          color: _muted,
        ),
      );
      return width == null
          ? Expanded(child: t)
          : SizedBox(width: width, child: t);
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          // The event and the player's place in it.
          Expanded(
            flex: 9,
            child: _rankPanel(
              edge: lime.withAlpha(150),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.emoji_events_rounded,
                        color: _aqua,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Expanded(child: _fit(_caption('IN COMPETITION', _aqua))),
                      _roundBadge(s.round, null),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _fit(_heading(e.str('name'), 20)),
                  Expanded(
                    child: _fit(
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '#${at + 1}',
                            style: const TextStyle(
                              fontSize: 52,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              color: white,
                              letterSpacing: -1,
                            ),
                          ),
                          Text(
                            ' / ${runs.length}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: _muted,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${_flag(s.p.str('nation'))}  ${s.p.str('display_name')}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: lime,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    spacing: 6,
                    children: [
                      _rankStat('Won–lost', '${me.won}–${me.lost}', _ice),
                      _rankStat(
                        'Sets',
                        me.sets > 0 ? '+${me.sets}' : '${me.sets}',
                        _aqua,
                      ),
                      _rankStat('Players left', '$left', lime),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // The next match, opening the full draw.
                  InkWell(
                    onTap: () => _broadcast(context, s, e),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: const Color(0x66061120),
                        border: Border.all(color: const Color(0x404ea8df)),
                      ),
                      child: Row(
                        spacing: 8,
                        children: [
                          const Icon(
                            Icons.account_tree_outlined,
                            color: _aqua,
                            size: 16,
                          ),
                          Expanded(
                            child: _fit(
                              Row(
                                spacing: 6,
                                children: [
                                  _T(
                                    'Next opponent',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: _muted,
                                    ),
                                  ),
                                  Text(
                                    '${_flag(s.rival.str('nation'))} ${s.rival.str('alias')}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _T(
                            'Draw',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: _aqua,
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: _aqua,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Everyone in the draw.
          Expanded(
            flex: 14,
            child: _rankPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(11, 0, 14, 6),
                    child: Row(
                      children: [
                        head('#', width: 40, align: TextAlign.center),
                        const SizedBox(width: 39),
                        head('Player'),
                        head('W–L', width: 54),
                        head('Sets', width: 50),
                        head('Status', width: 128),
                      ],
                    ),
                  ),
                  Container(height: 1, color: const Color(0x334ea8df)),
                  Expanded(
                    child: ListView.builder(
                      itemExtent: _rowHeight,
                      itemCount: runs.length,
                      itemBuilder: (context, i) => _row(context, runs[i], i),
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
}
