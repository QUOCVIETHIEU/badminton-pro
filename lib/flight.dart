import 'dart:math';
import 'model.dart';

/// Quadratic drag based on horizontal speed, with gravity in the vertical
/// equation. Solve initial velocity from landing point and time, then
/// increase the time only as needed to clear the tape.
class Flight {
  final P from, to;
  final double duration, crossing;
  final double _airTime;
  final P? _impact;
  bool get net => _impact != null;
  bool get out => to.y.abs() > 6.7 || to.x.abs() > 2.59;
  bool get fault => net || out;
  final double _k, _excess, _fall, _curve;
  final P _delta;
  Flight._(
    this.from,
    P target,
    this._airTime,
    this.crossing,
    this._k,
    this._excess,
    this._fall,
    this._curve,
  ) : _delta = target - from,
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
      return Flight._(from, to, time, time / duration, k, excess, fall, curve);
    }
    final fraction = from.y.abs() / (from.y.abs() + to.y.abs());
    final atNet = exp(k * fraction) - 1;
    final netShape =
        fraction * curve - (atNet * (2 + atNet) - 2 * k * fraction);
    final lift = (clearance - from.z * (1 - fraction)) / max(.00001, netShape);
    // Keep high clears inside the fixed broadcast view. The projected
    // upper edge is a sloping plane, lower at the far baseline.
    var fall = 9.81 * seconds * seconds / (4 * excess * excess);
    for (int i = 1; i < 24; i++) {
      final f = i / 24;
      final y = from.y + (to.y - from.y) * f;
      final ceiling = 4.95 - .355 * y;
      final a = exp(k * f) - 1;
      final shape = f * (curve + 2 * k) - a * (2 + a);
      fall = min(fall, (ceiling - from.z * (1 - f)) / shape);
    }
    fall = max(fall, lift);
    final duration = 2 * excess * sqrt(fall / 9.81);
    return Flight._(from, to, duration, atNet / excess, k, excess, fall, curve);
  }

  P at(double time) {
    if (time <= 0) return from;
    if (time >= duration) return to;
    if (net && time >= _airTime) {
      final dt = time - _airTime;
      return _impact! + (_deltaAfterNet * dt) - Body.up * (4.905 * dt * dt);
    }
    final a = _excess * time / _airTime;
    final f = log(1 + a) / _k;
    final z =
        from.z + _delta.z * f + _fall * (f * (_curve + 2 * _k) - a * (2 + a));
    return P(from.x + _delta.x * f, from.y + _delta.y * f, z);
  }

  P get _deltaAfterNet => (to - _impact!.flat) * (1 / (duration - _airTime));

  P velocity(double time) {
    if (net && time >= _airTime) {
      return _deltaAfterNet - Body.up * (9.81 * (time - _airTime));
    }
    final rate = _excess / _airTime;
    final m = 1 + rate * time.clamp(0.0, duration);
    final df = rate / (_k * m);
    return P(
      _delta.x * df,
      _delta.y * df,
      (_fall * (_curve + 2 * _k) + _delta.z) * df - 2 * _fall * m * rate,
    );
  }

  // The cork leads along the actual tangent, including through the apex.
  P heading(double time) => velocity(time).unit;
}
