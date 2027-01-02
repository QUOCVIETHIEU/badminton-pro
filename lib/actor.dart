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

/// How much of the room a move takes.
enum _Room {
  still(.94, 2.13, 1.25),
  step(.94, 2.13, 1.42),
  lunge(.94, 2.13, 1.95, .34),
  over(1.28, 2.86, 1.55, .08),
  leap(1.28, 2.90, 1.55, .08),
  sweep(1.28, 2.90, 1.95, .34);

  const _Room(this.middle, this.high, this.wide, [this.ahead = 0]);
  final double middle, high, wide, ahead;

  /// [rise] is how far the head is above its place at rest.
  Framing framing(double rise) => (
    // Goes up half as far as the player, who is seen to leave the floor.
    at: P(
      0,
      ahead,
      middle + (this == leap || this == sweep ? .60 * max(0, rise) : 0),
    ),
    high: high,
    wide: wide,
  );
}

/// The moves by kind, as they stand on the board.
enum _Deed {
  footwork('Footwork', Icons.directions_run_rounded),
  strokes('Strokes', Icons.sports_tennis_rounded),
  tricks('Tricks', Icons.bolt_rounded),
  finish('Celebration', Icons.celebration_rounded);

  const _Deed(this.label, this.icon);
  final String label;
  final IconData icon;

  List<_Move> get moves => [
    for (final m in _Move.values)
      if (m.kind == this) m,
  ];
}

/// Everything a player does in a match, and the turn it is seen best from.
/// [key] is the moment its picture on the board is taken, in seconds from
/// the contact for a stroke and from the start for the rest.
enum _Move {
  stand('Stand', -.28, _Room.still),

  ready('Ready', -.45, _Room.step, _Deed.footwork, .3),
  walk('Walk', .80, _Room.step, _Deed.footwork, .35),
  run('Run', .95, _Room.step, _Deed.footwork, .42),
  side('Side step', -.20, _Room.step, _Deed.footwork, .55),
  back('Move back', .95, _Room.step, _Deed.footwork, .45),
  split('Split step', -.30, _Room.step, _Deed.footwork, .19),
  leave('Leave it', -.60, _Room.over, _Deed.footwork, 1.0),

  clear('Clear', -.62, _Room.over, _Deed.strokes, -.03),
  drop('Drop', -.62, _Room.over, _Deed.strokes, .03),
  net('Net drop', -.85, _Room.lunge, _Deed.strokes, 0),
  drive('Drive', -.70, _Room.lunge, _Deed.strokes, 0),
  backhand('Backhand', -.55, _Room.over, _Deed.strokes, 0),
  smash('Smash', -.70, _Room.leap, _Deed.strokes, -.05),
  block('Block', -.45, _Room.lunge, _Deed.strokes, 0),
  save('Save', -.55, _Room.lunge, _Deed.strokes, 0),
  serve('Serve', -.75, _Room.step, _Deed.strokes, -.12),
  receive('Receive', -.75, _Room.step, _Deed.strokes, .6),

  beatClear('Two-beat clear', -.62, _Room.over, _Deed.tricks, -.20),
  beatDrop('Two-beat drop', -.62, _Room.over, _Deed.tricks, -.10),
  beatSmash('Smash feint', -.70, _Room.sweep, _Deed.tricks, -.12),
  slice('Jump slice', -.62, _Room.sweep, _Deed.tricks, 0),
  reverse('Reverse slice', -.62, _Room.sweep, _Deed.tricks, .03),
  punch('Punch clear', -.62, _Room.sweep, _Deed.tricks, 0),
  noLook('No-look drive', -.45, _Room.sweep, _Deed.tricks, 0),

  cheer('Celebrate', -.35, _Room.over, _Deed.finish, .75),
  shake('Handshake', -1.15, _Room.step, _Deed.finish, 1.15),
  victory('Victory', -.28, _Room.over, _Deed.finish, 1.3);

  const _Move(this.label, this.turn, this.room, [this.kind, this.key = 0]);
  final String label;
  final double turn, key;
  final _Room room;
  final _Deed? kind;

  /// How long one round takes in seconds, where no stroke tells.
  double get length => switch (this) {
    split => 1.15,
    leave || receive => 2.3,
    cheer => 1.6,
    shake => 1.95,
    victory => 2.9,
    _ => 2.4,
  };

