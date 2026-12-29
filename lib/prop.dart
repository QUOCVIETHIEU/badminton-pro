part of 'main.dart';

/// A place [right] of the middle as the eye in front sees it, [front] toward
/// the eye and [up].
P _at(double right, double front, double up) => P(-right, front, up);

double _ease3(double a, double b, double x) {
  final u = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return u * u * (3 - 2 * u);
}

double _pow(double x, double by) => (x < 0 ? -1 : 1) * pow(x.abs(), by) + .0;

/// Quarter turns of ovals in steps of even length, by their squareness and
/// how much wider than deep they are, so a print lies evenly on them.
final _quarters = <(double, double), List<Offset>>{};

List<Offset> _quarter(double n, double flat) => _quarters[(n, flat)] ??= () {
  const fine = 4000, steps = 256;
  Offset at(int k) {
    // Finer at both ends, where a square one moves fastest.
    final t = k / fine;
    final a = (t < .5 ? 4 * t * t * t : 1 - 4 * pow(1 - t, 3)) * pi / 2;
    return Offset(_pow(sin(a), 2 / n), _pow(cos(a), 2 / n));
  }

  final long = <double>[0];
  var last = at(0);
  for (var k = 1; k <= fine; k++) {
    final q = at(k), d = q - last;
    long.add(long.last + Offset(d.dx * flat, d.dy).distance);
    last = q;
  }
  var k = 0;
  return [
    for (var s = 0; s <= steps; s++)
      () {
        while (k < fine && long[k] < long.last * s / steps) {
          k++;
        }
        return at(k);
      }(),
  ];
}();

/// A point on an oval that grows square as [n] goes up: [u] runs once round
/// from the back by the left, so that .5 is the middle of the front. A square
/// one is about [flat] times as wide as deep.
(double, double) _round(
  double u,
  double wide,
  double deep, [
  double n = 2,
  double flat = 1,
]) {
  if (n == 2) {
    final a = (u - .5) * 2 * pi;
    return (sin(a) * wide, cos(a) * deep);
  }
  // Once from the front: 0 front, 1 a side, 2 the back.
  var s = ((u - .5) * 4) % 4;
  if (s > 2) s -= 4;
  final far = s.abs(), back = far > 1;
  final q = (back ? 2 - far : far) * 256, list = _quarter(n, flat);
  final k = min(q.floor(), 255), p = Offset.lerp(list[k], list[k + 1], q - k)!;
  return (p.dx * wide * s.sign, p.dy * deep * (back ? -1 : 1));
}

