part of 'main.dart';

enum _Signal { none, inside, out }

// Only the first floor contact is judged. A net fault belongs to the chair,
// even if the shuttle subsequently rolls outside the court.
class _Ruling {
  final bool net, playerWins;
  final Map<CourtLine, _Signal> calls;
  bool get out => calls.containsValue(_Signal.out);

  _Ruling._(this.net, this.playerWins, this.calls);

  factory _Ruling.atLanding(Flight flight, bool playerReceiving) {
    final calls = <CourtLine, _Signal>{};
    if (!flight.net) {
      for (final line in CourtLine.values) {
        final margin = line.margin(flight.to, flight.sidelines);
        if (margin < 0) {
          calls[line] = _Signal.out;
        } else if (margin <= .25 && !flight.out) {
          calls[line] = _Signal.inside;
        }
      }
    }
    final fault = flight.net || calls.containsValue(_Signal.out);
    return _Ruling._(flight.net, playerReceiving == fault, calls);
  }
}

// Reuse each projected official between visible changes of gaze or signal.
// A camera resize or a singles/doubles switch invalidates the projection.
class _OfficialPictures {
  final _images = <Object?, (Record, ui.Picture)>{};

  /// Where each official was last drawn looking, in eighths of a radian.
  final _gazes = <Object?, (int, int)>{};
  bool _turned = false;

  /// Starts a new frame.
  void next() => _turned = false;

  /// Where [line] looks in this frame. They follow the shuttle one after
  /// another, a frame apart, so their meshes are never all rebuilt at once.
  (int, int) gaze(Object? line, (int, int) wish, {required bool now}) {
    final last = _gazes[line];
    if (last == null || last == wish || now || !_turned) {
      if (last != wish) _turned = true;
      return _gazes[line] = wish;
    }
    return last;
  }

  void draw(
    Canvas canvas,
    Object? line,
    Record pose,
    void Function(Canvas) draw, {
    bool moving = false,
  }) {
    if (moving) {
      draw(canvas);
      return;
    }
    var entry = _images[line];
    if (entry == null || entry.$1 != pose) {
      entry?.$2.dispose();
      final recorder = ui.PictureRecorder();
      draw(Canvas(recorder));
      _images[line] = entry = (pose, recorder.endRecording());
    }
    canvas.drawPicture(entry.$2);
  }

  void dispose() {
    for (final entry in _images.values) {
      entry.$2.dispose();
    }
    _images.clear();
  }
}

extension _Officials on Arena {
  static const _size = .67;
  static const _aisle = (3.5 + CourtCamera.sideStand) / 2;

