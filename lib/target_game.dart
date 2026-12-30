part of 'main.dart';

/// Hit the target, on the match court itself: a ring is painted somewhere on
/// the far half, the bot serves, and the player returns three shuttles into
/// it with the buttons of a real match. Once a day, and each shot is paid the
/// moment it lands.
class _TargetGame extends _MiniPage {
  const _TargetGame(super.menu);
  @override
  State<_TargetGame> createState() => _TargetGameState();
}

class _TargetMatch extends _Feed {
  /// Goes on after the shots already played on [day].
  _TargetMatch(super.owner, super.sound)
    : day = owner.today,
      marks = owner.targetMarks() {
    _place();
    feed();
  }

  static const shots = Rewards.targetShots;
  final String day;

  /// The radii of the rings in metres, and what each is worth in
  /// dollars.
  static const rings = [.36, .70, 1.08], worth = [3, 2, 1];

  /// Seconds an arrow or a shot is held for all of its range.
  static const _steer = 1.1, _load = .95;

  final List<int> marks;

  /// The middle of the ring, in a new place for every shot.
  P goal = const P(1.2, 4.4);
  P? _sent;

  bool get done => marks.length == shots;
  int get total => marks.fold(0, (a, b) => a + b);

  /// Anywhere the whole ring is in the singles court, and its middle is seen
  /// over the net, but well away from where it was. The day
  /// decides: leaving and coming back brings no easier ring.
  void _place() {
    final old = goal;
    final dice = Random('$day/${marks.length}'.hashCode ^ owner.seed);
    do {
      goal = P(dice.nextDouble() * 3 - 1.5, 2.35 + dice.nextDouble() * 3.2);
    } while ((goal - old).length < 1.3);
  }

  @override
  void feed() {
    // A serve taken again after a pause keeps its ring.
    if (phase == Phase.point && marks.isNotEmpty) _place();
    setup();
  }

  // Below 1.3, when a match would pick a serve by itself, long or short.
  @override
  double get before => 1.25;
  @override
  double get after => 1.6;
  @override
  bool get another => !done;

  /// The bot serves from the side the ring is not on, and stays there.
  @override
  int get side => goal.x < 0 ? -1 : 1;

  /// A slower serve: time to steer and to load the shot.
  @override
  double get _serveTempo => .84;

  // The direction may be set as soon as the ring is seen.
  @override
  bool get _canAim => phase == Phase.ready || canReturn;
  @override
  double get aimLimit => sidelines.limit;
  @override
  double get aimCharge => aim == 0
      ? 0
      : _aimPointer == null
      ? _aimLocked
      : ((clock - _aimStart) / _steer).clamp(0.0, 1.0);
  @override
  bool takeAimWarning(double frameSeconds) => false;

  /// The line moves at one speed from the middle to just past the sideline.
  @override
  double get _aimX => aim * sidelines.halfWidth * aimCharge / aimLimit;

  @override
  void press(Shot shot, Object input) {
    // Two quick presses are two tries here, not a feint.
    _lastTap = double.negativeInfinity;
    super.press(shot, input);
  }

  @override
  double? get charge {
    if (_holding == null) return _locked;
    final power = ((clock - _start) / _load).clamp(0.0, 1.0);
    // Even the shortest tap clears the net.
    return queued == Shot.drop ? max(Match.weakDrop, power) : power;
  }

  @override
  bool get risky => queued == Shot.clear && (charge ?? 0) > Match.longClear;

  /// Where the shuttle comes down if it is struck now.
  P? get spot {
    final power = charge ?? 1;
    final y = switch (queued) {
      Shot.drop => .80 + 2.8 * (power - Match.weakDrop) / (1 - Match.weakDrop),
      Shot.clear => 2.8 + 3.9 * power / Match.longClear,
      Shot.smash => 2.6 + 3.4 * power,
      _ => null,
    };
    return y == null ? null : P(_aimX, y);
  }

  @override
  P? get _landing => _sent;

