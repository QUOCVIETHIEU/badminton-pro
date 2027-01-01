part of 'main.dart';

/// Smash defence, on the match court itself: a storm of 18 smashes in three
/// waves, one upon the other, to the left or to the right. The shoulders turn
/// that way just before the strike, and from the second wave on they may lie.
/// The player presses the side in time; a press at the last moment is perfect
/// and counts double. Once a day.
class _DefendGame extends _MiniPage {
  const _DefendGame(super.menu);
  @override
  State<_DefendGame> createState() => _DefendGameState();
}

class _DefendMatch extends _CourtRound with _Force {
  _DefendMatch(super.owner, super.sound) {
    // The feet of the best bot; how fast it hits is set below.
    level = difficulties.length - 1;
    serving = true;
    feed();
  }

  @override
  MiniGame get game => MiniGame.defence;
  static const waves = 3;
  int get inWave => tries ~/ waves;
  int get wave => min(waves - 1, marks.length ~/ inWave);

  /// The first smash of a wave, which leaves time to breathe.
  bool get opening => !done && marks.length % inWave == 0;

  /// Seconds from the strike to the strings of the player, ever fewer.
  double get _flightTime => .56 - .20 * min(1.0, marks.length / (tries - 1));

  /// Seconds the shuttle takes up to the bot again.
  double get _liftTime => opening ? 1.15 : .72 - .06 * wave;

  /// How often the shoulders turn to the wrong side first.
  double get _fakes => const [.0, .3, .4][wave];

  /// Seconds before the strike in which the shoulders tell the side, and a
  /// press is taken.
  static const _tell = .34;

  /// The latest press that still returns it, in seconds before the contact,
  /// and the least time the swing takes. A press in time never fails.
  static const _latest = .05, _reach = .09;

  /// Seconds before that in which a press is perfect.
  static const _sweet = .13;

  final _dice = Random();

  int choice = 0;

  /// The side of the next smash or of the one in the air, whether the
  /// shoulders lie about it.
  int way = 1;
  bool fake = false, _late = false, _perfect = false;

  /// Returns in a row.
  int streak = 0;

  /// The word on the last smash, and when things happened on [clock].
  String said = '';
  double _said = -9, _returned = -9;
  P _spot = const P(0, 0);

  bool get _lifted => live && receiver == cpu;
  bool get _smashed => live && receiver == me;
  bool get last => marks.length == tries - 1;

  @override
  bool get rushing => _smashed;
  @override
  double get burstAt => _returned;
  @override
  P get burstSpot => _spot;
  @override
  bool get burstBig => _perfect;

  /// Whether a press counts: from the turn of the shoulders to the contact.
  bool get open =>
      choice == 0 &&
      (_smashed && !missed || _lifted && !done && remaining < _tell);

  /// Whether that word still shows.
  bool get speaks => clock - _said < (opening ? .55 : .72);

  /// The last smash hangs in the air before it comes down at full power.
  @override
  double get pace {
    if (!hangs) return 1;
    return _lifted
        ? 1 - .5 * ease(.36, .24, remaining)
        : .5 + .5 * ease(.0, .12, elapsed);
  }

  @override
  bool get hangs =>
      last && (_lifted && remaining < .36 || _smashed && elapsed < .12);

  @override
  bool get settles => marks.length % inWave == 0;

  @override
  void feed() {
    choice = 0;
    if (phase != Phase.point) {
      serving = true;
      setup();
      return;
    }
    // After a miss the next one is lifted from the hand where all stand.
    phase = Phase.rally;
    receiver = me;
    flight = null;
    _incomingSmash = missed = false;
    _blockStance = null;
    ball = me.pos + P(.34 * me.lateral, .5, 1.12);
    hit(me, Shot.clear, false);
  }

  @override
  double get before => .7;
  @override
  double get after => done ? .9 : .38;
  @override
  bool get another => !done;
  @override
  bool wants(Shot s) => false;

