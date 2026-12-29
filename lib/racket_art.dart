part of 'main.dart';

/// What shows under the lacquer: nothing, woven tows, pressed carbon chips
/// veined with gold, a night sky; and on grips a punched tape, stitched hide
/// or the pearled skin of a ray.
enum _Grain { none, twill, forged, stars, punched, hide, ray }

/// How a gear surface takes light: its colour, how sharply it reflects the
/// studio lamps, how metallic the reflection is, how much it glows and which
/// grain shows in it. A [pearl] is the colour paint shifts to where it curves
/// away.
typedef _Mat = ({
  int color,
  double gloss,
  double metal,
  double glow,
  _Grain grain,
  int? pearl,
});

/// The polish of a cut stone, which sparkles by itself.
const _stone = 1.3;

_Mat _mat(
  int color, {
  double gloss = .25,
  double metal = 0,
  double glow = 0,
  _Grain grain = _Grain.none,
  int? pearl,
}) => (
  color: color,
  gloss: gloss,
  metal: metal,
  glow: glow,
  grain: grain,
  pearl: pearl,
);

extension on _Mat {
  /// The same material with a [grain].
  _Mat on(_Grain grain, {double? gloss}) => _mat(
    color,
    gloss: gloss ?? this.gloss,
    metal: metal,
    glow: glow,
    grain: grain,
    pearl: pearl,
  );

  /// The same paint or metal with a gentler shine.
  _Mat get soft => _mat(
    color,
    gloss: gloss * .5,
    metal: metal * .85,
    glow: glow * .5,
    grain: grain,
    pearl: pearl,
  );
}

/// Bare woven carbon in the tint of [base], under clear lacquer.
_Mat _carbon(int base) => _mat(
  _mixRgb(base, 0x7d90ae, .38),
  gloss: 1,
  metal: .25,
  grain: _Grain.twill,
);

/// The grains, multiplied into the lit colours. One strip holds them side by
/// side: it repeats along a part, and white bands between the grains leave
/// paint untouched.
abstract final class _Cloth {
  /// The unit of the strip: the width of a carbon tow in metres.
  static const tow = .0009;

  /// The weave repeats every four tows, the strip every [long].
  static const repeat = 4, long = 32, wide = 184;
  static const bare = Offset(2, 42);

  static const _bands = {
    _Grain.twill: Rect.fromLTWH(0, 0, long + .0, 40),
    _Grain.forged: Rect.fromLTWH(0, 44, long + .0, 24),
    _Grain.stars: Rect.fromLTWH(0, 72, long + .0, 24),
    _Grain.punched: Rect.fromLTWH(0, 100, long + .0, 24),
    _Grain.hide: Rect.fromLTWH(0, 128, long + .0, 24),
    _Grain.ray: Rect.fromLTWH(0, 156, long + .0, 24),
  };

  /// The middle line of a grain on the strip.
  static double middle(_Grain grain) => _bands[grain]!.center.dy;

  static final _shaders = <int, ui.ImageShader>{};

  /// The strip drawn for a tow of [pixels] on screen, so small rackets get a
  /// calm even tone rather than a shimmer.
  static ui.ImageShader shader(double pixels) {
    var fine = 1;
    while (fine < 16 && fine < pixels) {
      fine *= 2;
    }
    return _shaders.putIfAbsent(fine, () => _draw(fine));
  }

  static ui.ImageShader _draw(int fine) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(fine.toDouble());
    canvas.drawRect(
      Rect.fromLTWH(0, 0, long + .0, wide + .0),
      Paint()..color = white,
    );
    for (final MapEntry(key: grain, value: band) in _bands.entries) {
      canvas
        ..save()
        ..clipRect(band);
      switch (grain) {
        case _Grain.forged:
          _forge(canvas, band);
        case _Grain.stars:
          _scatter(canvas, band);
        case _Grain.punched:
          _punch(canvas, band);
        case _Grain.hide:
          _tan(canvas, band);
        case _Grain.ray:
          _pearl(canvas, band);
        default:
          _weave(canvas, band, fine);
      }
      canvas.restore();
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(long * fine, wide * fine);
    picture.dispose();
    return ui.ImageShader(
      image,
      TileMode.repeated,
      TileMode.clamp,
      Matrix4.diagonal3Values(1 / fine, 1 / fine, 1).storage,
      filterQuality: FilterQuality.low,
    );
  }

  /// A two by two twill.
  static void _weave(Canvas canvas, Rect band, int fine) {
    // Each tow passes over two and under two, one step on from the last. The
    // two directions catch the light differently, brightest where they crest.
    void float(Rect at, bool along, int crest, int dip) {
      canvas.drawRect(
        at,
        Paint()
          ..shader = ui.Gradient.linear(
            along ? at.centerLeft : at.topCenter,
            along ? at.centerRight : at.bottomCenter,
            [Color(dip), Color(crest), Color(dip)],
            [0, .5, 1],
          ),
      );
      // A thin shadow parts it from its neighbour.
      canvas.drawRect(
        along
            ? Rect.fromLTWH(at.left, at.bottom - .1, at.width, .1)
            : Rect.fromLTWH(at.right - .1, at.top, .1, at.height),
        Paint()..color = const Color(0x66000000),
      );
    }

    for (var y = -2; y < band.height; y++) {
      for (var x = -2; x < long; x++) {
        final step = (x + y) % repeat;
        if (step == 0) {
          final at = Rect.fromLTWH(x + .0, y + .0, 2, 1);
          float(at, true, 0xffffffff, 0xffb4b4b4);
        }
        if (step == 2) {
          final at = Rect.fromLTWH(x + .0, y - 1.0, 1, 2);
          float(at, false, 0xff828282, 0xff545454);
        }
      }
    }
    // From afar the weave melts into one tone, and names on it stay clear.
    if (fine < 4) {
      canvas.drawRect(
        band,
        Paint()..color = Color(fine == 1 ? 0xd0989898 : 0x80989898),
      );
    }
  }

  /// Chips of carbon pressed at all angles, with gold run into the cracks.
  static void _forge(Canvas canvas, Rect band) {
    final dice = Random(11);
    canvas.drawRect(band, Paint()..color = const Color(0xff2c2a2b));
    for (var n = 0; n < 420; n++) {
      final turn = dice.nextDouble() * pi, size = 1.1 + dice.nextDouble() * 2;
      final at = Offset(
        dice.nextDouble() * long,
        band.top + dice.nextDouble() * band.height,
      );
      final corners = [
        for (var k = 0; k < 5; k++)
          Offset.fromDirection(
            turn + k * 2 * pi / 5 + dice.nextDouble() * .8,
            size * (k.isEven ? 1.0 : .55),
          ),
      ];
      // Each chip mirrors the lamps its own way.
      final bright = pow(dice.nextDouble(), 1.9) * .72 + .16;
      Color grey(double v) =>
          Color.from(alpha: 1, red: v, green: v * .97, blue: v * .95);
      for (final wrap in [-long, 0, long]) {
        final o = at + Offset(wrap + .0, 0);
        canvas.drawPath(
          Path()..addPolygon([for (final c in corners) o + c], true),
          Paint()
            ..shader = ui.Gradient.linear(
              o - Offset.fromDirection(turn, size),
              o + Offset.fromDirection(turn, size),
              [grey(bright), grey(bright * .5)],
            ),
        );
      }
    }
    for (var n = 0; n < 9; n++) {
      var at = Offset(n * long / 9, band.top + dice.nextDouble() * 24);
      var way = dice.nextDouble() * 2 * pi;
      final path = [at];
      for (var k = 0; k < 7; k++) {
        way += (dice.nextDouble() - .5) * 1.7;
        at += Offset.fromDirection(way, 1 + dice.nextDouble() * 1.8);
        path.add(at);
      }
      for (final wrap in [-long, 0, long]) {
        final line = Path()
          ..addPolygon([for (final p in path) p + Offset(wrap + .0, 0)], false);
        for (final (width, color) in [
          (.95, 0x55ff7a10),
          (.42, 0xffe9992a),
          (.16, 0xfffff0b8),
        ]) {
          canvas.drawPath(
            line,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeJoin = StrokeJoin.round
              ..strokeWidth = width
              ..color = Color(color),
          );
        }
      }
    }
  }

  /// Tape with rows of small holes.
  static void _punch(Canvas canvas, Rect band) {
    for (var y = 0; y < band.height; y += 2) {
      for (var x = 0; x <= long; x += 2) {
        final o = Offset(x + (y % 4 == 0 ? 0 : 1), band.top + y + 1);
        canvas
          ..drawCircle(
            o + const Offset(.08, .10),
            .46,
            Paint()..color = const Color(0xffffffff),
          )
          ..drawCircle(o, .40, Paint()..color = const Color(0xff4a4a4a));
      }
    }
  }

  /// Leather: soft uneven pebbles parted by darker creases.
  static void _tan(Canvas canvas, Rect band) {
    final dice = Random(3);
    canvas.drawRect(band, Paint()..color = const Color(0xff8a8a8a));
    for (var n = 0; n < 900; n++) {
      final size = .45 + dice.nextDouble() * .55;
      final at = Offset(
        dice.nextDouble() * long,
        band.top + dice.nextDouble() * band.height,
      );
      final v = .72 + .28 * dice.nextDouble();
      for (final wrap in [-long, 0, long]) {
        final o = at + Offset(wrap + .0, 0);
        final box = Rect.fromCenter(
          center: o,
          width: size * 2.2,
          height: size * 1.6,
        );
        canvas.drawOval(
          box,
          Paint()
            ..shader = ui.Gradient.radial(o, size * 1.15, [
              Color.from(alpha: 1, red: v, green: v, blue: v),
              const Color(0xff8a8a8a),
            ]),
        );
      }
    }
  }

  /// Ray skin: close round pearls, with a row of large ones down the middle.
  static void _pearl(Canvas canvas, Rect band) {
    canvas.drawRect(band, Paint()..color = const Color(0xff4c4c4c));
    void bead(Offset o, double size) => canvas.drawCircle(
      o,
      size,
      Paint()
        ..shader = ui.Gradient.radial(
          o - Offset(size * .25, size * .3),
          size * 1.2,
          const [Color(0xffffffff), Color(0xffb8b8b8), Color(0xff5a5a5a)],
          const [0, .55, 1],
        ),
    );
    for (var y = 0; y <= band.height; y++) {
      for (var x = 0; x <= long; x++) {
        bead(Offset(x + (y.isEven ? 0 : .5), band.top + y), .50);
      }
    }
    for (var x = 0; x <= long; x += 4) {
      bead(Offset(x + .0, band.center.dy), 1.35);
    }
  }

  /// A violet night with drifts of light and stars of every size.
  static void _scatter(Canvas canvas, Rect band) {
    final dice = Random(5);
    canvas.drawRect(band, Paint()..color = const Color(0xff24145c));
    void at(void Function(Offset o) draw) {
      final o = Offset(
        dice.nextDouble() * long,
        band.top + dice.nextDouble() * band.height,
      );
      for (final wrap in [-long, 0, long]) {
        draw(o + Offset(wrap + .0, 0));
      }
    }

    for (var n = 0; n < 16; n++) {
      final color = Color([0x885a35c8, 0x7a120a38, 0x66a8439c][n % 3]);
      final size = 3 + dice.nextDouble() * 4;
      at(
        (o) => canvas.drawCircle(
          o,
          size,
          Paint()
            ..shader = ui.Gradient.radial(o, size, [
              color,
              color.withValues(alpha: 0),
            ]),
        ),
      );
    }
    for (var n = 0; n < 230; n++) {
      final size = .07 + .30 * pow(dice.nextDouble(), 5).toDouble();
      final paint = Paint()
        ..color = Color(
          n % 5 == 0 ? 0xffffd0c0 : 0xffffffff,
        ).withValues(alpha: .55 + .45 * dice.nextDouble());
      at((o) {
        canvas.drawCircle(o, size, paint);
        if (size < .2) return;
        // The brightest have four rays.
        final long = size * 4.2, thin = size * .3;
        canvas.drawPath(
          Path()..addPolygon([
            for (var k = 0; k < 8; k++)
              o + Offset.fromDirection(k * pi / 4, k.isEven ? long : thin),
          ], true),
          paint,
        );
      });
    }
  }
}

int _mixRgb(int a, int b, double t) {
  int c(int s) {
    final x = (a >> s) & 255, y = (b >> s) & 255;
    return (x + (y - x) * t).round().clamp(0, 255) << s;
  }

  return c(16) | c(8) | c(0);
}

/// A detailed product mesh for the store. It is built once per design and
/// kept, so a card or a turntable only rotates and lights it.
class _Gear {
  final points = <P>[], normals = <P>[];
  final mats = <_Mat>[];
  final faces = <Face>[];

  /// Where each point lies on the [_Cloth].
  final cloth = <Offset>[];
  late final clothing = Float32List.fromList([
    for (final o in cloth) ...[o.dx, o.dy],
  ]);

  /// Draw order nudge, in metres toward the viewer, for the faces added
  /// next. Parts set into one another need it: faces are sorted whole.
  double lift = 0;
  final lifts = <double>[];

  /// How far down the handle, in metres, the faces added next count as lying
  /// when they are sorted. Sections that follow each other along the racket
  /// each get their own, so the nearer one always covers the seam cleanly.
  double section = 0;
  final sections = <double>[];

