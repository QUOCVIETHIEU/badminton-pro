part of 'main.dart';

// World-space blocking for the closing sequence. Do not use Player.run here:
// that would charge stamina and make a tired player miss the handshake.
//
// The script: everyone shakes hands at the net. The far side then visits
// the chair umpire while the near side visits the shuttle attendant, and
// they swap. The winners walk to the middle to celebrate; the losers go to
// their kit bag at the side of the court and pick it up.
class _Farewell {
  _Farewell(this.origin, this.lane, this.second);
  final P origin;
  final double lane;
  final bool second;
  double yaw = 0;
  FarewellPose? gesture;

  /// How far the kit is lifted off the floor, 0 to 1, and where the hand
  /// holding it is. Only a loser picks anything up.
  double lift = 0;
  P carry = const P(0, 0);

  static double greet(double t) => ease(0, .30, t) * (1 - ease(.66, .94, t));
  static double shake(double t) =>
      .035 *
      sin((t - .30) * 2 * pi / .36) *
      ease(.24, .32, t) *
      (1 - ease(.62, .70, t));
  static const netAt = 3.45, firstAt = 6.25, interval = 1.36;
  static const _shakeLength = .94, _cross = 2.9;
  static double _gap(bool doubles) => doubles ? interval : 0;

  /// When the second official is reached, after crossing the court.
  static double secondAt(bool doubles) =>
      firstAt + _gap(doubles) + _shakeLength + _cross;
  static double victoryAt(bool doubles) =>
      secondAt(doubles) + _gap(doubles) + _shakeLength + 2.30;

  /// The far side (the bot) meets the chair umpire first; the near side
  /// meets the shuttle attendant first.
  static bool umpireFirst(int dir) => dir < 0;

  /// When the player on side [dir] starts shaking the umpire's (or the
  /// attendant's) hand.
  static double visitAt(int dir, bool umpire, bool doubles) =>
      umpireFirst(dir) == umpire ? firstAt : secondAt(doubles);

  // Where a visitor stands: just behind the official's hand, offering the
  // right hand, so the body sits a little to the left of the palm.
  static P _umpireStand(double d) => P(-3.43 - .15 * d, -.64 * d);
  // The attendant is met at an angle from the court side, so the near
  // player does not hide the attendant from the camera.
  static P _attendantStand(double d) =>
      d > 0 ? const P(3.32, -.47) : const P(3.56, .61);
  static double _attendantYaw(double d) => -.5236 * d;

  /// Each side's kit bag, by the side of the court where that side ends
  /// its round of the officials.
  static P bagSpot(int dir) =>
      dir > 0 ? const P(-3.84, -2.7) : const P(3.84, 2.7);

  // Cubic easing at each stop, with a constant-speed middle section.
  static double travel(double t, double start, double end) {
    final u = ((t - start) / (end - start)).clamp(0.0, 1.0);
    const ramp = .17;
    if (u < ramp) return u * u / (2 * ramp * (1 - ramp));
    if (u > 1 - ramp) return 1 - (1 - u) * (1 - u) / (2 * ramp * (1 - ramp));
    return (u - ramp / 2) / (1 - ramp);
  }

