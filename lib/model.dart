import 'dart:collection';
import 'dart:typed_data';
import 'dart:math';

import 'dye.dart';
part 'shoe.dart';

/// [v] kept from 0 to 1. Much quicker than [num.clamp], which matters for
/// what is done for every point of a body.
double _share(double v) => v < 0
    ? 0
    : v > 1
    ? 1
    : v;

class P {
  final double x, y, z;
  const P(this.x, this.y, [this.z = 0]);
  P operator +(P b) => P(x + b.x, y + b.y, z + b.z);
  P operator -(P b) => P(x - b.x, y - b.y, z - b.z);
  P operator *(double s) => P(x * s, y * s, z * s);
  double get length => sqrt(x * x + y * y + z * z);
  P get flat => P(x, y);
  P mix(P b, double t) => this + (b - this) * t;
}

extension Spatial on P {
  P cross(P b) => P(y * b.z - z * b.y, z * b.x - x * b.z, x * b.y - y * b.x);
  P get unit => this * (1 / max(1e-9, length));
  double dot(P b) => x * b.x + y * b.y + z * b.z;
  P yaw(double angle) =>
      P(x * cos(angle) - y * sin(angle), x * sin(angle) + y * cos(angle), z);
}

/// A leg of the shorts as first made: its first point, rings and bones.
typedef _Leg = ({int start, List<Ring> cut, P hip, P knee, int side});
typedef Ring = (double, double, double);
typedef Face = (int, int, int);

/// How an item is made. [nation] is whose flag a kit carries and [name] the
/// player printed on its back; other gear leaves both empty. Shoes close with
/// laces, or with [dials] that wind in a cable. [base] and [trim] tell which
/// design it is; [dye] is the main colour the player chose instead, or 0.
typedef Finish = ({
  int base,
  int trim,
  String shape,
  int detail,
  String nation,
  String name,
  bool dials,
  int dye,
});

extension Dyed on Finish {
  /// A colour of this design as the player had it dyed.
  int dyed(int color) =>
      dye == 0 ? color : Dye.of(base, trim, dye & 0xffffff)(color);
  int get body => dyed(base);
  int get edge => dyed(trim);

  /// The design itself, in its own colours.
  Finish get undyed => (
    base: base,
    trim: trim,
    shape: shape,
    detail: detail,
    nation: nation,
    name: name,
    dials: dials,
    dye: 0,
  );
}

/// Points from [start] on that wear the printed cloth of a kit, and where
/// each lies on the print: two numbers a point, both from 0 to 1. For a
/// [shoe] they are metres on a [ShoeSheet].
typedef Cloth = ({int start, Float32List at, bool shoe});
typedef Outfit = Map<String, Finish>;

/// Points or normals kept as plain numbers, three to each, so that building
/// a body every frame leaves no trail of small objects behind.
class Points extends ListBase<P> {
  Float64List raw = Float64List(0);
  int _length = 0;
  @override
  int get length => _length;
  @override
  set length(int n) {
    if (n > _length) extend(n - _length);
    _length = n;
  }

  /// Makes room for [n] more and tells where the first one starts in [raw].
  int extend(int n) {
    final from = 3 * _length, size = from + 3 * n;
    if (size > raw.length) {
      raw = Float64List(max(size, 2 * raw.length))..setRange(0, from, raw);
    }
    _length += n;
    return from;
  }

  @override
  P operator [](int i) {
    RangeError.checkValidIndex(i, this, null, _length);
    return P(raw[3 * i], raw[3 * i + 1], raw[3 * i + 2]);
  }

  @override
  void operator []=(int i, P p) {
    RangeError.checkValidIndex(i, this, null, _length);
    raw[3 * i] = p.x;
    raw[3 * i + 1] = p.y;
    raw[3 * i + 2] = p.z;
  }

  @override
  void add(P element) {
    final i = extend(1);
    raw[i] = element.x;
    raw[i + 1] = element.y;
    raw[i + 2] = element.z;
  }

  @override
  void addAll(Iterable<P> iterable) => iterable.forEach(add);
}

/// The colour of each point.
class Tints extends ListBase<int> {
  Int32List raw = Int32List(0);
  int _length = 0;
  @override
  int get length => _length;
  @override
  set length(int n) {
    if (n > _length) extend(n - _length);
    _length = n;
  }

  int extend(int n) {
    final from = _length, size = from + n;
    if (size > raw.length) {
      raw = Int32List(max(size, 2 * raw.length))..setRange(0, from, raw);
    }
    _length = size;
    return from;
  }

  @override
  int operator [](int i) {
    RangeError.checkValidIndex(i, this, null, _length);
    return raw[i];
  }

  @override
  void operator []=(int i, int color) {
    RangeError.checkValidIndex(i, this, null, _length);
    raw[i] = color;
  }

  @override
  void add(int element) {
    // Making room may replace the list, so that comes first.
    final i = extend(1);
    raw[i] = element;
  }

  @override
  void addAll(Iterable<int> iterable) => iterable.forEach(add);
}

/// Triangles, as three point numbers each.
class Faces extends ListBase<Face> {
  Int32List raw = Int32List(0);
  int _length = 0;
  @override
  int get length => _length;
  @override
  set length(int n) {
    if (n > _length) extend(n - _length);
    _length = n;
  }

  int extend(int n) {
    final from = 3 * _length, size = from + 3 * n;
    if (size > raw.length) {
      raw = Int32List(max(size, 2 * raw.length))..setRange(0, from, raw);
    }
    _length += n;
    return from;
  }

  @override
  Face operator [](int i) {
    RangeError.checkValidIndex(i, this, null, _length);
    return (raw[3 * i], raw[3 * i + 1], raw[3 * i + 2]);
  }

  @override
  void operator []=(int i, Face face) {
    RangeError.checkValidIndex(i, this, null, _length);
    raw[3 * i] = face.$1;
    raw[3 * i + 1] = face.$2;
    raw[3 * i + 2] = face.$3;
  }

  @override
  void add(Face element) {
    final i = extend(1);
    raw[i] = element.$1;
    raw[i + 1] = element.$2;
    raw[i + 2] = element.$3;
  }

  @override
  void addAll(Iterable<Face> iterable) => iterable.forEach(add);
}

class _Mesh {
  final points = Points(), normals = Points();
  final colors = Tints();
  final faces = Faces();
  final cloth = <Cloth>[];

  /// Points from start to end that count as nearer than they are.
  final lifts = <({int start, int end, double by})>[];
}

/// The shirt before it is bent to a pose, for each fineness: numbers that
/// never change, and take far longer to work out than to look up.
class _Shirt {
  _Shirt(this.divisions, this.columns) {
    final (cosine, sine) = Body._circle(columns);
    for (int j = 0, k = 0; j < rows; j++) {
      final i = min(j ~/ divisions, shape.length - 2);
      final a = shape[i], b = shape[i + 1], u = j / divisions - i;
      final f = a.$1 + (b.$1 - a.$1) * u;
      final fit = (1 - f).clamp(0.0, 1.0);
      height[j] = f;
      for (int n = 0; n < columns; n++, k += 3) {
        final t = n * 2 * pi / columns;
        final wrinkle =
            .005 * fit * sin(13 * t + 6 * f) +
            .0051 * fit * cos(29 * f + 5 * sin(t * 3));
        final h = a.$3 + (b.$3 - a.$3) * u + wrinkle;
        final fold = .004 * sin(t * 5 + f * 7) * fit;
        final collar = max(0.0, f - 1.02);
        final front = max(0.0, sine[n]);
        form[k] = (a.$2 + (b.$2 - a.$2) * u + wrinkle) * cosine[n];
        form[k + 1] =
            h * sine[n] + .012 * front * exp(-pow((f - .76) / .14, 2));
        form[k + 2] = fold - .32 * collar * pow(front, 5);
      }
    }
  }
  static const shape = [
    (0.0, .196, .143),
    (.035, .19, .139),
    (.08, .182, .134),
    (.14, .169, .121),
    (.23, .16, .118),
    (.34, .155, .112),
    (.49, .168, .117),
    (.61, .177, .127),
    (.71, .191, .129),
    (.82, .2, .132),
    (.94, .225, .116),
    (1.02, .23, .104),
    (1.077, .188, .093),
    (1.12, .107, .076),
    (1.134, .079, .072),
    (1.145, .068, .067),
  ];

  /// Where each point lies on the print, then the first column once more: it
  /// is also the last, where the print ends (see [KitSheet]).
  late final at = Float32List.fromList([
    for (int j = 0; j < rows; j++)
      for (int n = 0; n < columns; n++) ...[
        n / columns,
        KitSheet.shirtTop + (shape.last.$1 - height[j]) * KitSheet.rise,
      ],
    for (int j = 0; j < rows; j++) ...[
      1,
      KitSheet.shirtTop + (shape.last.$1 - height[j]) * KitSheet.rise,
    ],
  ]);

  // The armhole: an oval on the side of the shirt, so high and so far round.
  static const holeAt = .957, holeTall = .102, holeWide = .52;

  /// The row, with its fraction, at a [height] of the shirt.
  double rowAt(double f) {
    var i = 0;
    while (i < shape.length - 2 && f > shape[i + 1].$1) {
      i++;
    }
    final a = shape[i].$1, b = shape[i + 1].$1;
    return (i + (f - a) / (b - a)) * divisions;
  }