  /// Adds a grid of [rows] by [cols] points. Separate patches never share
  /// vertices, so colours and bevels meet at a crisp edge. Normals point
  /// away from [core]. [wrap] smooths across a tube whose last column
  /// repeats the first. Pieces of one smooth surface pass its true [normal],
  /// and carbon ones where their cloth starts ([along], in metres) and how
  /// tightly it is drawn across ([snug]), so no seam shows between them.
  void patch(
    int rows,
    int cols,
    P Function(int i, int j) at,
    _Mat Function(int i, int j) mat,
    P Function(int i) core, {
    bool wrap = false,
    P Function(int i, int j)? normal,
    double along = 0,
    double snug = 1,
  }) {
    final start = points.length;
    for (var i = 0; i < rows; i++) {
      for (var j = 0; j < cols; j++) {
        points.add(at(i, j));
        mats.add(mat(i, j));
      }
    }
    P p(int i, int j) => points[start + i * cols + j];
    final grain = mats[start].grain;
    if (grain != _Grain.none) {
      final centre = _Cloth.middle(grain);
      // Laid along the middle of the patch, measured on its surface.
      var length = along;
      for (var i = 0; i < rows; i++) {
        final middle = cols ~/ 2;
        if (i > 0) length += (p(i, middle) - p(i - 1, middle)).length;
        final reach = [.0];
        for (var j = 1; j < cols; j++) {
          reach.add(reach.last + (p(i, j) - p(i, j - 1)).length);
        }
        final span = reach.last / _Cloth.tow;
        // Round a tube the pattern has to meet itself.
        final fit = wrap
            ? max(1, (span / _Cloth.repeat).round()) * _Cloth.repeat / span
            : snug;
        for (final r in reach) {
          cloth.add(
            Offset(
              length / _Cloth.tow,
              centre + (r / _Cloth.tow - span / 2) * fit,
            ),
          );
        }
      }
    } else {
      cloth.addAll(List.filled(rows * cols, _Cloth.bare));
    }
    var facing = 0.0;
    final found = <P>[];
    for (var i = 0; i < rows; i++) {
      for (var j = 0; j < cols; j++) {
        final edge = j == 0 || j == cols - 1;
        if (normal != null) {
          final n = normal(i, j);
          // Which way round the faces go, told from the surface itself.
          if (i + 1 < rows && j + 1 < cols) {
            final face = (p(i, j + 1) - p(i, j)).cross(p(i + 1, j) - p(i, j));
            facing += face.dot(n);
          }
          found.add(n);
          continue;
        }
        final across = wrap && edge
            ? p(i, 1) - p(i, cols - 2)
            : p(i, min(cols - 1, j + 1)) - p(i, max(0, j - 1));
        final along = p(min(rows - 1, i + 1), j) - p(max(0, i - 1), j);
        final n = across.cross(along).unit;
        facing += n.dot(p(i, j) - core(i));
        found.add(n);
      }
    }
    final flip = facing < 0;
    normals.addAll(flip && normal == null ? found.map((n) => n * -1) : found);
    for (var i = 0; i + 1 < rows; i++) {
      for (var j = 0; j + 1 < cols; j++) {
        lifts
          ..add(lift)
          ..add(lift);
        sections
          ..add(section)
          ..add(section);
        final a = start + i * cols + j, b = a + 1, c = a + cols, d = c + 1;
        if (flip) {
          faces
            ..add((a, c, b))
            ..add((b, c, d));
        } else {
          faces
            ..add((a, b, c))
            ..add((b, d, c));
        }
      }
    }
  }

  /// A smooth round tube along [path].
  void tube(
    int rows,
    P Function(int i) path,
    double radius,
    _Mat Function(int i) mat, {
    int sides = 6,
    double Function(int i)? swell,
  }) => patch(
    rows,
    sides + 1,
    (i, j) {
      final axis = (path(min(rows - 1, i + 1)) - path(max(0, i - 1))).unit;
      final u = axis.cross(const P(0, 1, 0)).unit, v = axis.cross(u);
      final t = 2 * pi * j / sides;
      final r = radius * (swell?.call(i) ?? 1);
      return path(i) + u * (r * cos(t)) + v * (r * sin(t));
    },
    (i, _) => mat(i),
    path,
    wrap: true,
  );

  /// A turned part around the racket's long axis: (height, radius) pairs.
  /// With [flat] every side is a separate facet, as on a cut metal cap.
  void lathe(
    List<(double z, double r)> profile,
    _Mat Function(int i, int j) mat, {
    int sides = 28,
    bool flat = false,
    double squash = 1,
  }) {
    // Each step of the profile is its own band, for hard machined edges.
    P at((double, double) k, double t) =>
        P(k.$2 * cos(t), k.$2 * squash * sin(t), k.$1);
    for (var b = 0; b + 1 < profile.length; b++) {
      P core(int i) => P(0, 0, (profile[b].$1 + profile[b + 1].$1) / 2);
      if (flat) {
        for (var s = 0; s < sides; s++) {
          patch(
            2,
            2,
            (i, j) => at(profile[b + i], 2 * pi * (s + j + .5) / sides),
            (_, _) => mat(b, s),
            core,
          );
        }
      } else {
        patch(
          2,
          sides + 1,
          (i, j) => at(profile[b + i], 2 * pi * j / sides),
          (_, j) => mat(b, j),
          core,
          wrap: true,
        );
      }
    }
  }

  /// The points on polished metal, which can sparkle.
  late final metal = [
    for (final (i, m) in mats.indexed)
      if (m.metal > .7 && m.gloss >= .8) i,
  ];

  /// The few fixed spots that sparkle as the racket turns: on the metal,
  /// clear of any stones, and on the stones themselves.
  late final metalSpots = _spots([
    for (final i in metal)
      if (!stoneSpots.any((s) => (points[s] - points[i]).length < .012)) i,
  ], 12);
  late final stoneSpots = _spots(_stones, 9);

  /// Spots on lacquer and carbon: round the head and down the shaft.
  late final glossSpots = _spots(
    [
      for (final (i, m) in mats.indexed)
        if (m.metal <= .5 &&
            m.gloss >= .5 &&
            m.gloss < 1.2 &&
            (points[i].z > .33 || (points[i].z > .09 && points[i].z < .27)))
          i,
    ],
    24,
    reach: .04,
  );

  late final _stones = [
    for (final (i, m) in mats.indexed)
      if (m.gloss == _stone) i,
  ];

  /// Up to [count] of the points [from], far apart and facing every way: [reach] is the
  /// distance that counts as much as a turn of 60 degrees.
  List<int> _spots(List<int> from, int count, {double reach = .06}) {
    if (from.isEmpty) return const [];
    final set = [from.first];
    final gap = List.filled(from.length, double.infinity);
    while (set.length < count) {
      var far = 0;
      for (final (k, i) in from.indexed) {
        final last = set.last;
        gap[k] = min(
          gap[k],
          (points[i] - points[last]).length / reach +
              (normals[i] - normals[last]).length,
        );
        if (gap[k] > gap[far]) far = k;
      }
      set.add(from[far]);
    }
    return set;
  }

  /// Butt and tip, along the racket.
  late final low = points.map((p) => p.z).reduce(min);
  late final high = points.map((p) => p.z).reduce(max);

  static final _plain = <Finish, _Gear>{};

  /// Any racket for the close look: its showpiece, or else the simple mesh
  /// the court uses, lit like a product.
  static _Gear closeUp(Finish f) =>
      racket(f) ??
      _plain.putIfAbsent(f, () {
        final b = Body(
          true,
          detail: true,
          outfit: {'Racket': f},
        )..racket(const P(0, 0), const P(0, 0, gripToCenter), const P(0, 1, 0));
        return _Gear()
          ..points.addAll([
            // End the shaft just inside its sleeve: running on through it,
            // the two show through each other up close.
            for (final p in b.points)
              (p.z - (gripToCenter - .128)).abs() < 1e-6 &&
                      (p.flat.length - .005).abs() < 1e-4
                  ? P(p.x, p.y, p.z - .042)
                  : p,
          ])
          ..normals.addAll(b.normals)
          ..mats.addAll([for (final c in b.colors) _mat(c, gloss: .7)])
          ..cloth.addAll(List.filled(b.points.length, _Cloth.bare))
          ..faces.addAll(b.faces)
          ..lifts.addAll(List.filled(b.faces.length, 0))
          ..sections.addAll(List.filled(b.faces.length, 0))
          // The court mesh leaves the butt open, which shows up close.
          ..lathe(const [
            (-.056, .018),
            (-.0575, .015),
            (-.058, 0),
          ], (_, _) => _mat(0x2a3444, gloss: .6));
      });

  static final _made = <Finish, _Gear?>{};

  /// The showpiece mesh of a racket, or null for designs that still use
  /// the simple one.
  static _Gear? racket(Finish f) => _made.putIfAbsent(f, () {
    final make = _Make.of(f);
    return make == null ? null : _craft(make);
  });

  /// Tells each time a mesh asked for with [prepare] is ready.
  static final arrivals = ValueNotifier(0);
  static final _wanted = <Finish>[];
  static bool _crafting = false;

  static bool ready(Finish f) => _made.containsKey(f);

  /// Builds the mesh of [f] away from the main thread, which would miss
  /// frames over it. One at a time; [urgent] ones, on show now, go first.
  static void prepare(Finish f, {bool urgent = false}) {
    if (ready(f) || !urgent && _wanted.contains(f)) return;
    _wanted.remove(f);
    urgent ? _wanted.insert(0, f) : _wanted.add(f);
    if (!_crafting) _craftWanted();
  }

  static Future<void> _craftWanted() async {
    _crafting = true;
    // Lets everything on show ask before the first is picked.
    await null;
    while (_wanted.isNotEmpty) {
      final f = _wanted.removeAt(0);
      if (ready(f)) continue;
      final make = _Make.of(f);
      _Gear? gear;
      if (make != null) {
        try {
          gear = await compute(_craftAll, make);
        } catch (_) {
          // No thread to spare: build it here after all.
          gear = _craft(make);
        }
      }
      _made.putIfAbsent(f, () => gear);
      arrivals.value++;
    }
    _crafting = false;
  }

  /// The mesh with everything drawing it needs worked out.
  static _Gear _craftAll(_Make make) => _craft(make)
    ..clothing
    ..metal;
}

