part of 'motion.dart';

/// The racket arm by its joints: which way the upper arm, the forearm and the
/// racket point, and how far the strings are turned about the handle from
/// where the closed hand has them.
class RacketArm {
  const RacketArm(this.upper, this.fore, this.shaft, [this.face = 0]);
  final P upper, fore, shaft;
  final double face;

  RacketArm operator +(RacketArm o) =>
      RacketArm(upper + o.upper, fore + o.fore, shaft + o.shaft, face + o.face);
  RacketArm operator *(double s) =>
      RacketArm(upper * s, fore * s, shaft * s, face * s);
  RacketArm mix(RacketArm o, double t) => this * (1 - t) + o * t;
  RacketArm get unit => RacketArm(upper.unit, fore.unit, shaft.unit, face);
  RacketArm yaw(double a) =>
      RacketArm(upper.yaw(a), fore.yaw(a), shaft.yaw(a), face);

  P elbow(P shoulder) => shoulder + upper * _upperArm;
  P grip(P shoulder) => elbow(shoulder) + fore * _forearm;
  P strings(P shoulder) => grip(shoulder) + shaft * gripToCenter;

  /// The strings as a closed hand holds them: square to the plane that the
  /// forearm and the racket lie in.
  static P _held(P fore, P shaft) => shaft.cross(fore).unit;
  P get normal => _about(_held(fore, shaft), shaft, face);

  /// [face] for strings that look along [way], either side of them.
  RacketArm facing(P way) {
    final held = _held(fore, shaft), flat = way - shaft * way.dot(shaft);
    if (flat.length < .05) return this;
    var turn = atan2(held.cross(flat).dot(shaft), held.dot(flat));
    if (turn > pi / 2) turn -= pi;
    if (turn < -pi / 2) turn += pi;
    return RacketArm(upper, fore, shaft, turn);
  }

  /// Within what a hand round a handle can do.
  RacketArm get natural {
    final a = acos(fore.dot(shaft).clamp(-1.0, 1.0));
    final b = a.clamp(_leastBend, _mostBend);
    if ((a - b).abs() < 1e-6) return this;
    final off = shaft - fore * shaft.dot(fore);
    final side = off.length > .01
        ? off.unit
        : (upper * -1 + fore * upper.dot(fore)).unit;
    return RacketArm(upper, fore, fore * cos(b) + side * sin(b), face);
  }
}

// The handle lies at 60 degrees from the forearm when the hand is at ease.
const _leastBend = 34 * pi / 180, _mostBend = 98 * pi / 180;

P _about(P v, P axis, double angle) =>
    v * cos(angle) +
    axis.cross(v) * sin(angle) +
    axis * (axis.dot(v) * (1 - cos(angle)));

/// The arm with the strings on [contact]. The elbow stands out to [pole]; the
/// racket leaves the forearm by [bend] and curls back the way the elbow does,
/// turned by [roll] about the line from the elbow to the strings.
RacketArm _meet(P shoulder, P contact, P pole, double bend, [double roll = 0]) {
  final way = contact - shoulder, far = way.length;
  // A shuttle far out stretches the wrist, a close one folds it.
  var b = bend;
  for (int i = 0; i < 40 && far > _upperArm * .985 + _span(b); i++) {
    b -= .03;
  }
  for (int i = 0; i < 40 && far < _span(b) - .05; i++) {
    b += .03;
  }
  b = b.clamp(_leastBend, _mostBend);
  final elbow = hinge(shoulder, contact, pole, _upperArm, _span(b));
  final reach = contact - elbow, line = reach.unit;
  final out = pole - line * pole.dot(line);
  final grip = hinge(
    elbow,
    contact,
    _about(out.unit, line, roll),
    _forearm,
    gripToCenter,
  );
  return RacketArm(
    (elbow - shoulder).unit,
    (grip - elbow).unit,
    (contact - grip).unit,
  );
}

double _span(double bend) => _spanAtCosine(cos(bend));

const _still = RacketArm(P(0, 0), P(0, 0), P(0, 0));

/// A moment of a stroke. Where [speed] is left out, the arm passes through on
/// its way from the last moment to the next.
typedef _Moment = ({double t, RacketArm arm, RacketArm? speed});

