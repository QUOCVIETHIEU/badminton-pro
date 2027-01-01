part of 'main.dart';

/// Where the camera looks: [at] is the middle of the picture in metres, and
/// at least [high] by [wide] metres are to be seen.
typedef Framing = ({P at, double high, double wide});

Framing _between(Framing a, Framing b, double t) => (
  at: a.at.mix(b.at, t),
  high: a.high + (b.high - a.high) * t,
  wide: a.wide + (b.wide - a.wide) * t,
);

/// A part of the player to look at, and how far the player turns for it.
enum _Sight {
  full('Full', -.28),
  head('Head', -.42),
  chest('Chest', -.28),
  back('Back', pi - .28),
  arms('Arms', 1.15),
  legs('Legs', -.62);

  const _Sight(this.label, this.turn);
  final String label;
  final double turn;
}

/// What the player shows, and the turn it is seen best from.
enum _Move {
  stand('Stand', -.28),
  walk('Walk', .80),
  run('Run', .95),
  hit('Hit', -.62),
  save('Save', -.55),
  smash('Smash', -.70);

  const _Move(this.label, this.turn);
  final String label;
  final double turn;

  /// Metres a second.
  double get pace => switch (this) {
    walk => 1.45,
    run => 5.4,
    _ => 0,
  };

  List<_Stroke> get strokes => switch (this) {
    hit => const [
      _Stroke(Shot.clear, P(.30, .32, 2.34), P(0, 5.5, 6.5)),
      _Stroke(Shot.drive, P(-.60, .50, 1.18), P(0, 11, 1), back: true),
      _Stroke(Shot.drop, P(.30, .36, 2.30), P(0, 4.2, .8)),
    ],
    save => const [
      _Stroke(Shot.clear, P(.72, .72, .58), P(0, 3.2, 8)),
      _Stroke(Shot.clear, P(-.62, .72, .62), P(0, 3.2, 8), back: true),
    ],
    smash => const [
      _Stroke(Shot.smash, P(.30, .35, 2.76), P(0, 15, -6.5), jump: 1),
    ],
    _ => const [],
  };
}

/// One stroke: where the shuttle is met and how it leaves, in metres and
/// metres a second.
class _Stroke {
  const _Stroke(
    this.shot,
    this.contact,
    this.away, {
    this.back = false,
    this.jump,
  });
  final Shot shot;
  final P contact, away;
  final bool back;
  final double? jump;

  /// From getting ready to standing ready again, round the contact at 0.
  static const start = -.80, end = .86;

  /// How the shuttle comes: down from above, or hard and low.
  P get near => contact.z > 2 ? const P(0, -2.4, -3.2) : const P(0, -5.2, -2.4);

  P flight(double t) =>
      contact + (t < 0 ? near : away) * t + Body.up * (-4.2 * t * t);
  P heading(double t) => ((t < 0 ? near : away) + Body.up * (-8.4 * t)).unit;
}

/// The player on the creation page: shows a part close up, and walks, runs
/// and plays. It only draws anew while something moves.
class _Actor extends ChangeNotifier {
  _Actor(TickerProvider host) {
    _ticker = host.createTicker(_tick);
  }
  late final Ticker _ticker;

  _Move act = _Move.stand;
  _Sight sight = _Sight.full;
  bool left = false;

  late Body body;
  late Framing camera;
  double angle = _Sight.full.turn;
  ({P at, P heading})? shuttle;

  late Body Function() _standing;
  late ({Look look, bool woman, Outfit outfit}) _who;
  late _Marks _rest;

  double? _goal;
  Duration _last = Duration.zero;
  double _clock = 0, _pace = 0, _step = 0;
  int _turn = 0;
  double _swing = _Stroke.start;

  // The picture a change began from: the new one grows out of it.
  Float64List? _points, _normals;
  Framing? _from;
  double _blend = 1;
  static const _change = .36;