/// Builds a racket of any make. Metres, handle at the origin, the long axis
/// up and the face toward positive y.
_Gear _craft(_Make make) {
  final g = _Gear();
  // Proportions of a real frame: 675 mm long with a 250 by 200 mm head, a
  // slim grip and a long shaft.
  const mid = .430, tall = .125;
  final (wide, shoulder, hip) = make.head;
  final section = make.section;

  // ── Head ──────────────────────────────────────────────────────────────
  // s runs from the tip (0) round to the throat (pi), on either side.
  P rim(double s, double side) {
    // Pushing the diagonals out squares the oval up.
    final push =
        1 + (cos(s) > 0 ? shoulder : hip) * pow(sin(2 * s), 2).toDouble();
    final x = cos(s) * push, y = sin(s) * side * push;
    return P(
      wide * y * (1 + .03 * x),
      0,
      mid + tall * x * (1.10 - .10 * x * x),
    );
  }

  // The frame swells into a blade near the throat and thins at the tip.
  double depth(double s) =>
      1 + .12 * ease(1.75, 2.75, s) - .10 * (1 - ease(.2, 1.1, s));
  double chord(double s) => 1 + .12 * ease(2.0, 2.9, s) + .08 * sin(s) * sin(s);
  // Outward in the plane of the head.
  P outward(double s, double side) {
    final at = rim(s, side);
    final ahead = rim(s + .01, side) - rim(s - .01, side);
    final out = P(ahead.z, 0, -ahead.x).unit;
    return out.dot(at - const P(0, 0, mid)) < 0 ? out * -1 : out;
  }

  P skin(double s, double side, (double, double) k) =>
      rim(s, side) +
      outward(s, side) * (k.$1 * chord(s)) +
      P(0, k.$2 * depth(s), 0);

  g.lift = .004;
  // Colour blocks along the frame; each cut slants across the facets.
  final look = make.look, cuts = look.cuts;
  // How far across the wedge each corner sits, for the slanted cuts.
  const slant = [0.0, .023, .049, .065, .065, .049, .023, 0.0];
  for (final side in [-1.0, 1.0]) {
    for (var b = 0; b + 1 < cuts.length; b++) {
      final steps = max(2, ((cuts[b + 1] - cuts[b]) / .034).ceil() + 1);
      double cut(int n, int corner) => n == 0 || n == cuts.length - 1
          ? cuts[n]
          : cuts[n] + slant[corner] * look.slant;
      for (var e = 0; e < section.length; e++) {
        double s(int i, int j) {
          final c = (e + j) % section.length, t = i / (steps - 1);
          return cut(b, c) + (cut(b + 1, c) - cut(b, c)) * t;
        }

        g.patch(
          steps,
          2,
          (i, j) => skin(s(i, j), side, section[(e + j) % section.length]),
          (i, j) => look.paint(b, s(i, j), side, e),
          (i) => rim(s(i, 0), side),
          // No two facets show the same stretch of the grain.
          along: tall * cuts[b] + .0067 * e + (side > 0 ? .0131 : 0),
          normal: !make.tube
              ? null
              : (i, j) {
                  final (x, y) = section[(e + j) % section.length];
                  return (outward(s(i, j), side) * (x / .0037) +
                          P(0, y / .0050, 0))
                      .unit;
                },
        );
      }
    }
  }

  // The maker's name along one side and the model along the other, both
  // reading toward the tip so the head stays balanced. Strokes
  // are drawn on a unit letter box and laid on the flat facet.
  const script = {
    'G': [(1.0, 1.0), (.0, 1.0), (.0, .0), (1.0, .0), (1.0, .5), (.5, .5)],
    'K': [(.0, .0), (.0, 1.0), (.0, .45), (1.0, 1.0), (.3, .62), (1.0, .0)],
    'J': [(1.0, 1.0), (1.0, .0), (.0, .0), (.0, .4)],
    'D': [(.0, .0), (.0, 1.0), (.75, 1.0), (1.0, .75), (1.0, .0), (.0, .0)],
    'M': [(.0, .0), (.0, 1.0), (.5, .45), (1.0, 1.0), (1.0, .0)],
    'N': [(.0, .0), (.0, 1.0), (1.0, .0), (1.0, 1.0)],
    'V': [(.0, 1.0), (.5, .0), (1.0, 1.0)],
    'P': [(.0, .0), (.0, 1.0), (1.0, 1.0), (1.0, .45), (.0, .45)],
    'B': [
      (.0, .0), (.0, 1.0), (.85, 1.0), (.85, .55), (.0, .55), (1.0, .55), //
      (1.0, .0), (.0, .0),
    ],
    'X': [(.0, .0), (1.0, 1.0), (.5, .5), (.0, 1.0), (1.0, .0)],
    'U': [(.0, 1.0), (.0, .0), (1.0, .0), (1.0, 1.0)],
    'S': [(1.0, 1.0), (.0, 1.0), (.0, .5), (1.0, .5), (1.0, .0), (.0, .0)],
    'O': [(.0, .0), (.0, 1.0), (1.0, 1.0), (1.0, .0), (.0, .0)],
    'L': [(.0, 1.0), (.0, .0), (1.0, .0)],
    'T': [(.0, 1.0), (1.0, 1.0), (.5, 1.0), (.5, .0)],
    'I': [(.0, .0), (.0, 1.0)],
    'C': [(1.0, 1.0), (.0, 1.0), (.0, .0), (1.0, .0)],
    'A': [(.0, .0), (.0, 1.0), (1.0, 1.0), (1.0, .0), (1.0, .5), (.0, .5)],
    'R': [(.0, .0), (.0, 1.0), (1.0, 1.0), (1.0, .5), (.0, .5), (1.0, .0)],
    'F': [(1.0, 1.0), (.0, 1.0), (.0, .0), (.0, .5), (.8, .5)],
    'E': [
      (1.0, 1.0),
      (.0, 1.0),
      (.0, .0),
      (1.0, .0),
      (.0, .0),
      (.0, .5),
      (.8, .5),
    ],
  };
  g.lift = .009;
  // A long name is set smaller, to end before the next colour.
  double fitted(String word) {
    var length = .0;
    for (final l in word.split('')) {
      if (l != ' ') length += l == 'I' ? .036 : .098;
    }
    return min(.74, .54684 / length);
  }

  final (near1, near2) = make.lettered;
  for (final (side, face, word) in [
    if (!make.loan) ...[
      (1.0, 1.0, make.series),
      (-1.0, 1.0, make.model),
      (-1.0, -1.0, make.series),
      (1.0, -1.0, make.model),
    ],
  ]) {
    final size = fitted(word);
    // The top of the letters points away from the head on the first side
    // and into it on the other: the same way up across the racket.
    final outward = side == face;
    var pen = 2.21;
    for (final letter in word.split('')) {
      if (letter == ' ') {
        pen -= .05;
        continue;
      }
      P on(double u, double v) {
        // A lean of the letters matches the slashes.
        final s = pen - (.062 * u + .018 * v) * size;
        final a = skin(s, side, (near1.$1, near1.$2 * face));
        final b = skin(s, side, (near2.$1, near2.$2 * face));
        final up = outward ? v : 1 - v;
        return b.mix(a, .14 + .72 * up) + P(0, .00025 * face, 0);
      }

      final path = script[letter]!;
      for (var i = 0; i + 1 < path.length; i++) {
        final (u0, v0) = path[i];
        final (u1, v1) = path[i + 1];
        final a = on(u0, v0), b = on(u1, v1);
        final way = (b - a).unit * .00042;
        final flat =
            (skin(2, side, (near1.$1, near1.$2 * face)) -
                    skin(2, side, (near2.$1, near2.$2 * face)))
                .cross(rim(2.01, side) - rim(2, side))
                .unit;
        final off = way.cross(flat);
        g.patch(
          2,
          2,
          (i, j) => (i == 0 ? a - way : b + way) + off * (j == 0 ? -1 : 1),
          (_, _) => _mat(look.ink, gloss: .3, glow: .35),
          (_) => (a + b) * .5 - P(0, .01 * face, 0),
        );
      }
      pen -= (letter == 'I' ? .036 : .098) * size;
    }
  }

  // Lines inlaid along the front and back, drawn out to a point.
  for (final (from, to, across, half, m) in look.lines) {
    for (final side in [-1.0, 1.0]) {
      for (final face in [-1.0, 1.0]) {
        const rows = 24;
        g.patch(
          rows,
          2,
          (i, j) {
            final t = i / (rows - 1), s = from + (to - from) * t;
            final a = skin(s, side, (near2.$1, near2.$2 * face));
            final b = skin(s, side, (near1.$1, near1.$2 * face));
            final width = half * ease(0, .5, t) * ease(0, .08, 1 - t);
            return a.mix(b, across) +
                (b - a).unit * (width * (j == 0 ? -1 : 1)) +
                P(0, .0002 * face, 0);
          },
          (_, _) => m,
          (i) => rim(from + (to - from) * i / (rows - 1), side),
        );
      }
    }
  }

  // ── Strings ───────────────────────────────────────────────────────────
  // Where the frame crosses a given width or height, by bisection.
  double solve(double low, double high, double Function(double) f) {
    final rising = f(high) > f(low);
    for (var i = 0; i < 30; i++) {
      final m = (low + high) / 2;
      (f(m) < 0) == rising ? low = m : high = m;
    }
    return (low + high) / 2;
  }

  g.lift = 0;
  // Strings stop at the inner wall, so none shows through the frame.
  P wall(double s, double side) => skin(s, side, (section[3].$1 * .92, 0));
  final widest = solve(
    .8,
    2.2,
    (s) => wall(s + .001, 1).x - wall(s - .001, 1).x,
  );
  const mains = 22, crosses = 23;
  const mainGap = .0081, crossGap = .0104;
  // The brand mark inked on the strings from tier 6 up, the same way
  // up as the inlay. The H is white and the blades take the colour of the
  // series, so the two stay apart on the grid.
  const inked = .066;
  final blades = switch (make.tier) {
    8 => _mat(0xf0a23c, gloss: .3, glow: .22),
    7 => _mat(0xd8fe50, gloss: .4, glow: .55),
    _ => _mat(0xf5917f, gloss: .3, glow: .3),
  };
  final letter = _mat(0xffffff, gloss: .4, glow: .75);
  bool? marked(P p) =>
      make.tier < 6 ? null : _markAt((p.z - mid) / inked, p.x / inked);
  final plain = _mat(look.string, gloss: .4, glow: .06);
  final cross = _mat(look.string2, gloss: .4, glow: .06);
  // Paint sits thick on a string. Fine steps keep the mark's edges sharp.
  final fine = make.tier < 6 ? 1.0 : 1.7;
  double coat(P p) => marked(p) == null ? 1 : 1.55;
  // From tier 4 the strings are dyed in a fade.
  final fade = look.fade;
  _Mat ink(P p, _Mat plain) {
    if (marked(p) case final on?) return on ? letter : blades;
    if (fade == null) return plain;
    final t = ((p.z - mid) / tall + 1) / 2;
    return _mat(_mixRgb(fade.$1, fade.$2, t), gloss: .4, glow: .14);
  }

  // Every string goes through the frame. [hole] sets its grommet: a slim
  // nylon barrel inside, in line with the string, and its flat head outside,
  // in the groove. [run] is the way the string leaves the frame.
  final heads = <double>[];
  // The frame's own colour in the shade, so grommets never look like dots.
  _Mat shade(double s, double side, int facet, double dark) {
    var b = 0;
    while (b + 2 < cuts.length && cuts[b + 1] <= s) {
      b++;
    }
    final m = look.paint(b, s, side, facet);
    // Grain and light do not carry over to a part this small.
    final plain = m.grain != _Grain.none || m.glow > .5 && facet == 3;
    return _mat(_mixRgb(plain ? 0x24252b : m.color, 0x07080b, dark), gloss: .5);
  }

  void hole(double s, double side, P run) {
    final at = wall(s, side), out = outward(s, side);
    // Where the string comes in at a slant the barrel reaches further.
    final long = .0011 / max(.5, run.dot(out).abs());
    final u = run.cross(const P(0, 1, 0)).unit, v = run.cross(u);
    // Along the string from the wall, and how wide: collar, barrel, lip.
    final shape = [
      (-.0002, .00100), (.0005, .00098), (.0007, .00082), //
      (long, .00074), (long + .00016, .00064), (long + .00018, .00050),
    ];
    final nylon = shade(s, side, 3, .45);
    g
      ..lift = .0055
      ..patch(
        shape.length,
        9,
        (i, k) {
          final (along, wide) = shape[i];
          final a = 2 * pi * k / 8;
          return at + run * along + (u * cos(a) + v * sin(a)) * wide;
        },
        (_, _) => nylon,
        (i) => at + run * shape[i].$1,
        wrap: true,
      )
      ..lift = .004;
    heads.add(s * side);
  }

  final tops = <double>[], lows = <double>[], flanks = <double>[];
  // Sorted with the frame, or its wall would hide where they go in.
  g.lift = .004;
  for (var m = 0; m < mains; m++) {
    final x = (m - (mains - 1) / 2) * mainGap;
    final sTop = solve(0, widest, (s) => wall(s, 1).x - x.abs());
    final sLow = solve(widest, pi, (s) => wall(s, 1).x - x.abs());
    final top = wall(sTop, x.sign), low = wall(sLow, x.sign);
    final rows = (60 * fine).round();
    P at(int i) {
      final z = low.z + (top.z - low.z) * i / (rows - 1);
      return P(x, .00055 * cos(pi * ((z - mid) / crossGap + m)), z);
    }

    g.tube(
      rows,
      at,
      .00052,
      (i) => ink(at(i), plain),
      sides: 4,
      swell: (i) => coat(at(i)),
    );
    hole(sTop, x.sign, const P(0, 0, -1));
    hole(sLow, x.sign, const P(0, 0, 1));
    tops.add(sTop * x.sign);
    lows.add(sLow * x.sign);
  }
  for (var c = 0; c < crosses; c++) {
    final z = mid + (c - (crosses - 1) / 2) * crossGap;
    if ((z - mid).abs() > tall * .92) continue;
    final s = solve(0, pi, (s) => wall(s, 1).z - z);
    final half = wall(s, 1).x;
    final rows = (56 * fine).round();
    P at(int i) {
      final x = half * (2 * i / (rows - 1) - 1);
      final n = x / mainGap + (mains - 1) / 2;
      return P(x, -.00055 * cos(pi * (n + c - (crosses - 1) / 2)), z);
    }

    g.tube(
      rows,
      at,
      .00052,
      (i) => ink(at(i), cross),
      sides: 4,
      swell: (i) => coat(at(i)),
    );
    for (final side in [-1.0, 1.0]) {
      hole(s, side, P(-side, 0, 0));
    }
    flanks.add(s);
  }

  // Outside, the string runs on from hole to hole, sunk in a groove round
  // the frame. The throat covers the lowest holes.
  final edge = section[0].$1, flat = min(.00105, section[0].$2.abs() * .8);
  final last = solve(widest, pi, (s) => rim(s, 1).x - .0135);
  P outer(double turn, double rise, double y) {
    final s = turn.abs(), side = turn < 0 ? -1.0 : 1.0;
    return skin(s, side, (edge, 0)) + outward(s, side) * rise + P(0, y, 0);
  }

  P away(double turn) => outward(turn.abs(), turn < 0 ? -1.0 : 1.0);
  const across = [-1.0, -.6, .6, 1.0];
  for (final side in [-1.0, 1.0]) {
    const rows = 90;
    double at(int i) => side * max(1e-4, last * i / (rows - 1));
    g
      ..lift = .0065
      ..patch(
        rows,
        across.length,
        (i, j) => outer(at(i), .00003, across[j] * flat),
        (i, j) => shade(at(i).abs(), side, 7, across[j].abs() < 1 ? .72 : .30),
        (i) => rim(at(i).abs(), side),
        normal: (i, _) => away(at(i)),
      );
  }
  g.lift = .0085;
  for (final turn in heads) {
    if (turn.abs() > last) continue;
    final centre = outer(turn, .00004, 0), n = away(turn);
    final u = n.cross(const P(0, 1, 0)).unit;
    P ring(double wide, int k) =>
        centre +
        (u * cos(k * pi / 5) + P(0, sin(k * pi / 5), 0)) * (wide * flat);
    g.patch(
      2,
      11,
      (i, k) => ring(i == 0 ? .45 : .95, k),
      (i, _) => shade(turn.abs(), turn.sign, 7, i == 0 ? .92 : .50),
      (_) => centre - n * .01,
      normal: (_, _) => n,
    );
  }
  // One string: up a main, over, down the next; and so with the crosses.
  // Laid flat in the groove and lit as if round: the outline of the frame
  // stays smooth, and from the front none of it shows.
  g.lift = .0105;
  void loop(double from, double to, _Mat mat) {
    if (max(from.abs(), to.abs()) > last) return;
    final thick = min(.00050, flat * .62);
    double at(int i) => from + (to - from) * i / 6;
    g.patch(
      7,
      5,
      (i, j) => outer(at(i), .00008, thick * (j - 2) / 2),
      (_, _) => mat,
      (i) => rim(at(i).abs(), at(i) < 0 ? -1 : 1),
      normal: (i, j) => (away(at(i)) + P(0, .62 * (j - 2), 0)).unit,
    );
  }

  for (var m = 0; m + 1 < mains; m++) {
    final ends = m.isEven ? tops : lows;
    loop(ends[m], ends[m + 1], ink(outer(ends[m], 0, 0), plain));
  }
  for (var c = 0; c + 1 < flanks.length; c++) {
    final side = c.isEven ? 1.0 : -1.0;
    loop(
      side * flanks[c],
      side * flanks[c + 1],
      ink(outer(side * flanks[c], 0, 0), cross),
    );
  }

  // ── Shaft and throat ──────────────────────────────────────────────────
  // One continuous rod, as moulded: a round 7 mm shaft that slowly flattens
  // and flares to 21 mm where it runs into the head. It ends just inside
  // the frame's outer wall, following its curve.
  const foot = .076, bloom = .262, waist = .250;
  double joint(double x) =>
      rim(solve(2, pi, (s) => rim(s, 1).x - x.abs()), 1).z - .0026;
  final crown = joint(0);
  double flare(double z) => max(.0, (z - waist) / (crown - waist));
  double broad(double z) =>
      .0036 + .0026 * pow(flare(z), 2) + .0043 * pow(flare(z), 5);
  // It thins again at the very end, to run into the frame's outer wall.
  double thick(double z) =>
      .0036 +
      .0010 * ease(waist, crown - .014, z) -
      .0014 * ease(crown - .010, crown, z);
  // From a circle (1) toward a rounded slab.
  double round(double z) => 1 - .45 * ease(waist, .292, z);
  P rod(double z, double a) {
    double bend(double v) => v.sign * pow(v.abs(), round(z));
    final k = bend(cos(a)), end = pow(flare(z), 4);
    return P(
      broad(z) * k,
      thick(z) * bend(sin(a)),
      z + (joint(broad(crown) * k) - crown) * end,
    );
  }

  P smooth(double z, double a) {
    final n = (rod(z, a + .02) - rod(z, a - .02))
        .cross(rod(z + .0005, a) - rod(z - .0005, a))
        .unit;
    return n.dot(P(cos(a), sin(a), 0)) < 0 ? n * -1 : n;
  }

  // Twenty-four tows go round the shaft, so the twill meets itself.
  const snug = 24 * _Cloth.tow / (2 * pi * .0036);
  g
    ..lift = .002
    ..section = .10;
  const bands = [
    foot, .083, .0845, .090, .0915, .184, .188, .1915, .195, .198, .201, //
    bloom,
  ];
  for (var b = 0; b + 1 < bands.length; b++) {
    final rows = bands[b + 1] - bands[b] > .02 ? 26 : 2;
    const sides = 32;
    // Starts at the back, so the cloth is centred on the face.
    double turn(int j) => 2 * pi * j / sides - pi / 2;
    double up(int i) => bands[b] + (bands[b + 1] - bands[b]) * i / (rows - 1);
    g.patch(
      rows,
      sides + 1,
      (i, j) {
        // The slash marks lean round the shaft.
        final lean =
            b >= 5 && b <= 10 && !(b == 10 && i == rows - 1) ||
                b == 4 && i == rows - 1
            ? make.lean * cos(turn(j))
            : .0;
        return rod(up(i), turn(j)) + P(0, 0, lean);
      },
      (i, j) => switch (b) {
        1 || 3 when !make.loan => look.metal,
        5 || 7 || 9 when !make.loan => look.accent,
        _ => look.rod(cos(turn(j)), sin(turn(j)), up(i)),
      },
      (i) => P(0, 0, up(i)),
      wrap: true,
      normal: (i, j) => smooth(up(i), turn(j)),
      along: bands[b],
    );
  }
  if (make.loan) {
    g
      ..lift = .004
      ..lathe(const [
        (.2360, .0037),
        (.2375, .0047),
        (.2590, .0049),
        (.2625, .0045),
        (.2632, .0037),
      ], (_, _) => look.cone)
      ..lift = .002;
  }
  // From here a coloured blade opens along each flank, growing from a point.
  double blade(double z) => .62 * ease(bloom, .300, z);
  for (var side = 0; side < 4; side++) {
    // Front, left flank, back, right flank.
    final face = side.isEven;
    const rows = 26;
    final cols = face ? 17 : 7;
    double up(int i) => bloom + (crown - bloom) * i / (rows - 1);
    double turn(int i, int j) {
      final open = blade(up(i)), half = face ? pi / 2 - open : open;
      return pi / 2 * (side + 1) + half * (2 * j / (cols - 1) - 1);
    }

    g.patch(
      rows,
      cols,
      (i, j) => rod(up(i), turn(i, j)),
      (i, j) => face
          ? look.rod(cos(turn(i, j)), side == 0 ? 1 : -1, up(i))
          : look.blade,
      (i) => P(0, 0, up(i)),
      normal: (i, j) => smooth(up(i), turn(i, j)),
      along: bloom,
      snug: snug,
    );
  }
  // How high the throat stands at [x] to the side of the middle.
  double proud(double x, double z) {
    final e = 2 / round(z);
    return thick(z) *
        pow(max(0, 1 - pow(x.abs() / broad(z), e)), 1 / e).toDouble();
  }

  // ── Jewellery ─────────────────────────────────────────────────────────
  // From tier 3 a polished collar holds the throat, swept back along its
  // flanks, and a fine thread winds up the shaft: two crossing ones from
  // tier 5.
  if (make.tier >= 3) {
    g.lift = .0045;
    double turn(int j) => 2 * pi * j / 40;
    P at(int i, int j) {
      final a = turn(j);
      final from = crown - .0032 - .0085 * pow(cos(a), 2);
      final p = rod(from + (crown - from) * i / 5, a);
      return p + P(p.x, p.y * 2, 0).unit * (i == 0 ? .0001 : .0005);
    }

    g.patch(
      6,
      41,
      at,
      (_, _) => look.metal,
      (i) => P(0, 0, crown),
      normal: (i, j) => smooth(crown - .004, turn(j)),
    );
    g.lift = .004;
    for (final hand in [1, if (make.tier >= 5) -1]) {
      const from = .0960, to = .1800, pitch = .0140, rows = 145;
      g.patch(
        rows,
        3,
        (i, j) {
          final z = from + (to - from) * i / (rows - 1);
          final a = hand * 2 * pi * (z - from) / pitch + pi / 2;
          final r = .0037 + (j == 1 ? .0003 : 0);
          return P(r * cos(a), r * sin(a), z + .00042 * (j - 1));
        },
        (_, _) => look.metal,
        (i) => P(0, 0, from + (to - from) * i / (rows - 1)),
      );
    }
  }
  // Eclipse alone has three tiny diamonds sunk into the collar on each face,
  // little over 1 mm across, the middle one a touch larger. Nothing stands
  // proud: the table lies level with the metal round it.
  if (make.single) {
    g.lift = .006;
    for (final face in [1, -1]) {
      for (final (turn, size) in [
        (-.72, .00052),
        (.0, .00068),
        (.72, .00052),
      ]) {
        final a = face * pi / 2 + turn;
        final z = crown - (.0032 + .0085 * pow(cos(a), 2)) * .5;
        final out = smooth(z, a);
        final across = (rod(z, a + .02) - rod(z, a - .02)).unit;
        final up = out.cross(across).unit;
        final seat = rod(z, a) + out * .0005;
        P at(int k, double reach, double rise, [double shift = 0]) {
          final turn = 2 * pi * (k + shift) / 8;
          return seat +
              (across * cos(turn) + up * sin(turn)) * (size * reach) +
              out * (size * rise);
        }

        void cut(P a, P b, P c, _Mat mat) {
          final n = (b - a).cross(c - a).unit, faces = n.dot(out) > 0;
          // A patch with a point for its first row cannot tell its own
          // front, so the corners go round the right way from the start.
          g.patch(
            2,
            2,
            (i, j) => i == 0 ? a : ((j == 0) == faces ? c : b),
            (_, _) => mat,
            (_) => seat - out * .01,
            normal: (_, _) => faces ? n : n * -1,
          );
        }

        // Neighbouring facets mirror light and dark, as a real stone does.
        // The shaded wall of the hole the stone sits in.
        final hole = _mat(0x5a4726, gloss: .3, metal: .2);
        const fires = [0xffffff, 0x8fb4dc, 0xe8f3ff, 0x54708f];
        for (var k = 0; k < 8; k++) {
          _Mat fire(int n) =>
              _mat(fires[(k * 3 + n) % 4], gloss: 1.2, metal: .3, glow: .3);
          // The hole, then the crown rising back to the surface.
          cut(at(k, 1.24, 0), at(k + 1, 1.24, 0), at(k, 1, -.28), hole);
          cut(at(k + 1, 1.24, 0), at(k + 1, 1, -.28), at(k, 1, -.28), hole);
          cut(
            at(k, 1, -.28),
            at(k + 1, 1, -.28),
            at(k, .58, -.04, .5),
            fire(0),
          );
          cut(
            at(k + 1, 1, -.28),
            at(k + 1, .58, -.04, .5),
            at(k, .58, -.04, .5),
            fire(1),
          );
          cut(
            seat + out * (size * -.02),
            at(k, .58, -.04, .5),
            at(k + 1, .58, -.04, .5),
            _mat(
              k.isEven ? 0xffffff : 0xb9d6f4,
              gloss: 1.2,
              metal: .5,
              glow: .3,
            ),
          );
        }
      }
    }
  }
  // From tier 6 there is a braid of fine metal engraved in the frame.
  if (make.tier >= 6) {
    g.lift = .009;
    for (final side in [-1.0, 1.0]) {
      for (final face in [-1.0, 1.0]) {
        for (final strand in [-1, 1]) {
          const from = .68, to = 1.24, rows = 97;
          g.patch(
            rows,
            2,
            (i, j) {
              final t = i / (rows - 1), s = from + (to - from) * t;
              final a = skin(s, side, (near2.$1, near2.$2 * face));
              final b = skin(s, side, (near1.$1, near1.$2 * face));
              final swell = ease(0, .12, t) * ease(0, .12, 1 - t);
              final across = .5 + .30 * strand * swell * sin(16 * pi * t);
              return a.mix(b, across) +
                  (b - a).unit * (.00030 * (j == 0 ? -1 : 1)) +
                  P(0, .0002 * face, 0);
            },
            (_, _) => _mat(look.metal.color, gloss: .8, metal: .5, glow: .3),
            (i) => rim(from + (to - from) * i / (rows - 1), side),
          );
        }
      }
    }
  }

  // The H of the mark on Eclipse, cut from three diamonds. Small facets lean
  // every way round a narrow table, hard white beside deep ice, so they flash
  // in turn as the racket moves. [on] lays the mark on its surface, which
  // faces [out].
  void diamondH(P Function((double, double)) on, P out, double rise) {
    const ices = [0xffffff, 0x3f78b4, 0xd4ebff, 0x7db2e6, 0xffffff, 0x9fd0fa];
    // A stone along a line, [n] facets long, from [from] to [to], and [half]
    // wide either side of [mid].
    void stone(
      (double, double) Function(double along, double across) lay,
      double from,
      double to,
      double mid,
      double half,
      int n,
    ) {
      P edge(int k, int side) =>
          on(lay(from + (to - from) * k / n, mid + half * side));
      P table(int k, int side) =>
          on(lay(from + (to - from) * (k + .5) / n, mid + half * .42 * side)) +
          out * rise;
      void cut(P a, P b, P c, int ice) {
        final n = (b - a).cross(c - a).unit, faces = n.dot(out) > 0;
        // The corners go round the right way, as on the small stones.
        g.patch(
          2,
          2,
          (i, j) => i == 0 ? a : ((j == 0) == faces ? c : b),
          (_, _) => _mat(ices[ice % 6], gloss: _stone, metal: .2, glow: .18),
          (_) => a - out * .01,
          normal: (_, _) => faces ? n : n * -1,
        );
      }

      for (final side in [-1, 1]) {
        final turn = side > 0 ? 3 : 0;
        for (var k = 0; k < n; k++) {
          cut(edge(k, side), edge(k + 1, side), table(k, side), 2 * k + turn);
          if (k + 1 == n) continue;
          cut(
            table(k, side),
            table(k + 1, side),
            edge(k + 1, side),
            2 * k + 1 + turn,
          );
        }
      }
      for (final (end, row, ice) in [(0, 0, 3), (n, n - 1, 0)]) {
        cut(edge(end, -1), edge(end, 1), table(row, -1), ice);
        cut(edge(end, 1), table(row, 1), table(row, -1), ice + 2);
      }
      for (var k = 0; k + 1 < n; k++) {
        final side = k.isEven ? 1 : -1;
        cut(table(k, -side), table(k, side), table(k + 1, side), 2 * k);
        cut(
          table(k, -side),
          table(k + 1, side),
          table(k + 1, -side),
          2 * k + 5,
        );
      }
    }

    stone((a, c) => (c, a), -.354, .385, -.238, .1, 5);
    stone((a, c) => (c, a), -.354, .385, .238, .1, 5);
    stone((a, c) => (a, c), -.138, .138, .0155, .0925, 2);
  }

  // On Eclipse the letter is cut from diamond, so only the blades are laid.
  final marks = make.single
      ? _markFacets.sublist(0, _markFacets.length - _markLetter)
      : _markFacets;
  g.lift = .005;
  // The Rally Court mark inlaid on both faces. It stands upright when the
  // racket lies with its head to the right, like the names on the frame,
  // and stays clear of the frame, which stands prouder than the throat.
  // The loan racket has it printed in one colour, the others inlaid.
  final printed = make.loan;
  // The tail of the Q reaches 1.31 times as far as the blades, so the mark
  // sits a little off the middle: then its plate holds all of it, and both
  // stay clear of the collar.
  const at = .2922, disc = .0053, unit = .0043;
  (double, double) centred((double, double) k) => (k.$1 - .100, k.$2 + .118);
  const enamel = 0x0b111c;
  for (final front in [1.0, -1.0]) {
    if (make.single) {
      g.lift = .0055;
      diamondH(
        (k) {
          final (u, v) = centred(k);
          final z = at + unit * u, x = unit * v * front;
          return P(x, (proud(x, z) + .0002) * front, z);
        },
        P(0, front, 0),
        .00022,
      );
    }
    for (final (:color, :shape) in [
      if (look.plate)
        (
          color: enamel,
          shape: [
            (.0, .0),
            for (var k = 0; k <= 32; k++)
              (disc / unit * cos(k * pi / 16), disc / unit * sin(k * pi / 16)),
          ],
        ),
      ...marks,
    ]) {
      // The plate lies under the whole mark.
      g.lift = color == enamel ? .0035 : .005;
      P on((double, double) k) {
        final (u, v) = color == enamel ? k : centred(k);
        final z = at + unit * u, x = unit * v * front;
        return P(x, (proud(x, z) + .0002) * front, z);
      }

      final m = printed
          ? _mat(make.trim, gloss: .25, glow: .05)
          : _mat(color, gloss: .8, metal: .15, glow: .22);
      for (var i = 1; i + 1 < shape.length; i++) {
        g.patch(
          2,
          2,
          (r, c) => on(shape[r == 0 ? 0 : i + c]),
          (_, _) => m,
          (_) => P(0, 0, at),
        );
      }
    }
  }

  // ── Handle ────────────────────────────────────────────────────────────
  g
    ..lift = .012
    ..section = .16;
  // Cone, coloured ring, wound grip and a flared butt with the mark: cut
  // metal on the better rackets, smooth plastic or lacquer on the others.
  final cut = !make.loan;
  final sides = cut ? 8 : 28, metal = look.metal;
  g.lathe(
    const [(.0420, .0127), (.0460, .0130), (.0520, .0122)],
    (_, _) => look.cone,
    sides: sides,
    flat: cut,
  );
  g.lathe(const [
    (.0520, .0111),
    (.0545, .0111),
  ], (_, _) => make.loan ? look.cone : _mat(make.trim, gloss: .5, glow: .35));
  g.lathe(
    const [(.0545, .0115), (.0620, .0085), (.0700, .0061), (.0770, .0049)],
    (b, _) => b == 1 ? metal : look.cone,
    sides: sides,
    flat: cut,
  );
  g.lathe(const [
    (.0770, .0049),
    (.0785, .0043),
    (.0795, .0036),
  ], (_, _) => metal);
  g.lift = 0;
  _wrapGrip(g, look, make.wrap);
  g.lift = .012;
  g.lathe(
    const [
      (-.097, .0125),
      (-.101, .0132),
      (-.110, .0150),
      (-.114, .0143),
      (-.1142, .0134),
    ],
    (b, _) => b == 0 ? metal : look.cone,
    sides: sides,
    flat: cut,
  );
  // The end plate: a coloured ring, a metal one and a black disc with the mark.
  // Nothing can stand before it when it shows, so it sorts well in front.
  g.lift = .020;
  g.lathe(
    const [
      (-.1142, .0131),
      (-.1146, .0129),
      (-.1154, .0124),
      (-.1158, .0118),
      (-.1160, .0000),
    ],
    (b, _) => switch (b) {
      0 => look.cone,
      1 => printed ? look.cone : _mat(make.trim, glow: .4),
      2 => metal,
      _ => _mat(0x0d1420, gloss: .35),
    },
    sides: 32,
  );
  // Eclipse has a ring of jade let into the disc, inside the metal one: small
  // tiles in two greens between two hairlines of gold.
  if (make.single) {
    g.lift = .030;
    void ring(double inner, double outer, _Mat Function(int tile) mat) {
      const tiles = 32, steps = 3;
      for (var k = 0; k < tiles; k++) {
        g.patch(
          2,
          steps + 1,
          (i, j) {
            final a = 2 * pi * (k + j / steps) / tiles;
            final r = i == 0 ? inner : outer;
            return P(r * cos(a), r * sin(a), -.1161);
          },
          (_, _) => mat(k),
          (_) => const P(0, 0, -.1),
          normal: (_, _) => const P(0, 0, -1),
        );
      }
    }

    final thread = _mat(metal.color, gloss: .6, metal: .3, glow: .35);
    ring(.01000, .01018, (_) => thread);
    ring(
      .01018,
      .01122,
      (k) => _mat(k.isEven ? 0x0fa67c : 0x0b8a68, gloss: .9, glow: .35),
    );
    ring(.01122, .01140, (_) => thread);
  }
  g.lift = .035;
  // Its tail ends over a millimetre short of the metal ring, and on Eclipse
  // of the jade.
  final size = make.single ? .0067 : .0079;
  P butt((double, double) k) => P(size * k.$2, size * k.$1, -.1162);
  if (make.single) diamondH(butt, const P(0, 0, -1), .00032);
  for (final (:color, :shape) in marks) {
    // Seen from below the butt, upright when the racket lies as the inlay
    // on the throat reads.
    final m = printed
        ? _mat(make.trim, gloss: .2, glow: .1)
        : _mat(color, gloss: .5, glow: .3);
    for (var i = 1; i + 1 < shape.length; i++) {
      g.patch(
        2,
        2,
        (r, c) => butt(shape[r == 0 ? 0 : i + c]),
        (_, _) => m,
        (_) => const P(0, 0, -.1),
      );
    }
  }
  // Faces are drawn with 16-bit indices.
  assert(g.points.length < 65536, '${make.series} ${g.points.length}');
  return g;
}