  /// The shot whose range has the ring in it.
  @override
  bool wants(Shot s) => s == (goal.y < 3.1 ? Shot.drop : Shot.clear);

  @override
  void hit(Player p, Shot s, bool serve) {
    _sent = p == me ? spot : null;
    super.hit(p, s, serve);
    _sent = null;
    if (p == me) {
      // The bot only watches.
      delay = double.infinity;
      _leaveAt = null;
    } else {
      _base = P(-side * 2.15, 3.5);
    }
  }

  @override
  void score() {
    final f = flight!, returned = _lastHitter == me;
    var mark = 0;
    if (returned) {
      if (!f.fault) {
        final ring = rings.indexWhere((r) => (f.to - goal).flat.length <= r);
        if (ring >= 0) mark = worth[ring];
      }
    }
    marks.add(mark);
    info = !returned
        ? 'Missed'
        : switch (mark) {
            3 => 'Bullseye!',
            2 => 'Very close',
            1 => 'On the edge',
            _ when f.net => 'Net',
            _ when f.out => 'Out',
            _ => 'Off target',
          };
    ball = f.to;
    phase = Phase.point;
    elapsed = 0;
    _clearInput();
    clearAim();
    sound((clip: CourtClip.floor, volume: 1.0));
    if (mark == worth.first) {
      sound((clip: CourtClip.applause, volume: 1.0));
    } else if (mark == 0) {
      sound((clip: CourtClip.sigh, volume: .5));
    }
  }

  @override
  void paintFloor(Arena on) {
    Path ring(P at, double radius) => Path()
      ..addPolygon([
        for (var i = 0; i < 48; i++)
          on.project(at + P(cos(i * pi / 24), sin(i * pi / 24)) * radius),
      ], true);
    final u = on.camera.scale(goal);

    // The ring, painted on the mat, with a wave that calls the eye to it.
    if (phase == Phase.ready) {
      final t = clock % 1.3 / 1.3;
      on.c.drawPath(
        ring(goal, rings.last * (1 + .55 * t)),
        _rim(lime.withAlpha((200 * (1 - t)).round()), max(1.5, u * .05)),
      );
    }
    for (final (i, color) in const [
      Color(0xfff2603a),
      Color(0xfff5fcff),
      lime,
    ].indexed) {
      on.c.drawPath(ring(goal, rings[2 - i]), on.ink(color));
    }
    on.c.drawPath(ring(goal, rings.last), _rim(navy.withAlpha(150), 1.2));

    if (phase == Phase.point && _lastHitter == me && marks.last > 0) {
      final t = (elapsed / .6).clamp(0.0, 1.0);
      if (t < 1) {
        for (final late in [0.0, .3]) {
          final k = (t - late).clamp(0.0, 1.0);
          on.c.drawPath(
            ring(goal, .3 + 2 * k),
            _rim(lime.withAlpha((255 * (1 - t)).round()), max(2, u * .07)),
          );
        }
      }
    }

    if (phase != Phase.ready && !canReturn) return;
    // The line is the direction. The mark that runs along it is the power.
    final x = _aimX, out = wide;
    final color = out ? const Color(0xffff563c) : lime;
    on
      ..quad(x - .07, .05, x + .07, 6.7, navy.withAlpha(190))
      ..quad(x - .03, .05, x + .03, 6.7, color.withAlpha(230));
    if (spot case final at?) {
      final tint = out || risky ? const Color(0xffff563c) : white;
      final thick = max(2.0, u * .055);
      for (final (paint, wider) in [
        (_rim(navy, thick + 2.4), .03),
        (_rim(tint, thick), .0),
      ]) {
        on.c.drawPath(ring(at, .26), paint);
        for (final way in const [P(1, 0), P(-1, 0), P(0, 1), P(0, -1)]) {
          on.c.drawLine(
            on.project(at + way * (.26 - wider)),
            on.project(at + way * (.46 + wider)),
            paint,
          );
        }
      }
    }
  }

  @override
  double get panelWidth => 300;