  /// Dresses the player: [look] may change while they move.
  void wear(Look look, {required bool woman, required Outfit outfit}) {
    _who = (look: look, woman: woman, outfit: outfit);
    _standing = () => standing(
      blue: true,
      mood: Mood.friendly,
      woman: woman,
      lookId: look.id,
      outfit: outfit,
    );
    _rest = _Marks.of(_pose(_Move.stand, mesh: false), look.size);
    // Another body has other points.
    _points = _normals = null;
    _still = false;
    _draw();
  }

  void hand({required bool left}) {
    if (this.left == left) return;
    this.left = left;
    angle = -angle;
    if (_goal case final goal?) _goal = -goal;
    notifyListeners();
  }

  void look(_Sight to) {
    _begin();
    sight = to;
    _face(to == _Sight.full ? act.turn : to.turn);
  }

  void play(_Move to) {
    if (to == act) return;
    _begin();
    act = to;
    _turn = 0;
    _swing = _Stroke.start;
    _pace = to.pace;
    if (sight == _Sight.full) _face(to.turn);
  }

  /// The finger turns the player.
  void drag(double by) {
    _goal = null;
    angle += by;
    _draw();
  }

  void _face(double turn) {
    final goal = left ? -turn : turn;
    // The shorter way round.
    _goal = angle + _wrapped(goal - angle);
  }

  static double _wrapped(double a) => a - 2 * pi * (a / (2 * pi)).round();

  void _begin() {
    final n = 3 * body.points.length;
    _points = Float64List.sublistView(body.points.raw, 0, n).sublist(0);
    _normals = Float64List.sublistView(body.normals.raw, 0, n).sublist(0);
    _from = camera;
    _blend = 0;
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration now) {
    // A late frame never makes the player jump ahead.
    final dt = min((now - _last).inMicroseconds / 1e6, .05);
    _last = now;
    _clock += dt;
    _blend = min(1, _blend + dt / _change);
    if (_goal case final goal?) {
      angle = goal + (angle - goal) * exp(-9 * dt);
      if ((angle - goal).abs() < .002) {
        angle = goal;
        _goal = null;
      }
    }
    if (_pace > 0) {
      _step = (_step + pi * _pace * dt / strideLength(_pace)) % (2 * pi);
    }
    final strokes = act.strokes;
    if (strokes.isNotEmpty) {
      // Slightly slower than in a match, so the stroke can be followed.
      _swing += dt * .82;
      if (_swing > _Stroke.end) {
        _swing += _Stroke.start - _Stroke.end;
        _turn = (_turn + 1) % strokes.length;
      }
    }
    _draw();
    if (act == _Move.stand && _blend == 1 && _goal == null) _ticker.stop();
  }

  Motion _pose(_Move act, {bool mesh = true}) {
    final strokes = act.strokes;
    final stroke = strokes.isEmpty ? null : strokes[_turn];
    return pose(
      blue: true,
      detail: true,
      buildMesh: mesh,
      mood: Mood.friendly,
      woman: _who.woman,
      lookId: _who.look.id,
      outfit: _who.outfit,
      time: stroke == null ? 1 : _swing,
      contact: stroke?.contact ?? const P(0, 0),
      shot: stroke?.shot ?? Shot.clear,
      backhand: stroke?.back ?? false,
      jumpWeight: stroke?.jump,
      velocity: P(0, act.pace),
      step: _step,
      clock: _clock,
      stand: act == _Move.stand ? 1 : 0,
      farewell: act == _Move.walk ? _stroll : null,
    );
  }

  /// Off the court: upright, the racket hanging from its own hand.
  static const FarewellPose _stroll = (
    blend: 1,
    leftHanded: true,
    transfer: 0,
    reach: 0,
    palm: P(.3, .1, .9),
    handAxis: P(0, 1, 0),
    greeting: 0,
    bend: 0,
    look: 0,
    glance: 0,
    salute: 0,
    pump: 0,
  );