  /// Whether a round ends in another stance than the next one begins in.
  bool get parted => switch (this) {
    leave || serve || receive || shake || victory => true,
    _ => false,
  };

  /// Metres a second, [t] seconds into the round.
  P velocity(double t) => switch (this) {
    walk => const P(0, 1.45),
    run => const P(0, 5.4),
    side => P(3.3 * sin(2 * pi * t / length), 0),
    back => const P(0, -3.0),
    _ => const P(0, 0),
  };

  // Where the shuttle is met follows the stances of the match
  // (Match._stanceSide and _stanceDepth).
  List<_Stroke> get strokes => switch (this) {
    clear => const [_Stroke(Shot.clear, P(.31, .36, 2.34), P(0, 5.5, 6.5))],
    drop => const [_Stroke(Shot.drop, P(.31, .36, 2.30), P(0, 4.2, .8))],
    net => const [
      _Stroke(Shot.drop, P(.31, .94, 1.34), P(0, 1.5, 1.7)),
      _Stroke(Shot.drop, P(-.39, .94, 1.34), P(0, 1.5, 1.7), back: true),
    ],
    drive => const [
      _Stroke(Shot.drive, P(.31, .94, 1.42), P(0, 11, 1)),
      _Stroke(Shot.drive, P(-.39, .94, 1.42), P(0, 11, 1), back: true),
    ],
    backhand => const [
      _Stroke(Shot.clear, P(-.54, .36, 2.16), P(0, 5.5, 6.5), back: true),
      _Stroke(Shot.drop, P(-.54, .36, 2.16), P(0, 4.2, .8), back: true),
    ],
    block => const [
      _Stroke(Shot.drop, P(.37, .61, 1.10), P(0, 3.4, 2.2), block: true),
      _Stroke(
        Shot.drive,
        P(-.37, .61, 1.10),
        P(0, 9, 1.6),
        back: true,
        block: true,
      ),
    ],
    save => const [
      _Stroke(Shot.clear, P(.72, .72, .58), P(0, 3.2, 8)),
      _Stroke(Shot.clear, P(-.62, .72, .62), P(0, 3.2, 8), back: true),
    ],
    smash => const [
      _Stroke(Shot.smash, P(.30, .35, 2.76), P(0, 15, -6.5), jump: 1),
    ],
    serve => const [
      _Stroke(Shot.drop, servePoint, P(0, 4.4, 2.1), serve: true),
      _Stroke(Shot.clear, servePoint, P(0, 5.2, 8.2), serve: true),
    ],
    beatClear => const [
      _Stroke(Shot.clear, P(.31, .36, 2.30), P(0, 5.5, 6.5), beat: .54),
    ],
    beatDrop => const [
      _Stroke(Shot.drop, P(.31, .36, 2.30), P(0, 4.2, .8), beat: .54),
    ],
    beatSmash => const [
      _Stroke(Shot.smash, P(.30, .35, 2.76), P(0, 4.2, .6), jump: 1, beat: .54),
      _Stroke(
        Shot.smash,
        P(.30, .35, 2.76),
        P(0, 5.5, 5.5),
        jump: 1,
        beat: .54,
        jumpClear: true,
      ),
    ],
    slice => const [
      _Stroke(
        Shot.drop,
        P(.31, .36, 2.52),
        P(-2.0, 5.0, .4),
        jump: .58,
        slice: -1,
      ),
    ],
    reverse => const [
      _Stroke(
        Shot.drop,
        P(.31, .36, 2.52),
        P(1.6, 5.0, .4),
        jump: .58,
        slice: 1,
        reverse: true,
      ),
    ],
    punch => const [
      _Stroke(
        Shot.clear,
        P(.31, .36, 2.52),
        P(1.2, 9, 3.6),
        jump: .58,
        slice: 1,
      ),
    ],
    noLook => const [
      _Stroke(
        Shot.drive,
        P(.31, .36, 2.52),
        P(-2.6, 11, -1),
        jump: .58,
        slice: -1,
      ),
    ],
    _ => const [],
  };
}

