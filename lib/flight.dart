import 'dart:math';
import 'model.dart';

enum Sidelines {
  singles(2.59, .90),
  doubles(3.05, .95);

  const Sidelines(this.halfWidth, this.limit);
  final double halfWidth, limit;
}

/// Quadratic drag based on horizontal speed, with gravity in the vertical
/// equation. Solve initial velocity from landing point and time, then
/// increase the time only as needed to clear the tape.
class Flight {
  final P from, to;
  final double duration, crossing;
  final double _airTime;
  final P? _impact;
  bool get net => _impact != null;
  final Sidelines sidelines;
  bool get out => to.y.abs() > 6.7 || to.x.abs() > sidelines.halfWidth;
  bool get fault => net || out;
  final double _k, _excess, _fall, _curve;
  final P _delta;
  final double _liftExponent;

  // A plane inside the top of every court view, including clearance for
  // the feather skirt. A straight line in world space projects to a line.
  static double ceiling(double y) => 4.77 - .455 * y;
  Flight._(
    this.from,
    P target,
    this._airTime,
    this.crossing,
    this._k,
    this._excess,
    this._fall,
    this._curve,
    this.sidelines, [
    this._liftExponent = 0,
  ]) : _delta = target - from,
       _impact = target.z > 0 ? target : null,
       duration = _airTime + sqrt(2 * target.z / 9.81),
       to = target.z > 0 ? P(target.x, from.y.sign * .17) : target;

  factory Flight(
    P from,
    P to,
    double seconds,
    double resistance,
    double clearance, {
    bool intoNet = false,
    Sidelines sidelines = Sidelines.singles,
  }) {
    // On an underpowered drop the first segment ends in the mesh.
    // The shuttle then falls almost vertically on the hitter's side.
    if (intoNet) {
      final f = from.y.abs() / (from.y.abs() + to.y.abs());
      to = P(from.x + (to.x - from.x) * f, 0, clearance);
    }
    final distance = max(.001, (to.flat - from.flat).length);
    final k = resistance * distance;
    final excess = exp(k) - 1;
    final curve = excess * (2 + excess) - 2 * k;
    if (intoNet) {
      final time = .22 + distance * .085;
      final fall = 9.81 * time * time / (4 * excess * excess);
      final duration = time + sqrt(2 * clearance / 9.81);
      return Flight._(
        from,
        to,
        time,
        time / duration,
        k,
        excess,
        fall,
        curve,
        sidelines,
      );
    }
    final fraction = from.y.abs() / (from.y.abs() + to.y.abs());
    final atNet = exp(k * fraction) - 1;
    final netShape =
        fraction * curve - (atNet * (2 + atNet) - 2 * k * fraction);
    final lift = (clearance - from.z * (1 - fraction)) / max(.00001, netShape);
    // Solve for the entire arc at launch. For horizontal progress u,
    // z = z0(1-u) + fall * (excess*(2+excess)*u - expm1(2*k*u)).
    // Its distance above the framing plane is concave, so the derivative
    // locates the exact maximum, including peaks between rendered frames.
    final startGap = ceiling(from.y) - from.z;
    final endGap = ceiling(to.y);
    final rise = excess * (2 + excess);
    bool fits(double fall) {
      if (fall <= 0) return true;
      final slope = rise + (startGap - endGap) / fall;
      if (slope <= 2 * k || slope >= 2 * k * (rise + 1)) return true;
      final u = log(slope / (2 * k)) / (2 * k);
      return fall * (slope * u - exp(2 * k * u) + 1) <= startGap;
    }

    final requested = 9.81 * seconds * seconds / (4 * excess * excess);
    var fall = max(requested, lift);
    if (!fits(fall)) {
      if (!fits(lift)) {
        // A low contact close to the net needs a steep initial lift. Raising
        // the whole arc would lose the shuttle over the far baseline. Instead
        // interpolate the two nonnegative gaps below the plane, preserving
        // both endpoints and the original flight time. At the net the gap
        // is at most linearGap * max(u,1-u)^(exponent-1).
        final linearGap = startGap * (1 - fraction) + endGap * fraction;
        final limit = (ceiling(0) - clearance) / linearGap;
        final edge = max(fraction, 1 - fraction).clamp(.5, .999999);
        final exponent = max(2.5, 1 + log(limit) / log(edge));
        return Flight._(
          from,
          to,
          seconds,
          atNet / excess,
          k,
          excess,
          requested,
          curve,
          sidelines,
          exponent,
        );
      }
      var low = max(0.0, lift);
      for (int i = 0; i < 16; i++) {
        final middle = (low + fall) / 2;
        if (fits(middle)) {
          low = middle;
        } else {
          fall = middle;
        }
      }
      fall = low;
    }
    final duration = 2 * excess * sqrt(fall / 9.81);
    return Flight._(
      from,
      to,
      duration,
      atNet / excess,
      k,
      excess,
      fall,
      curve,
      sidelines,
    );
  }