  /// Which faces of the shirt, in the order [Body._sew] lays them, the
  /// sleeves hide: there is a hole there, as in any shirt.
  late final holes = () {
    bool within(int i, int j) {
      final t = (i % columns) * 2 * pi / columns;
      final round = min(min(t, 2 * pi - t), (t - pi).abs()) / holeWide;
      final high = (height[j] - holeAt) / holeTall;
      return round * round + high * high < .80;
    }

    return [
      for (int j = 0; j < rows - 1; j++)
        for (int i = 0; i < columns; i++) ...[
          within(i, j) && within(i + 1, j) && within(i, j + 1),
          within(i + 1, j) && within(i + 1, j + 1) && within(i, j + 1),
        ],
    ];
  }();

  final int divisions, columns;
  late final rows = (shape.length - 1) * divisions + 1;
  late final height = Float64List(rows);

  /// Half width, depth and rise of each point.
  late final form = Float64List(3 * rows * columns);
  static final fine = _Shirt(5, 72), court = _Shirt(2, 30);

  /// Its print, for each kit.
  static final prints = <(bool, bool, bool, int?, int?), Int32List>{};
}

/// A shirt as it hangs on a body in one pose.
class _Fit {
  _Fit(
    this.shirt,
    this.start,
    this.pelvis,
    this.along,
    this.yaw,
    this.turn,
    this.roll,
    this.scale,
    this.d,
  );
  final _Shirt shirt;
  final int start, d;
  final P pelvis, along;
  final double yaw, turn, roll, scale;

  double _angle(double f) => yaw * (1 - f) - turn * f * 3;

  /// Its own directions at the arms: to the wearer's right, ahead and up.
  late final (P, P, P) frame = () {
    const f = _Shirt.holeAt;
    final a = _angle(f), cy = cos(a) * d, sy = sin(a) * d;
    final cr = cos(roll * f), sr = sin(roll * f) * d;
    final x = P(cr * cy, cr * sy, sr).unit, y = P(-sy, cy);
    return (x, y, x.cross(y).unit);
  }();

  /// Moves the point at [k] of [p] out of the shirt if it is inside.
  void outside(Float64List p, int k) {
    if (along.z < .15) return;
    final ox = p[k] - pelvis.x,
        oy = p[k + 1] - pelvis.y,
        oz = p[k + 2] - pelvis.z;
    var f = oz / along.z, x = 0.0, y = 0.0, cy = 1.0, sy = 0.0, cr = 1.0;
    var sr = 0.0;
    for (int turn = 0; turn < 2; turn++) {
      if (f < 0 || f > 1.1) return;
      final a = _angle(f);
      cy = cos(a) * d;
      sy = sin(a) * d;
      cr = cos(roll * f) * scale;
      sr = sin(roll * f) * scale * d;
      final dx = ox - along.x * f, dy = oy - along.y * f;
      x = (dx * cy + dy * sy) / cr;
      y = -dx * sy + dy * cy;
      if (turn == 0) f = (oz - x * sr) / along.z;
    }
    if (f < 0 || f > 1.1) return;
    var i = 0;
    while (f > _Shirt.shape[i + 1].$1) {
      i++;
    }
    final a = _Shirt.shape[i], b = _Shirt.shape[i + 1];
    final u = (f - a.$1) / (b.$1 - a.$1);
    final w = a.$2 + (b.$2 - a.$2) * u + .004;
    final h = a.$3 + (b.$3 - a.$3) * u + .004;
    final level = sqrt(x * x / (w * w) + y * y / (h * h));
    if (level >= 1 || level < .3) return;
    final by = 1 / level - 1;
    final mx = x * by * cr, my = y * by;
    p[k] += mx * cy - my * sy;
    p[k + 1] += mx * sy + my * cy;
    p[k + 2] += x * by * sr;
  }
}

/// The sheet a kit is printed on, as wide as the shirt is round: the shirt
/// on top, opened at the right side seam with its front at a quarter, then
/// the sleeves and the legs of the shorts. A sleeve or a leg is printed
/// from its outer line to its inner one and worn the same on both halves.
abstract final class KitSheet {
  /// Sheet widths to a metre.
  static const metre = .838;

  /// From the hem to the top of the collar, in metres, over the length of
  /// the spine it is measured by.
  static const _spine = .49, rise = _spine * metre;
  static const shirtTop = .01, shirtHeight = 1.145 * _spine;

  /// Left and top of the right sleeve and leg; the left ones are [apart].
  static const sleeve = (x: .01, y: .50, wide: .185, tall: .150, apart: .20);
  static const leg = (x: .01, y: .69, wide: .264, tall: .225, apart: .29);

  /// The inside of a hem, just past its edge.
  static const inside = .012;

  /// Plain cloth of the shorts, the inside of the collar, and plain white
  /// for all that is not cloth.
  static const shorts = (x: .66, y: .80), lining = (x: .78, y: .80);
  static const blank = (x: .90, y: .80);
}

class Body {
  final Outfit? outfit;
  final int lookId;
  final bool blue, detail, woman, alternate;

  /// Seen from the stands, during play: a lighter head does.
  final bool distant;
  late final _mesh = _spare.isEmpty ? _Mesh() : _spare.removeLast();
  Points get points => _mesh.points;
  Points get normals => _mesh.normals;
  Tints get colors => _mesh.colors;
  Faces get faces => _mesh.faces;
  List<Cloth> get cloth => _mesh.cloth;
  List<({int start, int end, double by})> get lifts => _mesh.lifts;

  /// How the shirt was last put on, for the sleeves sewn to it.
  _Fit? _fit;

  /// Meshes given back by [recycle], ready for the next body.
  static final _spare = <_Mesh>[];

  /// Hands the mesh on to a later body. Only for a body drawn for the last
  /// time: from here on it is empty.
  void recycle() {
    points.length = normals.length = colors.length = faces.length = 0;
    cloth.clear();
    lifts.clear();
    if (!_spare.contains(_mesh)) _spare.add(_mesh);
  }

  Body(
    this.blue, {
    this.detail = false,
    this.distant = false,
    this.woman = false,
    this.alternate = false,
    this.outfit,
    this.lookId = 0,
  });
  int get skin => blue ? 0xb97d62 : 0xcb9271;
  int get kit => outfit?['Kit']?.body ?? (blue ? 0x185393 : 0xffd459);
  int get accent => outfit?['Kit']?.edge ?? (blue ? 0x97dfed : 0xfff1be);
  int get hair => blue ? 0x201a21 : 0x382427;
  static const shorts = 0x18202b, snow = 0xf1f6ff;
  static const up = P(0, 0, 1);
  // The seam wraps around each cross section. Vertex normals are shared
  // between adjacent rings so a tapered bone shades as a continuous surface.
  void surface(
    int count,
    int rows,
    P Function(int, double) sample,
    int Function(int, double) pigment,
  ) {
    final offset = points.length;
    for (int j = 0; j < rows; j++) {
      for (int i = 0; i < count; i++) {
        final theta = i * 2 * pi / count;
        points.add(sample(j, theta));
        colors.add(pigment(j, theta));
      }
    }
    _sew(offset, count, rows);
  }

  static final _circles = <int, (Float64List, Float64List)>{};

  /// Cosines and sines of [count] steps round a circle.
  static (Float64List, Float64List) _circle(int count) => _circles[count] ??= (
    Float64List.fromList([
      for (int i = 0; i < count; i++) cos(i * 2 * pi / count),
    ]),
    Float64List.fromList([
      for (int i = 0; i < count; i++) sin(i * 2 * pi / count),
    ]),
  );

  /// Normals and faces of the [rows] rings of [count] points at [offset].
  /// Done [again] for rings that have changed shape, it only turns the
  /// normals.
  void _sew(int offset, int count, int rows, {bool again = false}) {
    final p = points.raw;
    var n = again ? 3 * offset : normals.extend(count * rows);
    var f = again ? 0 : faces.extend(2 * count * (rows - 1));
    final normal = normals.raw, face = faces.raw;
    for (int j = 0; j < rows; j++) {
      final ring = offset + count * j;
      final above = j == rows - 1 ? 0 : count, below = j == 0 ? 0 : count;
      for (int i = 0; i < count; i++) {
        final a = ring + i, b = i + 1 == count ? ring : a + 1;
        final left = 3 * (i == 0 ? ring + count - 1 : a - 1), right = 3 * b;
        final tx = p[right] - p[left],
            ty = p[right + 1] - p[left + 1],
            tz = p[right + 2] - p[left + 2];
        final up = 3 * (a + above), down = 3 * (a - below);
        final ax = p[up] - p[down],
            ay = p[up + 1] - p[down + 1],
            az = p[up + 2] - p[down + 2];
        final x = ty * az - tz * ay,
            y = tz * ax - tx * az,
            z = tx * ay - ty * ax;
        final length = sqrt(x * x + y * y + z * z);
        final s = 1 / (length > 1e-9 ? length : 1e-9);
        normal[n++] = x * s;
        normal[n++] = y * s;
        normal[n++] = z * s;
        if (above > 0 && !again) {
          face[f++] = a;
          face[f++] = b;
          face[f++] = a + count;
          face[f++] = b;
          face[f++] = b + count;
          face[f++] = a + count;
        }
      }
    }
  }

  void bone(
    P a,
    P b,
    List<Ring> rings,
    int color, {
    int? segments,
    int Function(int, double)? paint,
  }) {
    final along = b - a, axis = along.unit;
    final x = (axis.x.abs() < .95 ? const P(1, 0) : const P(0, 1));
    final y = axis.cross(x).unit, u = y.cross(axis);
    final count = segments ?? (detail ? 18 : 12), rows = rings.length;
    final (cosine, sine) = _circle(count);
    final offset = points.length;
    var k = points.extend(count * rows), c = colors.extend(count * rows);
    final p = points.raw, tint = colors.raw;
    for (int j = 0; j < rows; j++) {
      final (f, w, h) = rings[j];
      final ox = a.x + along.x * f,
          oy = a.y + along.y * f,
          oz = a.z + along.z * f;
      for (int i = 0; i < count; i++) {
        final m = w * cosine[i], n = h * sine[i];
        p[k++] = ox + u.x * m + y.x * n;
        p[k++] = oy + u.y * m + y.y * n;
        p[k++] = oz + u.z * m + y.z * n;
        tint[c++] = paint == null ? color : paint(j, i * 2 * pi / count);
      }
    }
    _sew(offset, count, rows);
  }