  // The attendant and spare shuttles sit beside the court on the far side
  // from the chair. At the end of a match the attendant shakes each
  // player's hand, so it is drawn with the moving layer.
  void _shuttleAttendant() {
    const at = P(_aisle, 0);
    const yaw = pi / 2;
    final visit = _welcome(g, false, at, yaw);
    final pose = (w, h, _venue.event, visit);
    shadow(project(at), camera.scale(at) * _size * .43, .45, 110);
    g._officialPictures.draw(c, #attendant, pose, (canvas) {
      final body = _attendant.pose(0, -.08, _Signal.none, 0, 0, visit: visit);
      if (visit != null && body.offeredHand != null) {
        _offer(
          body,
          (v) => at + v.yaw(yaw) * _size,
          _OfficialRig.handScale(_Farewell.greet(visit.time)),
          _OfficialRig.skin,
        );
      }
      const tray = P(-1.12, .12, 0);
      body.bone(
        tray,
        tray + Body.up * .52,
        const [
          (0, .22, .22),
          (.86, .25, .25),
          (.87, .255, .255),
          (1, .255, .255),
          (1, .01, .01),
        ],
        _OfficialRig.navy,
        segments: 8,
        paint: (j, _) => j == 2 ? _OfficialRig.trim : _OfficialRig.navy,
      );
      for (final s in [-1.0, 0.0, 1.0]) {
        body.shuttlecock(
          tray + P(.12 * s, .045 * s.abs(), .54),
          P(.32 * s, 0, 1).unit,
          size: 1.8,
        );
      }
      drawBody(
        canvas,
        body,
        (v) => project(at + v.yaw(yaw) * _size),
        P(0, -camera.depth, camera.vertical).yaw(-yaw),
      );
    }, moving: visit != null);
  }

  void _officials() {
    g._officialPictures.next();
    final ruling = g._ruling;
    final t = ruling == null ? 0.0 : g.elapsed;
    final width = (g.flight?.sidelines ?? g.sidelines).halfWidth;
    const size = _size;
    const back = CourtCamera.rearStand - .42;
    // Shorten the person and seat together. Keep the ladder grounded and
    // the umpire's seat level with the top of the net.
    double rigHeight(double z, bool chair) =>
        size * z +
        (chair ? (1 - size) * _OfficialRig.chairHeight * z.clamp(0.0, 1.0) : 0);
    // Two end-on views along the sidelines and a cross-court view along
    // each baseline. The chair is level with the net on the left.
    void seat(P at, double yaw, [CourtLine? line]) {
      final chair = line == null;
      final call = ruling?.calls[line] ?? _Signal.none;
      final signal = chair
          ? ease(.18, .36, t) * (1 - ease(.57, .74, t))
          : call == _Signal.none
          ? 0.0
          : ease(.035, .17, t) * (1 - ease(.53, .73, t));
      final visit = chair ? _welcome(g, true, at, yaw) : null;
      final scale = camera.scale(at);
      final toward =
          ((g._closing.isEmpty ? g.ball : const P(-.40, 0, 1.52)) - at).yaw(
            -yaw,
          );
      final rig = g.phase == Phase.over
          ? (chair ? _chair : _judge)
          : (chair ? _farChair : _farJudge);
      final eyeLevel = rigHeight(rig.headOrigin.z, chair);
      final glance = atan2(-toward.x, max(.18, toward.y)).clamp(-.96, .96);
      final tilt = atan2(
        toward.z - eyeLevel,
        max(.6, toward.flat.length),
      ).clamp(-.55, .55);
      final side = chair
          ? (ruling?.playerWins == true ? 1 : -1)
          : (line == CourtLine.right ? 1 : -1);
      final look = glance * (1 - signal) + (chair ? -.84 * side * signal : 0);
      final nod =
          tilt * (1 - signal) - (call == _Signal.inside ? .40 * signal : 0);
      final (eyes, chin) = g._officialPictures.gaze(line, (
        (look * 8).round(),
        (nod * 8).round(),
      ), now: signal > 0 || visit != null);
      final pose = (
        w,
        h,
        _venue.event,
        at.x,
        eyes,
        chin,
        call,
        signal,
        visit,
        side,
        rig.distant,
      );
      // With the chair facing +X, local +X points towards the near end.
      shadow(project(at), scale * size * .43, .45, 110);
      g._officialPictures.draw(c, line, pose, (canvas) {
        final body = rig.pose(look, nod, call, signal, side, visit: visit);
        final eye = P(0, -camera.depth, camera.vertical).yaw(-yaw);
        P toCourt(P v) {
          final local = P(v.x * size, v.y * size, rigHeight(v.z, chair));
          return at + local.yaw(yaw);
        }

        if (visit != null && body.offeredHand != null) {
          _offer(
            body,
            toCourt,
            _OfficialRig.handScale(_Farewell.greet(visit.time)),
            _OfficialRig.skin,
          );
        }
        // The chair is stretched to its height, which only points can tell.
        drawBody(
          canvas,
          body,
          (v) => project(toCourt(v)),
          eye,
          camera: chair ? null : camera,
          toCourt: toCourt,
        );
      }, moving: visit != null);
    }

    seat(P(-width, back), pi, CourtLine.left);
    seat(P(width, back), pi, CourtLine.right);
    seat(const P(_aisle, 6.70), pi / 2, CourtLine.far);
    seat(const P(-3.80, 0), -pi / 2);
    seat(const P(_aisle, -6.70), pi / 2, CourtLine.near);
  }
}

final _judge = _OfficialRig(false);
final _chair = _OfficialRig(true, greets: true);
// The same two as seen during play, before the closing camera moves in.
final _farJudge = _OfficialRig(false, distant: true);
final _farChair = _OfficialRig(true, greets: true, distant: true);
final _attendant = _OfficialRig(false, greets: true);