  void touch(int side) {
    if (paused || !open) return;
    choice = side;
    final left = standingTime - elapsed;
    _late = _smashed && left < _latest;
    _perfect = _smashed && !_late && left < _latest + _sweet;
    if (_smashed) play(Shot.clear);
  }

  @override
  void leave() {
    // A smash on its way counts as missed.
    if (_smashed && !done) _mark(0, 'Missed');
  }

  /// A stopped picture shows the side, so the smash is played again, with a
  /// new one.
  @override
  void resume() {
    if (phase == Phase.ready || live && !done) {
      phase = Phase.ready;
      feed();
    }
  }

  void _mark(int worth, String word) {
    final before = total;
    marks.add(worth);
    streak = worth > 0 ? streak + 1 : 0;
    said = total > before
        ? '$word   +${usd(total - before)}'
        : streak > 2
        ? '$word   x$streak'
        : word;
    _said = clock;
  }

  // The bot always smashes, and stands still once the round is over.
  @override
  Shot? get requested => receiver != cpu
      ? super.requested
      : live && !missed && !done
      ? bot
      : null;

  @override
  void _planReply(Shot incoming, Flight f, bool serve, bool liftedSmash) {
    bot = Shot.smash;
    _botSlice = 0;
    _botBeat = false;
  }

  @override
  double turnOf(Player p) {
    if (p != cpu || !_lifted || done) return 0;
    // A lie is taken back at the very last.
    final truth = fake ? 2 * ease(.17, .09, remaining) - 1 : 1.0;
    return way *
        truth *
        .6 *
        ease(_tell, .2, remaining) *
        ease(0, .06, remaining);
  }

  // Lifts and serves go where the bot can jump; the smash is aimed below.
  @override
  P? get _landing => _aimed;
  P? _aimed;

  @override
  double? get charge => receiver == me && queued != null ? .8 : null;

  @override
  Flight _retime(Player p, Flight f) {
    if (p == cpu || done) return f;
    // On the way down, at the height of the bot's jump.
    var t = f.duration * .5;
    while (t < f.duration - .01 && f.at(t).z > 2.7) {
      t += .004;
    }
    return f.atTempo(f.tempo * t / _liftTime);
  }

  @override
  double get trail => _smashed ? 2.4 + .5 * wave : 1;

  @override
  void hit(Player p, Shot s, bool serve) {
    for (final p in players) {
      p.startRally(100);
    }
    final returning = p == me && !serve && _incomingSmash;
    if (p == cpu) {
      // Through the point beside the player, [_side] from the middle.
      const plane = -2.75, end = -4.95;
      final share = (ball.y - plane) / (ball.y - end);
      _aimed = P(
        (ball.x + (way * _side - ball.x) / share).clamp(-2.45, 2.45),
        end,
      );
    } else {
      _spot = ball;
      if (returning) {
        _returned = clock;
        _mark(_perfect ? 2 : 1, _perfect ? 'Perfect' : 'Saved');
      }
      if (!done) {
        way = _dice.nextBool() ? 1 : -1;
        fake = _dice.nextDouble() < _fakes;
      }
      // Close to where the bot stands, so that it can smash again at once.
      // The last return falls out of its reach.
      _aimed = done
          ? P(cpu.pos.x > 0 ? -2.1 : 2.1, 6.2)
          : P(
              (cpu.pos.x + _dice.nextDouble() - .5).clamp(-.8, .8),
              5.2 + _dice.nextDouble() * .2,
            );
      choice = 0;
    }
    super.hit(p, s, serve);
    _aimed = null;
    if (p == cpu) {
      quality = ShotQuality.poor;
      _base = cpu.pos;
      if (choice != 0) play(Shot.clear);
      return;
    }
    quality = _perfect && returning ? ShotQuality.clean : ShotQuality.normal;
    if (returning && _perfect) sound((clip: CourtClip.smash, volume: 1.0));
    if (done) {
      _blockStance = null;
      delay = double.infinity;
      sound((clip: CourtClip.applause, volume: 1.0));
    } else if (returning && streak % 6 == 0) {
      sound((clip: CourtClip.applause, volume: .55));
    }
  }