  /// See [_sew].
  void sew(int offset, int count, int rows) => _sew(offset, count, rows);

  static final _fine = <(List<Ring>, int), List<Ring>>{};

  /// A printed sleeve or leg close up: more rings, each gap cut in [parts],
  /// so where two parts of a kit meet the edge is not a row of teeth.
  bool get _tailored => detail && outfit?['Kit'] != null;
  List<Ring> _cutFine(List<Ring> rings, int parts) => _tailored
      ? _fine[(rings, parts)] ??= [
          for (int j = 0; j < rings.length - 1; j++)
            for (int k = 0; k < parts; k++)
              (
                rings[j].$1 + (rings[j + 1].$1 - rings[j].$1) * k / parts,
                rings[j].$2 + (rings[j + 1].$2 - rings[j].$2) * k / parts,
                rings[j].$3 + (rings[j + 1].$3 - rings[j].$3) * k / parts,
              ),
          rings.last,
        ]
      : rings;

  static final _tubes = <(bool, int, int, bool), Float32List>{};

  /// Lays the print of a sleeve or a leg over the [count] by [rings] points
  /// just made from [start] on.
  void _dress(int start, List<Ring> rings, bool sleeve, int side) {
    if (outfit?['Kit'] == null) return;
    final count = (points.length - start) ~/ rings.length;
    final at = _tubes[(sleeve, side, count, detail)] ??= () {
      final part = sleeve ? KitSheet.sleeve : KitSheet.leg;
      final first = rings.first.$1, last = rings.last.$1;
      return Float32List.fromList([
        for (int j = 0; j < rings.length; j++)
          for (int i = 0; i < count; i++) ...[
            part.x +
                (side > 0 ? 0 : part.apart) +
                part.wide *
                    acos((cos(i * 2 * pi / count) * side).clamp(-1.0, 1.0)) /
                    pi,
            part.y +
                part.tall * (rings[j].$1 - first) / (last - first) +
                (rings[j].$1 == last && rings[j].$2 < rings[j - 1].$2 - 1e-6
                    ? KitSheet.inside
                    : 0),
          ],
      ]);
    }();
    cloth.add((start: start, at: at, shoe: false));
  }

  void oval(
    P center,
    double w,
    double depth,
    double h,
    int color, {
    int? segments,
  }) {
    final count = segments ?? (detail ? 14 : 6), rows = count ~/ 2 + 1;
    final (cosine, sine) = _circle(count);
    final offset = points.length;
    var k = points.extend(count * rows), c = colors.extend(count * rows);
    final p = points.raw, tint = colors.raw;
    for (int j = 0; j < rows; j++) {
      final a = (j / (count ~/ 2) - .5) * 3.12;
      final out = cos(a), z = center.z + h * sin(a);
      for (int i = 0; i < count; i++) {
        p[k++] = center.x + w * cosine[i] * out;
        p[k++] = center.y + depth * sine[i] * out;
        p[k++] = z;
        tint[c++] = color;
      }
    }
    _sew(offset, count, rows);
  }

  void strip(P a, P b, double radius, int color) {
    bone(
      a,
      b,
      [(0, radius, radius), (1, radius, radius)],
      color,
      segments: detail ? 8 : 5,
    );
  }

  /// Seven numbers a point: where it lies along and around the upper and the
  /// lower bone, and how much it follows the lower one.
  static final _limbs = <(Float64List, Int32List)>[];
  void limb(P a, P b, P c, bool arm, int side) {
    final (shape, triangles) =
        _limbs[(blue ? 0 : 4) + (detail ? 0 : 2) + (arm ? 0 : 1)];
    final upper = b - a, lower = c - b;
    final axis = upper.cross(lower);
    final x = axis.length > .0001 ? axis.unit : const P(1, 0);
    final y = upper.unit.cross(x), z = lower.unit.cross(x);
    final start = points.length, count = shape.length ~/ 7;
    final from = points.extend(count);
    normals.extend(count);
    colors.extend(count);
    colors.raw.fillRange(start, start + count, skin);
    final p = points.raw, normal = normals.raw;
    normal.fillRange(from, from + 3 * count, 0);
    for (int i = 0, k = from; i < shape.length; i += 7, k += 3) {
      final ux = shape[i], uy = shape[i + 1], uz = shape[i + 2];
      final lz = shape[i + 5];
      final lx = shape[i + 3] * side, ly = shape[i + 4];
      final w = shape[i + 6];
      final m = uy, n = ux * side;
      final px = a.x + upper.x * uz + y.x * m - x.x * n,
          py = a.y + upper.y * uz + y.y * m - x.y * n,
          pz = a.z + upper.z * uz + y.z * m - x.z * n;
      final qx = b.x + lower.x * lz - x.x * lx + z.x * ly,
          qy = b.y + lower.y * lz - x.y * lx + z.y * ly,
          qz = b.z + lower.z * lz - x.z * lx + z.z * ly;
      p[k] = px + (qx - px) * w;
      p[k + 1] = py + (qy - py) * w;
      p[k + 2] = pz + (qz - pz) * w;
    }
    var f = faces.extend(triangles.length ~/ 3);
    final face = faces.raw;
    for (int i = 0; i < triangles.length; i += 3) {
      final i0 = start + triangles[i],
          i1 = start + triangles[side < 0 ? i + 1 : i + 2],
          i2 = start + triangles[side < 0 ? i + 2 : i + 1];
      final u = 3 * i0, v = 3 * i1, w = 3 * i2;
      final ax = p[v] - p[u],
          ay = p[v + 1] - p[u + 1],
          az = p[v + 2] - p[u + 2];
      final bx = p[w] - p[u],
          by = p[w + 1] - p[u + 1],
          bz = p[w + 2] - p[u + 2];
      final nx = ay * bz - az * by,
          ny = az * bx - ax * bz,
          nz = ax * by - ay * bx;
      normal[u] += nx;
      normal[u + 1] += ny;
      normal[u + 2] += nz;
      normal[v] += nx;
      normal[v + 1] += ny;
      normal[v + 2] += nz;
      normal[w] += nx;
      normal[w + 1] += ny;
      normal[w + 2] += nz;
      face[f++] = i0;
      face[f++] = i1;
      face[f++] = i2;
    }
    for (int k = from; k < from + 3 * count; k += 3) {
      final x = normal[k], y = normal[k + 1], z = normal[k + 2];
      final length = sqrt(x * x + y * y + z * z);
      final s = 1 / (length > 1e-9 ? length : 1e-9);
      normal[k] = x * s;
      normal[k + 1] = y * s;
      normal[k + 2] = z * s;
    }
    final worn = outfit?[arm ? 'Sleeve' : 'Knee'];
    // The sleeve goes on the arm that holds the racket.
    if (worn == null || arm && side < 0) return;
    // How far along it a point is, as a share of its bone: the joint is at 0.
    final (top, foot) = arm ? (-.75, .60) : (-.27, .31);
    final tint = colors.raw;
    final front = (y + z).unit;
    // How far the limb reaches at each end, to close it with a strap.
    final ends = [_Reach(a, b, x, y, 1 + top), _Reach(b, c, x, z, foot)];
    var cap = 0.0;
    for (int i = 0, n = start; n < start + count; i += 7, n++) {
      final w = shape[i + 6];
      final at = (shape[i + 2] - 1) * (1 - w) + shape[i + 5] * w;
      if (at < top - .04 || at > foot + .04) continue;
      if (at > top && at < foot) {
        // A cloth of some thickness.
        final k = 3 * n;
        for (int c = 0; c < 3; c++) {
          p[k + c] += normal[k + c] * (arm ? .003 : .0055);
        }
        tint[n] = worn.body;
      }
      final q = points[n];
      if (at.abs() < .06) cap = max(cap, (q - b).dot(front));
      if ((at - top).abs() < .04) ends.first.add(q);
      if ((at - foot).abs() < .04) ends.last.add(q);
    }
    final straps = points.length;
    for (final end in ends) {
      final long = arm ? .009 : .013;
      const rows = [-1.0, -.96, -.36, -.3, .3, .36, .96, 1.0];
      final round = detail ? 40 : 14;
      final (cosine, sine) = _circle(round);
      final offset = points.length, main = worn.body, edge = worn.edge;
      var k = points.extend(round * rows.length);
      final tone = colors.extend(round * rows.length);
      final p = points.raw;
      final _Reach(:heart, :along, :left, :right, :back, :front) = end;
      final y = end.y;
      final mu = (left + right) / 2, mv = (back + front) / 2;
      final wu = (right - left) / 2, wv = (front - back) / 2;
      for (int j = 0; j < rows.length; j++) {
        final out = j == 0 || j == rows.length - 1 ? .0005 : .0035;
        final r = rows[j] * long;
        final ax = along.x * r, ay = along.y * r, az = along.z * r;
        for (int i = 0; i < round; i++) {
          final u = mu + (wu + out) * cosine[i], v = mv + (wv + out) * sine[i];
          p[k++] = heart.x + x.x * u + y.x * v + ax;
          p[k++] = heart.y + x.y * u + y.y * v + ay;
          p[k++] = heart.z + x.z * u + y.z * v + az;
        }
        colors.raw.fillRange(
          tone + j * round,
          tone + (j + 1) * round,
          j > 2 && j < 5 || arm ? edge : main,
        );
      }
      _sew(offset, round, rows.length);
    }
    lifts.add((start: straps, end: points.length, by: .006));
    if (!arm) {
      // The ring of gel, bent round the kneecap.
      final down = x.cross(front), wide = detail ? 32 : 10;
      final heart = b + front * (cap + .001);
      surface(wide, 6, (j, t) {
        final r = const [.0005, .025, .027, .034, .041, .043][j];
        final u = r * .86 * cos(t), v = r * 1.12 * sin(t);
        final high = const [.0005, .0005, .004, .0065, .004, -.003][j];
        return heart +
            x * u +
            down * v +
            front * (high - u * u / .085 - v * v / .16);
      }, (j, t) => j < 2 ? worn.body : worn.edge);
      // It faces the way the knee does.
      final from = points.length - 6 * wide;
      if (normals[from + wide].dot(front) < 0) {
        for (int k = from; k < points.length; k++) {
          normals[k] = normals[k] * -1;
        }
        final last = faces.length, face = faces.raw;
        for (int f = last - 10 * wide; f < last; f++) {
          final second = face[3 * f + 1];
          face[3 * f + 1] = face[3 * f + 2];
          face[3 * f + 2] = second;
        }
      }
      lifts.add((start: from, end: points.length, by: .022));
    }
  }