// Keep the chair, uniform, and seated lower body in one reusable mesh.
// The head and arms move independently without rebuilding the chair.
class _OfficialRig {
  static const chairHeight = 1.54;
  static double handScale(double offer) =>
      _Officials._size + .17 * ease(.65, 1, offer);
  static const navy = 0x162841, steel = 0x93afc5, trim = 0x53cfe1;
  static const ivory = 0xf2f6f6, trousers = 0x263653, skin = 0xd9956c;
  final bool chief;
  final bool greets;
  final body = Body(false);
  final bool distant;
  late final head = Body(false, distant: distant);
  late final int base, triangles;
  late final P chest;
  late final int torsoStart;
  late final List<P> shirt, shirtNormals;
  bool leaning = false;
  late final List<P> smileOffsets;

  late final P headOrigin = chest + const P(0, .044, .207);
  late final double seat;
  _OfficialRig(this.chief, {this.greets = false, this.distant = false}) {
    seat = chief ? chairHeight : .47;
    chest = P(0, .085, seat + .56);
    head.face(const P(0, 0), 1);
    if (chief) {
      head.oval(const P(.102, 0, .005), .032, .052, .061, navy);
      head.strip(const P(.12, 0, 0), const P(.06, .149, -.055), .009, navy);
    }
    // Precompute the raised cheeks and lifted lip corners in face space.
    smileOffsets = head.points.map((p) {
      if (p.y < .052 || p.z > .024 || p.z < -.11) return const P(0, 0);
      final side = p.x.abs();
      final cheek =
          ease(.008, .04, side) *
          (1 - ease(.05, .082, side)) *
          (1 - ease(.008, .049, (p.z + .032).abs()));
      final lip =
          (1 - ease(.022, .047, side)) *
          (1 - ease(.008, .031, (p.z + .072).abs()));
      return P(
        .18 * p.x * lip,
        .004 * cheek,
        .008 * cheek + .012 * lip * ease(.003, .027, side),
      );
    }).toList();
    for (final s in [-1.0, 1.0]) {
      for (final d in [-1.0, 1.0]) {
        body.strip(
          P(s * .29, d * .26, 0),
          P(s * .225, d * .19, seat),
          chief ? .032 : .019,
          steel,
        );
      }
      body.strip(
        P(s * .218, -.18, seat),
        P(s * .218, -.22, seat + .38),
        .022,
        steel,
      );
      if (chief) {
        body.strip(
          P(s * .27, .22, .11),
          P(s * .27, -.20, seat - .04),
          .019,
          trim,
        );
        body.strip(
          P(s * .25, .2, seat),
          P(s * .25, .20, seat + .22),
          .02,
          steel,
        );
        body.strip(
          P(s * .25, .2, seat + .22),
          P(s * .25, -.2, seat + .22),
          .023,
          steel,
        );
      }
      final knee = P(s * .144, .39, seat + .02);
      final ankle = P(s * .156, .33, seat - .37);
      body.bone(
        P(.09 * s, -.07, seat + .085),
        knee,
        const [(0, .107, .096), (.74, .091, .09), (1.1, .079, .074)],
        trousers,
        segments: 8,
      );
      body.bone(
        knee,
        ankle,
        const [(-.12, .077, .08), (.45, .069, .076), (1, .052, .06)],
        trousers,
        segments: 8,
      );
      body.oval(
        ankle + const P(0, .065, -.039),
        .071,
        .142,
        .06,
        navy,
        segments: 8,
      );
      body.oval(
        ankle + const P(0, .065, -.083),
        .071,
        .144,
        .018,
        ivory,
        segments: 8,
      );
    }
    if (chief) {
      for (int i = 1; i < 6; i++) {
        body.strip(
          P(-.27, .225, i * .233),
          P(.27, .225, i * .233),
          .025,
          steel,
        );
      }
      body.strip(P(-.30, .36, seat - .47), P(.30, .36, seat - .47), .038, navy);
    }
    body.oval(P(0, 0, seat - .012), .32, .255, .064, navy, segments: 8);
    body.oval(P(0, -.22, seat + .265), .276, .067, .20, navy, segments: 8);
    torsoStart = body.points.length;
    body.bone(
      P(0, 0, seat),
      chest,
      const [
        (.04, .173, .14),
        (.46, .161, .122),
        (.91, .219, .132),
        (1, .216, .122),
        (1.11, .08, .083),
      ],
      chief ? navy : ivory,
      paint: (j, a) => j == 3 ? (chief ? trim : navy) : (chief ? navy : ivory),
    );
    body.strip(
      chest + const P(-.092, .121, -.052),
      chest + const P(-.092, .127, -.115),
      .03,
      chief ? ivory : trim,
    );
    body.strip(chest, chest + const P(0, .03, .18), .065, skin);
    shirt = body.points.sublist(torsoStart);
    shirtNormals = body.normals.sublist(torsoStart);
    if (chief) {
      body.bone(
        P(-.18, .405, seat + .245),
        P(.18, .405, seat + .245),
        const [(0, .115, .025), (1, .115, .025)],
        navy,
        segments: 8,
      );
      body.strip(
        P(-.145, .41, seat + .27),
        P(.145, .41, seat + .27),
        .016,
        trim,
      );
    }
    base = body.points.length;
    triangles = body.faces.length;
  }

