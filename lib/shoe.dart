part of 'model.dart';

/// The sheet a pair of shoes is printed on, in metres from its top left:
/// the upper twice, seen from the side with the toe to the right, then the
/// wall of the midsole and the tread, with the tongue and plain colours in
/// a column of their own.
abstract final class ShoeSheet {
  static const side = .41;

  /// The upper seen with its toe to the right, then, [apart] below it, the
  /// one seen with its toe to the left, on which only the marks differ.
  /// (x, y) is where the foot joint meets the line the upper rises from.
  static const upper = (x: .118, y: .112), apart = .118;

  /// The wall of the sole, from the toe on its left round to the heel.
  static const wall = (x: .008, y: .282, long: .310);
  static const tread = (x: .090, y: .348);
  static const tongue = (x: .374, y: .120);
  static const lining = (x: .374, y: .160), lace = (x: .374, y: .200);
  static const blank = (x: .374, y: .240), edge = (x: .374, y: .280);

  /// Where it lies on the sheet of a kit, in sheets of the kit.
  static const onKit = (x: .600, y: .487, scale: .280 / side);
}

/// A shoe before it is put on a foot, for the outside of the right one: x
/// to the outside, y ahead of the ankle and z up from the floor. Worked out
/// once for each shape and fineness; a body only turns and moves it.
class ShoeLast {
  ShoeLast._(this.shape, this.fine) {
    _sole();
    _upper();
    _tongue();
    if (fine > 0) _laces();
    // Nothing more is added from here on.
    points = Float64List.fromList(_p);
    normals = Float64List.fromList(_n);
    faces = Int32List.fromList(_f);
    paints = Uint8List.fromList(_c);
    right = Float32List.fromList(_t);
    left = Float32List.fromList([
      for (int i = 0; i < _t.length; i += 2) ..._other(_t[i], _t[i + 1]),
    ]);
  }

  static final _made = <(String, int), ShoeLast>{};

  /// [fine] is 0 on court, 1 for a portrait and 2 for a shoe by itself.
  static ShoeLast of(String shape, int fine) =>
      _made[(shape, fine)] ??= ShoeLast._(shape, fine);

  final String shape;
  final int fine;
  late final Float64List points, normals;
  late final Int32List faces;

  /// Where each point lies on the print, for either foot.
  late final Float32List right, left;

  /// What each point is made of, for shoes without a print.
  late final Uint8List paints;
  static const canvas = 0, trim = 1, sole = 2, dark = 3, rubber = 4;

  /// Points that count as nearer than they are.
  final lifts = <({int start, int end, double by})>[];

  final _p = <double>[], _n = <double>[], _t = <double>[];
  final _f = <int>[], _c = <int>[];

  /// The same place on the print of the other foot, or in a mirror.
  static (double, double) flipped(double x, double y) {
    if (x > ShoeSheet.tongue.x - .034) {
      return y < ShoeSheet.tongue.y + .02
          ? (2 * ShoeSheet.tongue.x - x, y)
          : (x, y);
    }
    if (y < ShoeSheet.apart * 2) {
      return (
        x,
        y < ShoeSheet.apart ? y + ShoeSheet.apart : y - ShoeSheet.apart,
      );
    }
    if (y > ShoeSheet.tread.y - .060) return (x, 2 * ShoeSheet.tread.y - y);
    return (x, y);
  }

  static List<double> _other(double x, double y) {
    final (a, b) = flipped(x, y);
    return [a, b];
  }

  // ── Form ──────────────────────────────────────────────────────────────
  // Stations from the tip of the toe (0) along one side to the heel (1).
  static const _q = [0, .10, .20, .30, .40, .50, .60, .72, .85, .93, 1];

  /// Smooth through [v] at the stations. An [even] line runs straight
  /// across the middle of the shoe at both ends.
  static double _on(List<double> v, double q, {bool even = true}) {
    var k = 0;
    while (k < _q.length - 2 && q > _q[k + 1]) {
      k++;
    }
    double slope(int i) {
      if (i == 0) return even ? 0 : (v[1] - v[0]) / (_q[1] - _q[0]) * 1.35;
      if (i == _q.length - 1) {
        return even ? 0 : (v[i] - v[i - 1]) / (_q[i] - _q[i - 1]) * 1.2;
      }
      return (v[i + 1] - v[i - 1]) / (_q[i + 1] - _q[i - 1]);
    }

    final h = _q[k + 1] - _q[k], u = (q - _q[k]) / h;
    final u2 = u * u, u3 = u2 * u;
    return v[k] * (2 * u3 - 3 * u2 + 1) +
        slope(k) * h * (u3 - 2 * u2 + u) +
        v[k + 1] * (3 * u2 - 2 * u3) +
        slope(k + 1) * h * (u3 - u2);
  }