/// One stroke: where the shuttle is met and how it leaves, in metres and
/// metres a second. The rest is what the match hands to [pose] for it.
class _Stroke {
  const _Stroke(
    this.shot,
    this.contact,
    this.away, {
    this.back = false,
    this.jump,
    this.beat = 0,
    this.jumpClear = false,
    this.slice = 0,
    this.reverse = false,
    this.block = false,
    this.serve = false,
  });
  final Shot shot;
  final P contact, away;
  final bool back, jumpClear, reverse, block, serve;
  final double? jump;
  final double beat, slice;

  /// From getting ready to standing ready again, round the contact at 0.
  static const start = -.80, end = .86;

  /// How the shuttle comes: down from above, or hard and low.
  P get near => block
      ? const P(0, -9, -3.4)
      : contact.z > 2
      ? const P(0, -2.4, -3.2)
      : const P(0, -5.2, -2.4);

  P flight(double t) =>
      contact + (t < 0 ? near : away) * t + Body.up * (-4.2 * t * t);
  P heading(double t) => ((t < 0 ? near : away) + Body.up * (-8.4 * t)).unit;
}

typedef _Shuttle = ({P at, P heading});

/// Who moves, and in what.
typedef _Mover = ({Look look, bool woman, Outfit outfit});

/// A move under way. What the match works out from one moment to the next,
/// it works out by the same rules.
class _Action {
  _Action(this.act, {required bool left}) {
    _leftHanded = left;
    _enter();
  }
  final _Move act;
  late final bool _leftHanded;

  /// Seconds since this round began, and since the first did.
  double time = 0, total = 0;
  int turn = 0;
  double _step = 0;
  double _watchYaw = 0, _watchPitch = 0;
  P _velocity = const P(0, 0);

  // The end of a match is played by the players of the match themselves.
  Player? _player;
  _Farewell? _farewell;
  double get _closingFrom => act == _Move.shake
      ? _Farewell.netAt - .75
      : _Farewell.victoryAt(false) + .5;

  _Stroke? get stroke {
    final all = act.strokes;
    return all.isEmpty ? null : all[turn];
  }

  // Slightly slower than in a match, so the stroke can be followed.
  static const _slow = .82;
  double get swing => _Stroke.start + time * _slow;
  double get _length =>
      stroke == null ? act.length : (_Stroke.end - _Stroke.start) / _slow;

  /// Whether everything of this move has been seen.
  bool get seen => total > 1.9 && turn == 0;

  void _enter() {
    _watchYaw = _watchPitch = 0;
    if (act != _Move.shake && act != _Move.victory) return;
    const origin = P(0, -3.32);
    final player = _player = Player(1)
      ..leftHanded = _leftHanded
      ..pos = origin;
    final farewell = _farewell = _Farewell(origin, -.42, false);
    const dt = .02;
    for (var t = dt; t <= _closingFrom; t += dt) {
      farewell.update(player, t, dt, false, true);
    }
  }

  /// Goes on by [dt]; true when a new round began.
  bool advance(double dt) {
    time += dt;
    total += dt;
    final again = time >= _length;
    if (again) {
      time -= _length;
      if (act.strokes.isNotEmpty) turn = (turn + 1) % act.strokes.length;
      _enter();
    }
    final before = _velocity.length;
    _velocity = act.velocity(time);
    final pace = _velocity.length;
    if (pace > 0) {
      // The outside foot goes first, as in Player._advanceFeet.
      if (before < .12 && pace >= .12) _step = _velocity.x < 0 ? pi : 0;
      _step = (_step + pi * pace * dt / strideLength(pace)) % (2 * pi);
    }
    if (act == _Move.leave) {
      final look = _watching(_leaving(time), _watchYaw, _watchPitch, dt);
      _watchYaw = look.yaw;
      _watchPitch = look.pitch;
    }
    if (_player case final player? when dt > 0) {
      _farewell!.update(player, _closingFrom + time, dt, false, true);
    }
    return again;
  }

  // A shuttle let go: over the racket shoulder and out behind the line.
  static const _down = 1.35;
  static P _leaving(double t) {
    final s = min(t, _down);
    return P(.42, 3.6 - 4.1 * s, 2.5 + 1.15 * s - 2.19 * s * s);
  }