  @override
  Widget get panel => SizedBox(
    width: panelWidth,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        shape: const _Lean(side: BorderSide(color: Color(0x59a9c4e4))),
        color: navy.withAlpha(235),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 11, 26, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              children: [
                Text(usd(total), style: _sport(34, lime)),
                Text(
                  ' / ${usd(shots * worth.first)}',
                  style: _sport(16, _muted),
                ),
                const Spacer(),
                for (var i = 0; i < shots; i++) _slot(i),
              ],
            ),
            _T(
              phase == Phase.point
                  ? switch (shots - marks.length) {
                      0 => 'Round over',
                      1 => 'Last shot',
                      final n => '$n shots left',
                    }
                  : canReturn
                  ? queued != null
                        ? 'Release on the target'
                        : wants(Shot.drop)
                        ? 'Hold Drop for power'
                        : 'Hold Clear for power'
                  : phase == Phase.ready
                  ? 'Hold an arrow to steer'
                  : 'Watch the landing',
              maxLines: 1,
              style: _sport(15, white),
            ),
          ],
        ),
      ),
    ),
  );

  /// One shot, with what it brought.
  Widget _slot(int i) {
    final played = i < marks.length, now = i == marks.length;
    return Container(
      width: 40,
      height: 30,
      margin: const EdgeInsets.only(left: 5),
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        shape: _Lean(
          side: BorderSide(
            color: now ? lime : const Color(0x809fb6d8),
            width: now ? 2 : 1,
          ),
        ),
        color: played
            ? _MiniRound._markColor(marks[i] / worth.first)
            : const Color(0x66060d18),
      ),
      child: played ? Text(usd(marks[i]), style: _sport(15, navy)) : null,
    );
  }
}

