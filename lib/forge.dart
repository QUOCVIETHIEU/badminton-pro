import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'model.dart';

/// What a part of a cup or medal is made of, in the order of the cells of
/// assets/metal.webp (made by tool/metal.dart).
enum Stuff {
  gold,
  goldSatin,
  silver,
  silverSatin,
  bronze,
  bronzeSatin,
  ice,
  iceSatin,
  steel,
  onyx,
  wood,
  silk,
  ruby,
  sapphire,
  emerald,
  amethyst,
  turquoise,
  amber,
  crystal;

  /// The brushed kind of a polished metal.
  Stuff get satin => switch (this) {
    gold => goldSatin,
    silver => silverSatin,
    bronze => bronzeSatin,
    ice => iceSatin,
    _ => this,
  };
}

/// One point of an outline: radius and height. A sharp one is a corner; the
/// rest are smoothed.
typedef TrophyPoint = (double r, double y, bool sharp);

typedef Course = P Function(double t);

P _ring(double a, double r, double z) => P(cos(a) * r, sin(a) * r, z);

double _rise(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// How far out the side of an upright block with [n] sides is at [a]; a flat
/// side faces the front. [p] says how sharp its edges are.
double Function(double a, double z) block(int n, [double p = 40]) => (a, _) {
  var sum = .0;
  for (var k = 0; k < n; k++) {
    final c = cos(a - pi / 2 - 2 * pi * k / n);
    if (c > 0) sum += pow(c, p);
  }
  return pow(sum, -1 / p).toDouble();
};

/// Smooth through the points of [at], [t] of the way along.
P smooth(List<P> at, double t) {
  final s = t.clamp(0.0, 1.0) * (at.length - 1);
  final k = min(s.floor(), at.length - 2), u = s - k;
  final a = at[max(0, k - 1)], b = at[k], c = at[k + 1];
  final d = at[min(at.length - 1, k + 2)];
  final u2 = u * u, u3 = u2 * u;
  return b * (1.5 * u3 - 2.5 * u2 + 1) +
      a * (-.5 * u3 + u2 - .5 * u) +
      c * (-1.5 * u3 + 2 * u2 + .5 * u) +
      d * (.5 * u3 - .5 * u2);
}

/// Flutes round a lathe's work.
class Flutes {
  const Flutes(this.n, this.deep, this.low, this.high, [this.twist = 0]);
  final int n;
  final double deep, low, high, twist;

  double _along(double z) => ((z - low) / (high - low)).clamp(0.0, 1.0);

  /// How far they have turned at height [z].
  double turned(double z) => twist * _along(z);

  /// How much wider it is at [a] from the front along the flutes.
  double wide(double a, double z) {
    final t = _along(z), fade = _rise(0, .16, min(t, 1 - t));
    return 1 + deep * fade * (2 * pow(cos(a * n / 2).abs(), .8) - 1);
  }
}

/// A thing of metal in the making, upright along z with its front toward y:
/// points with the way they face, what they are of and how deep in a fold
/// they lie.
class Forge {
  final _at = <double>[], _way = <double>[];
  final _lift = <double>[];
  final _stuff = <int>[], _tint = <int>[], _faces = <int>[];

  /// How far what is made from here on counts as nearer than it is, so that
  /// what lies on a face is not lost in it.
  double raised = 0;

  /// Makes [what] as lying on something else.
  void on(double lift, void Function() what) {
    raised += lift;
    what();
    raised -= lift;
  }

  /// Moves what is made from here on.
  P Function(P p) place = _here;
  static P _here(P p) => p;

  /// Makes [what] moved by [to].
  void moved(P Function(P p) to, void Function() what) {
    final old = place;
    place = (p) => old(to(p));
    what();
    place = old;
  }

  /// The front of a part made flat in x and z comes to [at], turned [a]
  /// round the upright from the front and leaning back by [lean].
  void facing(P at, void Function() what, {double a = 0, double lean = 0}) {
    final c = cos(lean), s = sin(lean);
    moved(
      (p) => P(p.x, p.y * c - p.z * s, p.y * s + p.z * c).yaw(-a) + at,
      what,
    );
  }

  /// On both sides.
  void twice(void Function() what) {
    what();
    moved((p) => P(-p.x, p.y, p.z), what);
  }

  /// A sheet of [nu] by [nv] faces. It faces along du × dv, turned over when
  /// that looks toward [core].
  void sheet(
    int nu,
    int nv,
    P Function(double u, double v) f,
    Stuff stuff, {
    P Function(double v)? core,
    bool inside = false,
    int Function(double u, double v)? tint,
  }) {
    P g(double u, double v) => place(f(u, v));
    final start = _stuff.length, wide = nu + 1;
    const e = .002;
    final o = place(const P(0, 0));
    final mirrored =
        (place(const P(1e-3, 0)) - o)
            .cross(place(const P(0, 1e-3)) - o)
            .dot(place(const P(0, 0, 1e-3)) - o) <
        0;
    var side = .0;
    final ways = <P>[];
    for (var j = 0; j <= nv; j++) {
      final heart = core == null ? null : place(core(j / nv));
      for (var i = 0; i <= nu; i++) {
        final u = i / nu, v = j / nv, p = g(u, v);
        P facing(double v) {
          final low = max(.0, v - e), high = min(1.0, v + e);
          return (g(u + e, v) - g(u - e, v)).cross(g(u, high) - g(u, low));
        }

        var n = facing(v);
        // At a pole the next ring tells.
        if (n.length < 1e-10) n = facing(v < .5 ? v + .012 : v - .012);
        n = n.unit;
        ways.add(n);
        if (heart != null) side += n.dot(p - heart);
        _at
          ..add(p.x)
          ..add(p.y)
          ..add(p.z);
        _lift.add(raised);
        _stuff.add(stuff.index);
        _tint.add(tint?.call(u, v) ?? 0xffffffff);
      }
    }
    // Without a core it is a lathe's, right side out unless mirrored.
    final over = (core == null ? mirrored : side < 0) != inside;
    for (final n in ways) {
      final k = over ? -1.0 : 1.0;
      _way
        ..add(n.x * k)
        ..add(n.y * k)
        ..add(n.z * k);
    }
    for (var j = 0; j < nv; j++) {
      for (var i = 0; i < nu; i++) {
        final a = start + j * wide + i, b = a + 1, c = a + wide, d = c + 1;
        _faces.addAll(over ? [a, c, b, b, c, d] : [a, b, c, b, d, c]);
      }
    }
  }

  /// Turned on a lathe round the upright. [shape] changes the radius on the
  /// way round; folds lie in their own shade, and all of it at [light].
  void lathe(
    List<TrophyPoint> outline,
    Stuff stuff, {
    int round = 72,
    double Function(double a, double z)? shape,
    Flutes? flutes,
    bool inside = false,
    double step = .035,
    double deep = 1,
    double light = 1,
  }) {
    final runs = <List<P>>[];
    var run = [P(outline[0].$1, 0, outline[0].$2)];
    for (var i = 1; i < outline.length; i++) {
      run.add(P(outline[i].$1, 0, outline[i].$2));
      if (outline[i].$3 || i == outline.length - 1) {
        runs.add(run);
        run = [run.last];
      }
    }
    final fine = [
      for (final r in runs)
        [
          for (var k = 0; k <= 8 * (r.length - 1); k++)
            smooth(r, k / (8 * (r.length - 1))),
        ],
    ];
    final all = [for (final r in fine) ...r];
    double open(P p) {
      var up = .0, down = .0;
      for (final q in all) {
        final far = q.z - p.z, out = (q.x - p.x) * (inside ? -1 : 1);
        if (out < .004 || far.abs() > .5) continue;
        final s = out / sqrt(out * out + far * far) * (1 - far.abs() / .5);
        far > 0 ? up = max(up, s) : down = max(down, s);
      }
      return (light * (1 - deep * (.46 * up + .30 * down))).clamp(.28, 1.0);
    }

    for (final r in fine) {
      var long = .0;
      for (var k = 1; k < r.length; k++) {
        long += (r[k] - r[k - 1]).length;
      }
      if (long < 1e-5) continue;
      final rows = max(r.length > 9 ? 4 : 1, (long / step).ceil());
      final shades = [
        for (var j = 0; j <= rows; j++) open(smooth(r, j / rows)),
      ];
      sheet(
        flutes == null ? round : flutes.n * 10,
        rows,
        (u, v) {
          final p = smooth(r, v), a = u * 2 * pi;
          // The faces run along the flutes, so their ridges stay clean.
          if (flutes != null) {
            return _ring(
              a + pi / 2 - flutes.turned(p.z),
              p.x * flutes.wide(a, p.z),
              p.z,
            );
          }
          return _ring(a, p.x * (shape?.call(a, p.z) ?? 1), p.z);
        },
        stuff,
        // An outline that runs down is right side out the other way.
        core: null,
        inside: inside,
        tint: (_, v) => _shade(stuff, shades[(v * rows).round()]),
      );
    }
  }

  static int _shade(Stuff s, double open) {
    final warm =
        s == Stuff.gold ||
        s == Stuff.goldSatin ||
        s == Stuff.bronze ||
        s == Stuff.bronzeSatin ||
        s == Stuff.wood;
    return ui.Color.lerp(
      warm ? const ui.Color(0xff4a2206) : const ui.Color(0xff10151f),
      const ui.Color(0xffffffff),
      open,
    )!.toARGB32();
  }

  /// A ring round the upright.
  void hoop(
    double z,
    double wide,
    double thick,
    Stuff stuff, {
    int round = 72,
    double Function(double a, double z)? shape,
  }) => wheel(
    (a) => _ring(a, wide * (shape?.call(a, z) ?? 1), z),
    thick,
    stuff,
    round: round,
  );

  /// A closed rod along [way], which goes once round for 2 pi.
  void wheel(
    P Function(double a) way,
    double thick,
    Stuff stuff, {
    int round = 72,
    double flat = 1,
    int sides = 10,
  }) {
    final heart = (way(0) + way(pi) + way(pi / 2) + way(1.5 * pi)) * .25;
    sheet(
      sides,
      round,
      (u, v) {
        final a = v * 2 * pi, p = way(a), b = u * 2 * pi;
        final t = (way(a + .01) - way(a - .01)).unit;
        final out = (p - heart).unit;
        final up = t.cross(out).unit;
        return p + out * (cos(b) * thick) + up * (sin(b) * thick * flat);
      },
      stuff,
      core: (v) => way(v * 2 * pi),
    );
  }

  /// Drawn along [way]: [wide] to either side [across], [thick] the other
  /// way. An [edge] over 1 makes the sides sharp, as on a blade or feather.
  void drawn(
    Course way,
    Course across,
    double Function(double t) wide,
    double Function(double t) thick,
    Stuff stuff, {
    int long = 24,
    int round = 12,
    double edge = 1,
    int Function(double u, double t)? tint,
  }) {
    sheet(
      round,
      long,
      (u, t) {
        final a = u * 2 * pi, p = way(t);
        final on = (way(min(1, t + .01)) - way(max(0, t - .01))).unit;
        var side = across(t);
        side = (side - on * side.dot(on)).unit;
        final out = on.cross(side);
        final c = cos(a), s = sin(a);
        return p +
            side * (c * wide(t)) +
            out * ((s < 0 ? -1 : 1) * pow(s.abs(), edge) * thick(t));
      },
      stuff,
      core: way,
      tint: tint,
    );
  }

  void ball(P at, double r, Stuff stuff, {int round = 28}) => sheet(
    round,
    round ~/ 2,
    (u, v) => at + _ring(u * 2 * pi, sin(v * pi) * r, -cos(v * pi) * r),
    stuff,
    core: (_) => at,
  );

  /// Flat faces that look away from [core].
  void facets(List<(P, P, P)> faces, Stuff stuff, P core, [int? tint]) {
    final heart = place(core);
    for (final f in faces) {
      var (a, b, c) = (place(f.$1), place(f.$2), place(f.$3));
      var n = (b - a).cross(c - a).unit;
      if (n.dot((a + b + c) * (1 / 3) - heart) < 0) {
        (b, c) = (c, b);
        n = n * -1;
      }
      for (final p in [a, b, c]) {
        _faces.add(_stuff.length);
        _at
          ..add(p.x)
          ..add(p.y)
          ..add(p.z);
        _way
          ..add(n.x)
          ..add(n.y)
          ..add(n.z);
        _lift.add(raised);
        _stuff.add(stuff.index);
        _tint.add(tint ?? 0xffffffff);
      }
    }
  }

  /// A cut stone that looks along [out].
  void gem(P at, P out, double r, Stuff stuff, {double tall = 1}) {
    final n = out.unit;
    final x = n.cross(n.z.abs() < .9 ? const P(0, 0, 1) : const P(0, 1)).unit;
    final y = n.cross(x);
    P on(int k, double wide, double high, [double by = 0]) {
      final a = (k + by) * pi / 4;
      return at +
          x * (cos(a) * r * wide) +
          y * (sin(a) * r * wide * tall) +
          n * (r * high);
    }

    final top = at + n * (r * .55);
    facets(
      [
        for (var k = 0; k < 8; k++) ...[
          (on(k, .52, .55), on(k + 1, .52, .55), top),
          (on(k, .52, .55), on(k + 1, .52, .55), on(k, .82, .36, .5)),
          (on(k, .52, .55), on(k, .82, .36, .5), on(k - 1, .82, .36, .5)),
          (on(k, .82, .36, .5), on(k, 1, 0), on(k + 1, 1, 0)),
          (on(k, .82, .36, .5), on(k - 1, .82, .36, .5), on(k, 1, 0)),
        ],
      ],
      stuff,
      at - n * r,
    );
  }

  /// A star with ridged points, flat in x and z.
  void star(P at, double r, double deep, Stuff stuff, {int points = 5}) {
    P tip(int k) {
      final a = pi / 2 + k * pi / points, q = k.isEven ? r : r * .42;
      return at + P(cos(a) * q, 0, sin(a) * q);
    }

    facets(
      [
        for (var k = 0; k < 2 * points; k++)
          for (final s in [-1, 1]) (tip(k), tip(k + 1), at + P(0, deep * s)),
      ],
      stuff,
      at,
    );
  }

  /// A shuttlecock standing on its cork, [high] from end to end.
  void shuttle(
    P at,
    double high,
    Stuff feathers,
    Stuff cork, {
    Stuff? band,
    int count = 16,
  }) {
    moved((p) => p * high + at, () {
      lathe(
        [
          (0, 0, false),
          (.085, .014, false),
          (.145, .07, false),
          (.16, .15, false),
          (.158, .235, true),
          (.10, .245, true),
          (0, .25, true),
        ],
        cork,
        round: 32,
        step: .05,
      );
      hoop(.19, .161, .012, band ?? feathers, round: 32);
      for (var k = 0; k < count; k++) {
        final a = k * 2 * pi / count;
        final out = _ring(a, 1, 0), along = _ring(a + pi / 2, 1, 0);
        P way(double t) =>
            out * (.118 + .262 * t + .03 * t * t) + P(0, 0, .23 + .77 * t);
        // The stem, and on its upper part the vane, each over the next.
        drawn(
          way,
          (_) => along,
          (t) => .0105 * (1 - .5 * t),
          (t) => .0105 * (1 - .5 * t),
          feathers,
          long: 4,
          round: 6,
        );
        drawn(
          (t) => way(.34 + .66 * t),
          (_) => along + out * .34,
          (t) =>
              (.030 + .056 * _rise(0, .55, t)) *
              pow(max(0.0, 1 - pow(t, 7)), .5),
          (t) => .0085,
          feathers,
          long: 9,
          round: 8,
          edge: 1.4,
          tint: (u, t) => _shade(feathers, .58 + .42 * _rise(0, .6, t)),
        );
      }
      hoop(.44, .194, .010, feathers, round: 32);
      hoop(.55, .232, .010, feathers, round: 32);
    });
  }

  /// A leaf from [root] along [way], its face toward [out].
  void leaf(P root, P way, P out, double long, double wide, Stuff stuff) {
    final side = way.cross(out).unit;
    drawn(
      (t) => root + way * (long * t) + out * (long * .16 * sin(pi * t)),
      (_) => side,
      (t) => wide * pow(sin(pi * pow(t, .8)), .9),
      (t) => wide * .30 * sin(pi * t) + .0015,
      stuff,
      long: 7,
      round: 8,
      edge: 1.5,
    );
  }

  /// A branch of laurel along [way], leaves to both sides.
  void laurel(
    Course way,
    P Function(double t) out,
    int pairs,
    double size,
    Stuff stuff,
  ) {
    drawn(
      way,
      out,
      (t) => size * .075,
      (t) => size * .075,
      stuff,
      long: 20,
      round: 6,
    );
    for (var k = 0; k < pairs; k++) {
      final t = (k + .4) / pairs, n = out(t).unit;
      final on = (way(min(1, t + .01)) - way(max(0, t - .01))).unit;
      final side = on.cross(n).unit, s = size * (1.08 - .42 * t);
      for (final w in [-1.0, 1.0]) {
        leaf(
          way(t),
          (on + side * (.72 * w) + n * .22).unit,
          n,
          s,
          s * .22,
          stuff,
        );
      }
    }
    leaf(
      way(1),
      (way(1) - way(.98)).unit,
      out(1).unit,
      size * .7,
      size * .14,
      stuff,
    );
  }

  /// Ready to be drawn, moved to stand on 0 and one high.
  Cast cast() {
    final n = _stuff.length;
    var low = double.infinity, high = -low, wide = .0;
    for (var i = 0; i < 3 * n; i += 3) {
      low = min(low, _at[i + 2]);
      high = max(high, _at[i + 2]);
      wide = max(wide, max(_at[i].abs(), _at[i + 1].abs()));
    }
    final k = 1 / (high - low);
    final at = Float32List(3 * n);
    for (var i = 0; i < 3 * n; i += 3) {
      at[i] = _at[i] * k;
      at[i + 1] = _at[i + 1] * k;
      at[i + 2] = (_at[i + 2] - low) * k;
    }
    return Cast._(
      at,
      Float32List.fromList(_way),
      Float32List.fromList([for (final l in _lift) l * k]),
      Uint8List.fromList(_stuff),
      Int32List.fromList(_tint),
      Uint32List.fromList(_faces),
      wide * k,
    );
  }
}

/// A finished piece, one high and standing on 0. [wide] is how far its
/// widest point is from the middle.
class Cast {
  Cast._(
    this._at,
    this._way,
    this._lift,
    this._stuff,
    this._tint,
    this._faces,
    this.wide,
  );
  final Float32List _at, _way, _lift;
  final Uint8List _stuff;
  final Int32List _tint;
  final Uint32List _faces;
  final double wide;
  int get points => _stuff.length;
  int get faces => _faces.length ~/ 3;

  static ui.Image? _metal;
  static ui.Shader? _shader;
  static bool get ready => _metal != null;

  /// The picture of all stuffs, once it is here.
  static set metal(ui.Image image) {
    _metal = image;
    _shader = ui.ImageShader(
      image,
      ui.TileMode.clamp,
      ui.TileMode.clamp,
      Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
      filterQuality: ui.FilterQuality.medium,
    );
  }

  late final _xy = Float32List(2 * points), _uv = Float32List(2 * points);
  late final _far = Float32List(points);

  /// Draws it turned by [turn] and seen from [tilt] above, [size] high, with
  /// [at] where the middle of its foot is.
  void draw(
    ui.Canvas canvas,
    ui.Offset at,
    double size, {
    double turn = 0,
    double tilt = .12,
    ui.Paint? paint,
  }) {
    final shader = _shader;
    if (shader == null) return;
    const cell = 256.0, columns = 4;
    final ct = cos(turn), st = sin(turn), ck = cos(tilt), sk = sin(tilt);
    final n = points;
    for (var i = 0, j = 0, k = 0; i < n; i++, j += 2, k += 3) {
      final x = _at[k], y = _at[k + 1], z = _at[k + 2];
      final right = -x * ct + y * st, front = x * st + y * ct;
      final up = z * ck - front * sk;
      _xy[j] = at.dx + right * size;
      _xy[j + 1] = at.dy - up * size;
      _far[i] = front * ck + z * sk + _lift[i];
      final a = _way[k], b = _way[k + 1], c = _way[k + 2];
      final out = a * st + b * ct;
      // The eye is not endlessly far: the lamps move a little over a flat
      // face, which keeps it from being one dead tone.
      var u = -a * ct + b * st + right * .16;
      var v = -(c * ck - out * sk) - (up - .5) * .16;
      final d = u * u + v * v;
      if (d > .996) {
        final s = sqrt(.996 / d);
        u *= s;
        v *= s;
      }
      final s = _stuff[i];
      _uv[j] = cell * (s % columns + .5 + .47 * u);
      _uv[j + 1] = cell * (s ~/ columns + .5 + .47 * v);
    }
    // What is farthest goes first; what looks away is left out.
    const steps = 4096;
    final count = Int32List(steps + 1), seen = <int>[], depth = <int>[];
    final reach = 2 * (wide + 1);
    for (var f = 0; f < _faces.length; f += 3) {
      final a = _faces[f], b = _faces[f + 1], c = _faces[f + 2];
      final ax = _xy[2 * a], ay = _xy[2 * a + 1];
      if ((_xy[2 * b] - ax) * (_xy[2 * c + 1] - ay) -
              (_xy[2 * b + 1] - ay) * (_xy[2 * c] - ax) >=
          0) {
        continue;
      }
      final d = ((_far[a] + _far[b] + _far[c]) / 3 / reach + .5) * (steps - 1);
      final q = d.toInt().clamp(0, steps - 1);
      seen.add(f);
      depth.add(q);
      count[q + 1]++;
    }
    for (var q = 0; q < steps; q++) {
      count[q + 1] += count[q];
    }
    final order = Uint16List(3 * seen.length);
    for (var i = 0; i < seen.length; i++) {
      final to = 3 * count[depth[i]]++, f = seen[i];
      order[to] = _faces[f];
      order[to + 1] = _faces[f + 1];
      order[to + 2] = _faces[f + 2];
    }
    canvas.drawVertices(
      ui.Vertices.raw(
        ui.VertexMode.triangles,
        _xy,
        textureCoordinates: _uv,
        colors: _tint,
        indices: order,
      ),
      ui.BlendMode.modulate,
      (paint ?? ui.Paint())..shader = shader,
    );
  }
}