  bool _drawn = false, _still = false;
  void _draw() {
    final resting = act == _Move.stand && _blend == 1;
    // A turn alone needs no new body.
    final keep = resting && _still;
    final old = _drawn && !keep ? body : null;
    final tall = _who.look.size;
    _Marks now;
    if (act == _Move.stand) {
      if (!keep) body = _standing();
      now = _rest;
    } else {
      final motion = _pose(act);
      body = motion.body;
      now = _Marks.of(motion, 1);
    }
    final t = Curves.easeInOutCubic.transform(_blend);
    if (_blend < 1) {
      final points = _points, normals = _normals;
      if (points != null && points.length == 3 * body.points.length) {
        _mix(points, body.points.raw, t);
        _mix(normals!, body.normals.raw, t);
      }
    }
    final aim = _aim(now, tall);
    final from = _from;
    camera = from == null || _blend == 1 ? aim : _between(from, aim, t);
    final strokes = act.strokes;
    shuttle = strokes.isEmpty || _blend < 1 && _turn == 0 && _swing < -.62
        ? null
        : (
            at: strokes[_turn].flight(_swing),
            heading: strokes[_turn].heading(_swing),
          );
    _drawn = true;
    _still = resting;
    old?.recycle();
    notifyListeners();
  }

  static void _mix(Float64List from, Float64List to, double t) {
    for (int i = 0; i < from.length; i++) {
      to[i] = from[i] + (to[i] - from[i]) * t;
    }
  }