/// Smooth through [at], [t] of the way along.
P _through(List<P> at, double t) {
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

/// Straight lines through (x, y) pairs with rising x.
double _table(List<(double, double)> at, double x) {
  var k = 0;
  while (k < at.length - 2 && x > at[k + 1].$1) {
    k++;
  }
  final a = at[k], b = at[k + 1];
  final u = ((x - a.$1) / (b.$1 - a.$1)).clamp(0.0, 1.0);
  return a.$2 + (b.$2 - a.$2) * u * u * (3 - 2 * u);
}

typedef _Skin = P Function(double u, double v);

/// An accessory in the making: sheets of points, each with its place on the
/// one print of the whole thing. [u] runs to the right and [v] down, on the
/// form as on the print. Small things are built large, about a third of a
/// metre, which keeps them clean when their faces are sorted.
class _Prop {
  final body = Body(true, detail: true);
  final _on = <double>[];

  /// Moves what is built from here on.
  P Function(P p) place = (p) => p;

  /// Lays a sheet of [cols] by [rows] faces. It faces away from its [core],
  /// or toward it when seen from [inside]. A [round] one closes on itself.
  void sheet(
    int cols,
    int rows,
    _Skin f,
    Rect on, {
    required P Function(double v) core,
    bool round = false,
    bool inside = false,
    Offset Function(double u, double v)? uv,
    double lift = 0,
  }) {
    final b = body, start = b.points.length, wide = cols + 1;
    for (var j = 0; j <= rows; j++) {
      for (var i = 0; i <= cols; i++) {
        final u = i / cols, v = j / rows;
        b.points.add(place(f(u, v)));
        b.colors.add(0xffffff);
        final at = uv?.call(u, v) ?? Offset(u, v);
        _on
          ..add(on.left + on.width * at.dx)
          ..add(on.top + on.height * at.dy);
      }
    }
    final sum = List.filled(wide * (rows + 1), const P(0, 0));
    final faces = <Face>[];
    var way = 0.0;
    for (var j = 0; j < rows; j++) {
      final heart = place(core((j + .5) / rows));
      for (var i = 0; i < cols; i++) {
        final a = j * wide + i, r = a + 1, d = a + wide, e = d + 1;
        for (final (x, y, z) in [(a, r, d), (r, e, d)]) {
          final o = b.points[start + x];
          final n = (b.points[start + y] - o).cross(b.points[start + z] - o);
          faces.add((x, y, z));
          sum[x] += n;
          sum[y] += n;
          sum[z] += n;
          way += n.dot(o - heart);
        }
      }
    }
    if (round) {
      for (var j = 0; j <= rows; j++) {
        final a = j * wide, z = a + cols;
        sum[a] = sum[z] = sum[a] + sum[z];
      }
    }
    final turn = (way < 0) != inside;
    for (final n in sum) {
      b.normals.add(n.unit * (turn ? -1 : 1));
    }
    for (final (x, y, z) in faces) {
      b.faces.add(
        turn
            ? (start + x, start + z, start + y)
            : (start + x, start + y, start + z),
      );
    }
    if (lift != 0) {
      b.lifts.add((start: start, end: b.points.length, by: lift));
    }
  }

  /// A band or a sleeve with some [thick]ness, open at both ends: [f] is its
  /// outside, round about [core].
  void shell(
    int cols,
    int rows,
    _Skin f,
    double thick,
    Rect on, {
    required P Function(double v) core,
    required Rect lining,
    Offset Function(double u, double v)? uv,
  }) {
    P inner(double u, double v) {
      final p = f(u, v), o = core(v), way = p - o;
      return o + way * (1 - thick / way.length);
    }

    sheet(cols, rows, f, on, core: core, round: true, uv: uv);
    sheet(cols, rows, inner, lining, core: core, round: true, inside: true);
    for (final end in [0.0, 1.0]) {
      final beyond = (core(end) - core(end == 0 ? .04 : .96)).unit;
      final mouth = core(end);
      P lip(double u, double v) {
        final a = f(u, end), b = inner(u, end);
        return a.mix(b, .5 - .5 * cos(pi * v)) +
            beyond * (sin(pi * v) * thick * .5);
      }

      // It faces out of the mouth, not away from the middle.
      sheet(
        cols,
        6,
        lip,
        on,
        core: (_) => mouth - beyond * .5,
        round: true,
        uv: (u, v) {
          final at = uv?.call(u, end) ?? Offset(u, end);
          return at;
        },
      );
    }
  }

  static P _out(_Skin f, double u, double v, P core) {
    const h = .004;
    final n = (f(u + h, v) - f(u - h, v)).cross(f(u, v + h) - f(u, v - h)).unit;
    return n.dot(f(u, v) - core) < 0 ? n * -1 : n;
  }

  /// A strip laid on [f] along [path], [across] wide in its own measures and
  /// [high] at its middle: straps, zips, plates and pads.
  void strip(
    int cols,
    int rows,
    _Skin f,
    (double, double) Function(double t) path,
    (double, double) across,
    double high,
    Rect on, {
    required P Function(double v) core,
    bool round = false,
    double square = 6,
    bool ends = false,
    double lift = .003,
  }) => sheet(
    cols,
    rows,
    (t, s) {
      final (u, v) = path(t);
      final x = 2 * s - 1, y = 2 * t - 1;
      final a = u + across.$1 * x, b = v + across.$2 * x;
      var h = pow(1 - pow(x.abs(), square), .5) + .0;
      if (ends) h *= pow(1 - pow(y.abs(), square * 2), .5);
      return f(a, b) + _out(f, a, b, core(b)) * (high * h - .0012);
    },
    on,
    core: (s) => core(path(.5).$2),
    round: round,
    lift: lift,
  );

  /// A cord or a flat strap through [at], [wide] and [thick] (half each).
  void cord(
    List<P> at,
    double wide,
    double thick,
    Rect on, {
    P up = Body.up,
    int cols = 14,
    int rows = 40,
    double n = 2,
  }) {
    P way(double t) =>
        (_through(at, min(1, t + .01)) - _through(at, max(0, t - .01))).unit;
    // Faces are judged piece by piece, for it may come round to itself.
    const parts = 4;
    for (var k = 0; k < parts; k++) {
      double on1(double v) => (k + v) / parts;
      sheet(
        cols,
        rows ~/ parts,
        (u, v) {
          final t = on1(v), w = way(t), side = w.cross(up).unit;
          final top = side.cross(w);
          final (x, y) = _round(u, wide, thick, n, n == 2 ? 1 : 3);
          return _through(at, t) + side * x + top * y;
        },
        on,
        core: (v) => _through(at, on1(v)),
        round: true,
        uv: (u, v) => Offset(u, on1(v)),
      );
    }
  }

  /// Turned on a lathe round the upright through [middle]: (radius, height)
  /// from the top down.
  void lathe(
    List<(double, double)> cut,
    Rect on, {
    int cols = 72,
    P middle = const P(0, 0),
  }) {
    final long = <double>[0];
    for (var k = 1; k < cut.length; k++) {
      final (a, b) = (cut[k - 1], cut[k]);
      long.add(long.last + sqrt(pow(a.$1 - b.$1, 2) + pow(a.$2 - b.$2, 2)));
    }
    sheet(
      cols,
      cut.length - 1,
      (u, v) {
        final (r, z) = cut[(v * (cut.length - 1)).round()];
        final (x, y) = _round(u, r, r);
        return middle + _at(x, y, z);
      },
      on,
      core: (v) {
        final k = min((v * (cut.length - 1)).floor(), cut.length - 2);
        final (a, b) = (cut[k], cut[k + 1]);
        // Below what looks up, above what looks down.
        final flat = (a.$1 - b.$1).abs() > (a.$2 - b.$2).abs() * 1.5;
        return middle + _at(0, 0, a.$2 + (flat ? (a.$1 < b.$1 ? -.3 : .3) : 0));
      },
      round: true,
      uv: (u, v) => Offset(u, long[(v * (cut.length - 1)).round()] / long.last),
    );
  }

  /// One shoe of a pair, its ankle over [at] on the floor and its toe [ahead],
  /// at [size] of its own. Its print fills the square [on].
  void shoe(ShoeLast last, bool right, P at, P ahead, double size, Rect on) {
    final b = body, start = b.points.length, side = right ? 1.0 : -1.0;
    final outer = ahead.cross(Body.up) * side;
    P turn(List<double> v, int k) =>
        outer * v[k] + ahead * v[k + 1] + Body.up * v[k + 2];
    final uv = right ? last.right : last.left;
    for (var k = 0, i = 0; k < last.points.length; k += 3, i += 2) {
      b.points.add(at + turn(last.points, k) * size);
      b.normals.add(turn(last.normals, k));
      b.colors.add(0xffffff);
      _on
        ..add(on.left + on.width * uv[i] / ShoeSheet.side)
        ..add(on.top + on.height * uv[i + 1] / ShoeSheet.side);
    }
    for (var k = 0; k < last.faces.length; k += 3) {
      final x = start + last.faces[k];
      final y = start + last.faces[k + 1], z = start + last.faces[k + 2];
      b.faces.add(right ? (x, y, z) : (x, z, y));
    }
    for (final (start: first, :end, :by) in last.lifts) {
      b.lifts.add((start: start + first, end: start + end, by: by));
    }
  }

  Body done() {
    body.cloth.add((start: 0, at: Float32List.fromList(_on), shoe: false));
    return body;
  }
}

/// The accessories and the drinks, one design to each kind.
enum _Kind {
  grip('Overgrip', 'Tacky PU', 'Dry palm', .62, .22, 0),
  wristband(
    'Wristbands',
    'Terry cotton',
    'Sweat stop',
    .16,
    .42,
    0,
    'Wristband',
  ),
  headband('Headband', 'Cool mesh', 'Clear eyes', .42, .30, 0, 'Headband'),
  towel('Towel', 'Pima cotton', 'Quick dry', .50, .42, 0),
  flask('Flask', 'Vacuum steel', 'Cold 24 h', .35, .14, -.12),
  sleeves(
    'Arm sleeves',
    'Compression knit',
    'Muscle hold',
    .35,
    .12,
    .10,
    'Sleeve',
  ),
  ankle('Ankle brace', 'Cross straps', 'No rolling', .95, .22, 0, 'Ankle'),
  knee('Knee brace', 'Gel ring', 'Joint support', .45, .14, 0, 'Knee'),
  shoeBag('Shoe bag', 'Coated twill', 'Air vents', .42, .50, 0),
  smartBand(
    'Smart band',
    'Ceramic case',
    'Heart rate',
    .72,
    .20,
    .10,
    'Smartband',
  ),
  racketBag('Backpack', 'Carbon twill', 'Holds 4', .60, .30, -.10),
  tourBag('Tour bag', 'Pearl leather', 'Holds 6', .62, .26, -.36),
  chalk('Hand chalk', 'Magnesium powder', 'No slipping', -.12, .52, 0),
  // The drinks: what they come in, and their taste.
  can('Slim can', 'Lime and lemon', '', .18, .34, -.12),
  squeeze('Squeeze bottle', 'Fresh mint', '', .18, .14, -.12),
  pouch('Drink pouch', 'Wild berries', '', .32, .10, -.10),
  shot('Energy shot', 'Hot ginger', '', .16, .20, -.10),
  alloy('Aluminium bottle', 'Ice and blue citrus', '', .16, .12, -.14),
  twist('Twist bottle', 'Chilli and orange', '', .20, .14, -.12);

  const _Kind(
    this.label,
    this.made,
    this.does,
    this.turn,
    this.tilt,
    this.roll, [
    this.slot,
  ]);

  /// What it is, what it is made of and what it is good for.
  final String label, made, does;

  /// How it stands on its card.
  final double turn, tilt, roll;

  /// Where it goes on the player's body, if anywhere.
  final String? slot;

  /// What it is for in the game, said plainly: looks, never numbers.
  String get use =>
      slot == null ? 'For your collection' : 'Shows on your player';

  static _Kind of(String shape) => values.byName(shape);

  /// Whether one drinks it.
  bool get drink => index >= can.index;

  /// Whether it has a lid to try.
  bool get opens => this == racketBag || this == shoeBag;

  static final _made = <_Kind, Body>{};
  static final _reaches = <_Kind, ({P heart, double wide, double high})>{};
  Body get body => _made[this] ??= opens ? _Flap(this).body : _build();

  /// Its middle, how far it reaches from the upright there, and half its
  /// height.
  ({P heart, double wide, double high}) get reach => _reaches[this] ??= () {
    var low = body.points.first, top = low;
    for (final p in body.points) {
      low = P(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z));
      top = P(max(top.x, p.x), max(top.y, p.y), max(top.z, p.z));
    }
    final heart = low.mix(top, .5);
    var wide = 0.0;
    for (final p in body.points) {
      wide = max(wide, (p - heart).flat.length);
    }
    return (heart: heart, wide: wide, high: (top.z - low.z) / 2);
  }();

  Body _build() {
    final p = _Prop();
    switch (this) {
      case grip:
        _grip(p);
      case wristband:
        _wristbands(p);
      case headband:
        _headband(p);
      case towel:
        _towel(p);
      case flask:
        _flask(p);
      case sleeves:
        _sleeves(p);
      case ankle:
        _ankle(p);
      case knee:
        _knee(p);
      case shoeBag:
        _shoeBag(p);
      case smartBand:
        _smartBand(p);
      case racketBag:
        _racketBag(p);
      case tourBag:
        _tourBag(p);
      case chalk:
        _chalk(p);
      default:
        _Pack.build(p, this);
    }
    return p.done();
  }

  // ── A roll of tape on its spool, its end let go ───────────────────────
  static void _grip(_Prop p) {
    const r = .15, deep = .075;
    P rim(double u, double f, double r) {
      final a = (u - .5) * 2 * pi;
      return _at(sin(a) * r, f, cos(a) * r);
    }

    p.sheet(
      96,
      14,
      (u, v) {
        final f = -deep * (1 - 2 * v);
        return rim(u, f, r - .008 * pow((2 * v - 1).abs(), 7));
      },
      _GripSheet.tape,
      core: (v) => _at(0, -deep * (1 - 2 * v), 0),
      round: true,
    );
    for (final s in [1.0, -1.0]) {
      p
        ..sheet(
          96,
          10,
          (u, v) => rim(u, s * (deep + .004 * sin(pi * v)), .058 + .084 * v),
          _GripSheet.face,
          core: (_) => _at(0, 0, 0),
          round: true,
          uv: (u, v) {
            final a = (u - .5) * 2 * pi, r = .5 * (.058 + .084 * v) / .142;
            return Offset(.5 + r * sin(a) * s, .5 - r * cos(a));
          },
        )
        // The spool: a turned rim and a cap with the mark.
        ..sheet(
          72,
          10,
          (u, v) => rim(
            u,
            s * (deep + .009 * sin(pi * min(1, v * 1.15)) - .004),
            .044 + .017 * v,
          ),
          _GripSheet.rim,
          core: (_) => _at(0, 0, 0),
          round: true,
        )
        ..sheet(
          48,
          6,
          (u, v) => rim(u, s * (deep + .001), .0005 + .0438 * v),
          _GripSheet.cap,
          core: (_) => _at(0, 0, 0),
          round: true,
          uv: (u, v) {
            final a = (u - .5) * 2 * pi;
            return Offset(.5 + .5 * v * sin(a) * s, .5 - .5 * v * cos(a));
          },
        );
    }
    // The loose end runs off along the floor and curls up.
    P tail(double t, double f, double by) {
      final x = t * .36;
      final bend = max(0.0, x - .20) / .075;
      final px = x <= .20 ? x : .20 + .075 * sin(bend);
      final pz = x <= .20 ? 0.0 : .075 * (1 - cos(bend));
      final nx = x <= .20 ? 0.0 : -sin(bend), nz = x <= .20 ? 1.0 : cos(bend);
      return _at(px + nx * by, f, -r + .001 + pz + nz * by);
    }

    for (final (by, under) in [(.0065, false), (.0, true)]) {
      p.sheet(
        56,
        10,
        (u, v) => tail(u, -deep * (1 - 2 * v), by),
        _GripSheet.tail,
        core: (_) => _at(.16, 0, under ? .6 : -.8),
      );
    }
    for (final s in [1.0, -1.0]) {
      p.sheet(
        56,
        1,
        (u, v) => tail(u, s * deep, .0065 * (1 - v)),
        _GripSheet.edge,
        core: (_) => _at(.16, 0, -r),
      );
    }
    p.sheet(
      10,
      1,
      (u, v) => tail(1, deep * (1 - 2 * u), .0065 * (1 - v)),
      _GripSheet.edge,
      core: (_) => _at(0, 0, 0),
    );
  }

  // ── Two bands, one on its edge ────────────────────────────────────────
  static void _wristbands(_Prop p) {
    void band() => p.shell(
      96,
      30,
      (u, v) {
        final (x, y) = _round(u, 1, 1);
        // Thick loops of cotton, drawn in a little at both hems.
        final r = .098 + .008 * pow(sin(pi * v), .6) - .0025 * _hem(v);
        return _at(x * r, y * r, .085 * (1 - 2 * v));
      },
      .020,
      _BandSheet.outer,
      core: (v) => _at(0, 0, .085 * (1 - 2 * v)),
      lining: _BandSheet.lining,
    );

    p.place = (q) => q.yaw(-.10) + _at(-.085, -.045, .012);
    band();
    // The other lies back against it, open to the eye.
    p.place = (q) {
      const a = .66;
      final t = P(
        q.x,
        q.y * cos(a) + q.z * sin(a),
        -q.y * sin(a) + q.z * cos(a),
      );
      return t.yaw(-.34) + _at(.108, .085, .008);
    };
    band();
    p.place = (q) => q;
  }

  static double _hem(double v) =>
      exp(-pow((v - .085) / .016, 2)) + exp(-pow((v - .915) / .016, 2));

  // ── Headband ──────────────────────────────────────────────────────────
  static void _headband(_Prop p) {
    double front(double u) => .5 + .5 * cos((u - .5) * 2 * pi);
    p.shell(
      120,
      18,
      (u, v) {
        final (x, y) = _round(u, .150, .178, 2.2);
        final f = front(u), high = .021 + .023 * f * f;
        // It leans in toward the crown and swells over the brow.
        final lean = 1 - .055 * (1 - 2 * v).abs() * (v < .5 ? 1 : .25);
        return _at(
          x * lean,
          y * lean,
          high * (1 - 2 * v) +
              .012 * (1 - f) +
              .012 * f * f * (v < .5 ? 1 : 0) * (1 - 2 * v),
        );
      },
      .011,
      _HeadSheet.outer,
      core: (v) => _at(0, 0, .03 * (1 - 2 * v)),
      lining: _HeadSheet.lining,
    );
  }

  // ── A folded towel, another one rolled on it ──────────────────────────
  static void _towel(_Prop p) {
    const w = .215, d = .15, h = .050;
    // Along the cloth to the right, and round it from the back.
    p.sheet(
      72,
      40,
      (u, v) {
        final (y, z) = _round(v, d, h, 3.6, 3);
        final sag = .004 * sin(u * 9 + 1) * _ease3(0, h, z);
        return _at(w * (2 * u - 1), y, z + sag);
      },
      _TowelSheet.fold,
      core: (_) => _at(0, 0, 0),
    );
    for (final s in [1.0, -1.0]) {
      p.sheet(
        40,
        6,
        (u, v) {
          final (y, z) = _round(u, d, h, 3.6, 3);
          return _at(s * (w + .010 * (1 - v * v)), y * v, z * v);
        },
        _TowelSheet.layers,
        core: (_) => _at(0, 0, 0),
        round: true,
        uv: (u, v) {
          final (y, z) = _round(u, .5, .5, 3.6, 3);
          return Offset(.5 + y * v, .5 - z * v);
        },
      );
    }
    const r = .066, long = .150;
    final up = _at(0, -.012, h + r - .006);
    p.place = (q) => q.yaw(-.10) + up;
    P round(double u, double v) {
      final a = (v - .5) * 2 * pi;
      // The free edge of the cloth ends in a small step.
      final step = .007 * _ease3(.62, .60, v) - .003;
      return _at(long * (2 * u - 1), sin(a) * (r + step), cos(a) * (r + step));
    }

    p.sheet(60, 64, round, _TowelSheet.roll, core: (_) => _at(0, 0, 0));
    for (final s in [1.0, -1.0]) {
      p.sheet(
        64,
        10,
        (u, v) {
          final q = round(.5, u);
          return _at(s * (long + .012 * (1 - pow(v, 3))), q.y * v, q.z * v);
        },
        _TowelSheet.spiral,
        core: (_) => _at(0, 0, 0),
        round: true,
        uv: (u, v) {
          final a = u * 2 * pi;
          return Offset(.5 + .5 * v * sin(a), .5 - .5 * v * cos(a));
        },
      );
    }
    // A strap holds it, closed by a metal plate.
    p
      ..sheet(
        10,
        64,
        (u, v) {
          final a = (v - .5) * 2 * pi, x = 2 * u - 1;
          final k = r + .0095 - .006 * pow(x.abs(), 6);
          return _at(.030 * x, sin(a) * -k, cos(a) * k);
        },
        _TowelSheet.strap,
        core: (_) => _at(0, 0, 0),
        lift: .004,
      )
      ..sheet(
        16,
        16,
        (u, v) {
          final x = 2 * u - 1, y = 2 * v - 1;
          final a = pi * .22 - y * .46;
          final k =
              r +
              .0075 +
              .0075 *
                  pow(1 - pow(x.abs(), 10), .5) *
                  pow(1 - pow(y.abs(), 10), .5);
          return _at(.036 * x, cos(a) * k, sin(a) * k);
        },
        _TowelSheet.plate,
        core: (_) => _at(0, 0, 0),
        lift: .009,
      );
    p.place = (q) => q;
  }

  // ── Flask ─────────────────────────────────────────────────────────────
  static void _flask(_Prop p) {
    const h = .215, r = .062;
    p
      ..lathe(
        [
          for (var k = 0; k <= 8; k++)
            (
              .044 + (r - .044) * sin(pi / 2 * k / 8),
              .118 + .030 * cos(pi / 2 * k / 8),
            ),
          for (var k = 1; k <= 24; k++) (r, .118 - (.118 + h - .055) * k / 24),
        ],
        _FlaskSheet.body,
        cols: 96,
      )
      // The boot it stands on.
      ..lathe(
        [
          (r, -h + .062), (r + .0030, -h + .061), (r + .0036, -h + .056), //
          (r + .0036, -h + .030), (r + .0034, -h + .010), (r + .001, -h + .002),
          (r - .006, -h), (.0004, -h),
        ],
        _FlaskSheet.boot,
        cols: 96,
      )
      // Neck ring and cap.
      ..lathe([
        (.040, .163), (.0465, .162), (.0480, .159), (.0480, .150), //
        (.0465, .147), (.043, .146),
      ], _FlaskSheet.neck)
      ..sheet(
        90,
        18,
        (u, v) {
          final cut = const [
            (.0004, .206), (.020, .206), (.034, .2055), (.0405, .203), //
            (.0435, .198), (.0440, .192), (.0440, .180), (.0440, .168),
            (.0430, .163),
          ];
          final s = v * (cut.length - 1), k = min(s.floor(), cut.length - 2);
          final (a, b) = (cut[k], cut[k + 1]);
          final rr = a.$1 + (b.$1 - a.$1) * (s - k);
          final z = a.$2 + (b.$2 - a.$2) * (s - k);
          final grip = v > .5 ? .0010 * cos(u * 2 * pi * 30) : 0.0;
          final (x, y) = _round(u, rr + grip, rr + grip);
          return _at(x, y, z);
        },
        _FlaskSheet.cap,
        core: (_) => _at(0, 0, .175),
        round: true,
      )
      // The carrying loop, flat strap over the cap.
      ..cord(
        [
          _at(-.0455, 0, .172), _at(-.0480, 0, .200), _at(-.040, 0, .232), //
          _at(0, 0, .248), _at(.040, 0, .232), _at(.0480, 0, .200),
          _at(.0455, 0, .172),
        ],
        .0125,
        .0042,
        _FlaskSheet.loop,
        up: const P(0, 0, 1),
        n: 4,
        rows: 60,
      );
    for (final s in [1.0, -1.0]) {
      p.sheet(
        28,
        5,
        (u, v) {
          final a = u * 2 * pi, k = .0085 * v;
          return _at(
            s * (.0525 + .002 * (1 - pow(v, 6))),
            cos(a) * k,
            .176 + sin(a) * k,
          );
        },
        _FlaskSheet.neck,
        core: (_) => _at(0, 0, .176),
        round: true,
        lift: .004,
      );
    }
  }

  // ── Compression sleeves ───────────────────────────────────────────────
  static void _sleeves(_Prop p) {
    void sleeve() {
      P core(double v) => _at(
        .030 * sin(pi * v) - .012,
        .038 * pow(2 * v - 1, 2) - .02,
        .225 * (1 - 2 * v),
      );
      p.shell(
        72,
        64,
        (u, v) {
          final r = _table(const [
            (0, .0700), (.05, .0705), (.22, .0665), (.46, .0560), //
            (.62, .0585), (.80, .0500), (1, .0425),
          ], v);
          // It creases on the inside of the elbow.
          final (x, y) = _round(u, r, r * .96);
          final crease =
              .0016 *
              sin(v * 150) *
              exp(-pow((v - .47) / .07, 2)) *
              max(0, y / r);
          final o = core(v);
          return o + _at(x, y * (1 + crease / r), 0);
        },
        .0040,
        _SleeveSheet.outer,
        core: core,
        lining: _SleeveSheet.lining,
      );
    }

    p.place = (q) => q.yaw(.5) + _at(-.078, -.06, .015);
    sleeve();
    p.place = (q) => q.yaw(.05) + _at(.066, .06, -.015);
    sleeve();
    p.place = (q) => q;
  }

  // ── Ankle brace ───────────────────────────────────────────────────────
  static void _ankle(_Prop p) {
    // From the calf down round the heel and out along the foot.
    final line = [
      _at(0, -.030, .190), _at(0, -.028, .110), _at(0, -.026, .035), //
      _at(0, -.004, -.050), _at(0, .070, -.092), _at(0, .150, -.112),
    ];
    P core(double v) => _through(line, v.clamp(0, 1));
    P f(double u, double v) {
      final t = v.clamp(0.0, 1.0);
      final way = (core(min(1, t + .02)) - core(max(0, t - .02))).unit;
      const side = P(-1, 0);
      var top = side.cross(way);
      if (top.dot(P(0, 1, .8)) < 0) top = top * -1;
      final w = _table(const [
        (0, .066), (.25, .056), (.45, .050), (.62, .050), (.80, .049), //
        (1, .052),
      ], t);
      final a = _table(const [
        (0, .068), (.25, .056), (.45, .052), (.62, .056), (.80, .050), //
        (1, .040),
      ], t);
      // The heel stands out behind.
      final b = _table(const [
        (0, .070), (.25, .058), (.45, .064), (.60, .078), (.74, .066), //
        (.86, .046), (1, .036),
      ], t);
      final (x, y) = _round(u, w, 1, 2.2);
      return core(t) + side * x + top * (y > 0 ? y * a : y * b);
    }

    p.shell(
      84,
      72,
      f,
      .0065,
      _AnkleSheet.outer,
      core: core,
      lining: _AnkleSheet.lining,
    );
    // Two straps cross over the instep, a third closes the top.
    for (final s in [1.0, -1.0]) {
      p.strip(
        72,
        8,
        f,
        (t) => (t, .525 + s * .088 * sin((t - .5) * 2 * pi)),
        (0, .044),
        s > 0 ? .0068 : .0088,
        _AnkleSheet.strap,
        core: core,
        round: true,
        lift: s > 0 ? .004 : .007,
      );
    }
    p
      ..strip(
        72,
        8,
        f,
        (t) => (t, .115),
        (0, .060),
        .0070,
        _AnkleSheet.cuff,
        core: core,
        round: true,
        lift: .005,
      )
      ..strip(
        14,
        12,
        f,
        (t) => (.27 + .14 * t, .115),
        (0, .050),
        .0115,
        _AnkleSheet.plate,
        core: core,
        ends: true,
        square: 8,
        lift: .010,
      );
  }

  // ── Knee brace ────────────────────────────────────────────────────────
  static void _knee(_Prop p) {
    P core(double v) =>
        _at(0, .016 * (1 - pow(2 * v - 1, 2)) - .01, .215 * (1 - 2 * v));
    P f(double u, double v) {
      final w = _table(const [
        (0, .096), (.20, .088), (.46, .076), (.62, .074), (.84, .080), //
        (1, .076),
      ], v);
      final (x, y) = _round(u, w, w * 1.03, 2.15);
      // The kneecap.
      final cap =
          .013 * exp(-pow((v - .46) / .17, 2)) * exp(-pow((u - .5) / .13, 2));
      return core(v) + _at(x, y + cap, 0);
    }

    p.shell(
      96,
      72,
      f,
      .0075,
      _KneeSheet.outer,
      core: core,
      lining: _KneeSheet.lining,
    );
    // A ring of gel round the kneecap, thicker below it.
    p.sheet(
      64,
      10,
      (t, s) {
        final a = (t - .5) * 2 * pi, x = 2 * s - 1;
        final k = 1 + x * .26;
        final u = .5 + sin(a) * .100 * k, v = .465 - cos(a) * .148 * k;
        final h =
            .0115 * pow(1 - pow(x.abs(), 2.6), .6) * (1.12 - .25 * cos(a));
        return f(u, v) + _Prop._out(f, u, v, core(v)) * (h - .001);
      },
      _KneeSheet.gel,
      core: (_) => core(.465) + _at(0, .03, 0),
      round: true,
      lift: .006,
    );
    for (final s in [-1.0, 1.0]) {
      // Sprung stays at both sides, and a strap above and below.
      p
        ..strip(
          48,
          8,
          f,
          (t) => (.5 + s * .245, .16 + .68 * t),
          (.030, 0),
          .0075,
          _KneeSheet.stay,
          core: core,
          ends: true,
          lift: .004,
        )
        ..strip(
          84,
          8,
          f,
          (t) => (t, s < 0 ? .125 : .865),
          (0, .058),
          .0085,
          _KneeSheet.strap,
          core: core,
          round: true,
          lift: .007,
        )
        ..strip(
          14,
          12,
          f,
          (t) => (.5 + s * -.115 - .055 + .11 * t, s < 0 ? .125 : .865),
          (0, .050),
          .0140,
          _KneeSheet.plate,
          core: core,
          ends: true,
          square: 8,
          lift: .012,
        );
    }
  }

  /// A soft box seen from all sides: how far out it is, and how high, from
  /// the middle of its top (0) to the middle of its bottom (1).
  static (double, double, double) _box(
    double v,
    double wide,
    double deep,
    double high,
    double soft,
  ) {
    final w = v < .5 ? v : 1 - v, s = v < .5 ? 1.0 : -1.0;
    if (w < .12) {
      final k = max(.004, w / .12);
      return ((wide - soft) * k, (deep - soft) * k, s * high);
    }
    if (w < .20) {
      final a = (w - .12) / .08 * pi / 2;
      return (
        wide - soft + soft * sin(a),
        deep - soft + soft * sin(a),
        s * (high - soft + soft * cos(a)),
      );
    }
    return (wide, deep, s * (high - soft) * (1 - (w - .20) / .30));
  }

  // ── Shoe bag ──────────────────────────────────────────────────────────
  // Shoes are of life size here, and so is the bag round them.

  /// Where the lid parts from the box, down the print.
  static const _cutAt = .285, _zipEnd = .385;

  /// The first point of the two sliders.
  static int _slider = 0;

  static P _bagCore(double v) =>
      _at(0, 0, _box(v, .2, .11, .135, .034).$3 * .55);

  /// The skin of the bag, [thin] metres in from its outside.
  static P _bag(double u, double v, [double thin = 0]) {
    final (w, d, z) = _box(v.clamp(0, 1), .200, .108, .135, .034);
    // In the flat top it shrinks toward the middle, never past it.
    final (x, y) = _round(
      u,
      w - thin * min(1, w / .166),
      d - thin * min(1, d / .074),
      3.8,
      1.85,
    );
    // Packed: its sides swell, the bottom stays flat.
    final belly = 1 + .055 * max(0, 1 - pow(z / .135, 2));
    return _at(
      x * belly,
      y * (belly + .05 * (belly - 1) / .055),
      z.clamp(thin - .135, .135 - thin),
    );
  }

  /// Two sliders that meet in front and run [apart] to where the zip ends.
  static void _sliders(_Prop p, double apart) {
    for (final s in [-1.0, 1.0]) {
      final u = .5 + s * (.0135 + (_zipEnd - .0135) * apart);
      p.strip(
        8,
        14,
        _bag,
        (t) => (u - .011 + .022 * t, .350),
        (0, .050),
        .0130,
        _BagSheet.puller,
        core: _bagCore,
        ends: true,
        lift: .012,
      );
    }
  }

  static void _shoeBag(_Prop p) {
    const cut = _cutAt;
    Rect part(Rect on, double from, double to) => Rect.fromLTRB(
      on.left,
      on.top + on.height * from,
      on.right,
      on.top + on.height * to,
    );
    // Cloth of some thickness between the outside and the lining, at the
    // mouth of the box or of the lid.
    void rim(double v, double way) => p.sheet(
      112,
      5,
      (u, s) => _bag(u, v, .0085 * s) + _at(0, 0, way * .0028 * sin(pi * s)),
      _BagSheet.binding,
      core: (_) => _at(0, 0, _bag(0, v).z - way * .3),
      round: true,
      lift: .002,
    );
    // Half of the zip on each side of the cut. It runs round to the hinge.
    void teeth(double v, double from, double to) => p.strip(
      112,
      6,
      _bag,
      (t) => (.5 - _zipEnd + 2 * _zipEnd * t, v),
      (0, .010),
      .0058,
      part(_BagSheet.zip, from, to),
      core: _bagCore,
      lift: .004,
    );

    // Quilting runs straight through, and on down the walls, [deep] below.
    Offset quilt(P p, [double deep = 0]) {
      final k = 1 + deep / max(.01, p.flat.length);
      return Offset(.5 - p.x * k / .56, .5 - p.y * k / .38);
    }

    // The box, its lining, and a cushion on a floor above the vents.
    const floor = .548;
    p
      ..sheet(
        112,
        54,
        (u, v) => _bag(u, cut + (1 - cut) * v),
        part(_BagSheet.body, cut, 1),
        core: (v) => _bagCore(cut + (1 - cut) * v),
        round: true,
      )
      ..sheet(
        112,
        22,
        (u, v) => _bag(u, cut + (floor - cut) * v, .0085),
        _BagSheet.lining,
        core: (v) => _bagCore(cut + (floor - cut) * v),
        round: true,
        inside: true,
      )
      ..sheet(
        72,
        16,
        (u, v) {
          final edge = _bag(u, floor, .0085);
          return P(
            edge.x * v,
            edge.y * v,
            edge.z + .008 * pow(1 - pow(v, 6), .5),
          );
        },
        _BagSheet.satin,
        core: (_) => _at(0, 0, -.3),
        round: true,
        uv: (u, v) => quilt(_bag(u, floor, .0085) * v),
      );
    rim(cut, 1);
    teeth(cut + .0102, .5, 1);
    _slider = p.body.points.length;
    _sliders(p, 1);
    // The pair lies heel to toe, as shoes are packed.
    final sole = _bag(0, floor).z + .007;
    for (final s in [1.0, -1.0]) {
      p.shoe(
        ShoeLast.of(_ShoeBagPair.shape, 1),
        s > 0,
        _at(s * -.056, s * .0465, sole),
        _at(s, s * .02, 0).unit,
        .94,
        _BagSheet.shoes,
      );
    }
    // The mark on a plate of metal.
    p.strip(
      18,
      14,
      _bag,
      (t) => (.415 + .17 * t, .53),
      (0, .085),
      .0085,
      _BagSheet.plate,
      core: _bagCore,
      ends: true,
      square: 9,
      lift: .008,
    );
    // The roll of cloth the lid turns on.
    final back = _bag(0, cut);
    p.cord(
      [
        for (final x in [-.105, -.035, .035, .105]) _at(x, back.y, back.z),
      ],
      .0058,
      .0058,
      _BagSheet.binding,
      up: const P(0, 0, 1),
    );

    final from = p.body.points.length;
    p
      ..sheet(
        112,
        30,
        (u, v) => _bag(u, cut * v),
        part(_BagSheet.body, 0, cut),
        core: (_) => _at(0, 0, .04),
        round: true,
      )
      ..sheet(
        112,
        24,
        (u, v) => _bag(u, cut * v, .0085),
        _BagSheet.satin,
        core: (_) => _at(0, 0, .04),
        round: true,
        inside: true,
        uv: (u, v) {
          final at = _bag(u, cut * v, .0085);
          return quilt(at, .1265 - at.z);
        },
      );
    rim(cut, -1);
    teeth(cut - .0102, 0, .5);
    // The handle, each end in a plate of metal with a bevelled edge.
    p.cord(
      [
        _at(-.118, 0, .128), _at(-.112, 0, .165), _at(-.070, 0, .196), //
        _at(0, 0, .204), _at(.070, 0, .196), _at(.112, 0, .165),
        _at(.118, 0, .128),
      ],
      .0175,
      .0060,
      _BagSheet.strap,
      up: const P(0, 0, 1),
      n: 4,
      rows: 60,
    );
    const bevel = [
      (0.0, .0070), (.45, .0070), (.84, .0070), (.92, .0062), //
      (.97, .0044), (1.0, .0022), (1.0, .0002),
    ];
    for (final s in [1.0, -1.0]) {
      p.sheet(
        48,
        bevel.length - 1,
        (u, v) {
          final (k, z) = bevel[(v * (bevel.length - 1)).round()];
          final (x, y) = _round(u, .0270 * k, .0255 * k, 4.5);
          return _at(s * .118 + x, y, .135 + z);
        },
        _BagSheet.anchor,
        core: (_) => _at(s * .118, 0, .1),
        round: true,
        uv: (u, v) {
          final k = bevel[(v * (bevel.length - 1)).round()].$1;
          final (x, y) = _round(u, .5 * k, .5 * k, 4.5);
          return Offset(.5 + x, .5 + y);
        },
        lift: .003,
      );
    }
    _lids[shoeBag] = (
      from: from,
      to: p.body.points.length,
      hinge: back,
      wide: 1.80,
    );
  }

  // ── Smart band ────────────────────────────────────────────────────────
  static void _smartBand(_Prop p) {
    // The loop lies in an upright plane; [u] runs round it from the clasp at
    // the back over the top, [v] across it.
    const high = .118, deep = .098;
    P loop(double u, double by) {
      final a = (u - .5) * 2 * pi;
      final k = 1 + by / .108;
      return _at(0, cos(a) * deep * k, -sin(a) * high * k);
    }

    double half(double u) => .030 + .012 * exp(-pow((u - .5) / .17, 2));
    for (final (by, under) in [(.0050, false), (-.0050, true)]) {
      p.sheet(
        14,
        96,
        (s, u) {
          final x = 2 * s - 1;
          final edge = .0048 * pow(x.abs(), 8) * (under ? 1 : -1);
          return loop(u, by + edge) + _at(x * half(u), 0, 0);
        },
        under ? _WatchSheet.lining : _WatchSheet.strap,
        core: (u) => _at(0, 0, 0),
        inside: under,
      );
    }
    for (final s in [1.0, -1.0]) {
      p.sheet(
        4,
        96,
        (w, u) {
          final a = pi * w;
          return loop(u, .0002 * cos(a)) +
              _at(s * (half(u) + .0016 * sin(a)), 0, 0);
        },
        _WatchSheet.strap,
        core: (_) => _at(0, 0, 0),
        uv: (w, u) => Offset(s > 0 ? 1 : 0, u),
      );
    }
    // The case, its glass bent with the wrist.
    double prof(double x, double n) => pow(1 - pow(x.abs(), n), 1 / n) + .0;
    P shell(
      double s,
      double u,
      double wide,
      double long,
      double from,
      double h,
    ) {
      final x = 2 * s - 1, y = 2 * u - 1;
      final lift = from + h * min(prof(x, 7), prof(y, 9));
      return loop(.5 + y * long, lift) + _at(x * wide, 0, 0);
    }

    p
      ..sheet(
        30,
        40,
        (s, u) => shell(s, u, .0485, .130, .002, .0155),
        _WatchSheet.shell,
        core: (_) => _at(0, 0, 0),
        lift: .008,
      )
      ..sheet(
        24,
        32,
        (s, u) => shell(s, u, .0425, .1165, .0160, .0036),
        _WatchSheet.glass,
        core: (_) => _at(0, 0, 0),
        lift: .014,
      );
    // Its back, where it is wider than the strap.
    p.sheet(
      12,
      24,
      (s, u) => shell(s, u, .0480, .129, .0022, 0),
      _WatchSheet.shell,
      core: (_) => _at(0, 0, 0),
      inside: true,
    );
    // Crown at the side.
    p.sheet(
      30,
      8,
      (u, v) {
        final a = u * 2 * pi, r = v < .3 ? .0088 * v / .3 : .0088;
        final x = v < .3 ? .0560 : .0560 - .012 * (v - .3) / .7;
        final o = loop(.455, .0095);
        return o + _at(x, cos(a) * r, sin(a) * r);
      },
      _WatchSheet.crown,
      core: (v) => loop(.455, .0095) + _at(.045, 0, 0),
      round: true,
      lift: .006,
    );
  }

  // ── Racket bag ────────────────────────────────────────────────────────
  // As tall as 60 cm at this size, so a racket stands in it head down with
  // only the end of its grip out of the mouth, and the lid closes over it.
  static void _racketBag(_Prop p) {
    const high = .315, soft = .050;
    double z(double v) => _box(v, .1, .1, high, soft).$3;
    P core(double v) => _at(0, 0, z(v) * .8);
    P f(double u, double v) {
      final t = v.clamp(0.0, 1.0);
      final h = z(t);
      // A little wider at the top, where the heads go.
      final w = _table(const [(-.315, .124), (-.10, .140), (.315, .136)], h);
      final d = _table(const [(-.315, .080), (.05, .098), (.315, .092)], h);
      final (a, b, _) = _box(t, w, d, high, soft);
      final (x, y) = _round(u, a, b, 4.2, 1.5);
      // Two compartments, parted by a seam down each side.
      final seam =
          .012 *
          (exp(-pow((u - .25) / .016, 2)) + exp(-pow((u - .75) / .016, 2))) *
          _ease3(.0, .2, min(t, 1 - t));
      return _at(x * (1 - seam / .15), y, h);
    }

    p.sheet(128, 96, f, _RacketBagSheet.body, core: core, round: true);
    // A pocket stands out in front, with the mark on it.
    p.strip(
      40,
      60,
      f,
      (t) => (.375 + .25 * t, .645),
      (0, .150),
      .026,
      _RacketBagSheet.pocket,
      core: core,
      ends: true,
      square: 7,
      lift: .010,
    );
    // The zip of the main compartment goes up one side, over the front and
    // down the other side, so that the whole front folds open.
    const around = .90, down = .94, side = .205, over = .192, bend = .045;
    const foot = .760, rise = foot - over - bend, arc = bend * pi / 2;
    const half = rise + arc + side - bend;
    (Offset, Offset) zip(double t) {
      final far = (2 * t - 1).abs(), s = t < .5 ? -1.0 : 1.0;
      final go = (1 - far) * half;
      final (at, way) = go < rise
          ? (Offset(side, foot - go), const Offset(0, 1))
          : go < rise + arc
          ? () {
              final a = (go - rise) / bend;
              return (
                Offset(
                  side - bend + bend * cos(a),
                  over + bend - bend * sin(a),
                ),
                Offset(-sin(a), cos(a)),
              );
            }()
          : (Offset(half - go, over), const Offset(-1, 0));
      return (Offset(at.dx * s, at.dy), Offset(way.dy * s, way.dx));
    }

    p.sheet(
      220,
      8,
      (t, s) {
        final (at, out) = zip(t);
        final x = 2 * s - 1, q = at + out * (.0085 * x);
        final (u, v) = (.5 + q.dx / around, q.dy / down);
        return f(u, v) +
            _Prop._out(f, u, v, core(v)) *
                (.0062 * pow(1 - pow(x.abs(), 6), .5) - .0012);
      },
      _RacketBagSheet.zip,
      core: (_) => _at(0, 0, 0),
      uv: (t, s) => Offset(1 - (2 * t - 1).abs(), s),
      lift: .005,
    );
    for (final s in [-1.0, 1.0]) {
      p
        ..strip(
          10,
          16,
          f,
          (t) => (.5 + s * .228 - .009 + .018 * t, .345),
          (0, .030),
          .0140,
          _RacketBagSheet.puller,
          core: core,
          ends: true,
          lift: .011,
        )
        // Padded straps at the back.
        ..cord(
          [
            _at(s * .045, -.070, .270), _at(s * .072, -.125, .235), //
            _at(s * .092, -.152, .090), _at(s * .094, -.138, -.070),
            _at(s * .091, -.096, -.180), _at(s * .088, -.066, -.225),
          ],
          .023,
          .0085,
          _RacketBagSheet.shoulder,
          up: const P(0, -1),
          n: 3.4,
          rows: 60,
        );
    }
    for (final s in [-1.0, 1.0]) {
      // Patches where the straps are sewn on.
      for (final (u, v) in [(.064, .216), (.107, .732)]) {
        p.strip(
          12,
          14,
          f,
          (t) => (s * u - .030 + .060 * t, v),
          (0, .026),
          .0160,
          _RacketBagSheet.patch,
          core: core,
          ends: true,
          lift: .012,
        );
      }
      // Foam pads for the back, in two columns with a channel for air.
      for (var k = 0; k < 3; k++) {
        p.strip(
          26,
          26,
          f,
          (t) => (s * (.014 + .094 * t), .366 + .131 * k - .020 * t),
          (0, .060),
          .0190,
          _RacketBagSheet.pad,
          core: core,
          ends: true,
          square: 3.4,
          lift: .008,
        );
      }
    }
    // Something to carry it by, at the back.
    p.cord(
      [
        _at(-.050, -.080, .280), _at(-.048, -.099, .304), //
        _at(-.030, -.107, .311), _at(0, -.109, .314),
        _at(.030, -.107, .311), _at(.048, -.099, .304),
        _at(.050, -.080, .280),
      ],
      .0110,
      .0045,
      _RacketBagSheet.shoulder,
      up: const P(0, 0, 1),
      n: 4,
      rows: 60,
    );
    // The open mouth of the racket compartment, its rim bound in cloth.
    P mouth(double u, double v) {
      // The binding is folded over the edge and stands out a little.
      final fold = .0026 * (1 - _ease3(.27, .33, v));
      final (x, y) = _round(
        u,
        .118 - .004 * v + fold,
        .062 - .003 * v + fold,
        3,
        1.9,
      );
      return _at(x, y - .006, .340 - .060 * v);
    }

    P middle(double v) => _at(0, -.006, .340 - .060 * v);
    p
      ..shell(
        96,
        26,
        mouth,
        .0072,
        _RacketBagSheet.collar,
        core: middle,
        lining: _RacketBagSheet.lining,
      )
      ..sheet(
        48,
        6,
        (u, v) {
          final (x, y) = _round(u, .110 * v, .055 * v, 3, 1.9);
          return _at(x, y - .006, .3165);
        },
        _RacketBagSheet.lining,
        core: (_) => _at(0, 0, .2),
        round: true,
      );
    // Two rackets stand in it, crossed a little: grips out, heads down.
    for (final (s, y, top, on) in [
      (-1.0, -.022, .414, _RacketBagSheet.grip),
      (1.0, -.004, .406, _RacketBagSheet.grip2),
    ]) {
      P axis(double z) => _at(s * .060 * (z + .20), y, z);
      P skin(double u, double v) {
        final z = top - (top - .319) * v, far = top - z;
        // Eight soft sides, thicker toward the end.
        final a = (u - .5) * 2 * pi;
        final r =
            (.0152 + .0026 * (1 - _ease3(.004, .034, far))) *
            (1 + .022 * cos(8 * a)) *
            (1 - .10 * pow(max(0, 1 - far / .003), 2));
        return axis(z) + _at(sin(a) * r, cos(a) * r, 0);
      }

      p
        ..sheet(32, 48, skin, on, core: (v) => axis(.4), round: true)
        ..sheet(
          32,
          5,
          (u, v) => axis(top).mix(skin(u, 0), v) + _at(0, 0, .002 * (1 - v)),
          _RacketBagSheet.cap,
          core: (_) => axis(top - .1),
          round: true,
          uv: (u, v) {
            final a = (u - .5) * 2 * pi;
            return Offset(.5 + .5 * v * sin(a), .5 + .5 * v * cos(a));
          },
        );
    }
    _lid(p);
  }

  /// The points of each lid, built shut, where it turns and how far back it
  /// falls.
  static final _lids = <_Kind, ({int from, int to, P hinge, double wide})>{};

  /// A hood over the grips. Its rim reaches down outside the mouth, so rain
  /// runs off it.
  static void _lid(_Prop p) {
    final from = p.body.points.length;
    P middle(double v) => _at(0, -.006, .323 + .06 * v);
    _Skin dome(double thin) => (u, v) {
      final a = v * pi / 2, k = pow(max(0, cos(a)), .55);
      final (x, y) = _round(u, (.1285 - thin) * k, (.0730 - thin) * k, 3, 1.8);
      return _at(x, y - .006, .323 + (.112 - thin) * pow(sin(a), .8));
    };
    p
      ..sheet(
        96,
        40,
        dome(0),
        _RacketBagSheet.lid,
        core: middle,
        round: true,
        uv: (u, v) => Offset(u, 1 - v),
      )
      ..sheet(
        96,
        24,
        dome(.0060),
        _RacketBagSheet.satin,
        core: middle,
        round: true,
        inside: true,
      );
    // Its rim is bound like the mouth.
    final rim = p.body.points.length;
    p.shell(
      96,
      8,
      (u, v) {
        final (x, y) = _round(u, .1302, .0747, 3, 1.8);
        return _at(x, y - .006, .335 - .014 * v);
      },
      .0085,
      _RacketBagSheet.binding,
      core: (v) => _at(0, -.006, .335 - .014 * v),
      lining: _RacketBagSheet.binding,
    );
    p.body.lifts.add((start: rim, end: p.body.points.length, by: .006));
    // A tab with a snap holds it down in front.
    final tab = p.body.points.length;
    p.cord(
      [
        _at(0, .0655, .362), _at(0, .0695, .345), //
        _at(0, .0712, .329), _at(0, .0725, .309),
      ],
      .0130,
      .0026,
      _RacketBagSheet.shoulder,
      up: const P(0, 1),
      n: 5,
    );
    p.body.lifts.add((start: tab, end: p.body.points.length, by: .011));
    p.sheet(
      24,
      14,
      (u, v) {
        final s = 1 - 2 * v, r = pow(1 - pow(s.abs(), 7), .5);
        final (x, y) = _round(u, .0150 * r, .0052 * r, 5, 3);
        return _at(x, .0725 + y, .3125 + .0085 * s);
      },
      _RacketBagSheet.puller,
      core: (_) => _at(0, .0725, .3125),
      round: true,
      lift: .014,
    );
    _lids[racketBag] = (
      from: from,
      to: p.body.points.length,
      hinge: _at(0, -.0800, .334),
      wide: 1.72,
    );
    // The roll of cloth it turns on.
    p.cord(
      [
        _at(-.050, -.0800, .334), _at(-.017, -.0820, .334), //
        _at(.017, -.0820, .334), _at(.050, -.0800, .334),
      ],
      .0052,
      .0052,
      _RacketBagSheet.shoulder,
      up: const P(0, 0, 1),
    );
  }

  // ── Hand chalk ────────────────────────────────────────────────────────
  static void _chalk(_Prop p) {
    const r = .118, floor = -.112;
    // The tin, with a rolled rim and a foot.
    p
      ..lathe(
        [
          (.1150, -.0060), (r - .0010, -.0075), (r, -.0110), //
          for (var k = 0; k <= 20; k++) (r, -.014 - .086 * k / 20),
          (r - .0012, -.1050), (r - .0050, -.1095), (r - .0110, floor),
          (.0004, floor),
        ],
        _ChalkSheet.side,
        cols: 112,
      )
      ..sheet(
        112,
        12,
        (u, v) {
          final a = v * 2 * pi;
          final (x, y) = _round(
            u,
            .1125 + .0050 * cos(a),
            .1125 + .0050 * cos(a),
          );
          return _at(x, y, -.0030 + .0050 * sin(a));
        },
        _ChalkSheet.rim,
        core: (_) => _at(0, 0, -.05),
        round: true,
        lift: .002,
      )
      ..sheet(
        96,
        5,
        (u, v) {
          final (x, y) = _round(u, .1078, .1078);
          return _at(x, y, -.003 - .034 * v);
        },
        _ChalkSheet.rim,
        core: (v) => _at(0, 0, -.003 - .034 * v),
        round: true,
        inside: true,
      );
    // Powder, heaped and pressed by fingers.
    double heap(double x, double y) =>
        -.024 +
        .017 * exp(-(x * x + y * y) / .0040) +
        .0030 * sin(x * 62 + 1) * cos(y * 55) +
        .0016 * sin(x * 141 + y * 97) -
        .0100 * exp(-(pow(x - .062, 2) + pow(y - .040, 2)) / .0006);
    p.sheet(
      96,
      36,
      (u, v) {
        final (x, y) = _round(u, .1076 * v, .1076 * v);
        return _at(x, y, heap(x, y));
      },
      _ChalkSheet.powder,
      core: (_) => _at(0, 0, -.4),
      round: true,
      uv: (u, v) {
        final (x, y) = _round(u, .5 * v, .5 * v);
        return Offset(.5 + x, .5 + y);
      },
    );
    // A chalk ball lies in it: powder in a net, tied at the neck.
    const lean = .34;
    p.place = (q) => _at(
      -.026 - q.x * cos(lean) - q.z * sin(lean),
      -.012 + q.y,
      .024 - q.x * sin(lean) + q.z * cos(lean),
    );
    double neck(double v) => _ease3(.34, .20, v);
    p
      ..sheet(
        96,
        64,
        (u, v) {
          // From the tuft over the knot and down the ball.
          final (at, z) = v < .20
              ? (
                  _table(const [(0, .021), (.10, .0165), (.20, .0085)], v),
                  .088 - .024 * v / .20,
                )
              : () {
                  final a = .17 + (pi - .17) * (v - .20) / .80;
                  return (.0545 * sin(a), .0105 + .0545 * cos(a));
                }();
          final a = (u - .5) * 2 * pi;
          final fold = 1 + .10 * neck(v) * cos(13 * a);
          final soft = 1 + .018 * (1 - neck(v)) * sin(3 * a + 1) * sin(v * 9);
          final (x, y) = _round(u, at * fold * soft, at * fold * soft);
          return _at(x, y, z);
        },
        _ChalkSheet.ball,
        core: (v) => _at(0, 0, v < .20 ? .070 : .0105),
        round: true,
      )
      ..sheet(
        96,
        3,
        (u, v) {
          final fold = 1 + .10 * cos(13 * (u - .5) * 2 * pi);
          final (x, y) = _round(u, .0206 * v * fold, .0206 * v * fold);
          return _at(x, y, .0835 + .0043 * v);
        },
        _ChalkSheet.ball,
        core: (_) => _at(0, 0, .05),
        round: true,
        lift: .003,
        uv: (u, v) => Offset(u, .02),
      )
      ..cord(
        [
          for (var k = 0; k <= 12; k++)
            _at(
              .0112 * sin(k * pi / 6),
              .0112 * cos(k * pi / 6),
              .0640 + .0022 * cos(k * pi / 3),
            ),
        ],
        .0034,
        .0034,
        _ChalkSheet.cord,
        rows: 48,
      );
    for (final s in [1.0, -1.0]) {
      p.cord(
        [
          _at(s * .004, .0125, .064), _at(s * .013, .030, .068), //
          _at(s * .022, .046, .052), _at(s * .027, .0605, .024),
        ],
        .0024,
        .0024,
        _ChalkSheet.cord,
        rows: 28,
      );
    }
    // The lid leans on the tin, its face to the eye.
    const way = .98, back = .33, rim = .1215, deep = .013;
    final ahead = _at(sin(way), cos(way), 0);
    final right = _at(cos(way), -sin(way), 0);
    final top = Body.up * cos(back) - ahead * sin(back);
    final out = ahead * cos(back) + Body.up * sin(back);
    final foot = r + .004 - floor * tan(back);
    final heart =
        ahead * (foot - rim * sin(back)) +
        Body.up * (floor + rim * cos(back)) +
        out * deep;
    p.place = (q) => heart + right * -q.x - top * q.y + out * q.z;
    Offset flat(double u, double v) {
      final (x, y) = _round(u, .5 * v, .5 * v);
      return Offset(.5 + x, .5 + y);
    }

    p
      ..lathe(
        [
          (rim - .0055, deep - .0004), (rim - .0020, deep - .0016), //
          (rim, deep - .0050),
          for (var k = 1; k <= 6; k++) (rim, deep - .005 - .019 * k / 6),
          (rim - .0015, -deep),
        ],
        _ChalkSheet.edge,
        cols: 112,
      )
      ..sheet(
        96,
        24,
        (u, v) {
          final (x, y) = _round(u, (rim - .005) * v, (rim - .005) * v);
          // Sunk a little inside a raised edge.
          return _at(x, y, deep - .0014 * _ease3(.97, .93, v));
        },
        _ChalkSheet.face,
        core: (_) => _at(0, 0, -.3),
        round: true,
        uv: flat,
      )
      ..sheet(
        72,
        6,
        (u, v) {
          final (x, y) = _round(u, (rim - .001) * v, (rim - .001) * v);
          return _at(x, y, -deep + .008 * _ease3(1, .93, v));
        },
        _ChalkSheet.back,
        core: (_) => _at(0, 0, .3),
        round: true,
        uv: flat,
      );
  }

  // ── Tour bag ──────────────────────────────────────────────────────────
  static void _tourBag(_Prop p) {
    const long = .335, deep = .092, high = .122, soft = .038;
    P core(double v) => _at(0, 0, _box(v, .3, .09, high, soft).$3 * .5);
    P f(double u, double v) {
      final (w, d, z) = _box(v.clamp(0, 1), long, deep, high, soft);
      final (x, y) = _round(u, w, d, 4.4, 3.4);
      // Tall where the heads lie, lower over the handles, both ends raked.
      final slim = 1 - .26 * _ease3(-.10, long, x);
      final up = (z + high) * slim - high;
      final belly = 1 + .10 * max(0, 1 - pow(z / high, 2));
      return _at(x + .16 * (up + .02) * (x / long), y * belly, up);
    }

    p.sheet(144, 72, f, _TourSheet.body, core: core, round: true);
    // The pocket, and a zip the whole length of each compartment.
    p.strip(
      64,
      36,
      f,
      (t) => (.385 + .20 * t, .575),
      (0, .190),
      .022,
      _TourSheet.pocket,
      core: core,
      ends: true,
      square: 8,
      lift: .010,
    );
    for (final (from, to) in [(.285, .715), (.785, 1.215)]) {
      p
        ..strip(
          110,
          8,
          f,
          (t) => (from + (to - from) * t, .262),
          (0, .021),
          .0060,
          _TourSheet.zip,
          core: core,
          lift: from < .5 ? .005 : .001,
        )
        ..strip(
          14,
          10,
          f,
          (t) => (from + .055 + .026 * t, .262),
          (0, .030),
          .0135,
          _TourSheet.puller,
          core: core,
          ends: true,
          lift: .011,
        );
    }
    // Two handles come up over the top and meet in a wrapped grip.
    for (final s in [1.0, -1.0]) {
      p.cord(
        [
          _at(-.158, s * .098, -.076), _at(-.150, s * .104, .000), //
          _at(-.130, s * .101, .072),
          _at(-.108, s * .070, .128), _at(-.078, s * .022, .176),
          _at(-.030, s * .011, .192), _at(.030, s * .011, .190),
          _at(.074, s * .022, .170), _at(.102, s * .070, .116),
          _at(.121, s * .100, .064),
          _at(.142, s * .104, -.004), _at(.150, s * .098, -.076),
        ],
        .0125,
        .0050,
        _TourSheet.webbing,
        up: P(0, s, .55).unit,
        n: 4,
        rows: 88,
      );
    }
    p.sheet(
      40,
      20,
      (u, v) {
        final x = 2 * v - 1;
        final (a, b) = _round(u, .024, .0135, 2.6);
        return _at(x * .036, a, .1915 + b * pow(1 - pow(x.abs(), 10), .5));
      },
      _TourSheet.grip,
      core: (_) => _at(0, 0, .1915),
      round: true,
      uv: (u, v) => Offset(v, u),
      lift: .008,
    );
    // A metal tab at each end, where a shoulder strap clips on.
    for (final u in [.25, .75]) {
      p.strip(
        10,
        16,
        f,
        (t) => (u - .016 + .032 * t, .40),
        (0, .060),
        .0110,
        _TourSheet.tab,
        core: core,
        ends: true,
        lift: .008,
      );
    }
  }
}