  static const _side = 1.32;

  @override
  ({Flight flight, P stance, double time}) _playableSmash(
    Flight original,
    double clearance,
  ) {
    var t = original.duration * original.crossing + .02;
    while (t < original.duration - .01 && original.at(t).z > .95) {
      t += .004;
    }
    // Only the clock of the arc is changed, never its line.
    final time = _flightTime;
    return (
      flight: original.atTempo(original.tempo * t / time),
      stance: me.pos,
      time: time,
    );
  }

  @override
  void planContact(Shot? shot) {
    super.planContact(shot);
    if (receiver == cpu) bot = Shot.smash;
    if (receiver != me || choice == 0 || shot == null) return;
    contactTime = max(standingTime, elapsed + _reach);
    final q = flight!.at(contactTime);
    target = q.flat;
    // To the wrong side as well, as far as to the right one.
    _blockStance = P((q.x.abs() - .45) * choice, q.y - .66);
    _blockBoost = 60;
  }

  @override
  bool _canBlock(Player p) =>
      p == me ? choice == way && !_late : super._canBlock(p);

  @override
  void tick(double dt) {
    if (phase == Phase.ready && !paused) elapsed += dt;
    super.tick(dt);
    if (receiver == me && choice == -way && me.contact.x * way > 0) {
      // The racket goes with the feet, away from the shuttle.
      me.contact = P(-me.contact.x, me.contact.y, me.contact.z);
      me.backhand =
          (me.contact.x - (_blockStance ?? me.pos).x) * me.lateral < -.12;
    }
  }

  @override
  void score() {
    if (_lastHitter == cpu) {
      _mark(0, choice == -way ? 'Wrong side' : 'Too late');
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
    // Two halves to guard, and the one the player went to.
    final lit = choice != 0 && (_smashed || phase == Phase.point);
    for (final side in const [-1, 1]) {
      final mine = lit && side == choice;
      final color = !mine
          ? white
          : choice == way && !_late
          ? lime
          : const Color(0xffff563c);
      double x(double k) => side * k;
      Path shape(List<P> points) =>
          Path()..addPolygon(points.map(on.project).toList(), true);
      // Chevrons painted on the mat that point outwards, brighter as they go.
      for (var i = 0; i < 4; i++) {
        final a = .52 + i * .45;
        final arrow = shape([
          P(x(a), -2.45),
          P(x(a + .22), -2.45),
          P(x(a + .62), -3.25),
          P(x(a + .22), -4.05),
          P(x(a), -4.05),
          P(x(a + .40), -3.25),
        ]);
        if (mine) {
          on.c.drawPath(
            arrow,
            Paint()
              ..color = color.withAlpha(90)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..strokeJoin = StrokeJoin.round,
          );
        }
        on.c.drawPath(
          arrow,
          Paint()..color = color.withAlpha(mine ? 255 : 60 + i * 30),
        );
      }
    }
    // A ring closes round the player as the smash comes down: at its smallest,
    // in lime, the press is perfect.
    if (_smashed && choice == 0) {
      final left = standingTime - elapsed - _latest;
      if (left > 0) {
        final now = left < _sweet;
        final r = .55 + 2.6 * left;
        final circle = Path()
          ..addPolygon([
            for (var i = 0; i < 48; i++)
              on.project(me.pos + P(cos(i * pi / 24), sin(i * pi / 24)) * r),
          ], true);
        final u = on.camera.scale(me.pos);
        on.c
          ..drawPath(circle, _rim(navy.withAlpha(150), u * (now ? .16 : .10)))
          ..drawPath(circle, _rim(now ? lime : white, u * (now ? .11 : .05)));
      }
    }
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
                Text(usd(total), style: _sport(34, lime)),
                Text(' / ${usd(game.prize)}', style: _sport(16, _muted)),
                const SizedBox(width: 14),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: _T(
                      done
                          ? 'Round over'
                          : last
                          ? 'Full power!'
                          : wave == 0 && marks.length > 1
                          ? 'Lime ring: perfect, x2'
                          : const [
                              'Press the side it flies to',
                              'The shoulders may lie',
                              'Full speed now',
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

class _DefendGameState extends _CourtRoundState<_DefendGame, _DefendMatch>
    with _ForceState {
  @override
  String get title => 'Smash defence';
  @override
  Color get color => const Color(0xff2f7fe8);
  @override
  IconData get icon => Icons.shield_rounded;
  @override
  String get more => 'A new storm tomorrow';
  @override
  String get ending =>
      g.marks.every((m) => m > 0) ? 'Not one got through!' : 'Round over';
  @override
  _DefendMatch make(Season season, void Function(SoundCue) sound) =>
      _DefendMatch(season, sound);

  @override
  Object get hudState =>
      ((g.phase, g.marks.length, g.open, g.choice), (word, g.hangs));

  @override
  (String, double)? get word => g.speaks && g.marks.isNotEmpty
      ? (g.said, const [0.0, .7, 1.0][g.marks.last])
      : g.opening && (g._lifted || g.phase == Phase.ready)
      ? (const ['Wave 1', 'Wave 2: fakes', 'Wave 3: full speed'][g.wave], 1)
      : null;

  // The far end is where the next smash is read.
  @override
  bool get wordNear => true;

  @override
  Widget get facts => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (label, value) in [
        ('Returned', '${g.marks.where((m) => m > 0).length} / ${g.tries}'),
        ('Perfect', '${g.marks.where((m) => m > 1).length}'),
        ('Longest streak', '${_longest()}'),
      ])
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            _T(label, style: _sport(13, _ice)),
            Text(value, style: _sport(20)),
          ],
        ),
    ],
  );