/// Dresses the handle, from its butt cap up to the cone.
void _wrapGrip(_Gear g, _Look look, _Wrap wrap) {
  const low = -.098, high = .0435;
  // Crossing tapes need finer steps to pass over each other cleanly.
  final perTurn = wrap == _Wrap.crossed ? 48 : 28;
  // Round with eight soft corners, like a real grip.
  P round(double a, double z, double lift) {
    final r = .0114 + .0003 * cos(8 * a) + lift;
    return P(r * cos(a), r * .94 * sin(a), z);
  }

  // A tape wound up the handle, clockwise or against it. [across] is its
  // profile: how far along the pitch, and how high it stands.
  void tape(
    double pitch,
    List<(double, double)> across,
    _Mat Function(int turn) mat, {
    double phase = 0,
    int hand = 1,
    double Function(double a)? sway,
  }) {
    final turns = ((high - low) / pitch + 1) * perTurn;
    g.patch(
      turns.ceil() + 1,
      across.length,
      (i, j) {
        final (w, lift) = across[j];
        final a = 2 * pi * i / perTurn;
        final z = low + pitch * (i / perTurn - 1 + phase + w);
        return round(
          a * hand,
          z.clamp(low, high),
          lift + (sway == null ? 0 : sway(a)),
        );
      },
      (i, _) => mat(i ~/ perTurn),
      (i) => P(0, 0, low + pitch * (i / perTurn - .5 + phase)),
    );
  }

  // What lies under an open wrap, laid in four strips that meet: front,
  // back and sides each show the middle of the skin.
  void sleeve(_Mat mat, double lift) {
    const rows = 30, cols = 11;
    for (var side = 0; side < 4; side++) {
      double turn(int j) => pi / 2 * (side + j / (cols - 1) - .5);
      double up(int i) => low + (high - low) * i / (rows - 1);
      var strip = .0;
      for (var j = 1; j < cols; j++) {
        strip += (round(turn(j), 0, lift) - round(turn(j - 1), 0, lift)).length;
      }
      g.patch(
        rows,
        cols,
        (i, j) => round(turn(j), up(i), lift),
        (_, _) => mat,
        (i) => P(0, 0, up(i)),
        normal: (_, j) => P(cos(turn(j)), sin(turn(j)), 0),
        snug: 20 * _Cloth.tow / strip,
      );
    }
  }

  // One flat facet.
  void facet(P a, P b, P c, _Mat mat) {
    final n = (b - a).cross(c - a).unit;
    final out = n.dot(P(a.x, a.y, 0)) < 0 ? n * -1 : n;
    g.patch(
      2,
      2,
      (i, j) => i == 0 ? a : (j == 0 ? b : c),
      (_, _) => mat,
      (_) => const P(0, 0),
      normal: (_, _) => out,
    );
  }

  _Mat turned(int turn) => turn.isEven ? look.grip : look.grip2;
  const edge = [(.0, .0), (.02, .0011), (.12, .0013)];
  switch (wrap) {
    // Smooth tape in wide calm turns with a fine coloured edge.
    case _Wrap.smooth:
      tape(.0205, const [
        (.0, .0),
        (.02, .0010),
        (.08, .0012),
      ], (_) => look.gripEdge);
      tape(.0205, const [
        (.08, .0012), (.10, .0009), (.35, .0012), (.65, .0009), (1.0, .0), //
      ], turned);
    // Two narrow tapes side by side, each in its own colour.
    case _Wrap.twin:
      for (final (phase, mat) in [(.0, look.grip), (.5, look.grip2)]) {
        tape(
          .0210,
          const [(.0, .0), (.01, .0011), (.05, .0012)],
          (_) => look.gripEdge,
          phase: phase,
        );
        tape(
          .0210,
          const [
            (.05, .0012), (.06, .0009), (.20, .0015), (.36, .0011), (.5, .0), //
          ],
          (_) => mat,
          phase: phase,
        );
      }
    // Punched tape with a raised rib to hook the fingers on.
    case _Wrap.ribbed:
      tape(.0165, edge, (_) => look.gripEdge);
      tape(.0165, const [
        (.12, .0013),
        (.13, .0008),
        (.44, .0008),
      ], (t) => turned(t).on(_Grain.punched));
      tape(.0165, const [
        (.44, .0008), (.48, .0022), (.55, .0027), (.62, .0022), (.66, .0008), //
      ], turned);
      tape(.0165, const [
        (.66, .0008),
        (.85, .0006),
        (1.0, .0),
      ], (t) => turned(t).on(_Grain.punched));
    // Moulded in cut diamonds, like ice, fading along the handle.
    case _Wrap.cut:
      const around = 12, rows = 18;
      const tall = (high - low) / rows;
      _Mat fade(double z) {
        final t = ease(low, high, z);
        return _mat(
          _mixRgb(look.grip.color, look.grip2.color, t),
          gloss: .95,
          metal: .05,
        );
      }

      for (var row = -1; row < rows; row++) {
        for (var k = 0; k < around; k++) {
          final a = 2 * pi * (k + (row.isEven ? 0 : .5)) / around;
          P at(double da, double dz, double lift) => round(
            a + da * pi / around,
            (low + tall * (row + 1 + dz)).clamp(low, high),
            lift,
          );
          final top = at(0, 0, .0017), mat = fade(top.z);
          final ring = [
            at(0, 1, .0),
            at(1, 0, .0),
            at(0, -1, .0),
            at(-1, 0, .0),
          ];
          for (var n = 0; n < 4; n++) {
            facet(top, ring[n], ring[(n + 1) % 4], mat);
          }
        }
      }
    // Leather, saddle stitched along every turn.
    case _Wrap.stitched:
      const pitch = .0185;
      tape(pitch, const [
        (.0, .0), (.02, .0013), (.10, .0016), (.30, .0013), (.60, .0014), //
        (.85, .0009), (1.0, .0),
      ], (t) => turned(t).on(_Grain.hide, gloss: .42));
      const stitches = 15;
      g.lift = .0008;
      final thread = look.gripEdge;
      for (var i = 0; i < ((high - low) / pitch + 1) * stitches; i++) {
        P on(double t, double w) {
          final turn = (i + t) / stitches;
          return round(2 * pi * turn, low + pitch * (turn - 1 + w), .0019);
        }

        if (on(0, .08).z < low + .001 || on(1, .24).z > high) continue;
        g.patch(
          2,
          3,
          (r, c) {
            final p = on(.18 + .50 * r + .13 * c, .09 + .13 * r);
            return c == 1 ? p + P(p.x, p.y, 0).unit * .0004 : p;
          },
          (_, _) => thread,
          (_) => P(0, 0, on(0, .1).z),
        );
      }
      g.lift = 0;
    // Silk crossed over the night sky as on a sword hilt, with a stud set in
    // every opening.
    case _Wrap.crossed:
      const pitch = .0260;
      sleeve(_mat(0xf0e8ff, gloss: .9, glow: .35, grain: _Grain.stars), -.0012);
      g.lift = .0006;
      for (final hand in [1, -1]) {
        for (final phase in [.0, .5]) {
          tape(
            pitch,
            const [
              (-.105, .0001), (-.092, .0009), (-.045, .0010), (.0, .0013), //
              (.045, .0010), (.092, .0009), (.105, .0001),
            ],
            (_) => hand > 0 ? look.grip : look.grip2,
            phase: phase,
            hand: hand,
            // Over one, under the next.
            sway: (a) => .0007 * hand * cos(2 * a),
          );
        }
      }
      for (var n = 0; n < (high - low) / pitch * 4; n++) {
        for (var k = 0; k < 4; k++) {
          if ((n + k).isEven) continue;
          final z = low + pitch * n / 4, a = k * pi / 2;
          if (z < low + .004 || z > high - .004) continue;
          final top = round(a, z, .0016);
          final ring = [
            for (var c = 0; c < 4; c++)
              round(
                a + .20 * sin(c * pi / 2),
                z + .0031 * cos(c * pi / 2),
                -.0008,
              ),
          ];
          for (var c = 0; c < 4; c++) {
            facet(top, ring[c], ring[(c + 1) % 4], look.metal);
          }
        }
      }
      g.lift = 0;
    // Ray skin bound with a pair of gold wires and a line of light.
    case _Wrap.bound:
      sleeve(look.grip.on(_Grain.ray, gloss: 1.1), .0002);
      const pitch = .0285;
      g.lift = .0012;
      List<(double, double)> wire(double at, double half, double high) => [
        for (var k = 0; k <= 6; k++)
          (at - half * cos(k * pi / 6), .0001 + high * sin(k * pi / 6)),
      ];
      tape(pitch, wire(.44, .030, .0013), (_) => look.metal);
      tape(pitch, wire(.50, .022, .0007), (_) => look.gripEdge);
      tape(pitch, wire(.56, .030, .0013), (_) => look.metal);
      // Turned collars close it at both ends.
      g.lift = .002;
      for (final z in [low + .002, high - .0065]) {
        g.lathe(
          [
            (z, .0112), (z + .0006, .0130), (z + .0018, .0130), //
            (z + .0024, .0122), (z + .0030, .0130), (z + .0042, .0130),
            (z + .0048, .0112),
          ],
          (b, _) => b == 2 || b == 3 ? look.gripEdge : look.metal,
          sides: 36,
        );
      }
    // Cut black stones with the fire showing in the seams between them, an
    // ember at the butt and bright where the shaft takes it up.
    case _Wrap.lit:
      const around = 12, rows = 15, tall = (high - low) / rows;
      g.patch(
        rows + 1,
        37,
        (i, j) => round(2 * pi * j / 36, low + tall * i, -.0009),
        (i, _) => _Make.corona(.12 + .5 * i / rows),
        (i) => P(0, 0, low + tall * i),
        wrap: true,
      );
      g.lift = .0006;
      for (var row = -1; row < rows; row++) {
        for (var k = 0; k < around; k++) {
          final a = 2 * pi * (k + (row.isEven ? 0 : .5)) / around;
          final z = low + tall * (row + 1);
          P at(double da, double dz, double lift) => round(
            a + da * pi / around,
            (z + tall * dz).clamp(low, high),
            lift,
          );
          // A flat table with four slopes round it, as a stone is cut.
          const seam = .90, table = .42;
          const corners = [(0, 1), (1, 0), (0, -1), (-1, 0)];
          final foot = [
            for (final (x, y) in corners) at(x * seam, y * seam, .0002),
          ];
          final top = [
            for (final (x, y) in corners) at(x * table, y * table, .0017),
          ];
          for (var n = 0; n < 4; n++) {
            final next = (n + 1) % 4;
            facet(top[n], foot[n], foot[next], look.grip);
            facet(top[n], foot[next], top[next], look.grip);
          }
          facet(top[0], top[1], top[2], look.grip);
          facet(top[0], top[2], top[3], look.grip);
        }
      }
      g.lift = .002;
      for (final z in [low + .002, high - .0065]) {
        g.lathe(
          [
            (z, .0112), (z + .0006, .0130), (z + .0042, .0130), //
            (z + .0048, .0112),
          ],
          (_, _) => look.metal,
          sides: 36,
        );
      }
  }
}