class _TargetGameState extends State<_TargetGame>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _TargetMatch g;
  late final Ticker ticker;
  final frames = ValueNotifier(0);
  late Arena _action = Arena(g, frames);
  Duration last = Duration.zero;
  Object? hud;

  final sounds = CourtAudio();
  bool over = false;
  static const title = 'Hit the target', color = Color(0xff17a673);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    sounds
      ..enabled = _Prefs.sound
      ..warmUp();
    g = _TargetMatch(widget.menu.current!, sounds.play);
    ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    frames.dispose();
    g.crowd.dispose();
    g._officialPictures.dispose();
    g._setting.dispose();
    g._netting.dispose();
    sounds.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !over && !g.paused) _pause();
  }

  /// Pays what is not yet paid; asked again on the way out, in case saving
  /// failed the first time.
  void _pay() {
    final menu = widget.menu;
    if (menu.current!.targetMarks(g.day).length >= g.marks.length) return;
    menu.change(() => menu.current!.shootTarget(g.day, g.marks));
  }

  void _leave() {
    // A shuttle already struck counts: leaving is no second try.
    if (g.live && g._lastHitter == g.me) {
      g.score();
    }
    _pay();
    Navigator.pop(context);
  }

  void _go() {
    g.paused = false;
    last = Duration.zero;
    if (!ticker.isActive) ticker.start();
  }

  void _pause() => setState(() {
    if (over) return;
    if (!g.paused) {
      ticker.stop();
      for (final key in [g._holding, g._aimPointer].whereType<Object>()) {
        g.release(key);
      }
      g.paused = true;
      return;
    }
    // A shuttle still to be returned is served again.
    if (g.phase == Phase.ready || g.receiver == g.me && g.live) g.feed();
    _go();
  });

  void _tick(Duration now) {
    var dt = min(.055, (now - last).inMicroseconds / 1e6);
    last = now;
    final played = g.marks.length;
    while (dt > 0) {
      final step = min(.008, dt);
      g.tick(step);
      dt -= step;
    }
    if (g.marks.length > played) {
      _pay();
      if (_Prefs.haptics) {
        g.marks.last > 0
            ? HapticFeedback.heavyImpact()
            : HapticFeedback.lightImpact();
      }
    }
    frames.value++;
    if (g.done && g.phase == Phase.point && g.elapsed >= g.after) {
      ticker.stop();
      setState(() => over = true);
      return;
    }
    final state = (
      (g.phase, g.marks.length, g.info, g.canReturn, g.smashReady),
      (g.aim, g.aimCharge, g.queued, g.charge, g.driveQueued),
    );
    if (hud != state) setState(() => hud = state);
  }

  /// What the three shots brought.
  Widget _end() {
    final tone = _Tone.of(color);
    return _GameCase(
      tone: tone,
      width: 420,
      onClose: _leave,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 20, 0, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CaseHead(
              tone: tone,
              tag: title,
              icon: Icons.ads_click_rounded,
              title: 'Round over',
              subtitle: 'Three new shots tomorrow',
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: Row(
                children: [
                  Text(
                    g.total > 0 ? '+${usd(g.total)}' : usd(0),
                    style: _sport(
                      66,
                      g.total > 0 ? lime : _muted,
                    ).copyWith(height: 1.1),
                  ),
                  const Spacer(),
                  SizedBox(
                    height: 44,
                    child: FittedBox(
                      child: Row(
                        children: [
                          for (var i = 0; i < g.marks.length; i++) g._slot(i),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: _ConfirmButton(
                label: 'Close',
                icon: Icons.close_rounded,
                arrow: false,
                color: lime,
                text: navy,
                onTap: _leave,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pauseCase() {
    final tone = _Tone.of(color);
    return _GameCase(
      tone: tone,
      width: 420,
      onClose: _pause,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 20, 0, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CaseHead(
              tone: tone,
              tag: title,
              icon: Icons.ads_click_rounded,
              title: 'Paused',
              subtitle: '${g.marks.length} of ${_TargetMatch.shots} played',
            ),
            const SizedBox(height: 18),
            Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 2,
                    child: _QuietButton(
                      'Leave',
                      _leave,
                      icon: Icons.logout_rounded,
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: _ConfirmButton(
                      label: 'Resume',
                      icon: Icons.play_arrow_rounded,
                      color: lime,
                      text: navy,
                      onTap: _pause,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale =
        min(1.3, min(size.height / 520, size.width / 960)).clamp(.6, 1.3) *
        _Prefs.hud;
    if (_action.layout != g.crowd.layout || _action._venue != g.crowd.venue) {
      _action = Arena(g, frames);
    }
    return PopScope(
      canPop: over,
      onPopInvokedWithResult: (pop, _) {
        if (!pop && !g.paused) _pause();
      },
      child: Scaffold(
        backgroundColor: navy,
        body: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(painter: Arena(g), isComplex: true),
            ),
            RepaintBoundary(
              child: CustomPaint(painter: _action, willChange: true),
            ),
            // The match screen is English only, whatever the menus use.
            if (!over)
              _English(
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.all(16 * scale),
                    child: MatchControls(
                      hudScale: scale,
                      game: g,
                      audio: sounds.enabled,
                      toggleAudio: () => setState(
                        () => _Prefs.soundOn = sounds.enabled = !sounds.enabled,
                      ),
                      pause: _pause,
                    ),
                  ),
                ),
              ),
            if (!over && g.phase == Phase.point)
              // Above the court, clear of the ring and of both players.
              Align(
                alignment: const Alignment(0, -.97),
                child: Transform.scale(
                  alignment: Alignment.topCenter,
                  scale: max(1, scale * 1.35),
                  child: _verdict(
                    '${g.info}${g.marks.last > 0 ? '   +${usd(g.marks.last)}' : ''}',
                    g.marks.last / _TargetMatch.worth.first,
                    g.marks.length,
                  ),
                ),
              ),
            if (g.paused)
              _English(
                child: ColoredBox(
                  color: const Color(0x99020811),
                  child: Center(
                    child: Transform.scale(
                      scale: max(1, scale),
                      child: _pauseCase(),
                    ),
                  ),
                ),
              ),
            // The result is a menu again, in the language of the menus.
            if (over)
              ColoredBox(
                color: const Color(0x99020811),
                child: Center(
                  child: Transform.scale(scale: max(1, scale), child: _end()),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