  _Shuttle? get shuttle {
    if (act == _Move.leave) {
      final s = min(time, _down);
      return (at: _leaving(time), heading: P(0, -4.1, 1.15 - 4.38 * s).unit);
    }
    final s = stroke;
    // The server holds it until the strings meet it.
    if (s == null || s.serve && swing < 0) return null;
    return (at: s.flight(swing), heading: s.heading(swing));
  }

  /// The same [pose] the match moves its players with. No gesture of the
  /// stage's own goes in here: what is changed there shows here and on court.
  Motion pose(_Mover who, double clock, {bool mesh = true}) {
    final s = stroke, player = _player;
    final t = s == null ? 1.0 : swing;
    final motion = motions.pose(
      blue: true,
      detail: true,
      buildMesh: mesh,
      mood: Mood.friendly,
      woman: who.woman,
      lookId: who.look.id,
      outfit: who.outfit,
      time: s != null && s.serve ? max(t, -serveDuration) : t,
      contact: s?.contact ?? const P(0, 0),
      shot: s?.shot ?? Shot.clear,
      backhand: s?.back ?? false,
      jumpWeight: s?.jump,
      beat: s?.beat ?? 0,
      jumpClear: s?.jumpClear ?? false,
      slice: s?.slice ?? 0,
      reverseSlice: s?.reverse ?? false,
      serve: s?.serve ?? false,
      blockingSmash: s?.block ?? false,
      impact: s != null && s.block && t >= 0 ? .7 : 0,
      defense: s == null || !s.block
          ? 0
          : t < 0
          ? ease(0, .105, time)
          : 1 - ease(0, .16, t),
      receive: act == _Move.receive ? 1 - ease(0, .18, time - 1.5) : 0,
      splitTime: act == _Move.split ? time : null,
      celebration: act == _Move.cheer ? 1 : 0,
      pointTime: time - .35,
      watchYaw: _watchYaw * (1 - ease(.12, .43, time - _down)),
      watchPitch: _watchPitch * (1 - ease(.12, .43, time - _down)),
      velocity: player == null
          ? _velocity
          : player.localOffset(player.velocity.yaw(-_farewell!.yaw)),
      step: player?.step ?? _step,
      clock: clock,
      stand: act == _Move.stand ? 1 : 0,
      farewell: _farewell?.gesture,
    );
    // A hand held out is drawn apart from its arm, as on court.
    if (motion.body.offeredHand case final hand? when mesh) {
      motion.body.openHand(
        hand.wrist,
        hand.axis,
        1,
        motion.body.skin,
        hand.curl,
      );
    }
    return motion;
  }
}

/// The player on the creation page: shows a part close up, and walks, runs
/// and plays. It only draws anew while something moves.
class _Actor extends ChangeNotifier {
  _Actor(TickerProvider host, {this.poster = false}) {
    _ticker = host.createTicker(_tick);
  }
  late final Ticker _ticker;

  /// Whether the player, short or tall, fills the picture from top to bottom.
  final bool poster;

  late _Action _run = _Action(_Move.stand, left: left);
  _Move get act => _run.act;

  /// The move being shown, for the buttons and the board.
  late final acting = ValueNotifier(act);

  /// Shows every move of the board, one after the other.
  bool reel = false;
  _Sight sight = _Sight.full;
  bool left = false;

  late Body body;
  late Framing camera;
  double angle = _Sight.full.turn;
  _Shuttle? shuttle;

  late Body Function() _standing;
  late _Mover _who;
  late _Marks _rest;