  Body pose(
    double yaw,
    double pitch,
    _Signal call,
    double signal,
    int side, {
    _Welcome? visit,
  }) {
    body.points.length = body.normals.length = body.colors.length = base;
    body.faces.length = triangles;
    body.offeredHand = null;
    final t = visit?.time ?? -1;
    final greeting = _Farewell.greet(t);
    final smile = ease(-.24, .19, t) * (1 - ease(.80, 1.16, t));
    final bow = ease(.13, .39, t) * (1 - ease(.39, .69, t));
    final turn = visit?.turn ?? .0;
    if (visit != null) {
      yaw += (visit.look - yaw) * turn;
      pitch += (visit.pitch - pitch) * turn - .14 * bow;
    }
    final twist = yaw * .52 * turn;
    final lean = P(
      0,
      .072 * turn + .067 * greeting,
      -.034 * greeting - .022 * bow,
    ).yaw(yaw);
    // Twist the shirt above the belt. Always start with the neutral vertices.
    if (visit != null || leaning) {
      for (int i = 0; i < shirt.length; i++) {
        final v = shirt[i];
        final weight = ease(seat, chest.z, v.z);
        body.points[torsoStart + i] =
            chest + (v - chest).yaw(twist * weight) + lean * weight;
        body.normals[torsoStart + i] = shirtNormals[i].yaw(twist * weight);
      }
      leaning = visit != null;
    }
    final origin =
        headOrigin + lean + (const P(0, .044).yaw(twist) - const P(0, .044));
    final cy = cos(yaw), sy = sin(yaw), cp = cos(pitch), sp = sin(pitch);
    P rotate(P p) {
      final y = p.y * cp - p.z * sp;
      return P(p.x * cy - y * sy, p.x * sy + y * cy, p.z * cp + p.y * sp);
    }

    final count = head.points.length;
    final from = body.points.extend(count);
    body.normals.extend(count);
    final shape = head.points.raw, facing = head.normals.raw;
    final p = body.points.raw, n = body.normals.raw;
    for (int i = 0; i < 3 * count; i += 3) {
      var x = shape[i], y = shape[i + 1], z = shape[i + 2];
      if (smile > 0) {
        final offset = smileOffsets[i ~/ 3];
        x += offset.x * smile;
        y += offset.y * smile;
        z += offset.z * smile;
      }
      final ahead = y * cp - z * sp, k = from + i;
      p[k] = origin.x + (x * cy - ahead * sy);
      p[k + 1] = origin.y + (x * sy + ahead * cy);
      p[k + 2] = origin.z + (z * cp + y * sp);
      final u = facing[i], v = facing[i + 1], w = facing[i + 2];
      final level = v * cp - w * sp;
      n[k] = u * cy - level * sy;
      n[k + 1] = u * sy + level * cy;
      n[k + 2] = w * cp + v * sp;
    }
    final tint = body.colors.extend(count);
    body.colors.raw.setRange(tint, tint + count, head.colors.raw);
    final size = 3 * head.faces.length, face = body.faces.extend(size ~/ 3);
    final corners = body.faces.raw, own = head.faces.raw;
    for (int i = 0; i < size; i++) {
      corners[face + i] = own[i] + base;
    }
    if (smile > 0) {
      // Keep both lip edges continuous as the cheeks lift. The central
      // highlight narrows to nothing before the corners of the mouth.
      body.surface(
        10,
        13,
        (i, angle) {
          final u = (i - 6) / 6;
          final arch = u * u;
          final height = (.0065 - .005 * arch) * smile;
          return origin +
              rotate(
                P(
                  .032 * u,
                  .110 - .014 * arch + .0045 * smile * cos(angle),
                  -.074 + .014 * arch * smile + height * sin(angle),
                ),
              );
        },
        (i, angle) =>
            i >= 2 && i <= 10 && cos(angle) > .65 ? 0xffe3cc : 0x853f33,
      );
    }
    for (final s in [-1.0, 1.0]) {
      final shoulder = chest + lean + P(.20 * s, 0, -.025).yaw(twist);
      final rest = P(.12 * s, .39, seat + (chief ? .30 : .13));
      final target = chief
          ? (s == side ? shoulder + P(.48 * s, .32, .032) : rest)
          : switch (call) {
              _Signal.out => shoulder + P(.59 * s, .015, .008),
              _Signal.inside when s == side => shoulder + P(.18 * s, .29, -.48),
              _ => rest,
            };
      var hand = rest.mix(target, signal);
      if (s < 0 && visit != null) {
        hand = hand.mix(P(-.17, .33, seat + (chief ? .31 : .13)), turn);
      }
      // Offer the right hand to either visitor. Convert the same contact
      // point and approach axis used by the player's arm to seated space.
      final offer = s > 0 ? greeting : .0;
      var axis = const P(0, 1);
      if (visit != null && offer > 0) {
        const size = _Officials._size;
        final palm = chief
            ? _umpirePalm(visit.dir, t)
            : _attendantPalm(visit.dir, t);
        final origin = chief
            ? const P(-3.80, 0, (1 - size) * chairHeight)
            : const P(_Officials._aisle, 0);
        final angle = chief ? pi / 2 : -pi / 2;
        final goal = (palm - origin).yaw(angle) * (1 / size);
        axis = _visitorAxis(visit.dir, chief).yaw(angle) * -1;
        final wrist =
            goal + Body.gripOffset(axis, 1) * (handScale(offer) / size);
        hand = hand.mix(wrist, offer);
      }
      final elbow = hinge(
        shoulder,
        hand,
        P(.62 * s, -.65, -1).yaw(twist),
        .306,
        .29,
      );
      body.bone(
        shoulder,
        elbow,
        const [
          (-.16, .058, .07),
          (.18, .083, .082),
          (.72, .065, .066),
          (.79, .067, .065),
        ],
        chief ? navy : ivory,
        segments: 8,
        paint: (i, a) => i == 2 ? trim : (chief ? navy : ivory),
      );
      body.strip(shoulder.mix(elbow, .74), elbow, .054, skin);
      body.bone(
        elbow,
        hand,
        const [(-.10, .049, .05), (.24, .052, .05), (1, .032, .032)],
        skin,
        segments: 8,
      );
      if (greets) {
        final forward = (hand - elbow).unit.mix(axis, offer);
        final curl = .24 + .73 * ease(.83, 1, offer);
        body.oval(hand, .033, .033, .033, skin, segments: 10);
        if (offer > .65) {
          body.offeredHand = (wrist: hand, axis: forward, curl: curl);
        } else {
          body.openHand(hand, forward, s, skin, curl);
        }
        continue;
      }
      final pointing = call == _Signal.inside && s == side;
      final fingers =
          hand +
          (hand - elbow).unit.mix(
                const P(0, .16, -.98),
                pointing ? signal : 0,
              ) *
              .115;
      body.bone(
        hand,
        fingers,
        const [(0, .032, .029), (.45, .043, .026), (1, .026, .014)],
        skin,
        segments: 6,
      );
    }
    return body;
  }
}
