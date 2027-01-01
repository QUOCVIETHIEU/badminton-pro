part of 'main.dart';

/// Smash power, on the match court itself: twelve jump smashes in three waves
/// against a defender who steps across to cover a side. The player runs,
/// jumps and strikes without help; an arrow picks the side and the Smash
/// button, held, sets how hard, with the keys of a real match. The best round
/// of the day pays.
class _SmashGame extends _MiniPage {
  const _SmashGame(super.menu);
  @override
  State<_SmashGame> createState() => _SmashGameState();
}

class _SmashMatch extends _CourtRound with _Force {
  _SmashMatch(super.owner, super.sound) {
    // The feet of the best bot; where it goes is set below.
    level = difficulties.length - 1;
    marks.clear();
    feed();
  }

  @override
  MiniGame get game => MiniGame.smash;
  @override
  int get tries => 12;
  static const waves = 3;
  int get inWave => tries ~/ waves;
  int get wave => min(waves - 1, marks.length ~/ inWave);
  bool get opening => !done && marks.length % inWave == 0;
  bool get last => marks.length == tries - 1;

  /// Seconds from the racket of the bot to the top of the player's jump.
  double get _liftTime => done
      ? .8
      : opening
      ? 2.1
      : const [1.8, 1.62, 1.48][wave];

  /// Seconds before the contact in which the defender steps across, and in
  /// which one who only feinted turns round.
  double get _stepAt => const [1.15, 1.15, 1.05][wave];
  double get _turnAt => const [.0, .66, .54][wave];
  double get _feints => const [.0, .35, .5][wave];

  /// Seconds Smash is held for all of its range.
  double get _load => const [1.1, 1.0, .9][wave];

  /// How deep a smash lands, in metres behind the net: the softest and the
  /// hardest, which is out; what even a defender on the other side still
  /// reaches; and the lime zone at the back, smaller from wave to wave.
  static const _near = 2.4, _far = 7.4, _soft = 4.0;
  (double, double) get zone => (const [5.3, 5.55, 5.8][wave], 6.62);
  static const _wide = 1.62;

  final _dice = Random();

  /// The side the defender ends up on, and whether the first step lies.
  int cover = 1;
  bool feint = false;

  /// The side struck at, 0 for the middle, and how deep.
  int choice = 0;
  double _depth = 0;

  /// Where the mark on the floor stands across the court; it slides over to
  /// the side picked.
  double _markX = 0;

  /// The speed of the smash in the air, and the fastest of the round.
  int speed = 0, top = 0;
  int streak = 0;

  String said = '';
  double _said = -9, _struck = -9, _burst = -9;
  P _spot = const P(0, 0);

  bool get _lifted => live && receiver == me && !done;
  @override
  bool get rushing => live && receiver == cpu && _lastHitter == me;

  double get _left => contactTime - elapsed;

  /// Whether the side and the force can still be set.
  bool get open => _lifted && !missed && _left > 0;

  double get _reach => _near + (_far - _near) * (charge ?? 0);
  bool _inZone(double y) => y >= zone.$1 && y <= zone.$2;
  bool get _out => _depth > 6.7;

  /// Whether the smash in the air gets past the defender.
  bool get _wins => choice != 0 && choice != cover && _depth >= _soft && !_out;
  bool _perfect = false;

  /// Seconds the smash takes, and how hot it burns, up to about 1.6.
  double get rushTime => _depth < _soft ? .7 : .43 - .15 * _power;
  double get _power => ((speed - 250) / 170).clamp(.5, 1.0);
  double get heat => 2.2 * _power - .6;
  @override
  double get burstAt => _burst;
  @override
  P get burstSpot => _spot;
  @override
  bool get burstBig => _perfect;

  /// Whether the word on the last smash still shows.
  bool get speaks => clock - _said < .8;

  @override
  bool get hangs => last && open && _left < .7;

  @override
  void feed() {
    if (phase != Phase.point) {
      serving = false;
      setup();
      return;
    }
    // The next one is lifted from the hand, where all stand.
    phase = Phase.rally;
    receiver = cpu;
    flight = null;
    _incomingSmash = missed = false;
    _blockStance = null;
    ball = cpu.pos + P(.34 * cpu.lateral, -.5, 1.12);
    hit(cpu, Shot.clear, false);
  }

  /// A new round, from the serve.
  void again() {
    marks.clear();
    streak = top = 0;
    _said = _struck = _burst = -9;
    phase = Phase.ready;
    feed();
  }