  double? _goal;
  Duration _last = Duration.zero;
  double _clock = 0;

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
    _rest = _Marks.of(
      _Action(_Move.stand, left: left).pose(_who, 0, mesh: false),
      look.size,
    );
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
    _run = _Action(act, left: left);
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
    _run = _Action(to, left: left);
    acting.value = to;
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
    if (act != _Move.stand && _run.advance(dt)) {
      if (reel && _run.seen) {
        play(_following);
      } else if (act.parted) {
        _begin();
      }
    }
    _draw();
    if (act == _Move.stand && _blend == 1 && _goal == null) _ticker.stop();
  }

  _Move get _following {
    final all = [for (final k in _Deed.values) ...k.moves];
    return all[(all.indexOf(act) + 1) % all.length];
  }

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
      final motion = _run.pose(_who, _clock);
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
    shuttle = _blend < 1 && _run.total < .22 ? null : _run.shuttle;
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
    if (poster && !moving && sight == _Sight.full) {
      // As wide as the disc they stand on.
      final top = 1.83 * tall, under = -.14;
      return (at: P(0, 0, (top + under) / 2), high: top - under, wide: 1.6);
    }
    return switch (sight) {
      _Sight.full => act.room.framing(head.z),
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
    acting.dispose();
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
  _ActorPainter(this.actor, this.aside)
    : super(repaint: Listenable.merge([actor, _FlagArt.arrivals]));
  final _Actor actor;

  /// The room the buttons take on the right.
  final double aside;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.clipRect(Offset.zero & size);
    // In the middle of what the buttons leave free.
    size = Size(size.width - aside, size.height);
    final studio = Studio(
      actor.body,
      actor.angle,
      false,
      mirrored: actor.left,
      stage: true,
      shine: false,
      camera: actor.camera,
      margin: 6,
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

  static void _fly(Canvas c, Size size, Studio studio, _Shuttle s) {
    final bird = Body(false);
    bird.shuttlecock(s.at, s.heading * -1, size: shuttleScale);
    final (:place, :eye) = studio.view(size);
    drawBody(c, bird, place, eye, bright: true, mirrored: studio.mirrored);
    bird.recycle();
  }

  @override
  bool shouldRepaint(_ActorPainter old) =>
      old.actor != actor || old.aside != aside;
}

/// A move on the board: this very player in the middle of it.
class _MovePainter extends CustomPainter {
  _MovePainter(this.act, this.who, this.left, this.sharp)
    : super(repaint: _PartPictures.arrived);
  final _Move act;
  final _Mover who;
  final bool left;
  final double sharp;

  @override
  void paint(Canvas canvas, Size size) => _PartPictures.paint(
    canvas,
    size,
    (act, who.look.id, who.woman, left, size, sharp),
    sharp,
    (c) => _draw(c, size),
  );

  void _draw(Canvas c, Size size) {
    final run = _Action(act, left: left);
    final until = act.strokes.isEmpty
        ? act.key
        : (act.key - _Stroke.start) / _Action._slow;
    const dt = .02;
    for (var t = dt; t <= until; t += dt) {
      run.advance(dt);
    }
    final motion = run.pose(who, 0);
    final rest = 1.60 * who.look.size;
    final studio = Studio(
      motion.body,
      act.turn * (left ? -1 : 1),
      false,
      mirrored: left,
      camera: act.room.framing(motion.head.z - rest),
    );
    final (:place, :eye) = studio.view(size);
    drawBody(c, motion.body, place, eye, even: true, mirrored: left);
    if (run.shuttle case final shuttle?) {
      _ActorPainter._fly(c, size, studio, shuttle);
    }
  }

  @override
  bool shouldRepaint(_MovePainter old) =>
      old.act != act || old.who != who || old.left != left;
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
            final text = (c.maxHeight * .21).clamp(7.5, 11.0);
            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 7,
                vertical: c.maxHeight * .11,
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
                      style: _sport(
                        text,
                        on ? lime : _ice,
                      ).copyWith(height: 1.15),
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
  motion(
    [
      [16.4, 3.6],
      [15, 7.8, 12.2, 13],
      [15, 7.8, 10.6, 8, 8.6, 11.2],
      [15, 7.8, 17.4, 11.6, 20.8, 10],
      [12.2, 13, 16.8, 15, 16, 20.6],
      [12.2, 13, 10.8, 17.6, 5.6, 18],
    ],
    {0, 1, 2, 3, 4, 5},
    speed: [
      [3.4, 4.4, 10, 4.4],
      [1.2, 8.8, 5.6, 8.8],
      [2.6, 13.8, 7.6, 13.8],
    ],
  );

  const _Sign(
    this.parts,
    this.lit, {
    this.turned = false,
    this.speed = const [],
  });

  /// The middle of the head, then back, two arms and two legs.
  final List<List<double>> parts;
  final Set<int> lit;

  final bool turned;

  /// Streaks the figure leaves behind.
  final List<List<double>> speed;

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
    for (final s in figure.speed) {
      c.drawLine(Offset(s[0], s[1]), Offset(s[2], s[3]), line);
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
