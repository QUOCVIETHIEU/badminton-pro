import 'dart:math';
import 'dart:typed_data';
import 'model.dart';

enum Sidelines {
  singles(2.59, .90),
  doubles(3.05, .95);

  const Sidelines(this.halfWidth, this.limit);
  final double halfWidth, limit;
}

// The forecast and the line judges use the same signed distances.
// Zero is on the line and belongs to the court.
enum CourtLine {
  left,
  right,
  near,
  far;

  double margin(P cork, Sidelines lines) => switch (this) {
    left => lines.halfWidth + cork.x,
    right => lines.halfWidth - cork.x,
    near => 6.7 + cork.y,
    far => 6.7 - cork.y,
  };
}

/// Integrate gravity and quadratic drag in the vertical plane of the shot.
/// With u = horizontal progress and q = dt/du, the drag terms cancel in
/// z''(u) = -g q². Meanwhile d(log q) = resistance * distance travelled,
/// including ascent and descent. Solve once at launch, never per frame.
class _Arc {
  static const _n = 64, _g = 9.81;
  final _q = Float64List(_n + 1), _time = Float64List(_n + 1);
  final _z = Float64List(_n + 1), _slope = Float64List(_n + 1);
  double get duration => _time.last;

  // Integrals of q² and its first moment for a linearly varying q.
  static double _bend(double q, double change) =>
      _g * (q * q + change * (q + change / 3));
  static double _sag(double q, double change) =>
      _g * (.5 * q * q + change * (q / 3 + change / 12));

  _Arc(
    P from,
    P target,
    double seconds,
    double drag,
    double clearance,
    double top,
  ) {
    final delta = target - from;
    final step = delta.flat.length / _n;
    final net = from.y.abs() / max(.000001, delta.y.abs());
    final mesh = target.z > 0;
    for (var i = 0; i <= _n; i++) {
      _z[i] = from.z + delta.z * i / _n;
    }
    // Iterate arc length and launch velocity together. For a given drag
    // profile the rise above the chord scales with flight time squared.
    for (var pass = 0; pass < 8; pass++) {
      _q[0] = 1;
      var total = .0;
      for (var i = 0; i < _n; i++) {
        final dz = _z[i + 1] - _z[i];
        _q[i + 1] = _q[i] * exp(drag * sqrt(step * step + dz * dz));
        total += (_q[i] + _q[i + 1]) * .5 / _n;
      }
      _slope[0] = 0;
      var fall = .0, slope = .0;
      for (var i = 0; i < _n; i++) {
        final q = _q[i] / total, change = (_q[i + 1] - _q[i]) / total;
        fall += (slope + _sag(q, change) / _n) / _n;
        slope += _bend(q, change) / _n;
        _slope[i + 1] = slope;
        _time[i + 1] = fall;
      }
      var maxTime2 = double.infinity;
      if (!mesh) {
        for (var i = 1; i < _n; i++) {
          final u = i / _n;
          final rise = fall * u - _time[i];
          final gap =
              Flight.ceiling(from.y + delta.y * u, top) - from.z - delta.z * u;
          if (rise > 0 && gap > 0) maxTime2 = min(maxTime2, gap / rise);
        }
      }
      var time2 = seconds * seconds;
      if (!mesh && net > 0 && net < 1) {
        final i = (net * _n).floor(), h = net - i / _n;
        final q = _q[i] / total;
        final change = (_q[i + 1] - _q[i]) * h * _n / total;
        final rise =
            fall * net - _time[i] - h * (_slope[i] + h * _sag(q, change));
        time2 = max(
          time2,
          (clearance - from.z - delta.z * net) / max(.000001, rise),
        );
        time2 = min(time2, maxTime2);
      }
      var error = .0, t = .0;
      final scale = sqrt(time2) / total;
      for (var i = 0; i <= _n; i++) {
        final height =
            from.z + (delta.z + fall * time2) * i / _n - _time[i] * time2;
        error = max(error, (height - _z[i]).abs());
        _z[i] = height;
        _slope[i] = delta.z + (fall - _slope[i]) * time2;
        _q[i] *= scale;
        if (i > 0) t += (_q[i - 1] + _q[i]) * .5 / _n;
        _time[i] = t;
      }
      if (error < .0001) break;
    }
  }

  double timeAt(double u) {
    if (u >= 1) return duration;
    if (u <= 0) return 0;
    final i = (u * _n).floor(), h = u - i / _n;
    return _time[i] + h * (_q[i] + .5 * h * _n * (_q[i + 1] - _q[i]));
  }

  // Invert the same integral used for the crossing and the contact windows.
  ({int i, double h, double change}) _segment(double time) {
    var i = 0, hi = _n;
    while (hi - i > 1) {
      final mid = (hi + i) ~/ 2;
      if (_time[mid] <= time) {
        i = mid;
      } else {
        hi = mid;
      }
    }
    final dt = time - _time[i], q = _q[i], slope = (_q[i + 1] - q) * _n;
    final h = 2 * dt / (q + sqrt(q * q + 2 * slope * dt));
    return (i: i, h: h, change: slope * h);
  }