  /// The camera for the part looked at, going along with it.
  Framing _aim(_Marks now, double tall) {
    final head = now.head - _rest.head;
    final feet = now.feet - _rest.feet;
    final moving = act != _Move.stand;
    // The arm nearer to the camera is the one to see.
    final side = .33 * sin(left ? -angle : angle);
    return switch (sight) {
      _Sight.full => switch (act) {
        _Move.stand => (at: const P(0, 0, .94), high: 2.13, wide: 1.25),
        _Move.walk => (at: const P(0, 0, .94), high: 2.13, wide: 1.30),
        _Move.run => (at: const P(0, .05, .94), high: 2.13, wide: 1.45),
        _Move.hit => (at: const P(0, .08, 1.28), high: 2.86, wide: 1.55),
        _Move.save => (at: const P(.08, .22, .94), high: 2.13, wide: 1.95),
        // Rises half as far as the player, who is seen to leave the floor.
        _Move.smash => (
          at: P(0, .08, 1.28 + .60 * max(0, head.z)),
          high: 2.90,
          wide: 1.55,
        ),
      },
      _Sight.head => (at: P(0, .03, 1.615 * tall) + head, high: .48, wide: .36),
      _Sight.chest || _Sight.back => (
        at: P(0, 0, 1.19 * tall) + head,
        high: moving ? 1.15 : .98,
        wide: moving ? 1.0 : .82,
      ),
      _Sight.arms => (
        at: P(side, .06, 1.06 * tall) + head * .8,
        high: moving ? 1.30 : .98,
        wide: moving ? 1.1 : .62,
      ),
      _Sight.legs => (
        at: P(0, 0, .46 * tall) + feet * .6 + head * .25,
        high: moving ? 1.24 : 1.08,
        wide: moving ? 1.15 : .74,
      ),
    };
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

/// The points of a player a camera goes by.
typedef _MarkPoints = ({P head, P feet});

extension type _Marks(_MarkPoints at) {
  factory _Marks.of(Motion m, double scale) => _Marks((
    head: m.head * scale,
    feet: (m.feet[0] + m.feet[1]) * (.5 * scale),
  ));
  P get head => at.head;
  P get feet => at.feet;
}

/// Draws the actor on the lit disc, and the shuttle they play.
class _ActorPainter extends CustomPainter {
  _ActorPainter(this.actor, this.margin)
    : super(repaint: Listenable.merge([actor, _FlagArt.arrivals]));
  final _Actor actor;

  /// The room the buttons take at either side.
  final double margin;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.clipRect(Offset.zero & size);
    final studio = Studio(
      actor.body,
      actor.angle,
      false,
      mirrored: actor.left,
      stage: true,
      shine: false,
      camera: actor.camera,
      margin: margin,
    );
    final shuttle = actor.shuttle;
    // Behind the player while it is on the far side of them.
    final behind =
        shuttle != null &&
        shuttle.at.yaw(actor.left ? -actor.angle : actor.angle).y < 0;
    if (behind) _fly(c, size, studio, shuttle);
    studio.paint(c, size);
    if (shuttle != null && !behind) _fly(c, size, studio, shuttle);
    c.restore();
  }

  void _fly(Canvas c, Size size, Studio studio, ({P at, P heading}) s) {
    final bird = Body(false);
    bird.shuttlecock(s.at, s.heading * -1, size: shuttleScale);
    final (:place, :eye) = studio.view(size);
    drawBody(c, bird, place, eye, bright: true, mirrored: actor.left);
    bird.recycle();
  }

  @override
  bool shouldRepaint(_ActorPainter old) =>
      old.actor != actor || old.margin != margin;
}

/// A button on the stage: a small figure over its word.
class _StageKey extends StatelessWidget {
  const _StageKey({
    super.key,
    required this.label,
    required this.figure,
    required this.on,
    required this.onTap,
  });
  final String label;
  final _Sign figure;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    child: Material(
      shape: _cut.copyWith(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(8),
          bottomRight: Radius.circular(8),
        ),
        side: BorderSide(
          color: on ? lime : const Color(0x554ea8df),
          width: on ? 1.5 : 1,
        ),
      ),
      color: on ? const Color(0xff21402f) : const Color(0xff0b1d33),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: LayoutBuilder(
          builder: (_, c) {
            final text = (c.maxHeight * .24).clamp(8.5, 13.0);
            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 8,
                vertical: c.maxHeight * .10,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: CustomPaint(painter: _FigureSign(figure, on)),
                    ),
                  ),
                  SizedBox(height: c.maxHeight * .04),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: _sport(text, on ? lime : _ice),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

/// The signs of the stage, on a field of 24 by 24: a head, limbs as lines,
/// and the parts in [lit] in full colour while the rest steps back.
enum _Sign {
  full(_front, {0, 1, 2, 3, 4, 5}),
  head(_front, {0}),
  chest(_front, {1}),
  back(_front, {1}, turned: true),
  arms(_front, {2, 3}),
  legs(_front, {4, 5}),
  stand(_front, {0, 1, 2, 3, 4, 5}, racket: [20.2, 13.4, 21.8, 8.4]),
  walk(
    [
      [12.4, 3.4],
      [12.2, 8, 11.6, 13.6],
      [12.2, 8, 9, 10.6, 8.2, 14],
      [12.2, 8, 15, 11, 17.4, 12.8],
      [11.6, 13.6, 14.4, 17.4, 15.2, 22],
      [11.6, 13.6, 10.4, 18, 7.4, 21.6],
    ],
    {0, 1, 2, 3, 4, 5},
  ),
  run(
    [
      [15, 3.6],
      [13.6, 7.8, 10.8, 13],
      [13.6, 7.8, 9, 8, 6.8, 11.4],
      [13.6, 7.8, 16, 11.6, 19.4, 10],
      [10.8, 13, 15.4, 15, 14.6, 20],
      [10.8, 13, 9.4, 17.6, 4, 17.8],
    ],
    {0, 1, 2, 3, 4, 5},
  ),
  hit(
    [
      [9.6, 5.4],
      [9.8, 9.4, 9.8, 15],
      [9.8, 9.4, 5.6, 10.6, 4.6, 7.4],
      [9.8, 9.4, 13.6, 8.6, 15.6, 5.8],
      [9.8, 15, 13.4, 17.6, 14.2, 22],
      [9.8, 15, 7.6, 18.6, 5.2, 22],
    ],
    {0, 1, 2, 3, 4, 5},
    racket: [15.6, 5.8, 20, 3],
  ),
  save(
    [
      [11.4, 7.6],
      [10.4, 11.4, 7.4, 15.6],
      [10.4, 11.4, 6.6, 10.6, 3.4, 8.4],
      [10.4, 11.4, 13.6, 13.8, 16, 14.8],
      [7.4, 15.6, 13.2, 16.6, 14, 22],
      [7.4, 15.6, 4.8, 19.4, 1.6, 22],
    ],
    {0, 1, 2, 3, 4, 5},
    racket: [16, 14.8, 20.6, 17.4],
  ),
  smash(
    [
      [10.8, 6.6],
      [10.6, 10.2, 9.6, 15],
      [10.6, 10.2, 14.4, 11, 17, 8.6],
      [10.6, 10.2, 7.4, 7.6, 8, 4],
      [9.6, 15, 13.2, 16.4, 11.6, 20],
      [9.6, 15, 7.6, 18, 3.6, 17.4],
    ],
    {0, 1, 2, 3, 4, 5},
    racket: [8, 4, 4, 2.4],
  );