/// A bag whose lid moves; it starts open.
class _Flap {
  _Flap(this.kind) : body = kind._build() {
    _shut = [
      for (var k = _lid.from; k < _lid.to; k++)
        (body.points[k] - _lid.hinge, body.normals[k]),
    ];
    turn(1);
  }
  final _Kind kind;
  final Body body;
  late final _lid = _Kind._lids[kind]!;
  late final List<(P, P)> _shut;

  /// How many seconds it takes to open.
  double get time => kind == _Kind.shoeBag ? 1.0 : .55;

  /// Lays the lid [open]: 0 is shut, 1 all the way back.
  void turn(double open) {
    if (kind == _Kind.shoeBag) {
      // First the zip runs apart, then the lid comes up.
      _zip(_ease3(0, .45, open));
      open = _ease3(.38, 1, open);
    }
    final a = open * _lid.wide, c = cos(a), s = sin(a);
    P by(P p) => P(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
    for (final (k, (at, out)) in _shut.indexed) {
      body.points[_lid.from + k] = _lid.hinge + by(at);
      body.normals[_lid.from + k] = by(out);
    }
  }

  /// Pulls both sliders of the shoe bag [apart], from the front to the back.
  void _zip(double apart) {
    final p = _Prop();
    _Kind._sliders(p, apart);
    for (var k = 0; k < p.body.points.length; k++) {
      body.points[_Kind._slider + k] = p.body.points[k];
      body.normals[_Kind._slider + k] = p.body.normals[k];
    }
  }
}