  static double _ease(double a, double b, double x) {
    final u = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  static const _long = [
    .199, .190, .160, .117, .066, .028, -.004, -.036, -.062, -.0725, -.076, //
  ];
  static const _outer = [
    .0, .0265, .0460, .0540, .0485, .0425, .0395, .0375, .0275, .0145, .0, //
  ];
  static const _inner = [
    .0, .0245, .0420, .0500, .0415, .0345, .0340, .0355, .0275, .0145, .0, //
  ];
  static double _bend(double y) => -.009 * _ease(.05, .20, y);

  /// The line the shoe stands on, [grow] outside the upper.
  P _foot(double q, bool out, [double grow = 0]) {
    final y = _on(_long, q);
    final w = _on(out ? _outer : _inner, q, even: false);
    // Straight out from the line, whichever way it runs there.
    final dy = _on(_long, min(1, q + .01)) - _on(_long, max(0, q - .01));
    final dw =
        _on(out ? _outer : _inner, min(1, q + .01), even: false) -
        _on(out ? _outer : _inner, max(0, q - .01), even: false);
    final l = max(1e-9, sqrt(dy * dy + dw * dw));
    final x = q <= 0 || q >= 1 ? 0.0 : w - dy / l * grow;
    final ahead = q <= 0
        ? y + grow
        : q >= 1
        ? y - grow
        : y + dw / l * grow;
    return P((out ? x : -x) + _bend(y), ahead);
  }

  /// How high the sole lies off the floor: it curls up at both ends.
  double _under(double y) {
    final tip = max(0.0, (y - .105) / .094),
        back = max(0.0, (-.048 - y) / .028);
    return (shape == 'Dash' ? .0145 : .0115) * tip * tip + .0035 * back * back;
  }

  /// The top edge of the midsole.
  double _rim(double y, bool out) {
    final base =
        .0265 +
        .0065 * _ease(.02, -.07, y) +
        .0125 * _ease(.135, .199, y) -
        .0015 * _ease(-.02, .06, y);
    return base +
        switch (shape) {
          'Dash' => -.0045 + .0035 * _ease(-.03, -.076, y),
          'Pivot' =>
            (out ? .0075 : .003) * exp(-pow((y - .098) / .034, 2)) +
                .006 * exp(-pow((y + .055) / .026, 2)),
          'Glide' => .0048 * sin((y + .062) * 2 * pi / .150),
          _ => .0010 * cos((y + .076) * 2 * pi / .034),
        };
  }

  static const _topLong = [
    .090, .0875, .078, .060, .042, .026, .008, -.017, -.041, -.0535, -.0575, //
  ];
  static const _topWide = [
    .0, .0078, .0122, .0148, .0178, .0245, .0350, .0408, .0310, .0155, .0, //
  ];
  static const _topHigh = [
    .0600, .0606, .0640, .0705, .0785, .0850, .0815, .0745, .0850, .0960, //
    .0990,
  ];

  /// The edge of the opening: round the laces, down at the ankle and up to
  /// the tab at the heel.
  P _top(double q, bool out) {
    final y = _on(_topLong, q), x = _on(_topWide, q, even: false);
    final low = switch (shape) {
      'Dash' => -.0065 * _ease(.5, .72, q),
      'Pivot' => .0135 * _ease(.50, .70, q) - .003 * _ease(.8, 1, q),
      'Flex' => .003 * _ease(.55, .72, q),
      _ => 0.0,
    };
    return P((out ? x : -x) + _bend(y) * .8, y, _on(_topHigh, q) + low);
  }

  static const _rise = [
    .020, .021, .024, .026, .028, .030, .029, .025, .029, .032, .033, //
  ];
  static const _reach = [
    .62, .62, .62, .64, .64, .60, .50, .40, .45, .55, .60, //
  ];
  static const _fall = [
    .007, .007, .008, .009, .012, .016, .018, .018, .024, .029, .031, //
  ];

  /// Where the station [q] of a side is on its print, [v] of the way up.
  (double, double) print(double q, double v) => lay(_skin(q, true, v), true);

  /// The upper from the sole (0) to its top edge (1).
  P _skin(double q, bool out, double v) {
    final a0 = _foot(q, out, -.004), t = _top(q, out);
    final a = P(a0.x, a0.y, _rim(_foot(q, out).y, out) - .0012);
    final b = a + P(0, 0, _on(_rise, q));
    final o = (a - t).flat * _on(_reach, q);
    final c = t + P(o.x, o.y, -_on(_fall, q));
    final w = 1 - v;
    return a * (w * w * w) +
        b * (3 * w * w * v) +
        c * (3 * w * v * v) +
        t * (v * v * v);
  }

  // ── Building ──────────────────────────────────────────────────────────
  /// On a foot the shoe lies over the sock.
  double get _worn => fine == 2 ? 0 : .008;
  int get _half => const [9, 24, 52][fine];

  /// Rings all the way round the shoe, from the toe by the outside: [at]
  /// gives a point for its station, side and row, [on] its place on the
  /// print. The first column is there twice, for the print opens there.
  void _rings(
    int rows,
    P Function(double q, bool out, int row) at,
    (double, double) Function(P p, double q, bool out, int row) on,
    int Function(double q, int row) paint, {
    double lift = 0,
    bool half = false,
  }) {
    final start = _p.length ~/ 3, side = _half;
    // The heel is there twice too: the print has a seam there.
    final columns = 2 * side + 2;
    for (int j = 0; j < rows; j++) {
      for (int i = 0; i < columns; i++) {
        final out = i <= side;
        final q = (out ? i : columns - 1 - i) / side;
        final p = at(q, out, j);
        _p.addAll([p.x, p.y, p.z]);
        final (x, y) = on(p, q, out, j);
        _t.addAll([x, y]);
        _c.add(paint(q, j));
      }
    }
    _weave(start, columns, rows, seams: true);
    if (lift != 0) {
      // Only above its middle: at the foot it is sewn to the sole.
      final from = start + (half ? rows ~/ 2 * columns : 0);
      lifts.add((start: from, end: _p.length ~/ 3, by: lift));
    }
  }

  /// Faces and normals of a grid. With [seams] both ends and the two middle
  /// columns lie on each other and share a normal.
  void _weave(int start, int columns, int rows, {bool seams = false}) {
    final sum = List.filled(columns * rows, const P(0, 0));
    P p(int i) => P(
      _p[3 * (start + i)],
      _p[3 * (start + i) + 1],
      _p[3 * (start + i) + 2],
    );
    for (int j = 0; j < rows - 1; j++) {
      for (int i = 0; i < columns - 1; i++) {
        if (seams && i == columns ~/ 2 - 1) continue;
        final a = j * columns + i, b = a + 1, c = a + columns, d = c + 1;
        for (final (u, v, w) in [(a, c, b), (b, c, d)]) {
          final n = (p(v) - p(u)).cross(p(w) - p(u));
          _f.addAll([start + u, start + v, start + w]);
          sum[u] = sum[u] + n;
          sum[v] = sum[v] + n;
          sum[w] = sum[w] + n;
        }
      }
    }
    for (int j = 0; j < rows; j++) {
      final k = j * columns;
      void share(int a, int b) =>
          sum[k + a] = sum[k + b] = sum[k + a] + sum[k + b];
      if (seams) share(columns ~/ 2 - 1, columns ~/ 2);
      share(0, columns - 1);
    }
    for (final n in sum) {
      final u = n.unit;
      _n.addAll([u.x, u.y, u.z]);
    }
  }

  static (double, double) _spot(({double x, double y}) at) => (at.x, at.y);

  void _sole() {
    // Rows of the wall: how high (0 floor, 1 rim) and how far out.
    final wall = const [
      [(0.0, .0005), (.42, .0040), (1.0, .0022)],
      [
        (0.0, .0002), (.10, .0024), (.24, .0030), (.29, .0018), //
        (.46, .0044), (.66, .0046), (.84, .0026), (.95, .0030), (1.0, .0012),
      ],
      [
        (0.0, -.0004), (.05, .0014), (.12, .0026), (.22, .0032), //
        (.265, .0026), (.285, .0010), (.31, .0022), (.38, .0038),
        (.48, .0047), (.58, .0050), (.68, .0044), (.77, .0032),
        (.84, .0026), (.90, .0034), (.955, .0034), (.99, .0022), (1.0, .0004),
      ],
    ][fine];
    // Along the ground from the toe to the heel, for the print.
    final reach = <bool, List<double>>{};
    const steps = 200;
    for (final out in [true, false]) {
      final sum = <double>[0];
      for (int k = 1; k <= steps; k++) {
        sum.add(
          sum.last +
              (_foot(k / steps, out) - _foot((k - 1) / steps, out)).length,
        );
      }
      reach[out] = sum;
    }
    double round(double q, bool out) {
      final sum = reach[out]!, k = min((q * steps).floor(), steps - 1);
      final at = sum[k] + (sum[k + 1] - sum[k]) * (q * steps - k);
      return at / sum.last * ShoeSheet.wall.long;
    }

    P side(double q, bool out, int row) {
      final (h, w) = wall[row];
      final y = _foot(q, out).y;
      // A Pivot leans on an outrigger; a Flex is cut into blocks.
      final wide = shape == 'Pivot'
          ? (out ? .0050 : .0015) *
                exp(-pow((y - .098) / .032, 2)) *
                (1 - h * .6)
          : shape == 'Flex' && fine == 2
          ? -.0013 *
                pow(cos((y + .076) * pi / .034), 24) *
                (h > .3 && h < .9 ? 1 : 0)
          : 0.0;
      final p = _foot(q, out, w + wide);
      final low = _under(y), high = _rim(y, out);
      return P(p.x, p.y, low + (high - low) * h);
    }

    _rings(
      wall.length,
      side,
      (p, q, out, row) => (
        ShoeSheet.wall.x + round(q, out),
        ShoeSheet.wall.y - .034 * wall[row].$1,
      ),
      (q, row) => fine == 0
          ? (row == 0 ? rubber : sole)
          : wall[row].$1 < .27
          ? rubber
          : sole,
    );
    // The ledge the upper stands on.
    _rings(
      2,
      (q, out, row) {
        final p = _foot(q, out, row == 0 ? .0012 : -.004);
        final z = _rim(_foot(q, out).y, out);
        return P(p.x, p.y, z - row * .0012);
      },
      (p, q, out, row) =>
          (ShoeSheet.wall.x + round(q, out), ShoeSheet.wall.y - .0335),
      (q, row) => sole,
    );
    // The tread, hollow under the arch.
    final rows = const [2, 4, 7][fine];
    _rings(
      rows,
      (q, out, row) {
        // From the middle out to the edge, as all rows run.
        final u = 1 - row / (rows - 1);
        final p = _foot(q, out, wall.first.$2 + (shape == 'Pivot' ? .001 : 0));
        final y = p.y * (1 - .02 * u) + .0012 * u;
        final arch = exp(-pow((y - .030) / .026, 2)) * _ease(0, .5, u);
        final mid = _bend(p.y);
        return P(mid + (p.x - mid) * (1 - u), y, _under(p.y) + .0045 * arch);
      },
      (p, q, out, row) => (ShoeSheet.tread.x + p.y, ShoeSheet.tread.y - p.x),
      (q, row) => rubber,
    );
  }

  /// Where a point of the upper lies on its print, near true to size: a
  /// wall as seen from the side, the toe box folded out from its edge, and
  /// the back of the heel rolled out behind it.
  static (double, double) lay(P p, bool out) {
    final back = _ease(-.018, -.056, p.y);
    final side = p.y > .07 ? .054 : .038 + .016 * _ease(-.01, .07, p.y);
    // The inside is slimmer. Drawn out to the outside's width, one print
    // fits both.
    final slim = out ? 1 : 1 + .10 * _ease(-.03, .03, p.y);
    final x = (out ? slim : -slim) * (p.x - _bend(p.y));
    return (
      p.y - .62 * max(0, .037 - x) * back,
      max(0, p.z - .020) + (side - x) * (1 - back),
    );
  }

  (double, double) _place(P p, bool out) {
    final (x, y) = lay(p, out);
    return (
      ShoeSheet.upper.x + x,
      ShoeSheet.upper.y - y + (out ? 0 : ShoeSheet.apart),
    );
  }

  void _upper() {
    final rows = const [4, 11, 22][fine];
    _rings(
      rows,
      (q, out, row) => _skin(q, out, row / (rows - 1)),
      (p, q, out, row) => _place(p, out),
      (q, row) => q > .8 || q < .12 ? trim : canvas,
      lift: _worn,
      half: true,
    );
    // Over the edge, padded round the ankle, and down inside.
    final roll = const [2, 5, 9][fine];
    P edge(double q, bool out, double turn) {
      final t = _top(q, out);
      final a = _top(max(0, q - .01), out), b = _top(min(1, q + .01), out);
      final along = b - a;
      final outward = q <= 0
          ? const P(0, 1)
          : q >= 1
          ? const P(0, -1)
          : (P(-along.y, along.x) * (out ? 1 : -1)).unit;
      final r = .0012 + .0044 * _ease(.44, .62, q);
      return t +
          outward * (r * (cos(turn) - 1)) +
          P(0, 0, r * sin(turn) * 1.25);
    }

    _rings(
      roll,
      (q, out, row) => edge(q, out, pi * row / (roll - 1)),
      (p, q, out, row) => row < roll * .62
          ? _place(_top(q, out), out)
          : _spot(ShoeSheet.lining),
      (q, row) => row < roll * .62 ? trim : dark,
      lift: _worn,
    );
    _rings(
      fine == 0 ? 3 : 5,
      (q, out, row) {
        final p = edge(q, out, pi);
        final last = fine == 0 ? 2 : 4;
        if (row == last) return P(_bend(p.y) * .8, p.y, .042);
        final u = row / (last - 1);
        return P(p.x * (1 - .04 * u), p.y, p.z + (.041 - p.z) * u);
      },
      (p, q, out, row) => _spot(ShoeSheet.lining),
      (q, row) => dark,
    );
  }

  // ── Tongue and laces ──────────────────────────────────────────────────
  static P _along(List<P> at, double t) {
    final s = t * (at.length - 1), k = min(s.floor(), at.length - 2);
    final u = s - k, u2 = u * u, u3 = u2 * u;
    P way(int i) => i == 0
        ? at[1] - at[0]
        : i == at.length - 1
        ? at[i] - at[i - 1]
        : (at[i + 1] - at[i - 1]) * .5;
    return at[k] * (2 * u3 - 3 * u2 + 1) +
        way(k) * (u3 - 2 * u2 + u) +
        at[k + 1] * (3 * u2 - 2 * u3) +
        way(k + 1) * (u3 - u2);
  }

  static const _tongueLine = [
    P(0, .100, .050), P(0, .074, .0632), P(0, .050, .0755), //
    P(0, .032, .0885), P(0, .0225, .1030), P(0, .0185, .1160),
  ];

  /// On a foot the shin pushes it forward.
  static const _pushedLine = [
    P(0, .100, .050), P(0, .074, .0632), P(0, .056, .0765), //
    P(0, .046, .0880), P(0, .042, .0985), P(0, .042, .1080),
  ];

  void _tongue() {
    final line = fine == 2 ? _tongueLine : _pushedLine;
    final rows = const [4, 12, 24][fine], count = const [6, 16, 28][fine];
    final start = _p.length ~/ 3;
    var long = 0.0;
    var before = _along(line, 0);
    for (int j = 0; j < rows; j++) {
      final t = j / (rows - 1);
      final at = _along(line, t);
      long += (at - before).length;
      before = at;
      final way =
          (_along(line, min(1, t + .02)) - _along(line, max(0, t - .02))).unit;
      final face = way.cross(const P(1, 0)).unit;
      final front = face.y < 0 ? face * -1 : face;
      // Round at its free end.
      final end = sqrt(max(0, 1 - pow(max(0, (t - .86) / .14), 2)));
      final wide = (.013 + .0135 * _ease(0, .55, t)) * (.62 + .38 * end);
      final thick = (.0016 + .0026 * _ease(.35, .8, t)) * (.25 + .75 * end);
      for (int i = 0; i <= count; i++) {
        final a = -2 * pi * i / count;
        final x = cos(a), n = sin(a);
        final p =
            at +
            P(x * wide + _bend(at.y) * .8, 0) +
            front * (thick * n - .0085 * x * x * (1 - .35 * t));
        _p.addAll([p.x, p.y, p.z]);
        if (n >= -.02) {
          _t.addAll([ShoeSheet.tongue.x + x * wide, ShoeSheet.tongue.y - long]);
        } else {
          _t.addAll([ShoeSheet.lining.x, ShoeSheet.lining.y]);
        }
        _c.add(n >= -.02 ? canvas : dark);
      }
    }
    _weave(start, count + 1, rows);
    lifts.add((start: start, end: _p.length ~/ 3, by: _worn * 2.6));
  }

  /// A flat cord along [at], its face toward [up].
  void _cord(List<P> at, P Function(double t) up, double wide, double thick) {
    final start = _p.length ~/ 3;
    final rows = (at.length - 1) * (fine == 2 ? 6 : 3) + 1;
    final count = fine == 2 ? 10 : 6;
    for (int j = 0; j < rows; j++) {
      final t = j / (rows - 1), p = _along(at, t);
      final way =
          (_along(at, min(1, t + .02)) - _along(at, max(0, t - .02))).unit;
      final across = way.cross(up(t)).unit, face = across.cross(way);
      for (int i = 0; i <= count; i++) {
        final a = 2 * pi * i / count;
        final v = p + across * (cos(a) * wide) + face * (sin(a) * thick);
        _p.addAll([v.x, v.y, v.z]);
        _t.addAll([
          ShoeSheet.lace.x + cos(a) * .006,
          ShoeSheet.lace.y + (t - .5) * .024,
        ]);
        _c.add(canvas);
      }
    }
    _weave(start, count + 1, rows);
    lifts.add((start: start, end: _p.length ~/ 3, by: _worn * 2.6 + .004));
  }

  /// The station of eyelet [k] of [eyelets], from the toe up.
  static const eyelets = 6;
  static double eyelet(int k) => .205 + .052 * k;

  /// Just outside the edge of the opening, where an eyelet sits.
  P _hole(int k, bool out) {
    final q = eyelet(k);
    return _skin(q, out, .90) + const P(0, .0002, .0012);
  }

  void _laces() {
    const front = P(0, .55, .83);
    final wide = fine == 2 ? .0026 : .0028, thick = .0010;
    void across(P a, P b, double over) {
      final m = a.mix(b, .5) + front * (.0030 + over);
      _cord(
        [
          a - front * .0012, a.mix(m, .5) + front * .0016, m, //
          b.mix(m, .5) + front * .0016, b - front * .0012,
        ],
        (_) => front,
        wide,
        thick,
      );
    }

    across(_hole(0, true), _hole(0, false), 0);
    for (int k = 0; k < eyelets - 1; k++) {
      final flip = k.isEven;
      across(_hole(k, flip), _hole(k + 1, !flip), 0);
      across(_hole(k, !flip), _hole(k + 1, flip), .0016);
    }
    // The bow, over the top crossing.
    final a = _hole(eyelets - 1, true), b = _hole(eyelets - 1, false);
    final knot = a.mix(b, .5) + front * .0065;
    across(a, b, .001);
    for (final s in [1.0, -1.0]) {
      P at(double x, double y, double z) => knot + P(s * x, y, z);
      _cord(
        [
          knot, at(.012, .004, .007), at(.027, .012, .004), //
          at(.034, .021, -.007), at(.026, .024, -.013), at(.012, .013, -.005),
          knot,
        ],
        (t) => P(-s * .35 * sin(t * 2 * pi), .55, .83).unit,
        wide * .9,
        thick,
      );
      _cord(
        [
          knot, at(.007, .011, -.002), at(.014, .025, -.0125), //
          at(.017, .036, -.0225),
        ],
        (_) => front,
        wide * .9,
        thick,
      );
    }
    _cord(
      [
        knot + const P(-.0045, 0, 0), knot + front * .0016, //
        knot + const P(.0045, 0, 0),
      ],
      (_) => front,
      .0042,
      .0030,
    );
  }
}