  const _Sign(this.parts, this.lit, {this.racket, this.turned = false});

  /// The middle of the head, then back, two arms and two legs.
  final List<List<double>> parts;
  final Set<int> lit;

  /// From the hand to the middle of the strings.
  final List<double>? racket;
  final bool turned;

  static const _front = [
    [12.0, 3.4],
    [12.0, 8.4, 12.0, 13.4],
    [9.4, 8.0, 7.2, 11.2, 6.8, 14.4],
    [14.6, 8.0, 16.8, 11.2, 17.2, 14.4],
    [10.8, 14.2, 10.0, 18.2, 9.6, 22.0],
    [13.2, 14.2, 14.0, 18.2, 14.4, 22.0],
  ];
}

class _FigureSign extends CustomPainter {
  const _FigureSign(this.figure, this.on);
  final _Sign figure;
  final bool on;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.shortestSide / 24);
    final bright = on ? lime : _aqua;
    final dim = on ? const Color(0x66a9bdb0) : const Color(0x779fc0da);
    final upright = identical(figure.parts, _Sign._front);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // The parts that matter lie over the others.
    for (final lit in [false, true]) {
      for (final (i, p) in figure.parts.indexed) {
        if (figure.lit.contains(i) != lit) continue;
        line.color = lit ? bright : dim;
        if (i == 0) {
          c.drawCircle(Offset(p[0], p[1]), 2.7, Paint()..color = line.color);
          continue;
        }
        line.strokeWidth = i == 1 ? (upright ? 4.6 : 3.8) : 2.5;
        final path = Path()..moveTo(p[0], p[1]);
        for (int k = 2; k < p.length; k += 2) {
          path.lineTo(p[k], p[k + 1]);
        }
        c.drawPath(path, line);
      }
    }
    line
      ..color = bright
      ..strokeWidth = 1.5;
    if (figure.racket case final r?) {
      final hand = Offset(r[0], r[1]), head = Offset(r[2], r[3]);
      final way = head - hand;
      c.drawLine(hand, hand + way * .45, line);
      c.save();
      c.translate(head.dx, head.dy);
      c.rotate(way.direction);
      c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 5.4, height: 4),
        line,
      );
      c.restore();
    }
    if (figure.turned) {
      // An arrow round the waist.
      c.drawArc(
        const Rect.fromLTWH(2.4, 7.6, 19.2, 7.4),
        -.35,
        pi + .7,
        false,
        line,
      );
      c.drawPath(
        Path()
          ..moveTo(.8, 12.4)
          ..lineTo(2.7, 9.4)
          ..lineTo(5.4, 11.6),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_FigureSign old) => old.figure != figure || old.on != on;
}