  void update(Player p, double t, double dt, bool doubles, bool winner) {
    final d = p.dir.toDouble();
    final late = second ? _gap(doubles) : 0.0;
    final net = P(lane - .17 * d, -.45 * d);
    final first = umpireFirst(p.dir);
    final spotA = first ? _umpireStand(d) : _attendantStand(d);
    final spotB = first ? _attendantStand(d) : _umpireStand(d);
    final atA = firstAt + late, atB = secondAt(doubles) + late;
    final bag = bagSpot(p.dir);
    final side = bag.x.sign;
    // The loser stands by the bag, facing it; a doubles partner a step
    // further back.
    final kit = P(bag.x - side * .62, bag.y - (second ? .62 * d : 0));
    final podium = P(doubles ? (second ? -1.03 : .86) : 0, -2.52 * d);
    final start = netAt - min(2.76, max(1.35, (origin - net).length / 2.6));
    final finish = victoryAt(doubles);
    final leave = atB + _shakeLength;
    final arrive = winner ? finish + .85 : leave + 2.0;
    final before = p.pos;
    if (t < netAt + _shakeLength) {
      p.pos = origin.mix(net, travel(t, start, netAt));
    } else if (t < atA + _shakeLength) {
      final path = travel(t, netAt + _shakeLength, atA);
      p.pos = net.mix(spotA, path) + P(0, -d * .35 * sin(pi * path));
    } else if (t < leave) {
      // Across the court on their own side, bowing into the court so the
      // two crossing players never brush the net posts.
      final path = travel(t, atA + _shakeLength, atB);
      p.pos = spotA.mix(spotB, path) + P(0, -d * 1.1 * sin(pi * path));
    } else {
      final end = winner ? podium : kit;
      p.pos = spotB.mix(end, travel(t, leave, arrive));
    }
    final initial = p.velocity.length;
    p.velocity = (p.pos - before) * (1 / dt);
    p._advanceFeet(before, (p.pos - before).length, dt, initial);
    final moving = p.velocity.length > .08;
    final heading = moving ? atan2(-p.velocity.x * d, p.velocity.y * d) : 0.0;
    double stop(double at) =>
        ease(at - .46, at, t) *
        (1 - ease(at + _shakeLength, at + _shakeLength + .21, t));
    final turnA = stop(atA), turnB = stop(atB);
    final turn = max(stop(netAt), max(turnA, turnB));
    // Face the net at the net and the chair; face the attendant at an angle.
    final visitYaw = (turnA >= turnB) == first ? 0.0 : _attendantYaw(d);
    final faceCamera = ease(finish + .23, finish + .85, t);
    // The loser turns to the bag on arrival.
    final toBag = bag - kit;
    final bagYaw = atan2(-toBag.x * d, toBag.y * d);
    final faceBag = winner
        ? 0.0
        : ease(arrive - .45, arrive, t) * (1 - faceCamera);
    final cameraYaw = d > 0 ? -pi : 0.0;
    var target = heading * (1 - turn) + visitYaw * max(turnA, turnB);
    target = target * (1 - faceBag) + bagYaw * faceBag;
    target = target * (1 - faceCamera) + cameraYaw * faceCamera;
    final delta = atan2(sin(target - yaw), cos(target - yaw));
    yaw += delta.clamp(-7 * dt, 7 * dt);

    final atNet = greet(t - netAt);
    final shakeA = greet(t - atA), shakeB = greet(t - atB);
    P palmAt(bool umpire, double time) =>
        umpire ? _umpirePalm(d, time) : _attendantPalm(d, time);
    final hand = shakeA > 0
        ? palmAt(first, t - atA)
        : shakeB > 0
        ? palmAt(!first, t - atB)
        : P(lane, -d * .018, 1.635 + shake(t - netAt));
    var palm = p.localOffset((hand - p.pos).yaw(-yaw));
    var reach = max(atNet, max(shakeA, shakeB));
    // Pick up: reach down to the bag, then carry it at the side in the
    // free (right) hand.
    if (!winner) {
      final pick = arrive + .15;
      final down = ease(pick, pick + .45, t);
      lift = ease(pick + .45, pick + .85, t);
      final free = p.leftHanded ? -1.0 : 1.0;
      final low = P(free * .16, .40, .40);
      final hold = P(free * .25, .05, .90);
      if (down > 0) {
        palm = low.mix(hold, lift);
        reach = down;
      }
      carry = p.pos + p.worldOffset(hold).yaw(yaw);
    }
    final victory = t - finish - .65;
    gesture = (
      blend: ease(.60, .98, t),
      leftHanded: p.leftHanded,
      transfer: ease(1.12, 1.88, t),
      reach: reach,
      palm: palm,
      salute: winner ? ease(0, .43, victory) : 0.0,
      pump: winner
          ? sin(2 * pi * victory / .68) *
                ease(.1, .4, victory) *
                (1 - ease(1.2, 1.6, victory))
          : 0.0,
    );
  }
}

// Same palm anchor for the seated umpire and the visiting player.
P _umpirePalm(double dir, double time) =>
    P(-3.44, -dir * .28, 1.70 + _Farewell.shake(time));

// The shuttle attendant sits low, so the handshake meets lower down.
P _attendantPalm(double dir, double time) =>
    P(3.58, -dir * .30, .92 + _Farewell.shake(time));

/// How long into a visit the official on [umpire]'s seat is shaking the
/// hand of side [dir], or -1 outside the closing sequence. In doubles the
/// second partner follows one interval later.
double _officialShake(Match g, int dir, bool umpire) {
  if (g.phase != Phase.over || g._closing.isEmpty) return -1;
  final visit = g.elapsed - _Farewell.visitAt(dir, umpire, g.doubles);
  return g.doubles && visit >= _Farewell.interval
      ? visit - _Farewell.interval
      : visit;
}

extension _FinalSequence on Match {
  void _walkOff(double dt) {
    if (dt <= 0) return;
    if (_closing.isEmpty) {
      for (final dir in [1, -1]) {
        final pair = players.where((p) => p.dir == dir).toList()
          ..sort((a, b) => a.pos.x.compareTo(b.pos.x));
        for (final (i, p) in pair.indexed) {
          _closing[p] = _Farewell(
            p.pos,
            doubles ? (i == 0 ? -1.30 : 1.30) : -.42,
            i == 1,
          );
        }
      }
    }
    for (final p in players) {
      p.swing += dt;
      _closing[p]!.update(
        p,
        elapsed,
        dt,
        doubles,
        (p.dir == 1) == lastPointWon,
      );
    }
    final applause = _Farewell.victoryAt(doubles) + .76;
    if (elapsed >= applause && elapsed - dt < applause) {
      sound((clip: CourtClip.applause, volume: .92));
    }
  }
}

