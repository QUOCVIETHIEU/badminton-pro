import 'dart:collection';
import 'dart:typed_data';
import 'dart:math';

import 'dye.dart';
part 'shoe.dart';
part 'look.dart';
part 'heads.dart';
part 'hair.dart';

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

/// Points from [start] on that wear the picture of real skin, and where each
/// lies on it: across the sheet of a kit, and below it from 1 to 1.5.
typedef Hide = ({int start, Float32List at});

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
  final hide = <Hide>[];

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
    (.90, .210, .124),
    (.97, .212, .112),
    (1.03, .190, .102),
    (1.08, .148, .091),
    (1.118, .103, .078),
    (1.145, .072, .069),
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
  // A sports jersey bridges the centre of the chest and drapes into the
  // waist. Bake the front panel once at each detail level, preserving the
  // armholes, print coordinates and vertex count.
  late final fittedForm = () {
    final panel = Float64List.fromList(form);
    for (int row = 0; row < rows; row++) {
      final f = height[row];
      if (f <= .32 || f >= .96) continue;
      final heightOffset = (f - .655) / (f < .655 ? .17 : .19);
      final fullness =
          .046 *
          exp(-heightOffset * heightOffset) *
          _ramp(.32, .48, f) *
          _ramp(.96, .82, f);
      for (int i = 0; i < columns; i++) {
        final k = 3 * (row * columns + i);
        if (form[k + 1] <= 0) continue;
        final x = form[k].abs();
        final round = (x - .074) / .061;
        panel[k + 1] +=
            fullness * _ramp(.172, .073, x) * (.72 + .28 * exp(-round * round));
      }
    }
    return panel;
  }();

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
    this.wide,
  );
  final _Shirt shirt;
  final int start, d;
  final P pelvis, along;
  final double yaw, turn, roll, scale;

  /// How much wider and deeper the build makes it at a height, and how far
  /// the belly is ahead.
  final (double, double) Function(double f) wide;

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
    final (more, belly) = wide(f);
    final w = (a.$2 + (b.$2 - a.$2) * u) * more + .004;
    final h = (a.$3 + (b.$3 - a.$3) * u) * more + .004 + (y > 0 ? belly : 0);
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

/// What a face shows: nothing, the smile after a point won, or eyes closed
/// over one lost.
enum Mood { calm, joy, regret, friendly }

class Body {
  final Outfit? outfit;
  final Mood mood;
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
  List<Hide> get hide => _mesh.hide;
  List<({int start, int end, double by})> get lifts => _mesh.lifts;

  /// How the shirt was last put on, for the sleeves sewn to it.
  _Fit? _fit;
  // The studio cut follows the narrower shoulder joints of the standing pose.
  double _standingFit = 0;

  /// Meshes given back by [recycle], ready for the next body.
  static final _spare = <_Mesh>[];