  P position(P from, P delta, double time) {
    final (:i, :h, :change) = _segment(time);
    final u = i / _n + h;
    final z = _z[i] + h * (_slope[i] - h * _sag(_q[i], change));
    return P(from.x + delta.x * u, from.y + delta.y * u, z);
  }

  P velocity(P delta, double time) {
    final (:i, :h, :change) = _segment(time);
    final slope = _slope[i] - h * _bend(_q[i], change);
    return P(delta.x, delta.y, slope) * (1 / (_q[i] + change));
  }
}

class Flight {
  // Terminal speed sqrt(g / drag) is about 7.1 m/s regardless of shot type.
  static const shuttleDrag = .195;
  static const _tape = 1.55;
  final P from, to;
  final double duration, crossing;
  final double _airTime;
  final double tempo;
  final P? _impact;
  bool get net => _impact != null;
  final Sidelines sidelines;
  late final bool out = CourtLine.values.any(
    (line) => line.margin(to, sidelines) < 0,
  );
  bool get fault => net || out;
  final _Arc _arc;
  final P _delta;

  // Launch envelope for the fixed broadcast view, with room for the skirt.
  // Only a clear that is struck to go high has all of it.
  static const usualTop = 5.35, highTop = 6.0;
  static double ceiling(double y, double top) => top - .50 * max(0.0, y);

  Flight._(this.from, P target, this._arc, this.sidelines, [this.tempo = 1])
    : _delta = target - from,
      _impact = target.z > 0 ? target : null,
      _airTime = _arc.duration / tempo,
      duration = _arc.duration / tempo + sqrt(2 * target.z / 9.81),
      to = target.z > 0 ? P(target.x, from.y.sign * .17) : target,
      crossing =
          _arc.timeAt(from.y.abs() / max(.000001, (target.y - from.y).abs())) /
          (_arc.duration + sqrt(2 * target.z / 9.81));

  // Retime only a solved, unobstructed arc. The crossing fraction, apex
  // and landing point stay fixed, and a mesh impact keeps its gravity.
  Flight atTempo(double factor) {
    assert(factor > 0);
    if (net || factor == tempo) return this;
    return Flight._(from, to, _arc, sidelines, factor);
  }

  factory Flight(
    P from,
    P to,
    double seconds,
    double resistance,
    double clearance, {
    bool intoNet = false,
    bool keepWidth = false,
    double top = usualTop,
    Sidelines sidelines = Sidelines.singles,
  }) {
    // On an underpowered drop the first segment ends in the mesh.
    // The shuttle then falls almost vertically on the hitter's side.
    if (intoNet) {
      final f = from.y.abs() / max(.000001, from.y.abs() + to.y.abs());
      to = P(from.x + (to.x - from.x) * f, 0, clearance);
      seconds = .22 + (to.flat - from.flat).length * .085;
    }
    Flight launch(P target) => Flight._(
      from,
      target,
      _Arc(from, target, seconds, resistance, clearance, top),
      sidelines,
    );
    final requested = launch(to);
    if (intoNet || requested._tapeHeight >= _tape) return requested;

    // A pickup almost under the tape cannot always reach the baseline.
    // A directed block trades depth for width. Other lifts shorten along
    // their original line. Choose the landing point before launch.
    var low = from.y.abs() / max(.000001, (to.y - from.y).abs()), high = 1.0;
    Flight? lift;
    for (var i = 0; i < 8; i++) {
      final u = (low + high) * .5;
      final shorter = from.flat.mix(to, u);
      final attempt = launch(keepWidth ? P(to.x, shorter.y) : shorter);
      if (attempt._tapeHeight >= _tape) {
        low = u;
        lift = attempt;
      } else {
        high = u;
      }
    }
    return lift ??
        Flight(
          from,
          to,
          seconds,
          resistance,
          requested._tapeHeight.clamp(.01, _tape),
          intoNet: true,
          sidelines: sidelines,
        );
  }

  double get _tapeHeight => at(duration * crossing).z;
  double timeAtProgress(double fraction) => _arc.timeAt(fraction) / tempo;

  P at(double time) {
    if (time <= 0) return from;
    if (time >= duration) return to;
    if (net && time >= _airTime) {
      final dt = time - _airTime;
      return _impact! + (_deltaAfterNet * dt) - Body.up * (4.905 * dt * dt);
    }
    return _arc.position(from, _delta, time * tempo);
  }

  P get _deltaAfterNet => (to - _impact!.flat) * (1 / (duration - _airTime));

  P velocity(double time) {
    if (net && time >= _airTime) {
      return _deltaAfterNet - Body.up * (9.81 * (time - _airTime));
    }
    return _arc.velocity(_delta, (time * tempo).clamp(.0, _arc.duration)) *
        tempo;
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