  void leg(
    P hip,
    P knee,
    P foot,
    int side,
    int d, {
    double heading = 0,
    double pitch = 0,
  }) {
    limb(hip, knee, foot, false, side);
    _short(hip, knee, side, d);

    _sock(hip, knee, foot, side);
    shoeMesh(foot, side, d, heading, pitch);
  }

  /// The sock as it sits on the leg: how far down the shin, how far aside
  /// and ahead its middle is, and its half width and depth.
  static const _knit = [
    (.632, .0095, -.0145, .0385, .0415),
    (.634, .0095, -.0145, .0428, .0458),
    (.660, .0095, -.0142, .0428, .0455),
    (.672, .0095, -.0140, .0412, .0445),
    (.684, .0095, -.0138, .0408, .0440),
    (.760, .0090, -.0125, .0365, .0415),
    (.840, .0070, -.0110, .0320, .0390),
    (.910, .0035, -.0105, .0295, .0355),
    (.970, .0010, -.0105, .0285, .0325),
    (1.030, .0, -.0100, .0270, .0300),
  ];

  void _sock(P hip, P knee, P foot, int side) {
    // The same directions as in [limb], so it follows the calf.
    final lower = foot - knee, axis = (knee - hip).cross(lower);
    final x = axis.length > .0001 ? axis.unit : const P(1, 0);
    final z = lower.unit.cross(x);
    final count = detail ? 32 : 12, parts = detail ? 3 : 1;
    final (cosine, sine) = _circle(count);
    final rows = (_knit.length - 1) * parts + 1, start = points.length;
    var k = points.extend(count * rows), c = colors.extend(count * rows);
    final p = points.raw, tint = colors.raw;
    for (int j = 0; j < rows; j++) {
      final n = min(j ~/ parts, _knit.length - 2), u = j / parts - n;
      final a = _knit[n], b = _knit[n + 1];
      double at(double from, double to) => from + (to - from) * u;
      final o =
          knee +
          lower * at(a.$1, b.$1) -
          x * (at(a.$2, b.$2) * side) +
          z * at(a.$3, b.$3);
      final wide = at(a.$4, b.$4), deep = at(a.$5, b.$5);
      final brace = outfit?['Ankle'];
      final tone = brace != null && n >= 4
          ? (n == 5 ? brace.edge : brace.body)
          : n == 3 && (parts == 1 || u > 0) || n == 4 && u == 0
          ? kit
          : snow;
      for (int i = 0; i < count; i++) {
        final s = cosine[i] * wide, t = sine[i] * deep;
        p[k++] = o.x + x.x * s + z.x * t;
        p[k++] = o.y + x.y * s + z.y * t;
        p[k++] = o.z + x.z * s + z.z * t;
        tint[c++] = tone;
      }
    }
    _sew(start, count, rows);
    // Its cuff lies over the skin; further down it is inside the shoe.
    lifts.add((start: start, end: start + count * (5 * parts + 1), by: .010));
  }

  void shoeMesh(P foot, int side, int d, double heading, double pitch) {
    final flat = P(side * d * .29, d.toDouble()).unit.yaw(heading);
    placeShoe(
      foot,
      side,
      flat * cos(pitch) - up * sin(pitch),
      up * cos(pitch) + flat * sin(pitch),
    );
  }

  /// A shoe on the joint of a [foot], its toe [forward] and its top [above].
  void placeShoe(P foot, int side, P forward, P above) {
    final shoe = outfit?['Shoes'];
    final last = ShoeLast.of(
      shoe?.shape ?? 'Glide',
      !detail
          ? 0
          : outfit?['Kit'] == null && shoe != null
          ? 2
          : 1,
      dials: shoe?.dials ?? false,
    );
    final outer = forward.cross(above) * side.toDouble();
    final floor = foot - above * .064;
    final start = points.length, count = last.points.length ~/ 3;
    final from = points.extend(count);
    normals.extend(count);
    colors.extend(count);
    final p = points.raw, n = normals.raw, tint = colors.raw;
    final a = last.points, b = last.normals;
    final ox = outer.x, oy = outer.y, oz = outer.z;
    final fx = forward.x, fy = forward.y, fz = forward.z;
    final ux = above.x, uy = above.y, uz = above.z;
    for (int k = 0, i = from; k < a.length; k += 3, i += 3) {
      final x = a[k], y = a[k + 1], z = a[k + 2];
      p[i] = floor.x + ox * x + fx * y + ux * z;
      p[i + 1] = floor.y + oy * x + fy * y + uy * z;
      p[i + 2] = floor.z + oz * x + fz * y + uz * z;
      final s = b[k], t = b[k + 1], u = b[k + 2];
      n[i] = ox * s + fx * t + ux * u;
      n[i + 1] = oy * s + fy * t + uy * u;
      n[i + 2] = oz * s + fz * t + uz * u;
    }
    if (shoe != null || outfit?['Kit'] != null) {
      cloth.add((
        start: start,
        at: side > 0 ? last.right : last.left,
        shoe: true,
      ));
    } else {
      // Only plain colours: white shoes with a touch of the kit.
      final paints = [snow, kit, snow, 0x1b212b, 0x465163];
      for (int k = 0; k < count; k++) {
        tint[start + k] = paints[last.paints[k]];
      }
    }
    for (final (start: first, :end, :by) in last.lifts) {
      if (by != 0) lifts.add((start: start + first, end: start + end, by: by));
    }
    // The left shoe is the right one in a mirror, so its faces turn over.
    final sides = last.faces, at = faces.extend(sides.length ~/ 3);
    final face = faces.raw, second = side > 0 ? 1 : 2, third = 3 - second;
    for (int k = 0; k < sides.length; k += 3) {
      face[at + k] = start + sides[k];
      face[at + k + 1] = start + sides[k + second];
      face[at + k + 2] = start + sides[k + third];
    }
  }

  /// One leg of the shorts.
  void _short(P hip, P knee, int side, int d) {
    const rings = [
      (-.067, .059, .078),
      (0.0, .084, .094),
      (.26, .094, .103),
      (.4, .095, .106),
      (.46, .095, .106),
      (.49, .096, .105),
      (.503, .097, .104),
      (.52, .097, .104),
      (.52, .07, .073),
    ];
    final start = points.length;
    bone(
      hip,
      knee,
      _cutFine(rings, 4),
      shorts,
      segments: _tailored ? 48 : null,
      paint: (j, t) => j == 6
          ? kit
          : cos(t) * side * d > .93
          ? 0x334266
          : shorts,
    );
    final cut = _cutFine(rings, 4);
    _dress(start, cut, false, side);
    final leg = (start: start, cut: cut, hip: hip, knee: knee, side: side);
    if (_firstLeg case final other?) {
      _firstLeg = null;
      final across = (hip - other.hip) * side.toDouble();
      final middle = hip.mix(other.hip, .5);
      _join(other, middle, across.unit);
      _join(leg, middle, across.unit);
    } else {
      _firstLeg = leg;
    }
  }

  _Leg? _firstLeg;

  /// How far the thighs have swung from hanging straight, 0 to 1.
  double _stride = 0;