  /// Counted from the marks: the round may have been played in two parts.
  int _longest() {
    var best = 0, now = 0;
    for (final m in g.marks) {
      now = m > 0 ? now + 1 : 0;
      best = max(best, now);
    }
    return best;
  }

  @override
  Widget controls(double scale) => SafeArea(
    child: Padding(
      padding: EdgeInsets.all(16 * scale),
      child: LayoutBuilder(
        builder: (context, box) {
          final base = min(
            box.maxHeight * .192,
            box.maxWidth * .084,
          ).clamp(48.0, 96.0);
          final small = (base * .62).clamp(44.0, 54.0), d = base * 1.85;
          Widget pad(int side) {
            final name = side < 0 ? 'Left' : 'Right';
            return Positioned(
              left: side < 0 ? 0 : null,
              right: side < 0 ? null : 0,
              bottom: 0,
              child: _Pad(
                icon: side < 0 ? _Glyph.left : _Glyph.right,
                name: name,
                diameter: d,
                hitPadding: base * .12,
                action: () => g.touch(side),
                selected: g.choice == side,
                hint: g.open,
              ),
            );
          }

          final wide = min(g.panelWidth * scale, box.maxWidth * .40);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Either half of the screen is the button: the eyes stay on play.
              Positioned.fill(
                top: small + 12,
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (e) =>
                      g.touch(e.localPosition.dx < box.maxWidth / 2 ? -1 : 1),
                ),
              ),
              pad(-1),
              pad(1),
              Positioned(
                left: -14 * scale,
                top: 0,
                width: wide,
                child: IgnorePointer(child: FittedBox(child: g.panel)),
              ),
              for (final (glyph, name, right, action) in [
                (
                  sounds.enabled ? _Glyph.sound : _Glyph.mute,
                  sounds.enabled ? 'Mute sound' : 'Enable sound',
                  small + 16,
                  _sound,
                ),
                (_Glyph.pause, 'Pause', 0.0, _pause),
              ])
                Positioned(
                  right: right,
                  top: 0,
                  child: _Pad(
                    icon: glyph,
                    name: name,
                    diameter: small,
                    hitPadding: 0,
                    action: action,
                    selected: false,
                    hint: false,
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}