  // Inverse of the horizontal drag equation in at().
  double timeAtProgress(double fraction) =>
      _airTime * (exp(_k * fraction.clamp(0.0, 1.0)) - 1) / _excess;

  P at(double time) {
    if (time <= 0) return from;
    if (time >= duration) return to;
    if (net && time >= _airTime) {
      final dt = time - _airTime;
      return _impact! + (_deltaAfterNet * dt) - Body.up * (4.905 * dt * dt);
    }
    final a = _excess * time / _airTime;
    final f = (log(1 + a) / _k).clamp(0.0, 1.0);
    final y = from.y + _delta.y * f;
    final z = _liftExponent > 0
        ? ceiling(y) -
              (ceiling(from.y) - from.z) * pow(1 - f, _liftExponent) -
              ceiling(to.y) * pow(f, _liftExponent)
        : from.z + _delta.z * f + _fall * (f * (_curve + 2 * _k) - a * (2 + a));
    return P(from.x + _delta.x * f, y, z);
  }

  P get _deltaAfterNet => (to - _impact!.flat) * (1 / (duration - _airTime));

  P velocity(double time) {
    if (net && time >= _airTime) {
      return _deltaAfterNet - Body.up * (9.81 * (time - _airTime));
    }
    final rate = _excess / _airTime;
    final m = 1 + rate * time.clamp(0.0, duration);
    final df = rate / (_k * m);
    if (_liftExponent > 0) {
      final f = (log(m) / _k).clamp(0.0, 1.0);
      final dz =
          ceiling(to.y) -
          ceiling(from.y) +
          _liftExponent *
              ((ceiling(from.y) - from.z) * pow(1 - f, _liftExponent - 1) -
                  ceiling(to.y) * pow(f, _liftExponent - 1));
      return P(_delta.x * df, _delta.y * df, dz * df);
    }
    return P(
      _delta.x * df,
      _delta.y * df,
      (_fall * (_curve + 2 * _k) + _delta.z) * df - 2 * _fall * m * rate,
    );
  }

  // The cork leads along the actual tangent, including through the apex.
  P heading(double time) => velocity(time).unit;

  double turnoverDuration(P incoming) =>
      (.060 - .00065 * (velocity(0) - incoming).length).clamp(.024, .056);

  // The cork accelerates immediately while the skirt turns behind it.
  P launchHeading(double elapsed, P initialHeading, double flipTime) {
    final outgoing = heading(elapsed);
    if (elapsed >= flipTime) return outgoing;
    // Fix the flip plane at launch so a reversal cannot switch sides mid-turn.
    final launch = heading(0);
    final arc = initialHeading.cross(launch);
    final tangent = arc.length > .001
        ? arc.unit.cross(initialHeading)
        : initialHeading
              .cross(initialHeading.z.abs() < .9 ? Body.up : const P(1, 0))
              .unit;
    final u = (elapsed / flipTime).clamp(0.0, 1.0);
    final t = u * u * (3 - 2 * u);
    final angle = acos(initialHeading.dot(launch).clamp(-1.0, 1.0)) * t;
    return (initialHeading * cos(angle) +
            tangent * sin(angle) +
            (outgoing - launch) * t)
        .unit;
  }

  // The cork loses most of its vertical speed on the mat. The second hop
  // is smaller, with a short skid that decays under friction.
  P afterLanding(double seconds) {
    final v = velocity(duration);
    final up = (-v.z * .19).clamp(0.0, 1.55);
    final first = 2 * up / 9.81;
    final second = seconds > first;
    final t = second ? seconds - first : seconds;
    final z = max(0.0, t * (up * (second ? .32 : 1) - 4.905 * t));
    final skid = min(.17, v.flat.length * .023) * (1 - exp(-seconds * 10));
    return to + v.flat.unit * skid + P(0, 0, z);
  }
}