/// One unbroken movement through all [moments], without a stop on the way.
RacketArm _flow(List<_Moment> moments, double t) {
  if (t <= moments.first.t) return moments.first.arm;
  if (t >= moments.last.t) return moments.last.arm;
  var i = 0;
  while (t > moments[i + 1].t) {
    i++;
  }
  RacketArm speed(int k) {
    if (moments[k].speed case final given?) return given;
    if (k == 0 || k == moments.length - 1) return _still;
    final a = moments[k - 1], b = moments[k], c = moments[k + 1];
    final before = b.t - a.t, after = c.t - b.t;
    // The shorter side counts more, as in any smooth curve through points.
    final into = (b.arm + a.arm * -1) * (1 / before);
    final from = (c.arm + b.arm * -1) * (1 / after);
    double least(double x, double y) => x * y <= 0
        ? 0
        : 3 *
              x *
              y *
              (before + after) /
              ((2 * after + before) * y + (after + 2 * before) * x);
    P through(P x, P y) => P(least(x.x, y.x), least(x.y, y.y), least(x.z, y.z));
    return RacketArm(
      through(into.upper, from.upper),
      through(into.fore, from.fore),
      through(into.shaft, from.shaft),
      least(into.face, from.face),
    );
  }

  final a = moments[i], b = moments[i + 1], d = b.t - a.t, u = (t - a.t) / d;
  final u2 = u * u, u3 = u2 * u;
  return (a.arm * (2 * u3 - 3 * u2 + 1) +
          speed(i) * (d * (u3 - 2 * u2 + u)) +
          b.arm * (3 * u2 - 2 * u3) +
          speed(i + 1) * (d * (u3 - u2)))
      .unit;
}

/// How the arm moves as the strings go through the shuttle along [way] at
/// [pace]: a little from the shoulder, more from the elbow, most of all from
/// the hand. It comes [from] one moment at [t0] and goes on [to] one at [t1].
RacketArm _through(
  RacketArm at,
  P way,
  double pace,
  RacketArm from,
  double t0,
  RacketArm to,
  double t1,
) {
  final bones = [
    (at.upper, _upperArm, .30, from.upper, to.upper),
    (at.fore, _forearm, .45, from.fore, to.fore),
    (at.shaft, gripToCenter, 1.10, from.shaft, to.shaft),
  ];
  // Never so fast that a bone would have to swing back first or overshoot.
  double angle(P a, P b) => acos(a.dot(b).clamp(-1.0, 1.0));
  final most = [
    for (final (bone, length, share, before, after) in bones)
      min(
        share * pace / length,
        2.9 * min(angle(bone, before) / -t0, angle(bone, after) / t1),
      ),
  ];
  final aside = [
    for (final (bone, _, _, _, _) in bones) way - bone * way.dot(bone),
  ];
  final turn = [.0, .0, .0];
  // What one bone cannot give, the others make up for.
  var low = .0, high = 400.0;
  for (int i = 0; i < 24; i++) {
    final effort = (low + high) / 2;
    var total = .0;
    for (int k = 0; k < 3; k++) {
      turn[k] = min(most[k], effort * bones[k].$3 * aside[k].length);
      total += turn[k] * bones[k].$2 * aside[k].length;
    }
    total < pace ? low = effort : high = effort;
  }
  P speed(int k) => aside[k].unit * turn[k];
  return RacketArm(speed(0), speed(1), speed(2));
}

/// Where a swing that leaves [at] with this [speed] has run out after [time]
/// on its way to [end]. It only ever slows down: a racket that gains speed
/// again after the hit looks like a second stroke.
RacketArm _spent(RacketArm at, RacketArm speed, RacketArm end, double time) {
  double gap(P a, P b) => acos(a.dot(b).clamp(-1.0, 1.0));
  final gaps = [
    gap(at.upper, end.upper),
    gap(at.fore, end.fore),
    gap(at.shaft, end.shaft),
  ];
  const sizes = [_upperArm, _forearm, gripToCenter];
  final paces = [speed.upper.length, speed.fore.length, speed.shaft.length];
  var far = .0, all = .0;
  for (int k = 0; k < 3; k++) {
    far += .50 * time * paces[k] * sizes[k];
    all += gaps[k] * sizes[k];
  }
  final part = min(1.0, far / max(.001, all));
  P short(P from, P to, double gap) {
    if (part == 1 || gap < .001) return to;
    final side = (to - from * from.dot(to)).unit;
    return from * cos(gap * part) + side * sin(gap * part);
  }

  return RacketArm(
    short(at.upper, end.upper, gaps[0]),
    short(at.fore, end.fore, gaps[1]),
    short(at.shaft, end.shaft, gaps[2]),
    end.face,
  );
}