/// The view of a showpiece: [spin] about the handle, [tilt] toward the
/// viewer, then [roll] in the plane of the screen.
P Function(P) _gearView(double spin, double tilt, double roll) {
  final cs = cos(spin), ss = sin(spin);
  final ct = cos(tilt), st = sin(tilt);
  final cr = cos(roll), sr = sin(roll);
  // Result: x right, y toward the viewer, z up.
  return (p) {
    final x = -(p.x * cs - p.y * ss), y = p.x * ss + p.y * cs;
    final v = y * ct - p.z * st, z = y * st + p.z * ct;
    return P(x * cr + z * sr, v, z * cr - x * sr);
  };
}

/// Halfway between the viewer and the lamp whose flash runs over a turning
/// racket. It lies square to the racket's resting line, so every face of it
/// meets the flash once a turn.
final _flash = const P(-.02, .90, .40).unit;

/// The flash and two weaker ones, before and after it in the turn.
final _flashes = [
  (_flash, 1.0),
  for (final turn in [-.85, .85])
    (
      _flash * cos(turn) +
          const P(.95, -.10, .29).unit.cross(_flash) * sin(turn),
      .7,
    ),
];

/// Light from a studio around the product: a soft box overhead, a tall
/// strip light at each side and a dark floor.
///
/// A racket that turns wants [soft] lamps: their light swells and fades over
/// a wider angle and stay short of glare, so no face jumps from dark to white.
double _studioLight(double x, double z, {bool soft = false}) {
  final side = x.abs();
  final (box, strip) = soft
      ? (
          ease(.10, .62, z) * (1 - ease(.66, 1, z)) * .50,
          ease(.34, .74, side) * (1 - ease(.74, 1, side)) * .6,
        )
      : (
          ease(.30, .48, z) * (1 - ease(.80, .97, z)),
          ease(.52, .66, side) * (1 - ease(.82, .95, side)),
        );
  return .10 + .16 * (z + 1) / 2 + .95 * box + .5 * strip;
}

