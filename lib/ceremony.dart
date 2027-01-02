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

  /// How far the kit is lifted off the tray, 0 to 1, and where the hand
  /// holding it is. Only a loser picks anything up.
  double lift = 0;
  P carry = const P(0, 0);

  /// Only walking, upright and with the racket down, as on the way to the
  /// net before the hands go out.
  static FarewellPose strolling({required bool leftHanded}) => (
    blend: 1,
    leftHanded: leftHanded,
    transfer: 0,
    reach: 0,
    palm: const P(0, 0),
    handAxis: const P(0, 1),
    greeting: 0,
    bend: 0,
    look: 0,
    glance: 0,
    salute: 0,
    pump: 0,
  );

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
  static P _umpireStand(double d) => P(-3.29 - .15 * d, -.77 * d);
  // The attendant is met at an angle from the court side, so the near
  // player does not hide the attendant from the camera.
  static P _attendantStand(double d) =>
      d > 0 ? const P(3.05, -.48) : const P(3.18, .60);
  static double _attendantYaw(double d) => -.97 * d;

  /// Each side's kit bag, by the side of the court where that side ends
  /// its round of the officials.
  static P bagSpot(int dir) =>
      dir > 0 ? const P(-3.90, -2.7) : const P(3.90, 2.7);

  static const deck = .38;
  static P bottleSpot(int dir) =>
      bagSpot(dir) + P(.045 * dir, -.445 * dir, deck);
  static P bagCentre(int dir) => bagSpot(dir) + const P(0, 0, deck + .115);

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
    final net = P(lane - .17 * d, -.475 * d);
    final first = umpireFirst(p.dir);
    final spotA = first ? _umpireStand(d) : _attendantStand(d);
    final spotB = first ? _attendantStand(d) : _umpireStand(d);
    final atA = firstAt + late, atB = secondAt(doubles) + late;
    final pickup = second
        ? bottleSpot(p.dir) + const P(0, 0, .20)
        : bagCentre(p.dir) + const P(0, 0, .20);
    final kit = P(pickup.x + .49 * d, pickup.y - .15 * d);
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
      final detour = doubles && (second == first) ? .95 : .35;
      p.pos = net.mix(spotA, path) + P(0, -d * detour * sin(pi * path));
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
    // Turn shoulders and gaze toward the seated host before offering a hand.
    final chair = (turnA >= turnB) == first;
    final visitYaw = chair ? .47 * d : _attendantYaw(d);
    final turnAt = winner ? finish + .23 : arrive + .84;
    final faceCamera = ease(turnAt, turnAt + .62, t);
    // The loser turns to the bag on arrival.
    final toBag = pickup - kit;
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
        : P(lane, 0, 1.68 + shake(t - netAt));
    final greeting = max(atNet, max(shakeA, shakeB));
    final axis = shakeA > 0 || shakeB > 0
        ? _visitorAxis(d, shakeA > 0 ? first : !first)
        : P(-.68 * d, .73 * d).unit;
    var palm = p.localOffset((hand - p.pos).yaw(-yaw));
    if (atNet > 0) {
      // Clear the tape before reaching forward. The offset vanishes at grip.
      palm += P(0, -.20, .61) * (1 - atNet);
    }
    var reach = greeting;
    var bend = 0.0;
    // Pick up: reach down to the bag, then carry it at the side in the
    // free (right) hand.
    if (!winner) {
      final pick = arrive + .15;
      final down = ease(pick, pick + .45, t);
      lift = ease(pick + .45, pick + .85, t);
      bend = down * (1 - lift);
      final free = p.leftHanded ? -1.0 : 1.0;
      final low = p.localOffset((pickup - p.pos).yaw(-yaw));
      final hold = P(free * .31, .08, .96);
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
      handAxis: p.localOffset(axis.yaw(-yaw)).unit,
      greeting: greeting,
      bend: bend,
      look:
          (chair ? .42 : -.52) * max(turnA, turnB) -
          .11 * greeting -
          .22 * bend,
      glance: (chair ? .28 : -.11) * p.lateral * max(turnA, turnB),
      salute: winner ? ease(0, .43, victory) : 0.0,
      pump: winner
          ? sin(2 * pi * victory / .68) *
                ease(.1, .4, victory) *
                (1 - ease(1.2, 1.6, victory))
          : 0.0,
    );
  }
}

// Opposing hands share an approach axis in court coordinates.
P _visitorAxis(double dir, bool chair) =>
    (chair ? P(-.86, .50 * dir, .32) : P(.68, .74 * dir, -.28)).unit;