  /// Hands the mesh on to a later body. Only for a body drawn for the last
  /// time: from here on it is empty.
  void recycle() {
    points.length = normals.length = colors.length = faces.length = 0;
    cloth.clear();
    hide.clear();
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
    this.mood = Mood.calm,
  });

  /// How tall it was made, against the athlete every stroke is for.
  double tall = 1;

  /// Who wears all this.
  late final Look look = Look.of(lookId, woman: woman, first: blue);
  int get skin => Look.skins[look.skin];
  int get kit => outfit?['Kit']?.body ?? (blue ? 0x185393 : 0xffd459);
  int get accent => outfit?['Kit']?.edge ?? (blue ? 0x97dfed : 0xfff1be);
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

  static final _fine = <(List<Ring>, int, double), List<Ring>>{};

  /// A printed sleeve or leg close up: more rings, each gap cut in [parts],
  /// so where two parts of a kit meet the edge is not a row of teeth.
  bool get _tailored => detail && outfit?['Kit'] != null;
  List<Ring> _cutFine(List<Ring> rings, int parts, {double scale = 1}) {
    final g = _girth * scale;
    return _fine[(rings, _tailored ? parts : 1, g)] ??= [
      for (int j = 0; j < rings.length - 1; j++)
        for (int k = 0; k < (_tailored ? parts : 1); k++)
          () {
            final (f0, w0, h0) = rings[j];
            final (f1, w1, h1) = rings[j + 1];
            final t = _tailored ? k / parts : 0.0;
            return (
              f0 + (f1 - f0) * t,
              (w0 + (w1 - w0) * t) * g,
              (h0 + (h1 - h0) * t) * g,
            );
          }(),
      (rings.last.$1, rings.last.$2 * g, rings.last.$3 * g),
    ];
  }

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

  /// The limbs for the court, of a man and then a woman. Seven numbers a
  /// point: where it lies along and around the upper and the lower bone, and
  /// how much it follows the lower one.
  static final _limbs = <(Float64List, Int32List)>[];

  /// The same close up, with all of the hand.
  static final _real = <_Limb>[];

  /// The forearm where the band begins and where it ends.
  (_Reach, _Reach)? _cuff;
  void limb(P a, P b, P c, bool arm, int side, {HandHold? hand}) {
    final kind = (look.feminine > .6 ? 2 : 0) + (arm ? 0 : 1);
    final real = detail ? _real[kind] : null;
    final (shape, triangles) = real == null
        ? _limbs[kind]
        : (real.shape, real.triangles);
    final step = real?.step ?? 7;
    final upper = b - a, lower = c - b;
    final axis = upper.cross(lower);
    final x = axis.length > .0001 ? axis.unit : const P(1, 0);
    final way = lower.unit;
    final y = upper.unit.cross(x), z = way.cross(x);
    final start = points.length, count = shape.length ~/ step;
    final from = points.extend(count);
    normals.extend(count);
    colors.extend(count);
    colors.raw.fillRange(start, start + count, detail ? look.hide : skin);
    final p = points.raw, normal = normals.raw, g = _girth;
    normal.fillRange(from, from + 3 * count, 0);
    // The forearm turns along its length to where the thumb points.
    var twist = .0;
    if (hand != null) {
      final to = real!.thumb;
      final rest = x * (-side * to.x) + z * to.y;
      final now = hand.thumb - way * hand.thumb.dot(way);
      twist = atan2(rest.cross(now).dot(way), rest.dot(now));
    }
    for (int i = 0, k = from; i < shape.length; i += step, k += 3) {
      final ux = shape[i] * g, uy = shape[i + 1] * g, uz = shape[i + 2];
      final lz = shape[i + 5];
      var lx = shape[i + 3] * side * g, ly = shape[i + 4] * g;
      final w = shape[i + 6];
      if (twist != 0) {
        // [lx] already has its side: the turn is the same way for both arms,
        // and is done where the hand begins.
        final by = twist * _share((lz - .08) / .80);
        final cosine = cos(by), sine = sin(by);
        (lx, ly) = (lx * cosine + ly * sine, ly * cosine - lx * sine);
      }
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
      if (real != null && !arm && w > 0 && w < 1) {
        // Preserve the radius about the hinge axis as the two bone
        // frames blend. The back of the knee still needs room to fold.
        final ix = p[k] - b.x, iy = p[k + 1] - b.y, iz = p[k + 2] - b.z;
        final lateral = ix * x.x + iy * x.y + iz * x.z;
        final rx = ix - lateral * x.x;
        final ry = iy - lateral * x.y;
        final rz = iz - lateral * x.z;
        final radius2 = rx * rx + ry * ry + rz * rz;
        if (radius2 > 1e-8) {
          final dx = qx - px, dy = qy - py, dz = qz - pz;
          final axisDelta = dx * x.x + dy * x.y + dz * x.z;
          final lost =
              w *
              (1 - w) *
              max(0.0, dx * dx + dy * dy + dz * dz - axisDelta * axisDelta);
          final front = _ramp(-.035, .025, (uy + ly) * .5);
          final restore =
              min(.48, sqrt(1 + lost / radius2) - 1) * (.28 + .72 * front);
          p[k] += rx * restore;
          p[k + 1] += ry * restore;
          p[k + 2] += rz * restore;
        }
      }
      if (hand == null || shape[i + 7] == 0) continue;
      final (:wrist, :along, :thumb, :back, :grip) = hand;
      final share = shape[i + 7], at = i + (grip ? 8 : 11);
      final e = shape[at], f = shape[at + 1], h = shape[at + 2];
      p[k] += (wrist.x + along.x * e + thumb.x * f + back.x * h - p[k]) * share;
      p[k + 1] +=
          (wrist.y + along.y * e + thumb.y * f + back.y * h - p[k + 1]) * share;
      p[k + 2] +=
          (wrist.z + along.z * e + thumb.z * f + back.z * h - p[k + 2]) * share;
    }
    final worn = outfit?[arm ? 'Sleeve' : 'Knee'];
    // The sleeve goes on the arm that holds the racket.
    final dressed = worn != null && !(arm && side < 0);
    // How far along it a point is, as a share of its bone: the joint is at 0.
    final (top, foot) = arm ? (-.75, .60) : (-.27, .31);
    if (real != null) {
      hide.add((start: start, at: dressed ? real.under(top, foot) : real.at));
    }
    var f = faces.extend(triangles.length ~/ 3);
    final face = faces.raw;
    // Hands that are shaken are drawn by themselves.
    final gone = arm && real != null && hand == null;
    for (int i = 0; i < triangles.length; i += 3) {
      if (gone && shape[step * triangles[i] + 7] > .5) continue;
      // The thigh deep in the shorts is never seen, and would cut their hem.
      if (!arm &&
          real != null &&
          max(
                shape[step * triangles[i] + 2],
                max(
                  shape[step * triangles[i + 1] + 2],
                  shape[step * triangles[i + 2] + 2],
                ),
              ) <
              .495) {
        continue;
      }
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
    faces.length = f ~/ 3;
    if (real != null) {
      // One surface, though its picture is cut along the seams.
      final lead = real.lead;
      for (int i = 0; i < count; i++) {
        if (lead[i] == i) continue;
        final k = from + 3 * i, to = from + 3 * lead[i];
        normal[to] += normal[k];
        normal[to + 1] += normal[k + 1];
        normal[to + 2] += normal[k + 2];
      }
      for (int i = 0; i < count; i++) {
        if (lead[i] == i) continue;
        final k = from + 3 * i, to = from + 3 * lead[i];
        normal[k] = normal[to];
        normal[k + 1] = normal[to + 1];
        normal[k + 2] = normal[to + 2];
      }
    }
    for (int k = from; k < from + 3 * count; k += 3) {
      final x = normal[k], y = normal[k + 1], z = normal[k + 2];
      final length = sqrt(x * x + y * y + z * z);
      final s = 1 / (length > 1e-9 ? length : 1e-9);
      normal[k] = x * s;
      normal[k + 1] = y * s;
      normal[k + 2] = z * s;
    }
    if (arm && detail) {
      final top = _Reach(b, c, x, z, .69), end = _Reach(b, c, x, z, .875);
      for (int i = 5, n = start; n < start + count; i += step, n++) {
        if (shape[i + 2] > .7) continue;
        if ((shape[i] - .69).abs() < .035) top.add(points[n]);
        if ((shape[i] - .875).abs() < .035) end.add(points[n]);
      }
      _cuff = (top, end);
    }
    if (!dressed) return;
    final tint = colors.raw;
    final front = (y + z).unit;
    // How far the limb reaches at each end, to close it with a strap.
    final ends = [_Reach(a, b, x, y, 1 + top), _Reach(b, c, x, z, foot)];
    var cap = 0.0;
    for (int i = 0, n = start; n < start + count; i += step, n++) {
      if (arm && real != null && shape[i + 7] > .5) continue;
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

  /// The thighs under the shirt, until it is laid over them.
  final _thighs = <(P, P)>[];

  void leg(
    P hip,
    P knee,
    P foot,
    int side,
    int d, {
    double heading = 0,
    double pitch = 0,
  }) {
    if (detail) _thighs.add((hip, knee));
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
      // Thicker calves, but the same shoe.
      final g = 1 + (_girth - 1) * _share((.95 - at(a.$1, b.$1)) / .15);
      final wide = at(a.$4, b.$4) * g, deep = at(a.$5, b.$5) * g;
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
  static const _shortFar = [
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

  /// Close up the turned edge is narrow, as the lining closes the leg.
  static const _shortNear = [
    (-.067, .059, .078),
    (0.0, .084, .094),
    (.26, .094, .103),
    (.4, .095, .106),
    (.46, .095, .106),
    (.49, .096, .105),
    (.503, .097, .104),
    (.52, .097, .104),
    (.52, .089, .096),
  ];

  void _short(P hip, P knee, int side, int d) {
    final rings = detail ? _shortNear : _shortFar;
    final start = points.length;
    // As wide as the thighs in them, from the seat down.
    final more = max(.94, _girth) - 1;
    final cut = [
      for (final (f, w, h) in _cutFine(rings, 4))
        (
          f,
          w * (1 + more * _share((f + .05) / .25)),
          h * (1 + more * _share((f + .05) / .25)),
        ),
    ];
    bone(
      hip,
      knee,
      cut,
      shorts,
      segments: _tailored ? 48 : null,
      paint: (j, t) => j == 6
          ? kit
          : cos(t) * side * d > .93
          ? 0x334266
          : shorts,
    );
    _dress(start, cut, false, side);
    if (detail) {
      // The dark inside of the leg, closed above the hem: round a raised
      // thigh nothing of what is behind the player shows through.
      final wide = 1 + more;
      bone(
        hip,
        knee,
        [
          (.517, .0935 * wide, .1005 * wide),
          (.49, .088 * wide, .094 * wide),
          (.44, .070 * wide, .075 * wide),
          (.40, .002, .002),
        ],
        0x070b14,
        segments: 32,
      );
    }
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
      (-.140, .014, .014),
      (-.105, .043, .045),
      (-.055, .058, .062),
      (.034, .064, .069),
      (.19, .063, .069),
      (.35, .064, .069),
      (.4, .065, .069),
      (.425, .065, .069),
      (.425, .043, .043),
    ];
    final cuff = 1 - .13 * _standingFit;
    final cut = _cutFine(rings, 5, scale: cuff), rows = cut.length;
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

  /// When walking the arm drives the racket. Use the same local handle
  /// and finger frame as the stroke solver, allowing the head to hang slightly.
  (HandHold, P, P) walkingHand(P wrist, P forearm, int side, bool holds) {
    final real = _real[look.feminine > .6 ? 2 : 0];
    // Project forward onto the palm plane. Unlike crossing with vertical,
    // this stays continuous as the arm swings through its lowest point.
    final forward = P((holds ? .24 : -.18) * side, 1);
    final upGrip = (forward - forearm * forward.dot(forearm)).unit;
    // A modest, fixed deviation (about 12 degrees) keeps the handle
    // pointing down without forcing a sharp bend as the arm swings.
    final along = holds ? (forearm - upGrip * .21).unit : forearm;
    final thumb = holds ? (upGrip + forearm * .21).unit : upGrip;
    final back = along.cross(thumb) * (-side * real.turn);
    P world(P local) => along * local.x + thumb * local.y + back * local.z;
    final hand = (
      wrist: wrist,
      along: along,
      thumb: thumb,
      back: back,
      grip: holds,
    );
    return (hand, wrist + world(real.heart), world(real.way).unit);
  }

  /// The hand round a handle that runs through [grip] along [shaft], with
  /// the head on the side of the thumb. Of all ways to hold it, the one that
  /// carries on the line of the [forearm].
  HandHold _grasp(P forearm, P grip, P shaft, int side) {
    final real = _real[look.feminine > .6 ? 2 : 0];
    final d = real.way, s = shaft.unit;
    final f = forearm.unit;
    var aside = f - s * f.dot(s);
    if (aside.length < .02) aside = s.cross(const P(1, .1, .01));
    final across = aside.unit, round = s.cross(across) * (-side * real.turn);
    final m = (const P(1, 0) - d * d.x).unit, n = d.cross(m);
    final along = s * d.x + across * m.x + round * n.x;
    final thumb = s * d.y + across * m.y + round * n.y;
    final back = s * d.z + across * m.z + round * n.z;
    final heart = real.heart;
    return (
      wrist: grip - along * heart.x - thumb * heart.y - back * heart.z,
      along: along,
      thumb: thumb,
      back: back,
      grip: true,
    );
  }

  /// The free hand at the end of an arm, pointing [forward] with the thumb
  /// up, or ahead where the arm hangs.
  HandHold _ease(P wrist, P forward, int side) {
    final real = _real[look.feminine > .6 ? 2 : 0];
    final along = forward.unit, across = along.cross(up);
    final lateral = across.length < .02 ? const P(1, 0) : across.unit;
    // A loose arm rolls in: a little where it hangs, more held out ahead,
    // where the palm looks down and across.
    final roll = .45 * max(0, -along.z) + .55 * (1 - along.z.abs());
    final thumb = (lateral.cross(along) - lateral * (side * roll)).unit;
    return (
      wrist: wrist,
      along: along,
      thumb: thumb,
      back: along.cross(thumb) * (-side * real.turn),
      grip: false,
    );
  }

  /// Presses the shirt in where an upper arm rests against it, so that the
  /// two never cut through each other. Under the sleeve it stays as sewn.
  /// The same goes for the front of a [raised] thigh, with [thick] shorts
  /// from [top] on.
  void _giveWay(
    P shoulder,
    P elbow, {
    double thick = .058,
    double top = .2,
    double raised = 0,
  }) {
    final fit = _fit;
    if (fit == null) return;
    final bone = elbow - shoulder, long = bone.dot(bone);
    final room = thick * _girth, p = points.raw;
    final shirt = fit.shirt;
    final end = 3 * (fit.start + shirt.rows * shirt.columns);
    for (int k = 3 * fit.start; k < end; k += 3) {
      final x = p[k] - shoulder.x,
          y = p[k + 1] - shoulder.y,
          z = p[k + 2] - shoulder.z;
      final t = (x * bone.x + y * bone.y + z * bone.z) / long;
      if (t < top || t > 1.1) continue;
      final ox = x - bone.x * t, oy = y - bone.y * t, oz = z - bone.z * t;
      final far = sqrt(ox * ox + oy * oy + oz * oz);
      if (far >= room || far < .001) continue;
      var by = (room / far - 1) * _share((t - top) / .2);
      if (raised > 0) by *= raised * _share(1.6 * oy / far);
      p[k] += ox * by;
      p[k + 1] += oy * by;
      p[k + 2] += oz * by;
    }
  }

  /// How far the racket hand is bent from the line of its forearm, close up.
  double wristBend = 0;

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
    bool relaxedWrist = false,
    HandHold? carried,
    bool joinHands = false,
    P? thumbFace,
    double pinch = 0,
  }) {
    if (detail && !joinHands) {
      HandHold hand;
      if (carried != null) {
        hand = carried;
      } else if (handAxis == null && gripAxis != null) {
        // The racket stays where it is: the wrist comes to it, and the elbow
        // bends for an arm as long as before.
        final grip = wrist, hint = elbow;
        final up = (elbow - shoulder).length;
        hand = _grasp(grip - elbow, grip, gripAxis, side);
        for (int i = 0; i < 4; i++) {
          final reach = hand.wrist - shoulder, far = reach.length;
          final low = max(.258, far - up + .002);
          final on = (up * up - low * low + far * far) / (2 * far);
          final line = reach * (1 / far);
          final out = hint - shoulder, aside = out - line * out.dot(line);
          elbow =
              shoulder +
              line * on +
              aside.unit * sqrt(max(0, up * up - on * on));
          // At rest the knuckles follow the forearm. The centre of the
          // handle sits off that line, slightly inside the palm.
          final end = relaxedWrist ? hand.wrist : grip;
          hand = _grasp(end - elbow, grip, gripAxis, side);
        }
      } else {
        hand = _ease(wrist, handAxis ?? wrist - elbow, side);
      }
      if (hand.grip) {
        final line = (hand.wrist - elbow).unit.dot(hand.along);
        wristBend = acos(line.clamp(-1.0, 1.0));
      }
      for (final (hip, knee) in _thighs) {
        final raised = _share((.98 + (knee - hip).unit.z) / .10);
        if (raised > 0) {
          _giveWay(hip, knee, thick: .112, top: -.10, raised: raised);
        }
      }
      _thighs.clear();
      _giveWay(shoulder, elbow);
      limb(shoulder, elbow, hand.wrist, true, side, hand: hand);
      _sleeve(shoulder, elbow, side);
      wristwear(elbow, hand.wrist, side, back: hand.back);
      return;
    }
    limb(shoulder, elbow, wrist, true, side);
    _sleeve(shoulder, elbow, side);
    if (_cuff case (_, final end) when detail) {
      // The forearm runs on into the hand.
      final down = wrist - end.heart;
      surface(20, 4, (j, t) {
        final u = j / 3, skin = end.on(t, .0006);
        final round =
            wrist + end.x * (.0235 * cos(t)) + end.y * (.0235 * sin(t));
        return (skin + down * u).mix(round, u * u * (3 - 2 * u));
      }, (_, _) => skin);
    } else {
      bone(elbow, wrist, const [
        (.71, .031, .032),
        (.91, .028, .03),
        (1, .026, .026),
      ], skin);
    }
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
          return;
        }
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
  void wristwear(P elbow, P wrist, int side, {bool closing = false, P? back}) {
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
            (.690, .0335, .0350),
            (.700, .0352, .0367),
            (.748, .0352, .0367),
            (.752, .0352, .0367),
            (.788, .0346, .0361),
            (.792, .0346, .0361),
            (.872, .0328, .0343),
            (.885, .0305, .0320),
          ];
    final first = points.length;
    int pigment(int j) {
      if (smart != null) return smart.body;
      if (band != null) return j == 3 || j == 4 ? band.edge : band.body;
      return j == 3 || j == 4 ? kit : snow;
    }

    if (_cuff case (final top, final end) when detail) {
      // Round the forearm as it is there, and closed against the skin.
      final last = rings.length;
      surface(28, last + 2, (j, t) {
        final edge = j == 0 || j > last;
        final (at, w, _) = rings[(j - 1).clamp(0, last - 1)];
        final u = ((at - .69) / .185).clamp(0.0, 1.0);
        final out = edge ? -.004 : max(.0040, w - .0300 + .0022 * u);
        return top.on(t, out).mix(end.on(t, out), u) +
            (wrist - elbow) * (at - .69 - .185 * u);
      }, (j, _) => pigment((j - 1).clamp(0, last - 1)));
    } else {
      bone(
        elbow,
        wrist,
        closing
            ? [
                (rings.first.$1 - .006, .029, .029),
                for (final (t, w, h) in rings) (t, w + .0015, h + .0015),
                (rings.last.$1 + .006, .025, .025),
              ]
            : rings,
        snow,
        segments: closing ? 18 : null,
        paint: (j, t) =>
            pigment(closing ? (j - 1).clamp(0, rings.length - 1) : j),
      );
    }
    lifts.add((start: first, end: points.length, by: detail ? .0155 : .005));
    if (smart == null) return;
    // Its screen, on the back of the wrist.
    final way = (wrist - elbow).unit;
    var out = back ?? P(side.toDouble(), 0, .35);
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
    double standingFit = 0,
    bool shirtOnly = false,
    bool empty = false,
  }) {
    _standingFit = standingFit;
    if (!shirtOnly) {
      final hips = points.length;
      oval(
        pelvis - const P(0, 0, .023),
        .172 * min(_frame.waist, 1.16),
        // Inside the shorts, which close over it, until a lunge opens them:
        // then it is their seat.
        (.070 + .034 * _stride) * min(_frame.waist, 1.16),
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
    final scale = 1 - .08 * this.look.feminine - .035 * standingFit;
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
    final along = chest - pelvis,
        form = this.look.feminine == 1 ? shirt.fittedForm : shirt.form;
    for (int j = 0, k = 0, n = 3 * back; j < shirt.rows; j++) {
      final f = shirt.height[j];
      final (more, belly) = _wide(f);
      final cr = cos(roll * f) * scale, sr = sin(roll * f) * scale;
      final angle = hipYaw * (1 - f) - turn * f * 3;
      final cy = cos(angle) * d, sy = sin(angle) * d;
      final ox = pelvis.x + along.x * f,
          oy = pelvis.y + along.y * f,
          oz = pelvis.z + along.z * f;
      for (int i = 0; i < columns; i++, k += 3) {
        final x = form[k] * more * cr;
        final side = form[k + 1];
        final y = side * more + (side > 0 ? belly * min(1.0, side / .07) : .0);
        p[n++] = ox + x * cy - y * sy;
        p[n++] = oy + x * sy + y * cy;
        p[n++] = oz + (form[k] * more * sr + form[k + 2]) * d;
      }
    }
    _sew(back, columns, shirt.rows);
    if (outfit?['Kit'] != null) _open(back, shirt);
    _fit = _Fit(
      shirt,
      back,
      pelvis,
      along,
      hipYaw,
      turn,
      roll,
      scale,
      d,
      _wide,
    );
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
    final tied = start + face(head, d);
    final cy = cos(headYaw), sy = sin(headYaw);
    final cl = cos(look), sl = sin(look);
    final at = points.raw, normal = normals.raw;
    for (int i = 3 * start; i < 3 * points.length; i += 3) {
      final x = at[i] - head.x, z = at[i + 2] - head.z;
      final y = at[i + 1] - head.y;
      // Hair hangs from the head; only the neck goes down to the chest.
      final anchor = i < 3 * tied ? _share((-z - .128) / .079) : .0;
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

  late final _frame = Look.frames[look.build];

  /// How much wider the build makes the shirt [f] up the spine, and how far
  /// ahead the belly stands there.
  (double, double) _wide(double f) {
    final (:waist, :chest, limb: _, :belly) = _frame;
    final up = _share((f - .30) / .34);
    final shoulder = 1 + (chest - 1) * .5;
    final thin = waist * (1 - .045 * look.feminine * _share((f - .12) / .15));
    final body = thin + (chest - thin) * up * up * (3 - 2 * up);
    final over = _share((f - .78) / .16);
    final end = _share((f - 1.02) / .08);
    final wide = body + (shoulder - body) * over;
    final low = (f - .34) / .24;
    if (_standingFit > 0) {
      // Keep the hem over the shorts, taper to the waist, then follow
      // the rib cage. Use the same envelope for the sleeve seam.
      final taper = _share(f / .27);
      final ease = .105 * taper * (1 - .25 * up) - .01 * (1 - taper);
      final cut = wide * (1 - ease * _standingFit);

      return (cut + (1 - cut) * end, belly * exp(-low * low));
    }
    return (wide + (1 - wide) * end, belly * exp(-low * low));
  }

  /// How thick the arms and legs are.
  double get _girth => _frame.limb * (1 - .09 * look.feminine);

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

  static void loadAthletes(ByteData data) {
    int offset = HeadLibrary.load(data);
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

    int index() {
      final v = data.getUint16(offset, Endian.little);
      offset += 2;
      return v;
    }

    Float64List scalars(int n) {
      final list = Float64List(n);
      for (int i = 0; i < n; i++) {
        list[i] = scalar();
      }
      return list;
    }

    Int32List indices(int n) {
      final list = Int32List(n);
      for (int i = 0; i < n; i++) {
        list[i] = index();
      }
      return list;
    }

    _limbs.clear();
    _real.clear();
    for (int k = 0; k < 8; k++) {
      final n = integer(), m = integer(), arm = k.isEven;
      if (k % 4 > 1) {
        final shape = scalars(7 * n);
        arm ? _tuck(shape, 7) : _slim(shape, 7, k < 4);
        _limbs.add((shape, indices(3 * m)));
        continue;
      }
      // An arm says first how its hand sits.
      final sits = arm ? scalars(10) : Float64List(10);
      final step = arm ? 14 : 7, shape = scalars(step * n);
      arm ? _tuck(shape, step) : _slim(shape, step, k < 4);
      P at(int i) => P(sits[i], sits[i + 1], sits[i + 2]);
      final heart = arm ? _fitHands(shape, step, at(4), at(7), k < 4) : at(4);
      _real.add(
        _Limb(
          step,
          shape,
          Float32List.fromList(scalars(2 * n)),
          indices(n),
          indices(3 * m),
          thumb: at(0),
          turn: sits[3].sign,
          heart: heart,
          way: at(7),
        ),
      );
    }
  }

  /// Fit both hand poses to the same wrist once, in the local frame of
  /// the hand. The smaller rig already has a shorter palm.
  static P _fitHands(Float64List shape, int step, P centre, P axis, bool man) {
    final scale = man ? .90 : .97;
    final grip = centre * scale;
    final width = man ? .089 : .071;
    for (int i = 0; i < shape.length; i += step) {
      if (shape[i + 7] == 0) continue;
      final wrist = 1 - _ramp(.0, .55 * width, shape[i + 8]);
      final size = scale + (1.04 - scale) * wrist;

      // Preserve the inner surface of the fingers around the full-sized
      // handle. Only the outer knuckles follow the smaller palm.
      final point = P(shape[i + 8], shape[i + 9], shape[i + 10]);
      final offset = point - centre;
      final radial = offset - axis * offset.dot(axis);
      final contact = 1 - _ramp(.016, .034, radial.length);
      final held = point * size + radial * ((1 - scale) * contact);
      shape[i + 8] = held.x;
      shape[i + 9] = held.y;
      shape[i + 10] = held.z;

      // Bring the loose thumb towards the fingers around its base.
      // The fingertip fan narrows gradually beyond the knuckles.
      final along = shape[i + 11], across = shape[i + 12], back = shape[i + 13];
      final thumb = _ramp(.49, .77, across / width);
      final fan = _ramp(1.05, 1.7, along / width) * (1 - thumb);
      final angle = .31 * thumb;
      // Let the fingers hang from the knuckles, retaining the bend at
      // the last two joints. The little finger was curled furthest in.
      final relax =
          (.15 + .13 * _ramp(.2, -.4, across / width)) *
          _ramp(.89, 1.28, along / width) *
          (1 - thumb);
      final dx = along - 1.02 * width;
      final depth = back + .12 * width;
      final dy = across - .34 * width;
      shape[i + 11] =
          (along + dx * (cos(relax) - 1) - depth * sin(relax)) * size;
      shape[i + 12] =
          (across * (1 - .055 * fan) +
              dy * (cos(angle) - 1) +
              depth * sin(angle)) *
          size;
      shape[i + 13] =
          (back +
              depth * (cos(angle) + cos(relax) - 2) -
              dy * sin(angle) +
              dx * sin(relax)) *
          size;
    }
    return grip;
  }

  /// Keeps the [shape] of an arm inside its sleeve.
  static void _tuck(Float64List shape, int step) {
    for (int i = 0; i < shape.length; i += step) {
      final size = .86 + .14 * _share((shape[i + 2] - .38) / .14);
      shape[i] *= size;
      shape[i + 1] *= size;
    }
  }

  /// Makes the [shape] of a leg fit its clothes.
  static void _slim(Float64List shape, int step, bool man) {
    for (int i = 0; i < shape.length; i += step) {
      final uz = shape[i + 2], lz = shape[i + 5];
      // The thigh fills the shorts, and stays inside them. A man's stands
      // ahead of the cloth as measured: it goes to the middle first. He is
      // held by one even measure from the seat to well below the hem, let go
      // slowly and never cut off, so the skin has no waist at the hem.
      if (man) shape[i + 1] -= .017 * _ramp(.92, .60, uz);
      final x = shape[i] / .097, y = shape[i + 1] / .104;
      final level = sqrt(x * x + y * y);
      final most = man
          ? .93 + .55 * _ramp(.62, .95, uz)
          : .80 + .55 * _share((uz - .46) / .24);
      final free = man ? .80 * most : most;
      if (level > free) {
        final room = most - free;
        final to = room == 0
            ? most
            : free + room * (1 - exp(-(level - free) / room));
        shape[i] *= to / level;
        shape[i + 1] *= to / level;
      }
      // A single profile in bind space for both bones. Leave the shorts
      // and sock unchanged, and carry the calf up into the knee.
      final along = (uz - 1 + lz) * .5;
      final exposed = _ramp(-.43, -.21, along) * _ramp(.59, .31, along);
      final joint = _ramp(.25, .035, along.abs());
      final volume = 1 + exposed * (.10 + .065 * joint);
      shape[i] *= volume;
      shape[i + 1] *= volume;
      shape[i + 3] *= volume;
      shape[i + 4] *= volume;
      // Spread the rotation over the whole knee instead of a narrow hinge.
      shape[i + 6] = _ramp(-.215, .215, along);

      // Inside the sock the leg is a little slimmer than it.
      final hidden = lz < .655 ? 1.0 : max(.6, 1 - (lz - .655) * 6);
      shape[i + 3] *= hidden;
      shape[i + 4] *= hidden;
    }
  }

  /// Puts the head on at [origin] and returns how many points of it the
  /// neck ties to the chest.
  int face(P origin, int d) {
    final ready = HeadLibrary.loaded.head(
      look,
      near: detail,
      distant: distant,
      mood: mood,
    );
    final head = ready.mesh;
    final offset = points.length, count = head.points.length;
    final from = points.extend(count), shape = head.points.raw;
    final p = points.raw;
    final headScale = 1 + .06 * _standingFit;
    for (int i = 0; i < 3 * count; i += 3) {
      p[from + i] = origin.x + shape[i] * headScale;
      p[from + i + 1] = origin.y + shape[i + 1] * headScale;
      p[from + i + 2] = origin.z + shape[i + 2] * headScale;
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
    for (final (:start, :at) in head.hide) {
      hide.add((start: offset + start, at: at));
    }
    for (final (:start, :end, :by) in head.lifts) {
      lifts.add((start: offset + start, end: offset + end, by: by));
    }
    final band = outfit?['Headband'];
    final plain = band == null && lookId == 0 && blue && !alternate && !woman;
    if (band != null || plain) {
      final girth = ready.girth, start = points.length;
      final rows = plain ? 5 : 8;
      surface(
        detail ? 72 : 20,
        rows,
        (j, t) {
          final at = t / (2 * pi) * 48,
              i = at.floor() % 48,
              s = at - at.floor();
          final over = girth[i] * (1 - s) + girth[(i + 1) % 48] * s + .012;
          final r =
              over *
              (plain
                  ? const [.985, 1.0, 1.004, 1.0, .985][j]
                  : const [
                      .985,
                      .996,
                      1.002,
                      1.002,
                      1.002,
                      1.002,
                      .996,
                      .985,
                    ][j]);
          final up = plain
              ? .004 + j * .0036
              : const [0, .0012, .0068, .0072, .0118, .0122, .0178, .019][j];
          return origin +
              P(
                .088 * r * cos(t),
                -.008 + .131 * r * sin(t),
                .032 + up + .003 * sin(t),
              );
        },
        (j, t) => plain
            ? (j == 0 ? 0xa6b1c1 : snow)
            : j == 3 || j == 4
            ? band!.edge
            : band!.body,
      );
      lifts.add((start: start, end: points.length, by: .006));
    }
    return ready.skin < 0 ? count : ready.skin;
  }
}

/// A body on its way from one shape to another that is built the same.
class Morph {
  Morph(this._from, this._end)
    : body = Body(
        _from.blue,
        detail: _from.detail,
        woman: _from.woman,
        outfit: _from.outfit,
        lookId: _from.lookId,
      ) {
    assert(_from.faces.length == _end.faces.length);
    final n = _from.points.length, f = 3 * _from.faces.length;
    body
      ..tall = _from.tall
      ..points.extend(n)
      ..normals.extend(n)
      ..colors.extend(n)
      ..faces.extend(_from.faces.length);
    body.faces.raw.setRange(0, f, _from.faces.raw);
    body.cloth.addAll(_from.cloth);
    body.hide.addAll(_from.hide);
    body.lifts.addAll(_from.lifts);
    body.points.raw.setRange(0, 3 * n, _from.points.raw);
    body.normals.raw.setRange(0, 3 * n, _from.normals.raw);
    body.colors.raw.setRange(0, n, _from.colors.raw);
    // Only the head moves: leave the rest alone.
    final a = _from.points.raw, b = _end.points.raw;
    while (_first < n && _still(a, b, _first)) {
      _first++;
    }
    while (_last > _first && _still(a, b, _last - 1)) {
      _last--;
    }
  }
  static bool _still(Float64List a, Float64List b, int i) =>
      a[3 * i] == b[3 * i] &&
      a[3 * i + 1] == b[3 * i + 1] &&
      a[3 * i + 2] == b[3 * i + 2];

  final Body _from, _end, body;
  int _first = 0;
  late int _last = _from.points.length;
  double _at = 0;

  /// Goes to [t] of the way, and tells whether that changed anything.
  bool to(double t) {
    if (t == _at) return false;
    _at = t;
    void mix(Float64List a, Float64List b, Float64List out) {
      for (int i = 3 * _first; i < 3 * _last; i++) {
        out[i] = a[i] + (b[i] - a[i]) * t;
      }
    }

    mix(_from.points.raw, _end.points.raw, body.points.raw);
    mix(_from.normals.raw, _end.normals.raw, body.normals.raw);
    // Lids shut in a moment, not as slowly as a mouth moves.
    final tint = _ramp(.45, .70, t);
    final a = _from.colors.raw, b = _end.colors.raw, out = body.colors.raw;
    for (int i = _first; i < _last; i++) {
      out[i] = a[i] == b[i] ? a[i] : _Comb.blend(a[i], b[i], tint);
    }
    return true;
  }
}

/// A player standing square, or only their [bust], down to the hands.
Body portrait(
  bool blue, {
  bool woman = false,
  Outfit? outfit,
  int lookId = 0,
  bool bust = false,
  bool legs = true,
  Mood mood = Mood.calm,
}) {
  final body = Body(
    blue,
    detail: true,
    woman: woman,
    outfit: outfit,
    lookId: lookId,
    mood: mood,
  );
  const chest = P(0, 0, 1.42);
  body.torso(
    const P(0, 0, .9),
    chest,
    mood == Mood.regret ? const P(0, .046, 1.628) : const P(0, .036, 1.632),
    1,
    0,
    look: switch (mood) {
      Mood.calm || Mood.friendly => 0,
      Mood.joy => .05,
      Mood.regret => -.20,
    },
  );
  for (int s in [-1, 1]) {
    if (legs && !bust) {
      body.leg(
        P(s * .102, 0, .91),
        P(s * .125, .042, .489),
        P(s * .145, -.012, .064),
        s,
        1,
      );
    }
    body.arm(
      P(s * .196, 0, 1.402),
      P(s * .262, -.030, 1.101),
      P(s * .276, .065, .850),
      1,
      side: s,
      handAxis: P(s * -.10, .22, -1),
      curl: .42,
    );
  }
  return body;
}

/// Where a hand is: its wrist, the ways its fingers, its thumb and its back
/// point, and whether it is closed round a handle.
typedef HandHold = ({P wrist, P along, P thumb, P back, bool grip});

/// A limb close up. Its first seven numbers a point are those of the limbs
/// on court; an arm adds how much the point belongs to the hand, and where
/// it is from the wrist round a handle and at ease.
class _Limb {
  _Limb(
    this.step,
    this.shape,
    this.at,
    this.lead,
    this.triangles, {
    required this.thumb,
    required this.turn,
    required this.heart,
    required this.way,
  });
  final int step;
  final Float64List shape;

  /// Where each point is on the picture of the skin.
  final Float32List at;

  /// The first point at the same place, for those along the seams.
  final Int32List lead;
  final Int32List triangles;

  /// Where the thumb is from the forearm at rest, and the [heart] and the
  /// [way] of the handle in the closed hand.
  final P thumb, heart, way;

  /// Which way round the axes of the hand go.
  final double turn;

  final _under = <double, Float32List>{};

  /// As [at], with no skin under a cloth from [top] to [foot].
  Float32List under(double top, double foot) => _under[top] ??= () {
    final to = Float32List.fromList(at);
    for (int i = 0, n = 0; i < shape.length; i += step, n++) {
      final w = shape[i + 6];
      final along = (shape[i + 2] - 1) * (1 - w) + shape[i + 5] * w;
      if (along <= top || along >= foot) continue;
      to[2 * n] = KitSheet.blank.x;
      to[2 * n + 1] = KitSheet.blank.y;
    }
    return to;
  }();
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