/// [at] with its bones swung along [way] by these angles, or back from it.
RacketArm _swung(RacketArm at, P way, double upper, double fore, double shaft) {
  P turned(P bone, double by) {
    final along = way - bone * way.dot(bone);
    return along.length < .05 ? bone : bone * cos(by) + along.unit * sin(by);
  }

  return RacketArm(
    turned(at.upper, upper),
    turned(at.fore, fore),
    turned(at.shaft, shaft),
    at.face,
  );
}

/// What a stroke is to be: where and how the shuttle is met.
class _Blow {
  const _Blow({
    required this.shot,
    required this.contact,
    required this.high,
    required this.reverse,
    required this.parry,
    required this.power,
    required this.slice,
    required this.brush,
    required this.beat,
    required this.jumpClear,
  });
  final Shot shot;
  final P contact;
  final bool high, reverse, parry, jumpClear;
  final double power, slice, brush, beat;

  /// The same stroke played in one go.
  _Blow get plain => _Blow(
    shot: shot,
    contact: contact,
    high: high,
    reverse: reverse,
    parry: parry,
    power: power,
    slice: slice,
    brush: brush,
    beat: 0,
    jumpClear: jumpClear,
  );

  bool get soft => shot == Shot.drop;
  bool get smash => high && shot == Shot.smash;
  bool get feint => smash && beat > 0;
  bool get slicing => high && slice != 0 && soft;

  /// Two beats: the racket is shown, held and only then let go.
  bool get twoBeats =>
      beat > .22 && !smash && (soft || shot == Shot.clear) && !parry;

  /// How much of a low stroke it is, met under the height of the tape.
  double get low => high ? 0 : 1 - ease(.75, 1.45, contact.z);

  /// Which way the strings go through the shuttle.
  P get way {
    if (slicing) return P(-.66 * brush, .74, -.14).unit;
    if (feint) {
      return jumpClear ? const P(0, .90, .44).unit : const P(0, .99, -.14).unit;
    }
    if (high) {
      return switch (shot) {
        Shot.smash => const P(-.05, .93, -.36),
        Shot.drop => const P(-.05, .98, -.10),
        Shot.drive => P(.34 * slice, .97, -.10),
        Shot.clear => reverse ? const P(0, .88, .46) : const P(-.05, .92, .36),
      }.unit;
    }
    if (parry) return (soft ? const P(0, .90, .42) : const P(0, .94, .34)).unit;
    return switch (shot) {
      Shot.drop => const P(0, .78, .62).mix(const P(0, .58, .82), low),
      Shot.clear => const P(0, .86, .50).mix(const P(0, .60, .80), low),
      _ => const P(0, .98, .18).mix(const P(0, .70, .70), low),
    }.unit;
  }

  /// How fast they go, in metres a second.
  double get pace {
    if (slicing) return 17;
    if (feint) return jumpClear ? 25 : 12;
    if (high) {
      return switch (shot) {
        Shot.smash => 33 + 10 * power,
        Shot.drop => reverse ? 10 : 12,
        Shot.drive => 22,
        Shot.clear => reverse ? 25 : 28,
      };
    }
    if (parry) return soft ? 3 : (shot == Shot.clear ? 12 : 9);
    return switch (shot) {
      Shot.drop => 2.4,
      Shot.clear => 21 - 4 * low,
      _ => 18 - 4 * low,
    };
  }

  /// The arm at the moment the strings meet the cork.
  RacketArm meet(P shoulder) {
    final (pole, bend, roll) = high
        ? reverse
              ? (const P(-.30, .90, .05), 38.0, .0)
              : (const P(1, .06, -.10), 36.0, .0)
        : reverse
        ? (const P(.55, .10, -.62).mix(const P(.72, .18, .05), low), 50.0, .0)
        : (
            const P(.50, -.10, -.86).mix(const P(.10, -.30, -.95), low),
            parry ? 54.0 : 46.0,
            1.15 + .35 * low,
          );
    return _meet(shoulder, contact, pole, bend * pi / 180, roll).facing(way);
  }
}

/// When the racket is back in the guard.
const _rest = .52;
const _loop = .9, _roll = 1.3;