  @override
  double get before => .7;
  @override
  double get after => done ? .9 : .28;
  @override
  bool get another => !done;
  @override
  bool wants(Shot s) => open && s == Shot.smash;
  @override
  bool uses(Shot s) => s == Shot.smash;
  @override
  bool get smashReady => false;

  // An arrow only picks a side: a tap is enough, and another changes it.
  @override
  bool get _canAim => open;
  @override
  double get aimCharge => aim == 0 ? 0 : 1;
  @override
  double get aimLimit => 1;

  /// Holding Smash loads it; pressing again starts over.
  @override
  void press(Shot shot, Object input) {
    if (paused || !open || shot != Shot.smash) return;
    queued = shot;
    _holding = input;
    _locked = null;
    _start = clock;
  }

  /// For a tap that is not a touch, as from a screen reader.
  @override
  void play(Shot s) {
    if (s != Shot.smash || paused || !open) return;
    queued = s;
    _holding = null;
    _locked = .7;
  }

  @override
  double? get charge => queued == null
      ? null
      : _striking
      ? _power
      : _holding == null
      ? _locked
      : min(1.0, (clock - _start) / _load);

  /// While the engine works out the stroke: a soft one is no feint here.
  bool _striking = false;

  @override
  bool get risky => _reach > 6.7;

  @override
  void leave() {
    // A smash on its way counts for what it would have brought.
    if (rushing && !done) _settle();
  }

  void _settle() => _wins
      ? _mark(_perfect ? 2 : 1, _perfect ? 'Perfect' : 'Winner')
      : _mark(
          0,
          _out
              ? 'Out'
              : _depth < _soft
              ? 'Too soft'
              : 'Blocked',
        );

  void _mark(int worth, String word) {
    marks.add(worth);
    streak = worth > 0 ? streak + 1 : 0;
    if (worth > 0) top = max(top, speed);
    said = [
      word,
      if (_lastHitter == me) '$speed km/h',
      if (streak > 2) 'x$streak',
    ].join('   ');
    _said = clock;
  }

  // The player always goes for the smash; the bot sends back what it reaches,
  // and stands still at the end.
  @override
  Shot? get requested => !live || missed || done || flight!.fault
      ? null
      : receiver == me
      ? Shot.smash
      : Shot.clear;

  @override
  double turnOf(Player p) => p == cpu && _lifted ? (_base.x / 1.25) * .35 : 0;

  @override
  P? get _landing => _aimed;
  P? _aimed;

  @override
  Flight _retime(Player p, Flight f) {
    if (p == me) return f.atTempo(f.tempo * f.duration / rushTime);
    // High and steep, so that it is met far back in the court.
    f = Flight(
      f.from,
      f.to,
      1.75,
      Flight.shuttleDrag,
      3.1,
      sidelines: f.sidelines,
    );
    // On the way down, at the height of the player's jump.
    var t = f.duration * .5;
    while (t < f.duration - .01 && f.at(t).z > 2.76) {
      t += .004;
    }
    return f.atTempo(f.tempo * t / _liftTime);
  }

  @override
  double get trail => rushing ? 1.6 + .8 * heat : 1;

  @override
  void hit(Player p, Shot s, bool serve) {
    for (final p in players) {
      p.startRally(100);
    }
    if (p == me) {
      _struck = clock;
      choice = aim.sign.toInt();
      _depth = _reach;
      // The line is where it is fastest.
      speed = (196 + 295 * charge!).round();
      _striking = true;
      _perfect = _wins && _inZone(_depth);
      _aimed = P(choice * _wide, _depth);
    } else {
      // Not for a lift from the hand.
      if (rushing && flight != null) {
        _settle();
      }
      cover = _dice.nextBool() ? 1 : -1;
      feint = _dice.nextDouble() < _feints;
      clearAim();
      _clearInput();
      _markX = 0;
      // Never far from the player, never twice in the same place.
      _aimed = P(
        (me.pos.x + (_dice.nextBool() ? 1 : -1) * (.5 + _dice.nextDouble()))
            .clamp(-1.5, 1.5),
        -4.9 - _dice.nextDouble() * .35,
      );
    }
    super.hit(p, s, serve);
    _aimed = null;
    _striking = false;
    if (p == me) {
      quality = _perfect ? ShotQuality.clean : ShotQuality.poor;
      if (_perfect) sound((clip: CourtClip.smash, volume: 1.0));
      return;
    }
    quality = ShotQuality.normal;
    if (done) delay = double.infinity;
  }

