part of 'main.dart';

// World-space blocking for the closing sequence. Do not use Player.run here:
// that would charge stamina and make a tired player miss the handshake.
class _Farewell {
  _Farewell(this.origin, this.lane, this.second);
  final P origin;
  final double lane;
  final bool second;
  double yaw = 0;
  FarewellPose? gesture;

  static double greet(double t) => ease(0, .30, t) * (1 - ease(.66, .94, t));
  static double shake(double t) =>
      .035 *
      sin((t - .30) * 2 * pi / .36) *
      ease(.24, .32, t) *
      (1 - ease(.62, .70, t));
  static const netAt = 3.45, chairAt = 6.25, interval = 1.36;
  static double victoryAt(bool doubles) =>
      chairAt + (doubles ? interval : 0) + 2.30;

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
    final net = P(lane - .17 * d, -.45 * d);
    final atChair = chairAt + (second ? interval : 0);
    final chair = P(-3.43 - .15 * d, -.64 * d);
    final leave = P(-3.10, -1.80 * d);
    final podium = P(doubles ? (second ? -1.03 : .86) : 0, -2.52 * d);
    final start = netAt - min(2.76, max(1.35, (origin - net).length / 2.6));
    final finish = victoryAt(doubles);
    final before = p.pos;
    if (t < netAt + .94) {
      p.pos = origin.mix(net, travel(t, start, netAt));
    } else if (t < atChair + .94) {
      final path = travel(t, netAt + .94, atChair);
      p.pos = net.mix(chair, path) + P(0, -d * .35 * sin(pi * path));
    } else if (t < atChair + 1.52) {
      p.pos = chair.mix(leave, travel(t, atChair + .94, atChair + 1.52));
    } else {
      p.pos = leave.mix(podium, travel(t, atChair + 1.52, finish + .85));
    }
    final initial = p.velocity.length;
    p.velocity = (p.pos - before) * (1 / dt);
    p._advanceFeet(before, (p.pos - before).length, dt, initial);
    final moving = p.velocity.length > .08;
    final heading = moving ? atan2(-p.velocity.x * d, p.velocity.y * d) : 0.0;
    final turnIn =
        ease(netAt - .46, netAt, t) * (1 - ease(netAt + .94, netAt + 1.15, t));
    final turnChair =
        ease(atChair - .47, atChair, t) *
        (1 - ease(atChair + .94, atChair + 1.15, t));
    final faceCamera = ease(finish + .23, finish + .85, t);
    final target =
        heading * (1 - max(turnIn, turnChair)) * (1 - faceCamera) +
        (d > 0 ? -pi : 0) * faceCamera;
    final delta = atan2(sin(target - yaw), cos(target - yaw));
    yaw += delta.clamp(-7 * dt, 7 * dt);

    final atNet = greet(t - netAt);
    final atDesk = greet(t - atChair);
    final hand = atDesk > 0
        ? _umpirePalm(d, t - atChair)
        : P(lane, -d * .018, 1.635 + shake(t - netAt));
    final victory = t - finish - .65;
    gesture = (
      blend: ease(.60, .98, t),
      leftHanded: p.leftHanded,
      transfer: ease(1.12, 1.88, t),
      reach: max(atNet, atDesk),
      palm: p.localOffset((hand - p.pos).yaw(-yaw)),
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
Matrix4 closingCamera(Match game, Size size) {
  final t = game.elapsed;
  final arrival = _Farewell.chairAt + (game.doubles ? _Farewell.interval : 0);
  final close =
      ease(.65, 3.35, t) * (1 - ease(arrival + .83, arrival + 2.83, t));
  final slide =
      ease(4.35, 6.25, t) * (1 - ease(arrival + .90, arrival + 2.75, t));
  final zoom = 1 + (game.doubles ? .84 : 1.18) * close;
  final event = game.crowd.venue.event;
  final camera = CourtCamera(
    size.width,
    size.height,
    distance: event.distance,
    pitch: event.pitch,
  );
  final focus = camera.project(P(-.42 - 2.98 * slide, 0, 1.03));
  double shift(double extent, double pos, double fraction) =>
      ((extent * fraction - pos) * zoom * close - extent * .5 * (zoom - 1))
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