/// The moments of a stroke, in the frame of the turning chest: [at] is the arm
/// as it meets the shuttle, [way] where the strings go, [base] the arm at ease.
List<_Moment> _moments(_Blow b, RacketArm at, P way, RacketArm base) {
  _Moment moment(double t, RacketArm arm) => (
    t: t,
    arm: RacketArm(arm.upper, arm.fore, arm.shaft, at.face).unit,
    speed: null,
  );
  List<_Moment> stroke(
    double start,
    List<_Moment> before,
    _Moment after,
    double end, {
    double? pace,
    List<_Moment> earlier = const [],
    RacketArm? from,
  }) {
    final first = from ?? base;
    final speed = _through(
      at,
      way,
      pace ?? b.pace,
      before.last.arm,
      before.last.t,
      after.arm,
      after.t,
    );
    final spent = moment(after.t, _spent(at, speed, after.arm, after.t));
    // Behind the back the head of the racket swings round without a stop.
    final last = before.last;
    final loop = b.high && !b.soft && !b.twoBeats && before.length > 1
        ? (at + before[before.length - 2].arm * -1) *
              (_loop / (0 - before[before.length - 2].t))
        : null;
    return [
      ...earlier,
      (t: start, arm: first, speed: null),
      if (first.shaft.dot(before.first.arm.shaft) < 0)
        moment((start + before.first.t) / 2, _round(first, before.first.arm)),
      ...before.take(before.length - 1),
      (t: last.t, arm: last.arm, speed: loop),
      (t: 0, arm: at, speed: speed),
      // It comes to rest there, and goes back in one calm movement.
      (t: spent.t, arm: spent.arm, speed: _still),
      if (base.shaft.dot(spent.arm.shaft) < 0)
        (
          t: (end + spent.t) / 2,
          arm: moment(0, _round(spent.arm, base)).arm,
          speed: (base + spent.arm * -1) * (1.4 / (end - spent.t)),
        ),
      (t: end, arm: base, speed: null),
    ];
  }

  // Two beats: a drop shows a full swing, checks it under the shuttle and only
  // touches; a clear holds a soft racket out, draws it back and flicks.
  // It may be called for late, so it goes on from where one beat has got to.
  List<_Moment> twice(RacketArm up, RacketArm load, _Moment after) {
    double when(double phase) => -b.beat * (1 - phase);
    final plain = _moments(b.plain, at, way, base);
    final List<_Moment> before;
    if (b.soft) {
      final far = b.high ? 1.0 : .62;
      RacketArm held(double k) =>
          _swung(at, way, -.14 * k * far, -.28 * k * far, -.66 * k * far);
      before = [
        if (b.high && b.beat > .40) moment(when(.40), up),
        moment(when(.64), held(1)),
        moment(when(.78), held(.92)),
      ];
    } else {
      final let = min(-.10, when(.79)), room = b.beat + let;
      // With little time left there is less to show.
      final held = load.mix(
        _swung(at, way, -.08, -.16, -.34),
        .3 + .7 * ease(.22, .45, b.beat),
      );
      before = [
        moment(let - .47 * room, held),
        moment(let - .30 * room, held),
        moment(let, load),
      ];
    }
    return stroke(
      -b.beat,
      before,
      after,
      _rest,
      pace: b.soft ? min(b.pace, 7) : b.pace * .85,
      earlier: [
        for (final m in plain)
          if (m.t < -b.beat - .01) m,
      ],
      from: _flow(plain, -b.beat),
    );
  }

  // Side-on under the shuttle with the racket up; then the elbow comes
  // forward and up while the head of the racket drops behind the back.
  if (b.high && !b.reverse) {
    const up = RacketArm(
      P(.90, -.34, -.10),
      P(.24, .10, .95),
      P(-.42, -.30, .86),
    );
    const deep = RacketArm(
      P(.80, .16, .58),
      P(.30, -.74, .50),
      P(.22, -.84, -.50),
    );
    const short = RacketArm(
      P(.78, .14, .56),
      P(.22, -.42, .84),
      P(-.10, -.76, .60),
    );
    const over = RacketArm(
      P(-.02, .66, -.75),
      P(-.30, .55, -.78),
      P(-.78, .16, -.55),
    );
    const ahead = RacketArm(
      P(.06, .88, -.34),
      P(-.06, .94, -.30),
      P(-.58, .68, -.40),
    );
    final drop = b.slicing || b.feint && !b.jumpClear
        ? deep.mix(at, .34)
        : b.smash
        ? deep
        : b.soft
        ? short
        : deep.mix(short, .35);
    final end = b.slicing
        ? b.brush > 0
              ? const RacketArm(
                  P(-.04, .80, -.55),
                  P(-.28, .80, -.50),
                  P(-.86, .30, -.40),
                )
              : const RacketArm(
                  P(.36, .78, -.50),
                  P(.44, .80, -.40),
                  P(.66, .70, -.30),
                )
        : b.soft || b.feint && !b.jumpClear
        ? ahead
        : b.smash
        ? ahead.mix(over, .75)
        : ahead.mix(over, .3);
    if (b.twoBeats) return twice(up, at.mix(drop, .62), moment(.16, end));
    final quick = .010 * b.power;
    return stroke(
      b.smash ? -.52 : -.50,
      [moment(-.23, up), moment(-.088 + quick, drop)],
      moment(b.soft ? .16 : .145 - quick, end),
      _rest,
    );
  }
  // With the back to the net the elbow leads, pointing at the shuttle.
  if (b.high) {
    const fold = RacketArm(
      P(.62, .62, -.05),
      P(-.62, .58, .22),
      P(-.62, -.10, .74),
    );
    const lead = RacketArm(
      P(.80, .30, .50),
      P(-.30, .42, -.80),
      P(-.50, .56, -.62),
    );
    final end = b.soft
        ? const RacketArm(
            P(.94, -.08, .36),
            P(.94, -.20, .30),
            P(.66, -.50, .54),
          )
        : const RacketArm(
            P(.92, -.22, .24),
            P(.90, -.40, .08),
            P(.62, -.76, -.10),
          );
    if (b.twoBeats) return twice(fold, at.mix(fold, .62), moment(.14, end));
    return stroke(
      -.49,
      [moment(-.19, fold), moment(-.085, lead.mix(at, b.soft ? .5 : .2))],
      moment(.14, end),
      _rest,
    );
  }
  // At the net and against a smash the racket waits in front of the shuttle
  // and hardly swings.
  if (b.soft || b.parry) {
    final swing = b.parry && !b.soft ? 1.7 : 1.0;
    final back = _swung(at, way, -.08 * swing, -.14 * swing, -.34 * swing);
    final on = _swung(at, way, .05 * swing, .10 * swing, .26 * swing);
    if (b.twoBeats) return twice(back, back, moment(.13, on));
    return stroke(-.38, [moment(-.125, back)], moment(.13, on), _rest);
  }
  final (load, end) = b.reverse
      ? (
          const RacketArm(
            P(.74, .58, -.30),
            P(-.52, .80, .12),
            P(-.80, .02, .60),
          ).mix(
            const RacketArm(
              P(.66, .48, -.58),
              P(-.28, .72, -.62),
              P(-.84, .10, -.50),
            ),
            b.low,
          ),
          const RacketArm(
            P(.96, -.06, -.18),
            P(.96, -.22, .05),
            P(.74, -.60, .30),
          ).mix(
            const RacketArm(
              P(.90, .06, .28),
              P(.76, -.10, .64),
              P(.20, -.34, .92),
            ),
            b.low,
          ),
        )
      : (
          const RacketArm(
            P(.66, .30, -.68),
            P(.62, .52, .58),
            P(.60, -.62, .50),
          ).mix(
            const RacketArm(
              P(.42, .16, -.90),
              P(.50, .60, -.62),
              P(.86, -.10, -.50),
            ),
            b.low,
          ),
          const RacketArm(
            P(.10, .84, -.52),
            P(-.16, .96, .12),
            P(-.74, .58, .34),
          ).mix(
            const RacketArm(
              P(.04, .94, .00),
              P(-.18, .74, .64),
              P(-.66, .20, .72),
            ),
            b.low,
          ),
        );
  // The hand of a forehand drive stays closed on through the shuttle: the
  // racket goes along with the forearm, which rolls over and gives the pace.
  final gone = at.fore.cross(end.fore);
  final along = gone.length < .01
      ? at.shaft
      : _about(
          at.shaft,
          gone.unit,
          acos(at.fore.dot(end.fore).clamp(-1.0, 1.0)),
        );
  final over = at.fore.cross(at.shaft).dot(way) < 0 ? -_roll : _roll;
  final out = b.reverse
      ? end
      : RacketArm(
          end.upper,
          end.fore,
          _about(along, end.fore, over).mix(end.shaft, b.low),
        );
  final after = moment(b.reverse ? .135 : .12 + .015 * b.low, out);
  if (b.twoBeats) return twice(load, at.mix(load, .5), after);
  return stroke(-.42, [moment(-.108, load)], after, _rest);
}

/// Half way from [a] to [b] with the racket kept in front of the body.
RacketArm _round(RacketArm a, RacketArm b) {
  final half = a.mix(b, .5);
  return RacketArm(
    half.upper,
    half.fore,
    half.shaft + const P(0, .5, .1),
    half.face,
  ).unit;
}