final _gearBuffers = _MeshBuffers();

void _drawGear(
  Canvas canvas,
  _Gear g,
  P Function(P) view,
  P Function(P) turn,
  Offset Function(P) place, {
  double density = 1,
  int glints = 0,
  bool moving = false,
}) {
  final n = g.points.length;
  _gearBuffers.reserve(n, g.faces.length);
  final xy = Float32List.sublistView(_gearBuffers.xy, 0, 2 * n);
  final colors = Int32List.sublistView(_gearBuffers.shades, 0, n);
  final depth = _gearBuffers.distances;
  final key = const P(-.45, .62, .64).unit, fill = const P(.8, .45, -.2).unit;
  final collar = moving ? view(const P(0, 0, .296)) : const P(0, 0);
  for (var i = 0; i < n; i++) {
    final p = view(g.points[i]), q = place(p), v = turn(g.normals[i]);
    xy[2 * i] = q.dx;
    xy[2 * i + 1] = q.dy;
    depth[i] = p.y;
    final m = g.mats[i];
    // Mirror direction for a viewer straight ahead.
    final facing = max(.0, v.y);
    final shine = _studioLight(
      2 * facing * v.x,
      2 * facing * v.z,
      soft: moving,
    );
    final diffuse =
        .34 + .72 * max(.0, v.dot(key)) + .20 * max(.0, v.dot(fill));
    final rimLight = pow(1 - facing, 3) * .30;
    final body = diffuse * (1 - .72 * m.metal) + m.glow;
    final color = m.pearl == null
        ? m.color
        : _mixRgb(m.color, m.pearl!, ease(.05, .62, 1 - facing));
    // The lamp stands close, so even a flat face meets it at a slightly
    // different angle from end to end: the flash runs across it.
    var gleam = .0;
    // The brand mark and its plate (gloss .8) stay out of it, to read clearly.
    if (moving && (m.metal > .5 || m.gloss > .8)) {
      final lean = .20 * sin(34 * (p.x - collar.x + p.z - collar.z));
      final n = P(v.x + lean, v.y, v.z + lean).unit;
      for (final (lamp, power) in _flashes) {
        gleam = max(gleam, power * ease(.955, 1, n.dot(lamp)));
      }
      gleam *= m.metal > .5 || m.gloss >= 1.2 ? .95 : .28;
    }
    int channel(int shift, double tint) {
      final c = ((color >> shift) & 255) / 255;
      final mirror = (1 - m.metal) * .55 + c * m.metal * 1.25;
      final light =
          c * body +
          mirror * m.gloss * shine * (m.metal > .5 ? 1.05 : .42) +
          rimLight * m.gloss * tint;
      // Metal in motion rolls off into its highlights instead of burning
      // out, so its colour and curve still show.
      final seen = moving && m.metal > .5 && light > .7
          ? .7 + .3 * (1 - exp((.7 - light) / .3))
          : light;
      return (255 * (seen + gleam)).round().clamp(0, 255);
    }

    colors[i] =
        0xff000000 |
        channel(16, .62) << 16 |
        channel(8, .82) << 8 |
        channel(0, 1);
  }
  // How much the head end points at the viewer.
  final origin = view(const P(0, 0)).y;
  final lean = view(const P(0, 0, 1)).y - origin;
  // Counted from the racket's middle, so it fits the bins end on as well.
  final centre = origin + .14 * lean;
  // Back to front in tenth-millimetre bins, fine enough for woven strings.
  final counts = _gearBuffers.counts, bins = _gearBuffers.bins;
  counts.fillRange(0, _MeshBuffers.slots, 0);
  var size = 0;
  for (var i = 0; i < g.faces.length; i++) {
    final (a, b, c) = g.faces[i];
    final x = xy[2 * a], y = xy[2 * a + 1];
    final area =
        (xy[2 * b] - x) * (xy[2 * c + 1] - y) -
        (xy[2 * b + 1] - y) * (xy[2 * c] - x);
    if (area >= 0) {
      bins[i] = -1;
      continue;
    }
    final bin =
        (4096 +
                (depth[a] + depth[b] + depth[c]) * (10000 / 3) +
                (g.lifts[i] - g.sections[i] * lean - centre) * 10000)
            .round()
            .clamp(0, _MeshBuffers.slots - 1);
    bins[i] = bin;
    counts[bin] += 3;
  }
  for (var i = 0; i < _MeshBuffers.slots; i++) {
    final length = counts[i];
    counts[i] = size;
    size += length;
  }
  final order = Uint16List.sublistView(_gearBuffers.order, 0, size);
  for (var i = 0; i < g.faces.length; i++) {
    final bin = bins[i];
    if (bin < 0) continue;
    final at = counts[bin];
    final (a, b, c) = g.faces[i];
    order[at] = a;
    order[at + 1] = b;
    order[at + 2] = c;
    counts[bin] = at + 3;
  }
  final mesh = ui.Vertices.raw(
    ui.VertexMode.triangles,
    xy,
    textureCoordinates: g.clothing,
    colors: colors,
    indices: order,
  );
  final tow =
      (place(const P(0, 0, _Cloth.tow)) - place(const P(0, 0))).distance *
      density *
      ui.PlatformDispatcher.instance.views.first.devicePixelRatio;
  canvas.drawVertices(
    mesh,
    BlendMode.modulate,
    Paint()..shader = _Cloth.shader(tow),
  );
  mesh.dispose();
  if (glints == 0) return;
  moving
      ? _drawSparkles(canvas, g, view, turn, place, glints)
      : _drawGlints(canvas, g, view, turn, place, glints);
}