  /// Closes the inside of a leg of the shorts against the [middle], where
  /// it meets the other one in a seam, down to the crotch. Below that the
  /// legs part.
  void _join(_Leg leg, P middle, P across) {
    final (:start, :cut, :hip, :knee, :side) = leg;
    final rows = cut.length;
    final count = _tailored
        ? 48
        : detail
        ? 18
        : 12;
    final out = across * side.toDouble(), along = knee - hip;
    // The thigh as seen from the side: the seam swings with it.
    final down = (along - out * along.dot(out)).unit;
    final ahead = down.cross(across);
    _stride = max(_stride, ((-down.z - .92) / -.22).clamp(0.0, 1.0));
    final weights = Float64List(count * rows), p = points.raw;
    for (int j = 0; j < rows; j++) {
      final (f, w, h) = cut[j];
      final u = ((f - .19) / .21).clamp(0.0, 1.0);
      final close = 1 - u * u * (3 - 2 * u);
      if (f > .5) break;
      final centre = hip + along * f, far = (centre - middle).dot(out);
      for (int i = 0, k = 3 * (start + j * count); i < count; i++, k += 3) {
        final px = p[k] - centre.x,
            py = p[k + 1] - centre.y,
            pz = p[k + 2] - centre.z;
        final x = px * out.x + py * out.y + pz * out.z;
        if (x >= 0) continue;
        final y = px * ahead.x + py * ahead.y + pz * ahead.z;
        // From the front (or the back) of the thigh round to its inside.
        final round = atan2(-x / w, y.abs() / h) / (pi / 2);
        // First flat to the seam, then back along it.
        final flat = min(1.0, round / .62);
        final deep = max(0.0, (round - .62) / .38);
        final nx = -far * flat;
        final ny = y.sign * h * (1 - .05 * flat * flat) * (1 - deep);
        final s = nx - x, t = ny - y;
        p[k] += (out.x * s + ahead.x * t) * close;
        p[k + 1] += (out.y * s + ahead.y * t) * close;
        p[k + 2] += (out.z * s + ahead.z * t) * close;
        weights[j * count + i] = max(close, .5) * (1 - deep);
      }
    }
    // Over the skin of the thigh, and under the hem of the shirt.
    lifts.add((
      start: start,
      end: start + count * rows,
      by: detail ? .010 : .030,
    ));
    _sew(start, count, rows, again: true);
    final normal = normals.raw;
    // The cloth runs on over the seam, with only a soft crease there.
    for (int i = 0; i < weights.length; i++) {
      if (weights[i] == 0) continue;
      final k = 3 * (start + i);
      final nx = normal[k], ny = normal[k + 1], nz = normal[k + 2];
      final inward = nx * out.x + ny * out.y + nz * out.z;
      if (inward < 0) {
        final s = inward * .88 * weights[i];
        final x = nx - out.x * s, y = ny - out.y * s, z = nz - out.z * s;
        final length = sqrt(x * x + y * y + z * z);
        final one = 1 / (length > 1e-9 ? length : 1e-9);
        normal[k] = x * one;
        normal[k + 1] = y * one;
        normal[k + 2] = z * one;
      }
    }
  }

  void _sleeve(P shoulder, P elbow, int side) {
    final sleeveStart = points.length;
    const rings = [
      (-.157, .014, .014),
      (-.115, .047, .048),
      (-.055, .067, .069),
      (.034, .073, .076),
      (.19, .071, .075),
      (.35, .067, .07),
      (.4, .065, .067),
      (.425, .064, .066),
      (.425, .043, .043),
    ];
    final cut = _cutFine(rings, 5), rows = cut.length;
    final count = _tailored
        ? 54
        : detail
        ? 18
        : 12;
    final (cosine, sine) = _circle(count);
    final along = elbow - shoulder, axis = along.unit;
    final x = axis.x.abs() < .95 ? const P(1, 0) : const P(0, 1);
    final v = axis.cross(x).unit, u = v.cross(axis);
    final fit = _fit!, shirt = fit.shirt, columns = shirt.columns;

    // Sewn into the armhole. Turning the arm straight out to the side by the
    // shortest way tells which point of the hole each line of it comes from.
    final (right, ahead, above) = fit.frame;
    final out = right * side.toDouble();
    final hinge = axis.cross(out), bend = 1 / max(.12, 1 + axis.dot(out));
    P turned(P e) {
      final once = hinge.cross(e);
      return e + once + hinge.cross(once) * bend;
    }

    final u0 = turned(u), v0 = turned(v);
    final u1 = u0.dot(above), v1 = v0.dot(above);
    final u2 = u0.dot(ahead), v2 = v0.dot(ahead);
    // Reads what the shirt has there into [to] at [at].
    void on(Float64List of, double high, double round, Float64List to, int at) {
      final row = shirt.rowAt(_Shirt.holeAt + _Shirt.holeTall * high);
      final t = side > 0
          ? _Shirt.holeWide * round
          : pi - _Shirt.holeWide * round;
      final c = (t / (2 * pi) * columns) % columns;
      final j = row.floor(), i = c.floor() % columns, k = (i + 1) % columns;
      final a = fit.start + j * columns, b = a + columns;
      final s = c - c.floor(), r = row - j;
      final ai = 3 * (a + i), ak = 3 * (a + k);
      final bi = 3 * (b + i), bk = 3 * (b + k);
      for (int m = 0; m < 3; m++) {
        final low = of[ai + m], next = of[bi + m];
        final near = low + (of[ak + m] - low) * s;
        final over = next + (of[bk + m] - next) * s;
        to[at + m] = near + (over - near) * r;
      }
    }

    // From here on down it is a tube round the arm.
    const sewn = .35;
    final first = cut.first.$1;
    final (_, wide, deep) = cut.firstWhere((r) => r.$1 >= sewn - 1e-9);
    points.extend(count * rows);
    final c = colors.extend(count * rows), tint = colors.raw;
    for (int j = 0; j < rows; j++) {
      final tone = j == 6
          ? accent
          : j < 4
          ? (blue ? 0x10325a : 0x49304a)
          : kit;
      tint.fillRange(c + j * count, c + (j + 1) * count, tone);
    }
    final p = points.raw, shade = normals.raw;
    final edges = Float64List(3 * count), q = Float64List(9);
    for (int i = 0; i < count; i++) {
      final ci = cosine[i], si = sine[i];
      final ex = u.x * ci, ey = u.y * ci, ez = u.z * ci;
      final nx = v.x * si, ny = v.y * si, nz = v.z * si;
      var high = u1 * ci + v1 * si;
      var round = u2 * ci + v2 * si;
      final size = max(.2, sqrt(high * high + round * round));
      high /= size;
      round /= size;
      on(p, high, round, q, 0);
      on(shade, high, round, edges, 3 * i);
      q[3] = shoulder.x + along.x * sewn + ex * wide + nx * deep;
      q[4] = shoulder.y + along.y * sewn + ey * wide + ny * deep;
      q[5] = shoulder.z + along.z * sewn + ez * wide + nz * deep;
      fit.outside(q, 3);
      final fx = q[0], fy = q[1], fz = q[2], tx = q[3], ty = q[4], tz = q[5];
      // It leaves the shirt the way the shirt runs, where that is its way.
      final sx = tx - fx, sy = ty - fy, sz = tz - fz;
      final far = sqrt(sx * sx + sy * sy + sz * sz), each = 1 / far;
      final wx = sx * each, wy = sy * each, wz = sz * each;
      on(p, high * .8, round * .8, q, 6);
      var gx = q[6] - fx, gy = q[7] - fy, gz = q[8] - fz;
      final flow = 1 / max(1e-9, sqrt(gx * gx + gy * gy + gz * gz));
      gx *= flow;
      gy *= flow;
      gz *= flow;
      final keep = max(0.0, gx * wx + gy * wy + gz * wz);
      var lx = wx + (gx - wx) * keep,
          ly = wy + (gy - wy) * keep,
          lz = wz + (gz - wz) * keep;
      final leave = 1 / max(1e-9, sqrt(lx * lx + ly * ly + lz * lz));
      final pull = far * 1.25, reach = far * .8;
      lx = lx * leave * pull;
      ly = ly * leave * pull;
      lz = lz * leave * pull;
      final rx = axis.x * reach, ry = axis.y * reach, rz = axis.z * reach;
      // Over the hole there is no shirt to keep clear of.
      final open = _share(1.6 * high + .3);
      for (int j = 0, k = 3 * (sleeveStart + i); j < rows; j++) {
        final (f, w, h) = cut[j];
        final double x, y, z;
        if (f < sewn - 1e-9) {
          final s = (f - first) / (sewn - first), s2 = s * s, s3 = s2 * s;
          final a = 2 * s3 - 3 * s2 + 1, b = s3 - 2 * s2 + s;
          final c = 3 * s2 - 2 * s3, d = s3 - s2;
          x = fx * a + lx * b + tx * c + rx * d;
          y = fy * a + ly * b + ty * c + ry * d;
          z = fz * a + lz * b + tz * c + rz * d;
        } else {
          x = shoulder.x + along.x * f + ex * w + nx * h;
          y = shoulder.y + along.y * f + ey * w + ny * h;
          z = shoulder.z + along.z * f + ez * w + nz * h;
        }
        p[k] = x;
        p[k + 1] = y;
        p[k + 2] = z;
        if (j > 0) {
          fit.outside(p, k);
          if (f < sewn) {
            p[k] += (x - p[k]) * open;
            p[k + 1] += (y - p[k + 1]) * open;
            p[k + 2] += (z - p[k + 2]) * open;
          }
        }
        k += 3 * count;
      }
    }
    _sew(sleeveStart, count, rows);
    // The light runs on over the seam.
    final normal = normals.raw;
    for (int j = 0; j < rows; j++) {
      final s = (cut[j].$1 - first) / (sewn - first);
      if (s > .8) break;
      final u = s / .8, keep = 1 - u * u * (3 - 2 * u);
      for (int m = 0, k = 3 * (sleeveStart + j * count); m < 3 * count;) {
        final nx = normal[k], ny = normal[k + 1], nz = normal[k + 2];
        final mx = edges[m], my = edges[m + 1], mz = edges[m + 2];
        final w = keep * _share(2 * (nx * mx + ny * my + nz * mz));
        final x = nx + (mx - nx) * w,
            y = ny + (my - ny) * w,
            z = nz + (mz - nz) * w;
        final length = sqrt(x * x + y * y + z * z);
        final one = 1 / (length > 1e-9 ? length : 1e-9);
        normal[k] = x * one;
        normal[k + 1] = y * one;
        normal[k + 2] = z * one;
        m += 3;
        k += 3;
      }
    }
    lifts.add((
      start: sleeveStart,
      end: points.length,
      by: detail ? .010 : .022,
    ));
    _dress(sleeveStart, cut, true, side);
  }