  @override
  void _defendSmash(Flight f) {
    delay = .04;
    _blockBoost = 60;
    var t = f.duration * f.crossing + .02;
    while (t < f.duration - .02 && f.at(t).z > 1.0) {
      t += .004;
    }
    standingTime = t;
    final q = f.at(t);
    // To the side it covers, also when the shuttle is not there.
    _blockStance = _wins
        ? P(cover * 1.75, q.y + .6)
        : P(q.x - (q.x - cpu.pos.x).clamp(-.45, .45), q.y + .66);
    bot = Shot.clear;
  }

  @override
  bool _canBlock(Player p) => p == cpu ? !_wins : super._canBlock(p);

  // It meets the shuttle whenever Smash was pressed.
  @override
  bool smashConnects(Player p) =>
      p == me ? queued != null : super.smashConnects(p);

  @override
  void planContact(Shot? shot) =>
      super.planContact(receiver == me ? Shot.smash : shot);

  @override
  void tick(double dt) {
    if (_lifted) {
      final left = _idealSmash - elapsed;
      final way = left > _stepAt
          ? 0
          : feint && left > _turnAt
          ? -cover
          : cover;
      _base = P(way * 1.25, 3.25);
      _markX += (aim * _wide - _markX) * min(1, dt * 18);
    }
    super.tick(dt);
    if (rushing && _wins && cpu.contact.x * cover < 0) {
      // The racket goes with the feet, away from the shuttle.
      cpu.contact = P(-cpu.contact.x, cpu.contact.y, cpu.contact.z);
      cpu.backhand =
          (cpu.contact.x - (_blockStance ?? cpu.pos).x) * cpu.lateral < -.12;
    }
  }

  @override
  void score() {
    final struck = !done && _lastHitter == me;
    if (struck && !_wins) {
      _settle();
      sound((clip: CourtClip.sigh, volume: .5));
    } else if (struck) {
      _settle();
      _burst = clock;
      _spot = flight!.to;
      sound((clip: CourtClip.applause, volume: done || _perfect ? 1.0 : .5));
    } else if (!done) {
      missed = true;
      _mark(0, 'Hold Smash');
      sound((clip: CourtClip.sigh, volume: .5));
    }
    ball = flight!.to;
    phase = Phase.point;
    elapsed = 0;
    _clearInput();
    sound((clip: CourtClip.floor, volume: 1.0));
  }

  @override
  void paintFloor(Arena on) {
    // The lime zone in either corner. The one struck at lights up with the
    // strike and fades once the shuttle is down.
    final lit = rushing
        ? ease(0, .06, elapsed)
        : phase == Phase.point && _lastHitter == me
        ? 1 - ease(0, .26, elapsed)
        : 0.0;
    final (front, back) = zone;
    for (final side in const [-1, 1]) {
      final corner = Path()
        ..addPolygon([
          for (final (x, y) in [
            (.5, front),
            (2.5, front),
            (2.5, back),
            (.5, back),
          ])
            on.project(P(x * side, y)),
        ], true);
      final color = side != choice
          ? lime
          : Color.lerp(lime, _wins ? white : const Color(0xffff563c), lit)!;
      on.c
        ..drawPath(
          corner,
          Paint()
            ..color = color.withAlpha(
              side == choice ? 70 + (120 * lit).round() : 70,
            ),
        )
        ..drawPath(corner, _rim(color, 2));
    }
    if (!open || aim == 0 && queued == null) return;
    // As in Hit the target: the line is the side, and the mark that runs
    // along it is where the shuttle comes down.
    final y = _reach, x = _markX;
    final color = risky
        ? const Color(0xffff563c)
        : _inZone(y)
        ? lime
        : white;
    on
      ..quad(x - .08, .05, x + .08, 6.7, navy.withAlpha(150))
      ..quad(x - .04, .05, x + .04, 6.7, white.withAlpha(170));
    if (queued == null) return;
    final at = P(x, y), u = on.camera.scale(at);
    final ring = Path()
      ..addPolygon([
        for (var i = 0; i < 40; i++)
          on.project(at + P(cos(i * pi / 20), sin(i * pi / 20)) * .42),
      ], true);
    on.c
      ..drawPath(ring, Paint()..color = color.withAlpha(110))
      ..drawPath(ring, _rim(navy, max(4, u * .13)))
      ..drawPath(ring, _rim(color, max(2.4, u * .08)));
  }

  /// One ring runs out from where a perfect one was struck.
  @override
  void paintAir(Canvas canvas, Offset Function(P) at, double u) {
    final since = (clock - _struck) / .34;
    if (!_perfect || !rushing || since >= 1) return;
    canvas.drawCircle(
      at(flight!.from),
      u * (.3 + .8 * (1 - (1 - since) * (1 - since))),
      _rim(lime.withAlpha((190 * (1 - since)).round()), u * .07),
    );
  }