/// Sparkles for a racket that turns. Each belongs to one spot of metal or
/// stone and moves with it; it swells as the spot turns into the light and
/// dies away as it turns out, so nothing jumps or blinks.
void _drawSparkles(
  Canvas canvas,
  _Gear g,
  P Function(P) view,
  P Function(P) turn,
  Offset Function(P) place,
  int count,
) {
  final metre = (place(const P(0, 0, .1)) - place(const P(0, 0))).distance * 10;
  void shine(int i, double size, double strength) {
    final power = ease(.90, 1, turn(g.normals[i]).dot(_flash)) * strength;
    if (power < .02) return;
    final at = place(view(g.points[i])), long = size * (.5 + .5 * power);
    final light = Paint()..blendMode = BlendMode.plus;
    canvas.drawCircle(
      at,
      long * .6,
      light
        ..shader = ui.Gradient.radial(at, long * .6, [
          white.withValues(alpha: .45 * power),
          white.withValues(alpha: 0),
        ]),
    );
    canvas.drawPath(
      Path()..addPolygon([
        for (var k = 0; k < 8; k++)
          at +
              Offset.fromDirection(
                k * pi / 4 + .2,
                k.isOdd ? long * .06 : long * (k % 4 == 0 ? .6 : 1),
              ),
      ], true),
      light
        ..shader = null
        ..color = white.withValues(alpha: .95 * power),
    );
  }

  final size = (metre * .024).clamp(10.0, 30.0);
  for (final i in g.metalSpots.take(count)) {
    shine(i, size, 1);
  }
  for (final i in g.glossSpots.take(2 * count)) {
    shine(i, size * .75, .85);
  }
  for (final i in g.stoneSpots) {
    shine(i, min(metre * .0040, 26), 1);
  }
}

/// Stars of light on the polished metal in a still picture, where it throws
/// a lamp straight back.
void _drawGlints(
  Canvas canvas,
  _Gear g,
  P Function(P) view,
  P Function(P) turn,
  Offset Function(P) place,
  int count,
) {
  final found = <(double, int)>[];
  for (final i in g.metal) {
    final v = turn(g.normals[i]);
    if (v.y < .25) continue;
    final shine = _studioLight(2 * v.y * v.x, 2 * v.y * v.z);
    if (shine > .96) found.add((shine, i));
  }
  found.sort((a, b) => b.$1.compareTo(a.$1));
  final set = <Offset>[];
  final apart = (place(const P(0, 0, .09)) - place(const P(0, 0))).distance;
  final size = (apart * .20).clamp(5.0, 26.0);
  for (final (shine, i) in found) {
    if (set.length == count) break;
    final at = place(view(g.points[i]));
    if (set.any((o) => (o - at).distance < apart)) continue;
    set.add(at);
    final power = ease(.96, 1.16, shine);
    if (power < .05) continue;
    final long = size * (.45 + .55 * power);
    canvas.drawCircle(
      at,
      long * .8,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(at, long * .8, [
          Color(0xff000000 | g.mats[i].color).withValues(alpha: .55 * power),
          const Color(0x00000000),
        ]),
    );
    canvas.drawPath(
      Path()..addPolygon([
        for (var k = 0; k < 8; k++)
          at +
              Offset.fromDirection(
                k * pi / 4 + .2,
                k.isOdd ? long * .07 : long * (k % 4 == 0 ? .7 : 1),
              ),
      ], true),
      Paint()
        ..blendMode = BlendMode.plus
        ..color = white.withValues(alpha: .35 + .6 * power),
    );
  }
}

/// Draws a showpiece racket to fill [area], leaning by [roll], or as suits
/// the area best without one. Tells where the middle of its head went and how
/// many pixels a metre takes.
(Offset head, double metre) _paintRacket(
  Canvas canvas,
  _Gear g,
  Finish finish,
  Rect area, {
  double spin = 0,
  double tilt = .12,
  double? roll,
  double density = 1,
  int glints = 0,
}) {
  (Rect, double) fit(double roll) {
    // Fit the racket face on, so it keeps its size while it turns.
    final still = _gearView(0, tilt, roll);
    var left = double.infinity, top = left, right = -left, low = -left;
    for (final p in g.points) {
      final q = still(p);
      left = min(left, q.x);
      right = max(right, q.x);
      top = min(top, -q.z);
      low = max(low, -q.z);
    }
    final box = Rect.fromLTRB(left, top, right, low);
    return (box, min(area.width / box.width, area.height / box.height));
  }

  var lean = roll ?? .5;
  var (box, scale) = fit(lean);
  if (roll == null) {
    for (var k = 1; k <= 9; k++) {
      final (b, s) = fit(.5 + .08 * k);
      if (s > scale) (lean, box, scale) = (.5 + .08 * k, b, s);
    }
  }
  final view = _gearView(spin, tilt, lean);
  Offset place(P p) => area.center + (Offset(p.x, -p.z) - box.center) * scale;
  _drawGear(canvas, g, view, view, place, density: density, glints: glints);
  return (place(view(const P(0, 0, .430))), scale);
}

/// How the racket is held up to the viewer: where its own axes point, as
/// (right, toward the viewer, up). Turning it always follows the finger,
/// whichever way round it already is.
class _Pose {
  const _Pose(this.x, this.y, this.z);

  /// Lying across the screen, tip up to the right.
  factory _Pose.rest() => _Pose.lying(.12, .10);

  /// Lying the same way, turned by [spin] about the handle.
  factory _Pose.lying(double spin, double tilt) {
    final view = _gearView(spin, tilt, 1.28);
    return _Pose(
      view(const P(1, 0)),
      view(const P(0, 1)),
      view(const P(0, 0, 1)),
    );
  }
  final P x, y, z;

  P call(P p) => x * p.x + y * p.y + z * p.z;

  /// The front follows a drag of [dx] right and [dy] down, in radians.
  _Pose drag(double dx, double dy) {
    final ca = cos(dx), sa = sin(dx), cb = cos(dy), sb = sin(dy);
    P turn(P p) {
      final right = p.x * ca + p.y * sa, near = p.y * ca - p.x * sa;
      return P(right, near * cb + p.z * sb, p.z * cb - near * sb);
    }

    return _Pose(turn(x), turn(y), turn(z));
  }

  /// Rolls the racket about its own handle.
  _Pose roll(double a) =>
      _Pose(x * cos(a) + y * sin(a), y * cos(a) - x * sin(a), z);

  /// Part of the way [t] to [to], by the shortest turn.
  _Pose toward(_Pose to, double t) {
    final cosine = (x.dot(to.x) + y.dot(to.y) + z.dot(to.z) - 1) / 2;
    final angle = acos(cosine.clamp(-1.0, 1.0));
    if (angle < 1e-4) return to;
    var axis = x.cross(to.x) + y.cross(to.y) + z.cross(to.z);
    if (axis.length < 1e-3) {
      // Half a turn: whatever moves least shows the axis.
      axis = [
        x + to.x,
        y + to.y,
        z + to.z,
      ].reduce((a, b) => a.length > b.length ? a : b);
    }
    final n = axis.unit, c = cos(angle * t), s = sin(angle * t);
    P turn(P v) => v * c + n.cross(v) * s + n * (n.dot(v) * (1 - c));
    return _Pose(turn(x), turn(y), turn(z));
  }

  /// The space the racket takes on screen, in metres. It follows the butt
  /// and the oval head, so it changes smoothly as the racket turns.
  Rect frame(_Gear g) {
    (double, double) span(double Function(P) of) {
      final along = of(z), across = of(x).abs(), deep = of(y).abs();
      final head = sqrt(pow(.133 * along, 2) + pow(.107 * across, 2));
      final top = (g.high - .131) * along, end = g.low * along;
      final butt = .016 * (across + deep);
      return (min(top - head, end - butt), max(top + head, end + butt));
    }

    final (left, right) = span((p) => p.x);
    final (low, high) = span((p) => p.z);
    return Rect.fromLTRB(left, -high, right, -low);
  }
}

/// The quick views of the racket viewer.
enum _RacketView {
  full('Full'),
  front('Front'),
  side('Side'),
  head('Head'),
  throat('Throat'),
  grip('Grip');

  const _RacketView(this.label);
  final String label;

  _Pose get pose => switch (this) {
    full => _Pose.rest(),
    front => _Pose.lying(0, 0),
    side => _Pose.lying(1.45, .04),
    head => _Pose.lying(.18, .06),
    throat => _Pose.lying(.42, .10),
    // Turned toward the viewer, to show the mark on the butt.
    grip => _Pose.lying(.12, .85),
  };

  /// For a close view: the height on the racket it looks at, and how many
  /// metres of it fill the height of the stage.
  (double, double)? close(_Gear g) => switch (this) {
    head => (g.high - .125, .20),
    throat => (g.high - .270, .062),
    grip => (-.060, .088),
    _ => null,
  };
}

/// The racket on its stage, under a light in its own colour.
class _RacketStage extends CustomPainter {
  const _RacketStage(this.gear, this.finish, this.pose, this.zoom, this.pan);
  final _Gear gear;
  final Finish finish;
  final _Pose pose;
  final double zoom;
  final Offset pan;

  /// The part of the stage the racket keeps to: between the header with the
  /// player's figures and the row of buttons.
  static Rect room(Size size) {
    final edge = size.shortestSide * .08;
    return Rect.fromLTRB(
      edge,
      max(edge, 50),
      size.width - edge,
      size.height - max(edge, 50),
    );
  }

  /// Where the racket's middle goes at 1.0×: low and to the right in the
  /// room, clear of the racket's figures.
  static Offset middle(_Gear gear, _Pose pose, Size size) {
    final area = room(size);
    final box = pose.frame(gear), scale = fit(gear, pose, size);
    return area.center +
        Offset(
          min(40, (area.width - box.width * scale) / 2),
          min(40, (area.height - box.height * scale) / 2),
        );
  }

  /// Pixels to a metre at 1.0×.
  static double fit(_Gear gear, _Pose pose, Size size) {
    final box = pose.frame(gear), area = room(size);
    return min(area.width / box.width, area.height / box.height);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final tint = Color(0xff000000 | finish.trim);
    canvas.save();
    canvas.clipRect(rect);
    // A dark room with one soft lamp behind the racket and a breath of its
    // own colour: nothing here competes with it.
    canvas.drawRect(rect, Paint()..color = const Color(0xff060b14));
    void lamp(Alignment at, double reach, Color color) => canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: at,
          radius: reach,
          colors: [
            color,
            color.withAlpha(color.a * 255 ~/ 3),
            color.withAlpha(0),
          ],
          stops: const [0, .45, 1],
        ).createShader(rect),
    );
    lamp(const Alignment(.1, -.1), 1.25, const Color(0xff24384f));
    lamp(const Alignment(.55, -.45), .8, tint.withAlpha(20));
    // Keep the whole racket centred, not its axis: the head is far bigger
    // than the handle.
    final box = pose.frame(gear),
        middle = _RacketStage.middle(gear, pose, size);
    final scale = fit(gear, pose, size) * zoom;
    Offset place(P p) =>
        middle + pan + (Offset(p.x, -p.z) - box.center) * scale;
    final tier = _Make.of(finish)?.tier ?? 0;
    _drawGear(
      canvas,
      gear,
      pose.call,
      pose.call,
      place,
      glints: const [0, 3, 4, 5, 6, 8, 9, 10, 12][tier],
      moving: true,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RacketStage old) =>
      old.pose != pose ||
      old.zoom != zoom ||
      old.pan != pan ||
      old.gear != gear;
}

/// The store's close look at a racket. It turns slowly on its own until
/// the player takes hold or stops it: drag to turn it any way, pinch, scroll
/// or use the buttons to zoom, double-tap to put it back.
class _RacketViewer extends StatefulWidget {
  const _RacketViewer(
    this.item,
    this.gear,
    this.finish, {
    required this.best,
    this.worn,
    this.onTake,
  });
  final RowData item;

  /// Buys the racket, or equips one already owned. Null while it is in use.
  final VoidCallback? onTake;

  /// The racket in use, to compare with.
  final RowData? worn;

  /// The highest power or accuracy any racket has; fills a bar.
  final int best;
  final _Gear gear;
  final Finish finish;

  @override
  State<_RacketViewer> createState() => _RacketViewerState();
}