  /// The kit with nobody in it, standing at the origin: the shirt and, with
  /// [bottoms], the shorts under it. Its neck shows the lining of the back.
  void garment({bool bottoms = true}) {
    const zero = P(0, 0);
    if (bottoms) {
      for (final s in [-1, 1]) {
        _short(P(s * .102, 0, .01), P(s * .150, .02, -.42), s, 1);
      }
    }
    final from = points.length;
    torso(
      zero,
      const P(0, 0, .52),
      zero,
      1,
      0,
      shirtOnly: !bottoms,
      empty: true,
    );
    final columns = _Shirt.fine.columns, rows = _Shirt.fine.rows;
    final shirt = _mesh.cloth.last.start;
    assert(shirt >= from);
    final low = 11 * _Shirt.fine.divisions, start = points.length;
    for (int j = low; j < rows; j++) {
      for (int i = 0; i < columns; i++) {
        final at = shirt + j * columns + i, n = normals[at];
        points.add(points[at] - n * .0035);
        normals.add(n * -1);
        colors.add(accent);
      }
    }
    for (int j = 0; j < rows - low - 1; j++) {
      for (int i = 0; i < columns; i++) {
        final a = start + j * columns + i;
        final b = start + j * columns + (i + 1) % columns;
        faces
          ..add((a, a + columns, b))
          ..add((b, a + columns, b + columns));
      }
    }
    _mesh.cloth.add((
      start: start,
      at: _seat(points.length - start, KitSheet.lining),
      shoe: false,
    ));
    for (final s in [-1, 1]) {
      _sleeve(P(s * .201, 0, .52), P(s * .345, -.01, .245), s);
    }
  }

  // The arena depth-sorts the two offered hands together during contact.
  ({P wrist, P axis, double curl})? offeredHand;

  static P gripOffset(P axis, double side) =>
      axis.cross(up).unit * (.022 * side) - axis * .068;

  // The wrist is the end of the forearm. Build the hand beyond it, with
  // the thumb uppermost when offered and the fingers closing into the palm.
  void openHand(P wrist, P forward, double side, int tone, double curl) {
    final axis = forward.unit;
    final lateral = axis.flat.length < .02
        ? const P(1, 0)
        : axis.cross(up).unit;
    final thumb = lateral.cross(axis);
    final inside = lateral * -side;
    const rings = [
      (-.025, .010, .010),
      (-.015, .022, .022),
      (-.005, .024, .024),
      (.014, .030, .027),
      (.042, .037, .024),
      (.068, .042, .021),
      (.083, .040, .017),
      (.091, .035, .013),
      (.094, .026, .004),
    ];
    surface(12, rings.length, (i, angle) {
      final (length, width, thickness) = rings[i];
      return wrist +
          axis * length +
          thumb * (width * cos(angle)) +
          lateral * (thickness * sin(angle));
    }, (_, _) => tone);

    // A continuous tapered surface avoids gaps at the bent knuckles.
    void digit(P root, P joint, P tip, double radius) {
      final first = (joint - root).unit, last = (tip - joint).unit;
      final middle = (first + last).unit;
      final normal = first.cross(last);
      final across = normal.length > .001 ? normal.unit : thumb;
      final centres = [
        root,
        joint - first * .005,
        joint,
        joint + last * .005,
        tip - last * radius * .65,
        tip,
      ];
      final axes = [first, first, middle, last, last, last];
      const profile = [1.0, .97, 1.0, .94, .80, .21];
      surface(7, centres.length, (i, angle) {
        final tangent = axes[i].cross(across);
        return centres[i] +
            (across * cos(angle) + tangent * sin(angle)) *
                (radius * profile[i]);
      }, (_, _) => tone);
    }

    const lengths = [.074, .082, .076, .060];
    for (int i = 0; i < 4; i++) {
      final offset = .030 - i * .020;
      final root = wrist + axis * (i == 3 ? .074 : .081) + thumb * offset;
      final bend = .10 + (.58 + .04 * i) * curl;
      final joint =
          root +
          (axis * cos(bend) + inside * sin(bend)) * (lengths[i] * .53) +
          thumb * (offset * .19 * (1 - curl));
      final hook = 2.90 * bend;
      final tip =
          joint + (axis * cos(hook) + inside * sin(hook)) * (lengths[i] * .47);
      digit(root, joint, tip, i == 3 ? .0086 : .0096);
    }
    final base = wrist + axis * .026 + thumb * .022 + inside * .007;
    final joint = base + axis * .025 + thumb * .025 + inside * .013;
    digit(
      base,
      joint,
      joint + axis * .023 + inside * .028 - thumb * (.010 * curl),
      .014,
    );
  }

  void arm(
    P shoulder,
    P elbow,
    P wrist,
    int d, {
    int side = 1,
    P? gripAxis,
    P? handAxis,
    double curl = 0,
    bool showGrip = false,
    bool joinHands = false,
    P? thumbFace,
    double pinch = 0,
  }) {
    limb(shoulder, elbow, wrist, true, side);
    _sleeve(shoulder, elbow, side);
    bone(elbow, wrist, const [
      (.71, .031, .032),
      (.91, .028, .03),
      (1, .026, .026),
    ], skin);
    wristwear(elbow, wrist, side, closing: handAxis != null || showGrip);
    if (handAxis != null) {
      oval(wrist, .027, .027, .027, skin, segments: 10);
      if (joinHands) {
        offeredHand = (wrist: wrist, axis: handAxis, curl: curl);
      } else {
        openHand(wrist, handAxis, side.toDouble(), skin, curl);
      }
      return;
    }
    if (gripAxis != null) {
      // The grip passes through the palm. Wrap the fingers about the shaft
      // in the plane of the forearm, including during wrist rotation.
      bone(wrist, wrist + gripAxis, const [
        (-.041, .022, .022),
        (-.026, .037, .037),
        (.025, .036, .036),
        (.043, .022, .022),
      ], skin);
      if (thumbFace != null) {
        // Seat the thumb along the bevel behind the strings. Keep the
        // index finger toward the cone and the little finger at the butt.
        final bevel = gripAxis.cross(thumbFace);
        if (bevel.length > .01) {
          final edge = bevel.unit;
          final pad = gripAxis.cross(edge);
          final base = wrist + pad * .024 + edge * .018;
          final end = wrist + pad * .020 + gripAxis * .063;
          strip(base, end, .014, skin);
          if (detail) {
            oval(end, .013, .013, .013, skin);
            for (int i = 0; i < 4; i++) {
              final finger = wrist + gripAxis * (.031 - i * .02) - pad * .029;
              strip(finger - edge * .022, finger + edge * .022, .01, skin);
            }
          }
          return;
        }
      }
      if (detail || showGrip) {
        final forearm = (wrist - elbow).unit;
        final across = gripAxis.cross(forearm);
        final side = across.length > .01
            ? across.unit
            : gripAxis
                  .cross(gripAxis.x.abs() < .95 ? const P(1, 0) : const P(0, 1))
                  .unit;
        final front = side.cross(gripAxis);
        for (int i = 0; i < 4; i++) {
          final knuckle = wrist + gripAxis * (.032 - i * .02) + front * .029;
          strip(knuckle - side * .021, knuckle + side * .021, .01, skin);
        }
        strip(
          wrist - side * .033,
          wrist + gripAxis * .041 + front * .018,
          .014,
          skin,
        );
      }
      return;
    }
    oval(wrist, .036, .04, .047 - .009 * pinch, skin, segments: 10);
    if (pinch > 0) {
      // The index and thumb straddle one edge of the feather skirt.
      for (final sign in [-1, 1]) {
        final root = wrist + P(.018, .023 * sign, -.003);
        final tip =
            wrist + P(.021 + .031 * pinch, sign * (.024 - .014 * pinch), -.017);
        strip(root, tip, .011, skin);
        oval(tip, .011, .011, .011, skin);
      }
      return;
    }
    if (detail) {
      for (int i = 0; i < 4; i++) {
        final start = wrist + P(.026 * d, .021 * d, .031 - i * .019);
        strip(start, start + P(-.042 * d, .012 * d, -.004), .01, skin);
      }
      oval(wrist + P(.027 * d, .017 * d, .021), .016, .02, .032, skin);
    }
  }

  /// What the wrists wear: bands on both, and a smart band in place of the
  /// one on the free arm.
  void wristwear(P elbow, P wrist, int side, {bool closing = false}) {
    final free = outfit?['Smartband'], smart = side < 0 ? free : null;
    final band = outfit?['Wristband'];
    final rings = smart != null
        ? const <Ring>[
            (.800, .033, .034),
            (.803, .0365, .0375),
            (.862, .036, .037),
            (.865, .033, .034),
          ]
        : band != null
        ? const <Ring>[
            (.68, .037, .039),
            (.70, .0385, .0405),
            (.762, .0385, .040),
            (.766, .0385, .040),
            (.812, .0375, .039),
            (.816, .0375, .039),
            (.885, .0355, .0365),
            (.91, .033, .034),
          ]
        : const <Ring>[
            (.68, .037, .039),
            (.72, .038, .04),
            (.88, .034, .035),
            (.91, .033, .034),
          ];
    final first = points.length;
    bone(
      elbow,
      wrist,
      closing
          ? [
              (rings.first.$1 - .006, .029, .029),
              for (final (t, w, h) in rings) (t, w + .005, h + .005),
              (rings.last.$1 + .006, .025, .025),
            ]
          : rings,
      snow,
      segments: closing ? 18 : null,
      paint: (j, t) {
        if (closing) j = (j - 1).clamp(0, rings.length - 1);
        if (smart != null) return smart.body;
        if (band != null) return j == 3 || j == 4 ? band.edge : band.body;
        return j == 1 ? kit : snow;
      },
    );
    if (band != null || smart != null) {
      lifts.add((start: first, end: points.length, by: .005));
    }
    if (smart == null) return;
    // Its screen, on the back of the wrist.
    final way = (wrist - elbow).unit;
    var out = P(side.toDouble(), 0, .35);
    out = (out - way * out.dot(way)).unit;
    final heart = elbow.mix(wrist, .8325) + out * (closing ? .043 : .0385);
    final start = points.length;
    final round = detail ? 20 : 8;
    oval(const P(0, 0), .0185, .0045, .025, smart.body, segments: round);
    oval(const P(0, .0022), .014, .0036, .020, smart.edge, segments: round);
    // Turned from upright and facing forward to the arm.
    final aside = way.cross(out);
    for (int k = start; k < points.length; k++) {
      final p = points[k], n = normals[k];
      points[k] = heart + aside * p.x + out * p.y + way * p.z;
      normals[k] = aside * n.x + out * n.y + way * n.z;
    }
    lifts.add((start: start, end: points.length, by: .012));
  }