  @override
  double get panelWidth => 340;

  @override
  Widget get panel => SizedBox(
    width: panelWidth,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        shape: const _Lean(side: BorderSide(color: Color(0x59a9c4e4))),
        color: navy.withAlpha(235),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(30, 9, 36, 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 7,
          children: [
            Row(
              children: [
                Text('$total', style: _sport(34, lime)),
                Text(' / ${game.perfect}', style: _sport(16, _muted)),
                const SizedBox(width: 14),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: _T(
                      done
                          ? 'Round over'
                          : open && aim == 0
                          ? 'Pick the open side'
                          : open && queued == null
                          ? 'Hold Smash for power'
                          : open && _holding != null
                          ? 'Release in the lime zone'
                          : last
                          ? 'Last smash!'
                          : const [
                              'Away from the defender',
                              'The first step may lie',
                              'Faster now',
                            ][wave],
                      maxLines: 1,
                      style: _sport(14, wave == 0 ? white : _gold),
                    ),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                for (final (i, s) in slots.indexed) ...[
                  if (i > 0) SizedBox(width: i % inWave == 0 ? 11 : 3),
                  Expanded(child: s),
                ],
              ],
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget slot(int i) => _forceSlot(marks, i);
}

class _SmashGameState extends _CourtRoundState<_SmashGame, _SmashMatch>
    with _ForceState {
  @override
  String get title => 'Smash power';
  @override
  Color get color => const Color(0xffe0482f);
  @override
  IconData get icon => Icons.speed_rounded;
  @override
  _SmashMatch make(Season season, void Function(SoundCue) sound) =>
      _SmashMatch(season, sound);

  @override
  Object get hudState => (
    (g.phase, g.marks.length, g.open, g.aim, g.queued, g.charge),
    (word, g.hangs),
  );

  @override
  Widget controls(double scale) => MatchControls(
    hudScale: scale,
    game: g,
    audio: sounds.enabled,
    toggleAudio: _sound,
    pause: _pause,
  );

  @override
  (String, double)? get word => g.speaks && g.marks.isNotEmpty
      ? (g.said, const [0.0, .7, 1.0][g.marks.last])
      : g.opening && (g._lifted || g.phase == Phase.ready)
      ? (const ['Wave 1', 'Wave 2: feints', 'Wave 3: faster'][g.wave], 1)
      : null;

  /// The round is written down once, at its end or on the way out.
  bool leaving = false, saving = false, saved = false;

  /// Whether it brought the most points ever, or the fastest smash.
  bool record = false, faster = false;
  int pay = 0;

  @override
  Future<void> _pay() async {
    final won = g.total, menu = widget.menu;
    if (saved || saving || !g.done && !(leaving && won > 0)) return;
    saving = true;
    while (menu.busy) {
      await Future<void>.delayed(const Duration(milliseconds: 30));
      if (!menu.mounted) return;
    }
    final s = menu.current!;
    pay = s.roundPay(g.game, won);
    record = won > s.bestEver(g.game);
    faster = g.top > s.topSpeed;
    await menu.change(() => s.finishRound(g.game, won, speed: g.top));
    saving = false;
    saved = menu.error == null;
    if (mounted) setState(() {});
  }

  @override
  void _leave() {
    leaving = true;
    super._leave();
  }

  void _again() {
    if (saving) return;
    setState(() {
      over = saved = record = faster = false;
      pay = 0;
      g.again();
      _go();
    });
  }

  @override
  String get ending => record
      ? 'New record!'
      : faster
      ? 'New top speed!'
      : 'Round over';
  @override
  String get more {
    final rest = g.game.prize - widget.menu.current!.paidToday(g.game);
    return rest > 0
        ? _tr(
            'Beat today\'s best to earn up to {n} more',
          ).replaceFirst('{n}', usd(rest))
        : _tr('Today\'s prize is all yours. Play for fun!');
  }

  @override
  Widget get facts => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    mainAxisSize: MainAxisSize.min,
    children: [
      _fact('You earned', '+${usd(pay)}', pay > 0 ? lime : white),
      _fact('Winners', '${g.marks.where((m) => m > 0).length} / ${g.tries}'),
      _fact('Fastest', '${g.top} km/h', _gold),
    ],
  );

  @override
  Widget get result => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Text(
        '${g.total}',
        style: _sport(66, g.total > 0 ? white : _muted).copyWith(height: 1.1),
      ),
      Text(' / ${g.game.perfect}', style: _sport(22, _muted)),
    ],
  );

  @override
  bool get best => record || faster;
  @override
  VoidCallback? get onAgain => _again;
}