class _RacketViewerState extends State<_RacketViewer>
    with SingleTickerProviderStateMixin {
  static const _minZoom = .5, _maxZoom = 6.0, _perPixel = .009;
  late final Ticker ticker;
  Duration last = Duration.zero;
  var pose = _Pose.rest();
  double zoom = 1, _zoomFrom = 1;
  Offset pan = Offset.zero;
  // Turning speed left over from a flick, in radians a second.
  Offset spin = Offset.zero;
  bool auto = true, held = false;
  // Where the zoom buttons are heading; a pinch or the wheel takes over.
  double? _goal;
  Size _size = Size.zero;
  // The quick view on show, until the player moves the racket away from it.
  _RacketView? view = _RacketView.full;
  // The segment last lit, where the marker waits.
  _RacketView _segment = _RacketView.full;
  // On the way to a quick view: where from, where to and how far along.
  ({_Pose from, _Pose to, double zoom, double goal, Offset pan, Offset end})?
  _flight;
  double _flown = 0;

  void _open(_RacketView v) {
    final to = v.pose;
    var goal = 1.0;
    var end = Offset.zero;
    if (v.close(widget.gear) case (final at, final height)?) {
      final base = _RacketStage.fit(widget.gear, to, _size);
      goal = (_RacketStage.room(_size).height / height / base).clamp(
        1.0,
        _maxZoom,
      );
      final spot = to(P(0, 0, at));
      end =
          (to.frame(widget.gear).center - Offset(spot.x, -spot.z)) *
              (base * goal) +
          _RacketStage.room(_size).center -
          _RacketStage.middle(widget.gear, to, _size);
    }
    setState(() {
      view = v;
      auto = v == _RacketView.full;
      spin = Offset.zero;
      _goal = null;
      _flown = 0;
      _flight = (
        from: pose,
        to: to,
        zoom: zoom,
        goal: goal,
        pan: pan,
        end: end,
      );
    });
  }

  void _fly(double dt) {
    final f = _flight!;
    _flown = min(1, _flown + dt / .6);
    final t = Curves.easeInOutCubic.transform(_flown);
    setState(() {
      pose = f.from.toward(f.to, t);
      zoom = f.zoom * pow(f.goal / f.zoom, t);
      // Moves with the zoom, so the part looked at travels straight in.
      final change = f.goal - f.zoom;
      pan = Offset.lerp(
        f.pan,
        f.end,
        change.abs() < .01 ? t : (zoom - f.zoom) / change,
      )!;
      if (_flown == 1) _flight = null;
    });
  }

  @override
  void initState() {
    super.initState();
    ticker = createTicker((now) {
      final dt = min(.05, (now - last).inMicroseconds / 1e6);
      last = now;
      if (_flight != null) {
        _fly(dt);
        return;
      }
      if (_goal case final goal?) {
        setState(() {
          final near = (goal / zoom - 1).abs() < .004;
          _zoomTo(
            near ? goal : zoom * pow(goal / zoom, 1 - exp(-13 * dt)),
            Offset.zero,
            _size,
          );
          if (near) _goal = null;
        });
      }
      if (auto && !held) {
        setState(() => pose = pose.roll(.45 * dt));
      } else if (!held && spin != Offset.zero) {
        setState(() {
          pose = pose.drag(spin.dx * dt, spin.dy * dt);
          spin = spin.distance < .03 ? Offset.zero : spin * exp(-2.4 * dt);
        });
      }
    })..start();
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  /// Zooms to [to], keeping the spot at [focal] under the finger. The
  /// offset is measured from the middle of the stage.
  void _zoomTo(double to, Offset focal, Size size) {
    to = to.clamp(_minZoom, _maxZoom);
    pan = focal - (focal - pan) * (to / zoom);
    zoom = to;
    _keepInView(size);
  }

  void _keepInView(Size size) {
    // Smaller than the view, the racket stays centred.
    final room = size.center(Offset.zero) * (1.25 * max(.0, zoom - 1));
    pan = Offset(
      pan.dx.clamp(-room.dx, room.dx),
      pan.dy.clamp(-room.dy, room.dy),
    );
  }

  void _step(double by) => setState(() {
    final from = _goal ?? zoom;
    final to = (from * by).clamp(_minZoom, _maxZoom);
    // The buttons always stop at 1.0× on their way past it.
    _goal = (from - 1) * (to - 1) < -1e-6 ? 1 : to;
    _flight = null;
    view = null;
  });

  Widget _control(
    IconData icon,
    String tip,
    VoidCallback? tap, {
    bool on = false,
  }) => IconButton(
    onPressed: tap,
    tooltip: _tr(tip),
    icon: Icon(icon, size: 17),
    color: on ? lime : _ice,
    disabledColor: const Color(0x44acbfd4),
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 36, height: 36),
    style: IconButton.styleFrom(
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  );

  /// One bar for the whole view: the quick views, then turning and zoom.
  Widget _controls() {
    final metal = _classMetal(_tier);
    // A blade of the frame's metal between the groups.
    final rule = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: SizedBox(
        width: 9,
        height: 17,
        child: CustomPaint(
          painter: _LeanPainter([
            metal[1].withAlpha(170),
            metal[1].withAlpha(90),
          ], blade: 1.8),
        ),
      ),
    );
    final target = _goal ?? zoom;
    return DecoratedBox(
      // Solid, so the racket passing behind never shows through the labels.
      decoration: ShapeDecoration(
        shape: _cut.copyWith(
          side: BorderSide(
            color: Color.lerp(metal[1], const Color(0xff0a101b), .35)!,
            width: 1.2,
          ),
        ),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff152033), Color(0xff0a111d)],
        ),
        shadows: const [
          BoxShadow(
            color: Color(0x80000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _views(),
            rule,
            _control(
              auto ? Icons.pause_sharp : Icons.play_arrow_sharp,
              auto ? 'Stop turning' : 'Turn by itself',
              () => setState(() {
                _flight = null;
                auto = !auto;
                spin = Offset.zero;
              }),
              on: auto,
            ),
            rule,
            _control(
              Icons.remove_sharp,
              'Zoom out',
              target > _minZoom + .001 ? () => _step(1 / 1.5) : null,
            ),
            SizedBox(
              width: 38,
              child: Text(
                '${zoom.toStringAsFixed(1)}×',
                textAlign: TextAlign.center,
                style: _sport(13),
              ),
            ),
            _control(
              Icons.add_sharp,
              'Zoom in',
              target < _maxZoom - .001 ? () => _step(1.5) : null,
            ),
            rule,
            _control(
              Icons.restart_alt_sharp,
              'Reset view',
              () => _open(_RacketView.full),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }

  Widget _stage(Size size) => Listener(
    onPointerSignal: (e) {
      if (e is! PointerScrollEvent) return;
      setState(() {
        _goal = null;
        _flight = null;
        view = null;
        _zoomTo(
          zoom * exp(-e.scrollDelta.dy * .002),
          e.localPosition - _RacketStage.middle(widget.gear, pose, size),
          size,
        );
      });
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: () => _open(_RacketView.full),
      onScaleStart: (_) {
        held = true;
        _goal = null;
        _flight = null;
        spin = Offset.zero;
        _zoomFrom = zoom;
      },
      onScaleUpdate: (d) => setState(() {
        view = null;
        if (d.pointerCount > 1) {
          pan += d.focalPointDelta;
          _zoomTo(
            _zoomFrom * d.scale,
            d.localFocalPoint - _RacketStage.middle(widget.gear, pose, size),
            size,
          );
        } else {
          // Taking hold of it stops the turntable.
          auto = false;
          // Slower when close, so details stay easy to follow.
          final turn = d.focalPointDelta * (_perPixel / sqrt(zoom));
          pose = pose.drag(turn.dx, turn.dy);
        }
      }),
      onScaleEnd: (d) {
        held = false;
        final flick =
            d.velocity.pixelsPerSecond * (_perPixel / sqrt(zoom)) * .8;
        // A second finger leaving a pinch is not a flick.
        spin = d.pointerCount > 0 || flick.distance < .4
            ? Offset.zero
            : flick / max(1, flick.distance / 9);
      },
      child: CustomPaint(
        size: size,
        painter: _RacketStage(widget.gear, widget.finish, pose, zoom, pan),
      ),
    ),
  );

  int get _tier => _Make.of(widget.finish)?.tier ?? 0;

  /// The quick views as one segmented control: a slanted plate in the
  /// colours of the close button glides to the view on show, and fades once
  /// the player has turned the racket away from it.
  Widget _views() {
    const height = 28.0, all = _RacketView.values;
    _segment = view ?? _segment;
    final (top, foot, ink) = _classFill(_tier);
    final style = Theme.of(context).textTheme.labelLarge!.merge(_sport(11.5));
    // Each segment is as wide as its word, so the gaps are even.
    final widths = [
      for (final v in all)
        19 +
            (TextPainter(
              text: TextSpan(text: _tr(v.label), style: style),
              textDirection: TextDirection.ltr,
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
            )..layout()).width.ceilToDouble(),
    ];
    const glide = Duration(milliseconds: 380);
    return Padding(
      padding: const EdgeInsets.fromLTRB(7, 4, 0, 4),
      child: SizedBox(
        width: widths.fold(0, (sum, w) => sum! + w),
        height: height,
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: glide,
              curve: Curves.easeOutCubic,
              left: widths.take(_segment.index).fold(0, (sum, w) => sum! + w),
              width: widths[_segment.index],
              top: 0,
              bottom: 0,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 220),
                opacity: view == null ? 0 : 1,
                child: CustomPaint(painter: _LeanPainter([top, foot])),
              ),
            ),
            Row(
              children: [
                for (final (i, v) in all.indexed)
                  SizedBox(
                    width: widths[i],
                    height: height,
                    child: TextButton(
                      onPressed: () => _open(v),
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        foregroundColor: v == view
                            ? ink
                            : const Color(0xffa9bad0),
                        shape: const RoundedRectangleBorder(),
                        textStyle: style,
                      ),
                      child: _T(v.label, maxLines: 1),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The racket's plate, in the style of the purchase dialog: its rarity and
  /// price, its name, its two figures as bars of blocks and, on one quiet
  /// line, what those do in a match. Nothing is said twice.
  Widget _card() {
    final item = widget.item, worn = widget.worn;
    final name = item.str('name'), cut = name.indexOf(' ');
    final tier = item.numAt('tier').toInt(), light = _classLight(tier);
    final power = item.numAt('power').toInt();
    final accuracy = item.numAt('accuracy').toInt();
    _Gain gain(String label, String key) => (
      label: label,
      // White is what the player has now, lime what this racket adds.
      had: (worn?.numAt(key) ?? 0).toInt(),
      now: item.numAt(key).toInt(),
      top: max(1, widget.best.toInt()),
      share: false,
    );
    Widget effect(String label, String value) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        _T(label.toUpperCase(), style: _sport(10, const Color(0xff93a3b8))),
        Text(value, style: _sport(12, light)),
      ],
    );
    final price = _sport(19);
    return Container(
      width: 304,
      clipBehavior: Clip.antiAlias,
      decoration: const ShapeDecoration(shape: _cut),
      foregroundDecoration: ShapeDecoration(
        shape: _cut.copyWith(
          side: BorderSide(color: light.withAlpha(70), width: .8),
        ),
      ),
      child: CustomPaint(
        painter: _WallPainter(tier),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 13, 16, 13),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _RarityBadge(item.str('rarity'), size: 10, inset: 16),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: item['equipped'] != null
                            ? _T('Equipped', style: _sport(13, lime))
                            : item.numAt('owned') > 0
                            ? _T('Already owned', style: _sport(13, lime))
                            : Text(usd(item.numAt('price')), style: price),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 5),
                    // The name, and beside it the model and how it plays.
                    _fit(
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            (cut < 0 ? name : name.substring(0, cut))
                                .toUpperCase(),
                            style: _sport(27).copyWith(height: 1.1),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (cut > 0)
                                Text(
                                  name.substring(cut + 1).toUpperCase(),
                                  style: _sport(11, light),
                                ),
                              _T(
                                power > accuracy
                                    ? 'ATTACKING'
                                    : power < accuracy
                                    ? 'PRECISE'
                                    : 'ALL-ROUND',
                                style: _sport(10, const Color(0xff93a3b8)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 9),
                    // Laid out wider and shrunk to fit: all of it is 15%
                    // smaller, and still ends in line with the price.
                    FittedBox(
                      child: SizedBox(
                        width: 272 / .85,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _GainBar(gain('Power', 'power'), light),
                            const SizedBox(height: 8),
                            _GainBar(gain('Accuracy', 'accuracy'), light),
                            const SizedBox(height: 11),
                            // See Match._powerBonus and Match._accuracyBonus.
                            _fit(
                              Row(
                                spacing: 18,
                                children: [
                                  effect(
                                    'Smash speed',
                                    '+${(100 * min(.08, .003 * power)).toStringAsFixed(1)}%',
                                  ),
                                  effect(
                                    'Late control',
                                    '+${(100 * min(.5, .018 * accuracy)).round()}%',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Under the plate, which already has the price.
  Widget _takeButton(VoidCallback take) => SizedBox(
    height: 36,
    child: FilledButton(
      style: _classButton(
        widget.item.numAt('tier').toInt(),
        shape: const _Lean(),
      ).copyWith(textStyle: WidgetStatePropertyAll(_sport(15))),
      onPressed: take,
      child: _fit(_T(widget.item.numAt('owned') > 0 ? 'Equip' : 'Buy racket')),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final tone = _Tone.tier(_tier);
    final closeUp = zoom > 1.3 || view?.close(widget.gear) != null;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.zero,
      child: SizedBox(
        // Smaller than the screen, so it reads as a display case over the
        // store rather than another page.
        width: min(920, screen.width * .8),
        height: min(540, screen.height * .84),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _CaseFrame(tone)),
            ClipPath(
              clipper: const _CaseClip(),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  LayoutBuilder(
                    builder: (_, box) => _stage(_size = box.biggest),
                  ),
                  // Out of the way while looking at a detail.
                  Positioned(
                    left: 11,
                    top: 9,
                    child: IgnorePointer(
                      ignoring: closeUp,
                      child: AnimatedOpacity(
                        opacity: closeUp ? 0 : 1,
                        duration: const Duration(milliseconds: 180),
                        child: SizedBox(
                          // Smaller on narrow phones, to stay off the racket.
                          width: 289 * min(1, screen.width / 874),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 9,
                            children: [
                              // The racket can be turned through the plate.
                              IgnorePointer(child: FittedBox(child: _card())),
                              if (widget.onTake case final take?)
                                // Short of the grip, which lies below.
                                FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: .6,
                                  child: _takeButton(take),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 15,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _controls(),
                      ),
                    ),
                  ),
                  // The racket passes behind the frame, never over it.
                  IgnorePointer(
                    child: CustomPaint(painter: _CaseFrame(tone, front: true)),
                  ),
                ],
              ),
            ),
            Positioned(right: 4, top: 0, child: _CaseClose(tone)),
          ],
        ),
      ),
    );
  }
}