  void torso(
    P pelvis,
    P chest,
    P head,
    int d,
    double turn, {
    double hipYaw = 0,
    double roll = 0,
    double look = 0,
    double headYaw = 0,
    bool shirtOnly = false,
    bool empty = false,
  }) {
    if (!shirtOnly) {
      final hips = points.length;
      oval(
        pelvis - const P(0, 0, .023),
        .172,
        // Inside the shorts, which close over it, until a lunge opens them:
        // then it is their seat.
        .070 + .034 * _stride,
        .048 + .054 * _stride,
        shorts,
        segments: _tailored ? 56 : null,
      );
      if (outfit?['Kit'] != null) {
        _mesh.cloth.add((
          start: hips,
          at: _seat(points.length - hips, KitSheet.shorts),
          shoe: false,
        ));
        // Lit like the front of the shorts, not like the underside of a ball.
        for (int i = hips; i < points.length; i++) {
          final n = normals[i];
          normals[i] = P(n.x, n.y, n.z * .15).unit;
        }
      }
    }
    final scale = (blue ? 1.0 : 1.045) * (woman ? .93 : 1.0);
    final shirt = detail ? _Shirt.fine : _Shirt.court;
    final divisions = shirt.divisions, columns = shirt.columns;
    final count = columns * shirt.rows, back = points.length;
    final worn = outfit?['Kit'];
    final print =
        _Shirt.prints[(blue, alternate, detail, worn?.body, worn?.edge)] ??=
            _print(shirt);
    colors.extend(count);
    colors.raw.setAll(back, print);
    points.extend(count);
    final p = points.raw;
    final along = chest - pelvis, form = shirt.form;
    for (int j = 0, k = 0, n = 3 * back; j < shirt.rows; j++) {
      final f = shirt.height[j];
      final cr = cos(roll * f) * scale, sr = sin(roll * f) * scale;
      final angle = hipYaw * (1 - f) - turn * f * 3;
      final cy = cos(angle) * d, sy = sin(angle) * d;
      final ox = pelvis.x + along.x * f,
          oy = pelvis.y + along.y * f,
          oz = pelvis.z + along.z * f;
      for (int i = 0; i < columns; i++, k += 3) {
        final x = form[k] * cr, y = form[k + 1];
        p[n++] = ox + x * cy - y * sy;
        p[n++] = oy + x * sy + y * cy;
        p[n++] = oz + (form[k] * sr + form[k + 2]) * d;
      }
    }
    _sew(back, columns, shirt.rows);
    if (outfit?['Kit'] != null) _open(back, shirt);
    _fit = _Fit(shirt, back, pelvis, along, hipYaw, turn, roll, scale, d);
    // The hem hangs over the shorts, however the legs move under it.
    for (int j = 0; j < shirt.rows && shirt.height[j] < .4; j++) {
      lifts.add((
        start: back + j * columns,
        end: back + (j + 1) * columns,
        by: (detail ? .030 : .112) * (1 - pow(shirt.height[j] / .4, 2)),
      ));
    }
    // The collar lies round the neck, which never shows through it.
    for (int j = shirt.rows - 1; shirt.height[j] > 1.04; j--) {
      lifts.add((
        start: back + j * columns,
        end: back + (j + 1) * columns,
        by: (detail ? .022 : .034) * min(1, (shirt.height[j] - 1.04) / .05),
      ));
    }
    // Take out what the sleeves hide.
    final sides = shirt.holes, tri = faces.raw;
    final base = faces.length - sides.length;
    var kept = base;
    for (int i = 0; i < sides.length; i++) {
      if (sides[i]) continue;
      final a = 3 * (base + i), b = 3 * kept++;
      tri[b] = tri[a];
      tri[b + 1] = tri[a + 1];
      tri[b + 2] = tri[a + 2];
    }
    faces.length = kept;
    if (shirtOnly || empty) return;
    // Small heat-transfer name and country lettering follows the fabric.
    P cloth(double x, double row) {
      final u = columns * (.75 + x / (2 * pi * .193)), v = row * divisions;
      final i = back + u.floor() + v.floor() * columns;
      P sample(int i) => points[i] + normals[i] * .0028;
      return sample(i)
          .mix(sample(i + 1), u % 1)
          .mix(sample(i + columns).mix(sample(i + columns + 1), u % 1), v % 1);
    }

    void letter(List<int> glyph, double x, double y, double size) {
      for (int h = 0; h < 5; h++) {
        for (int w = 0; w < 3; w++) {
          if ((glyph[h] & (4 >> w)) == 0) continue;
          final l = x + w * size, r = l + size;
          final top = y - h * size * 16, bottom = top - size * 16;
          final i = points.length;
          points.addAll([
            cloth(l, top),
            cloth(r, top),
            cloth(l, bottom),
            cloth(r, bottom),
          ]);
          for (int k = 0; k < 4; k++) {
            normals.add(const P(0, -1));
            colors.add(snow);
          }
          faces.add((i, i + 2, i + 1));
          faces.add((i + 1, i + 2, i + 3));
        }
      }
    }

    if (outfit == null) {
      letter(const [5, 5, 5, 5, 2], -.064, 10.1, .0115);
      letter(const [7, 2, 2, 2, 7], -.018, 10.1, .0115);
      letter(const [7, 4, 6, 4, 7], .028, 10.1, .0115);
    }
    final start = points.length;
    face(head, d);
    final cy = cos(headYaw), sy = sin(headYaw);
    final cl = cos(look), sl = sin(look);
    final jaw = lookId == 0 ? .0 : ((lookId % 11) - 5) * .022;
    final crown = lookId == 0 ? .0 : (((lookId * 5) % 9) - 4) * .014;
    final cheek = lookId == 0 ? .0 : ((lookId * 3 % 7) - 3) * .011;
    final at = points.raw, normal = normals.raw;
    for (int i = 3 * start; i < 3 * points.length; i += 3) {
      var x = at[i] - head.x, z = at[i + 2] - head.z;
      final y = at[i + 1] - head.y;
      if (lookId != 0) {
        final mid = (1 - (z + .03).abs() / .055).clamp(.0, 1.0);
        final lower = (-z / .09).clamp(.0, 1.0);
        x *= 1 + jaw * lower + cheek * mid;
        z *= 1 + crown;
      }
      final anchor = _share((-z - .123) / .079);
      final ty = y * cl - z * sl;
      final px = head.x + x * cy - ty * sy,
          py = head.y + x * sy + ty * cy,
          pz = head.z + z * cl + y * sl;
      at[i] = px + (chest.x + x - px) * anchor;
      at[i + 1] = py + (chest.y + y + .03 - py) * anchor;
      at[i + 2] = pz + (chest.z + .017 - pz) * anchor;
      final nx = normal[i], ny = normal[i + 1], nz = normal[i + 2];
      final tn = ny * cl - nz * sl;
      normal[i] = nx * cy - tn * sy;
      normal[i + 1] = nx * sy + tn * cy;
      normal[i + 2] = nz * cl + ny * sl;
    }
  }

  static final _seats = <(int, ({double x, double y})), Float32List>{};

  /// [count] points that all lie on one plain spot of the print.
  static Float32List _seat(int count, ({double x, double y}) spot) =>
      _seats[(count, spot)] ??= Float32List.fromList([
        for (int i = 0; i < count; i++) ...[spot.x, spot.y],
      ]);

  /// Lays the print over the shirt that starts at [back]. The seam gets
  /// points of its own, since the print ends there and begins again.
  void _open(int back, _Shirt shirt) {
    final columns = shirt.columns, rows = shirt.rows;
    final edge = points.length;
    final p = points.extend(rows), n = normals.extend(rows);
    final c = colors.extend(rows);
    for (int j = 0; j < rows; j++) {
      final from = back + j * columns;
      for (int k = 0; k < 3; k++) {
        points.raw[p + 3 * j + k] = points.raw[3 * from + k];
        normals.raw[n + 3 * j + k] = normals.raw[3 * from + k];
      }
      colors.raw[c + j] = colors.raw[from];
    }
    // The last two faces of each row close the ring (see [_sew]).
    final face = faces.raw;
    final first = 3 * (faces.length - 2 * columns * (rows - 1));
    for (int j = 0; j < rows - 1; j++) {
      final f = first + 6 * (columns * (j + 1) - 1);
      face[f + 1] = face[f + 3] = edge + j;
      face[f + 4] = edge + j + 1;
    }
    cloth.add((start: back, at: shirt.at, shoe: false));
  }