// One transform for the arena and players. The result controls remain fixed.
// Close on the net handshake, open up to show both officials while the
// players visit them, then pull back to the whole court for the finish.
Matrix4 closingCamera(Match game, Size size) {
  final t = game.elapsed;
  final doubles = game.doubles;
  final visits = _Farewell.netAt + .94;
  final done =
      _Farewell.secondAt(doubles) + (doubles ? _Farewell.interval : 0) + .94;
  final net = ease(.65, 3.35, t) * (1 - ease(visits, visits + 1.6, t));
  final officials =
      ease(visits, visits + 1.6, t) * (1 - ease(done, done + 2.2, t));
  final zoom = 1 + (doubles ? .84 : 1.18) * net + .55 * officials;
  final close = (zoom - 1) / (doubles ? .84 : 1.18);
  final event = game.crowd.venue.event;
  final camera = CourtCamera(
    size.width,
    size.height,
    distance: event.distance,
    pitch: event.pitch,
  );
  final focus = camera.project(P(-.42 * net, 0, 1.03));
  double shift(double extent, double pos, double fraction) =>
      ((extent * fraction - pos) * zoom * close.clamp(0.0, 1.0) -
              extent * .5 * (zoom - 1))
          .clamp(extent * (1 - zoom), 0.0);
  return Matrix4.identity()
    ..translateByDouble(
      shift(size.width, focus.x, .5),
      shift(size.height, focus.y, .44),
      0,
      1,
    )
    ..scaleByDouble(zoom, zoom, 1, 1);
}

// Each side keeps a kit bag, a spare racket and a water bottle by the court.
// At the end the loser picks the bag up; the racket goes into it and, in
// doubles, the partner takes the bottle.
final _kit = Body(false);

extension _KitBags on Arena {
  void _kitBags(Canvas canvas) {
    final eye = P(0, -camera.depth, camera.vertical);
    for (final dir in const [1, -1]) {
      final spot = _Farewell.bagSpot(dir);
      final side = spot.x.sign;
      // The loser carrying this side's bag and, in doubles, the bottle.
      _Farewell? bagger, bottler;
      for (final MapEntry(key: p, value: f) in g._closing.entries) {
        if (p.dir != dir || f.lift <= 0) continue;
        if (f.second) {
          bottler = f;
        } else {
          bagger = f;
        }
      }
      final lift = bagger?.lift ?? 0.0;
      final packed = lift > .05;
      final b = _kit
        ..points.clear()
        ..normals.clear()
        ..colors.clear()
        ..faces.clear();
      final main = dir > 0 ? 0x1d4f91 : 0xc99a2e;
      final trim = dir > 0 ? 0xd6ff3f : 0x1a2433;
      // The bag lies along the sideline, then hangs from the hand.
      final floor = spot + const P(0, 0, .15);
      final held = (bagger?.carry ?? floor) + const P(0, 0, -.20);
      final centre = floor.mix(held, lift);
      final along = const P(0, 1, 0).mix(const P(.35, .94, 0), lift).unit;
      b.bone(
        centre - along * .34,
        centre + along * .34,
        const [
          (0, .02, .02),
          (.05, .15, .10),
          (.5, .17, .115),
          (.95, .15, .10),
          (1, .02, .02),
        ],
        main,
        segments: 10,
        paint: (j, _) => j == 0 || j == 4 ? trim : main,
      );
      b.strip(
        centre - along * .18 + const P(0, 0, .13),
        centre + along * .18 + const P(0, 0, .13),
        .016,
        trim,
      );
      if (!packed) {
        // A spare racket on top of the bag, head towards the court.
        final grip = spot + P(side * .02, -.30, .30);
        b.racket(grip, grip + P(-side * .12, .40, -.02).unit * .415, Body.up);
      }
      final bottleAt = bottler == null
          ? spot + P(-side * .30, .30, 0)
          : bottler.carry + const P(0, 0, -.13);
      if (bottler != null || !packed || g.doubles) {
        b.strip(bottleAt, bottleAt + const P(0, 0, .22), .036, 0x45c6ff);
        b.strip(
          bottleAt + const P(0, 0, .22),
          bottleAt + const P(0, 0, .26),
          .022,
          0xf2f6f6,
        );
      }
      if (lift < 1) {
        shadow(
          project(spot),
          camera.scale(spot) * .36 * (1 - lift),
          .4,
          90,
          canvas: canvas,
        );
      }
      drawBody(canvas, b, project, eye);
    }
  }
}