// Same palm anchor for the seated umpire and the visiting player.
P _umpirePalm(double dir, double time) =>
    P(-3.44, -dir * .28, 1.70 + _Farewell.shake(time));

// The shuttle attendant sits low, so the handshake meets lower down.
P _attendantPalm(double dir, double time) =>
    P(3.51, -dir * .26, .97 + _Farewell.shake(time));

// Turn before offering the hand, then keep eye contact through release.
// Use the actual walking order, including the second partner in doubles.
typedef _Welcome = ({
  double time,
  double dir,
  double turn,
  double look,
  double pitch,
});

_Welcome? _welcome(Match g, bool chair, P seat, double yaw) {
  if (g.phase != Phase.over || g._closing.isEmpty) return null;
  for (final entry in g._closing.entries) {
    final p = entry.key;
    final start =
        _Farewell.visitAt(p.dir, chair, g.doubles) +
        (entry.value.second ? _Farewell.interval : 0);
    final t = g.elapsed - start;
    if (t <= -.46 || t >= 1.32) continue;
    final second = entry.value.second;
    final groupTime = t + (second ? _Farewell.interval : 0);
    final last = g.doubles ? _Farewell.interval : .0;
    final turn =
        ease(-.46, .05, groupTime) *
        (1 - ease(last + .81, last + 1.32, groupTime));
    var target = p.pos;
    if (g.doubles) {
      // Both visitors are on the same side. Lead the next handshake with
      // the eyes while the first player is stepping away.
      final next = ease(.94, _Farewell.interval, groupTime);
      if (second != (next >= .5)) continue;
      final other = g._mate(p).pos;
      target = second ? other.mix(p.pos, next) : p.pos.mix(other, next);
    }
    final toward = (target - seat).yaw(-yaw);
    final look = atan2(-toward.x, max(.18, toward.y - .10)).clamp(-1.26, 1.26);
    final pitch = atan2(
      chair ? -.28 : .63,
      max(.50, toward.length),
    ).clamp(-.34, .63);
    return (
      time: t,
      dir: p.dir.toDouble(),
      turn: turn,
      look: look,
      pitch: pitch,
    );
  }
  return null;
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
  final event = game.crowd.venue.event;
  final camera = CourtCamera(
    size.width,
    size.height,
    distance: event.distance,
    pitch: event.pitch,
  );
  // Frame the greetings tightly while keeping both chairs inside the shot.
  final span = 9.15 * camera.scale(const P(0, -.55, 2.2));
  final seatsZoom = (size.width / span).clamp(1.0, 2.35);
  final zoom = 1 + (doubles ? .84 : 1.18) * net + (seatsZoom - 1) * officials;
  final close = net + officials;
  final focus = camera.project(P(doubles ? 0 : -.42 * net, 0, 1.03));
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
  // The cabinets and towels stay on the static court layer during pickup.
  void _kitStations() {
    const deck = _Farewell.deck;
    for (final dir in const [1, -1]) {
      final spot = _Farewell.bagSpot(dir);
      final scale = camera.scale(spot);
      final accent = dir > 0
          ? const Color(0xff4baefa)
          : const Color(0xffffc24b);
      // Local x points in toward the court on either sideline.
      Offset at(double x, double y, double z) =>
          project(spot + P(dir * x, y, z));
      void panel(
        double x,
        double y,
        double right,
        double end,
        double z,
        Color color,
      ) => path([
        at(x, y, z),
        at(right, y, z),
        at(right, end, z),
        at(x, end, z),
      ], ink(color));
      void box(
        double x,
        double y,
        double right,
        double end,
        double base,
        double top,
        Color front,
        Color side,
        Color lid,
      ) {
        path([
          at(x, y, base),
          at(right, y, base),
          at(right, y, top),
          at(x, y, top),
        ], ink(front));
        path([
          at(right, y, base),
          at(right, end, base),
          at(right, end, top),
          at(right, y, top),
        ], ink(side));
        panel(x, y, right, end, top, lid);
      }

      // Recessed base, powder-coated panels and a raised aluminium lip.
      panel(-.24, -.61, .24, .59, 0, const Color(0x94010710));
      box(-.17, -.51, .17, .51, 0, .08, navy, navy, navy);
      box(
        -.21,
        -.56,
        .21,
        .56,
        .075,
        deck,
        const Color(0xff243650),
        const Color(0xff344c66),
        const Color(0xff879cb2),
      );
      for (final z in [.09, .32]) {
        line(at(-.21, -.56, z), at(.21, -.56, z), accent, scale * .013);
        line(at(.21, -.56, z), at(.21, .56, z), accent, scale * .013);
      }
      line(at(-.09, -.56, .23), at(.09, -.56, .23), navy, scale * .046);
      line(
        at(-.08, -.56, .25),
        at(.08, -.56, .25),
        const Color(0xff71879c),
        scale * .012,
      );
      panel(-.19, -.54, .19, .54, deck, navy);
      for (final y in [-.345, .345]) {
        panel(-.19, y - .012, .19, y + .012, deck, const Color(0xff748da7));
      }
      final socket = _Farewell.bottleSpot(dir);
      oval(
        project(socket),
        scale * .105,
        scale * .077,
        const Color(0xff667f93),
      );
      oval(
        project(socket),
        scale * .087,
        scale * .064,
        const Color(0xff030e19),
      );

      // Folded terry towel with a striped hem over the court-side edge.
      final y = .445 * dir;
      box(
        -.15,
        y - .09,
        .22,
        y + .09,
        deck,
        deck + .064,
        const Color(0xffb0c5d6),
        white,
        white,
      );
      for (final x in [-.09, -.065]) {
        panel(x, y - .09, x + .017, y + .09, deck + .064, accent);
        line(
          at(x, y - .09, deck),
          at(x, y - .09, deck + .064),
          accent,
          scale * .017,
        );
      }
      Offset cloth(double u, double v) => at(
        .225 + .012 * cos(u * 48),
        y + u,
        deck + .064 - v + .008 * sin(u * 37),
      );
      for (var i = 0; i < 8; i++) {
        final a = (i - 4) * .0225, b = a + .0225;
        path([
          cloth(a, 0),
          cloth(b, 0),
          cloth(b, .245),
          cloth(a, .245),
        ], ink(i % 3 == 0 ? const Color(0xffb8cedd) : const Color(0xffdcecf6)));
        for (final v in [.18, .209]) {
          line(cloth(a, v), cloth(b, v), accent, scale * .016);
        }
      }
    }
  }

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
      final resting = _Farewell.bagCentre(dir);
      final held = (bagger?.carry ?? resting) + const P(0, 0, -.20);
      final centre = resting.mix(held, lift);
      final along = const P(0, 1, 0).mix(const P(.35, .94, 0), lift).unit;
      b.bone(
        centre - along * .315,
        centre + along * .315,
        const [
          (0, .001, .001),
          (.003, .105, .075),
          (.075, .15, .10),
          (.14, .156, .105),
          (.5, .17, .115),
          (.86, .156, .105),
          (.925, .15, .10),
          (.997, .105, .075),
          (1, .001, .001),
        ],
        main,
        segments: 10,
        paint: (j, _) => j == 2 || j == 6 ? trim : main,
      );
      for (final sign in [-1, 1]) {
        final end = centre + along * (.17 * sign) + const P(0, 0, .10);
        final loop = centre + along * (.06 * sign) + const P(0, 0, .20);
        b.strip(end, loop, .014, trim);
        b.strip(loop, centre + const P(0, 0, .20), .018, trim);
      }
      if (!packed) {
        // A spare racket on top of the bag, head towards the court.
        final grip = resting + P(side * .084, -.253, .135);
        b.racket(grip, grip + P(-side * .055, .40, -.01).unit * .415, Body.up);
      }
      final socket = _Farewell.bottleSpot(dir);
      final bottleAt = bottler == null
          ? socket
          : socket.mix(bottler.carry + const P(0, 0, -.20), bottler.lift);
      b.bone(
        bottleAt,
        bottleAt + const P(0, 0, .30),
        const [
          (0, .05, .05),
          (.05, .058, .058),
          (.35, .058, .058),
          (.57, .058, .058),
          (.77, .058, .058),
          (.86, .033, .033),
          (.90, .037, .037),
          (.997, .037, .037),
          (1, .001, .001),
        ],
        0x219ac8,
        segments: 10,
        paint: (j, _) => j >= 6 || j == 2 ? 0xe6faff : 0x219ac8,
      );
      if (lift < 1) {
        shadow(
          project(resting - const P(0, 0, .115)),
          camera.scale(resting) * .21 * (1 - lift),
          1.32,
          90,
          canvas: canvas,
        );
      }
      drawBody(canvas, b, project, eye);
    }
  }
}