  Int32List _print(_Shirt shirt) {
    int pigment(int j, double t) {
      final row = j / shirt.divisions;
      final side = cos(t).abs();
      if (row >= 14) return row >= 15 ? shorts : accent;
      if (row < 1 || side > .956) return shorts;
      if (row > 11.6 || side > .88) return blue ? 0x10325a : 0x49304a;
      final fabric = outfit?['Kit'];
      if (fabric != null) {
        // Until its print is ready (see kit_print.dart).
        return kit;
      }
      if (alternate && row > 6.9 && row < 8.3) {
        return blue ? 0x4ac4de : 0xf68c43;
      }
      final seam = side + .055 * (row - 8);
      if (seam > .934) return blue ? 0x162c49 : 0x463154;
      if (seam > .853) return blue ? 0x5492b8 : 0xfff4cb;
      if (row < 3.5) return blue ? 0x133965 : 0xbf7624;
      if (row < 6) return blue ? 0x16467d : 0xe6a536;
      if (row > 9.4) return blue ? 0x2469a1 : 0xffe38b;
      return kit;
    }

    final n = shirt.columns;
    return Int32List.fromList([
      for (int j = 0; j < shirt.rows; j++)
        for (int i = 0; i < n; i++) pigment(j, i * 2 * pi / n),
    ]);
  }

  /// This mesh with the points of one colour that share a cube of [cell]
  /// metres drawn together into one. Borders between colours stay.
  Body _lighter(double cell) {
    final light = Body(blue), groups = <(int, int, int, int), List<int>>{};
    final now = Int32List(points.length);
    for (int i = 0; i < points.length; i++) {
      final p = points[i], c = colors[i];
      final tone = (c >> 22 & 3) << 4 | (c >> 14 & 3) << 2 | (c >> 6 & 3);
      groups
          .putIfAbsent((
            (p.x / cell).round(),
            (p.y / cell).round(),
            (p.z / cell).round(),
            tone,
          ), () => [])
          .add(i);
    }
    for (final group in groups.values) {
      var at = const P(0, 0), normal = const P(0, 0);
      var r = 0, g = 0, b = 0;
      for (final i in group) {
        now[i] = light.points.length;
        at += points[i];
        normal += normals[i];
        r += colors[i] >> 16 & 255;
        g += colors[i] >> 8 & 255;
        b += colors[i] & 255;
      }
      final n = group.length;
      light.points.add(at * (1 / n));
      light.normals.add(normal.unit);
      light.colors.add(r ~/ n << 16 | g ~/ n << 8 | b ~/ n);
    }
    final seen = <Face>{};
    for (final (a, b, c) in faces) {
      final face = (now[a], now[b], now[c]);
      if (face.$1 == face.$2 || face.$2 == face.$3 || face.$1 == face.$3) {
        continue;
      }
      if (seen.add(face)) light.faces.add(face);
    }
    return light;
  }

  static final _distantHeads = <Body>[];
  static final _heads = <Body>[];
  static void loadAthletes(ByteData data) {
    _heads.clear();
    int offset = 0;
    int integer() {
      final v = data.getUint32(offset, Endian.little);
      offset += 4;
      return v;
    }

    double scalar() {
      final v = data.getFloat32(offset, Endian.little);
      offset += 4;
      return v;
    }

    P vector() => P(scalar(), scalar(), scalar());
    int index() {
      final v = data.getUint16(offset, Endian.little);
      offset += 2;
      return v;
    }

    for (int k = 0; k < 4; k++) {
      final head = Body(k < 2, detail: k.isEven);
      final vertices = integer(), triangles = integer();
      for (int i = 0; i < vertices; i++) {
        head.points.add(vector());
        head.normals.add(vector());
      }
      for (int i = 0; i < vertices; i++) {
        head.colors.add(
          data.getUint8(offset++) << 16 |
              data.getUint8(offset++) << 8 |
              data.getUint8(offset++),
        );
      }
      for (int i = 0; i < triangles; i++) {
        head.faces.add((index(), index(), index()));
      }
      _heads.add(head);
    }
    _distantHeads
      ..clear()
      ..addAll([_heads[1]._lighter(.015), _heads[3]._lighter(.015)]);
    _limbs.clear();
    for (int k = 0; k < 8; k++) {
      final n = integer(), m = integer();
      final shape = Float64List(7 * n), triangles = Int32List(3 * m);
      for (int i = 0; i < shape.length; i++) {
        shape[i] = scalar();
      }
      for (int i = 0; i < triangles.length; i++) {
        triangles[i] = index();
      }
      if (k.isOdd) _slim(shape);
      _limbs.add((shape, triangles));
    }
  }

  /// Makes the [shape] of a leg fit its clothes.
  static void _slim(Float64List shape) {
    for (int i = 0; i < shape.length; i += 7) {
      final uz = shape[i + 2], lz = shape[i + 5];
      final size = .62 + .38 * _share((uz - .53) / .17);
      shape[i] *= size;
      shape[i + 1] *= size;
      // Inside the sock the leg is a little slimmer than it.
      final hidden = lz < .655 ? 1.0 : max(.6, 1 - (lz - .655) * 6);
      shape[i + 3] *= hidden;
      shape[i + 4] *= hidden;
    }
  }

  void face(P origin, int d) {
    final head = distant
        ? _distantHeads[blue ? 0 : 1]
        : _heads[(blue ? 0 : 2) + (detail ? 0 : 1)];
    final offset = points.length, count = head.points.length;
    final from = points.extend(count), shape = head.points.raw;
    final p = points.raw;
    for (int i = 0; i < 3 * count; i += 3) {
      p[from + i] = origin.x + shape[i];
      p[from + i + 1] = origin.y + shape[i + 1];
      p[from + i + 2] = origin.z + shape[i + 2];
    }
    final n = normals.extend(count);
    normals.raw.setRange(n, n + 3 * count, head.normals.raw);
    final c = colors.extend(count);
    colors.raw.setRange(c, c + count, head.colors.raw);
    final f = faces.extend(head.faces.length), size = 3 * head.faces.length;
    final face = faces.raw, corners = head.faces.raw;
    for (int i = 0; i < size; i++) {
      face[f + i] = corners[i] + offset;
    }
    if (woman) {
      // Tie the hair above the nape, following the same yaw as the face.
      oval(origin + const P(0, -.064, .057), .092, .099, .093, hair);
      oval(origin + const P(0, -.147, .11), .053, .045, .054, accent);
      oval(origin + const P(0, -.17, .126), .064, .066, .065, hair);
      if (alternate) {
        bone(
          origin + const P(0, -.185, .11),
          origin + const P(0, -.235, -.113),
          const [(0, .034, .035), (.4, .051, .048), (1, .021, .024)],
          hair,
        );
      }
    }
    final band = outfit?['Headband'];
    if (band != null) {
      surface(detail ? 72 : 20, 8, (j, t) {
        final r = const [
          .997,
          1.004,
          1.010,
          1.010,
          1.010,
          1.010,
          1.004,
          .997,
        ][j];
        final up = const [0, .0012, .0068, .0072, .0118, .0122, .0178, .019][j];
        return origin +
            P(
              .083 * r * cos(t),
              -.008 + .124 * r * sin(t),
              .024 + up + .003 * sin(t),
            );
      }, (j, t) => j == 3 || j == 4 ? band.edge : band.body);
    } else if ((lookId == 0 ? blue : lookId.isOdd) && !alternate) {
      surface(detail ? 72 : 16, 5, (j, t) {
        final r = [.997, 1.01, 1.012, 1.01, .997][j];
        return origin +
            P(
              .083 * r * cos(t),
              -.008 + .124 * r * sin(t),
              .027 + j * .0034 + .003 * sin(t),
            );
      }, (j, t) => j == 0 ? 0xa6b1c1 : snow);
    }
    for (int s in [-1, 1]) {
      final center = origin + P(.0306 * s, .0812, -.0017);
      oval(center, .0165, .0165, .0165, 0xbcb2a4, segments: detail ? 28 : 8);
      oval(
        center + const P(0, .01555, 0),
        .0062,
        .0016,
        .0062,
        0x36241f,
        segments: detail ? 20 : 6,
      );
      if (detail) {
        oval(center + const P(0, .01685, 0), .003, .00042, .003, 0x100f13);
        oval(
          center + const P(.0016, .0172, .0015),
          .0011,
          .0005,
          .0011,
          snow,
          segments: 8,
        );
      }
    }
  }
}

Body portrait(bool blue, {bool woman = false, Outfit? outfit, int lookId = 0}) {
  final body = Body(
    blue,
    detail: true,
    woman: woman,
    outfit: outfit,
    lookId: lookId,
  );
  const chest = P(0, 0, 1.42);
  body.torso(const P(0, 0, .9), chest, const P(0, .036, 1.642), 1, 0);
  for (int s in [-1, 1]) {
    body.leg(
      P(s * .102, 0, .91),
      P(s * .172, .079, .488),
      P(s * .22, -.012, .064),
      s,
      1,
    );
    body.arm(
      P(s * .201, 0, 1.42),
      P(s * .292, -.025, 1.106),
      P(s * .322, .084, .858),
      1,
      side: s,
    );
  }
  return body;
}

/// The oval a limb fills across [at] of the bone from [a] to [b].
class _Reach {
  _Reach(P a, P b, this.x, this.y, double at)
    : along = (b - a).unit,
      heart = a.mix(b, at);
  final P x, y, along, heart;
  double left = 0, right = 0, back = 0, front = 0;

  void add(P p) {
    final q = p - heart, u = q.dot(x), v = q.dot(y);
    if (u < left) left = u;
    if (u > right) right = u;
    if (v < back) back = v;
    if (v > front) front = v;
  }

  /// A point on it, [out] beyond the skin.
  P on(double t, double out) =>
      heart +
      x * ((left + right) / 2 + ((right - left) / 2 + out) * cos(t)) +
      y * ((back + front) / 2 + ((front - back) / 2 + out) * sin(t));
}
