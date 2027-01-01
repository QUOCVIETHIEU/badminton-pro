part of 'main.dart';

/// How a racket plays, and so how it is built: Force stands thick and dark
/// with its colour up at the head, Line is slim and light with little more
/// than hairlines, Endure is rounded and wears two tones.
enum _Play { force, line, endure }

/// How the handle is dressed, plainest first: a series each.
enum _Wrap { smooth, twin, ribbed, cut, stitched, crossed, bound, lit }

/// How a make is finished. Every series tells its own story, so each has its
/// own paint, frame, throat, strings, metal and grip; what they share is the
/// woven carbon of the shaft and the Badminton Career mark.
class _Look {
  _Look({
    required this.cuts,
    required this.paint,
    required this.rod,
    required this.metal,
    required this.accent,
    required this.string,
    required this.grip,
    required this.gripEdge,
    this.slant = 1,
    this.lines = const [],
    this.ink = 0xf2f7ff,
    this.plate = false,
    this.fade,
    int? string2,
    _Mat? grip2,
    _Mat? cone,
    _Mat? blade,
  }) : string2 = string2 ?? string,
       grip2 = grip2 ?? grip,
       cone = cone ?? _mat(0x3a4457, gloss: 1, metal: .85),
       // Broad and turned to the light, the flanks would burn out.
       blade = blade ?? accent.soft;

  /// Colour blocks along the frame, by the angle from the tip (0) to the
  /// throat (pi), and how far their joins lean across it.
  final List<double> cuts;
  final double slant;

  /// Paint of a [block] at [s] on the left (-1) or right [side]. Facets: 0
  /// outer bevel, 1 front, 2 inner bevel, 3 inside, 4 to 6 the same behind,
  /// 7 outside. One block of one facet keeps to one grain.
  final _Mat Function(int block, double s, double side, int facet) paint;

  /// Shaft and throat at height [z], where [x] is right and [y] the front.
  final _Mat Function(double x, double y, double z) rod;

  /// Turned metal, the marks on the shaft, and the flanks of the throat.
  final _Mat metal, accent, blade, cone;

  /// Lines inlaid along the frame: from and to by angle, how far across (0
  /// inside, 1 outside), half width in metres.
  final List<(double, double, double, double, _Mat)> lines;

  /// The names on the frame, and whether the mark on a light throat needs a
  /// dark enamel plate to stand out.
  final int ink;
  final bool plate;

  /// The strings from the throat to the tip, when they are dyed in a fade.
  final (int, int)? fade;

  /// Mains and crosses.
  final int string, string2;

  /// The grip, its second colour, and its edge or thread.
  final _Mat grip, grip2, gripEdge;
}

/// A racket of the range: its series, its place in it and how it is built.
class _Make {
  _Make._(this.finish, this.tier, this.series, this.play);

  final Finish finish;
  final int tier;
  final String series;
  final _Play play;

  /// Every series with its Force, Line and Endure: base, trim and head shape.
  static const _range = [
    ('YARD', [(0, 0, ''), (0, 0, ''), (0x334155, 0xe2e8f0, 'Oval')]),
    (
      'MICA',
      [
        (0x0b5a4c, 0x6fe3c6, 'Box'),
        (0xe4eaec, 0x19cfa9, 'Isometric'),
        (0xdfe8e6, 0x2fbf9d, 'Aero'),
      ],
    ),
    (
      'KITE',
      [
        (0x14307a, 0xff7a1a, 'Isometric'),
        (0xff8a2a, 0xf1ece2, 'Aero'),
        (0x1b3fa0, 0xff8f3a, 'Oval'),
      ],
    ),
    (
      'GALE',
      [
        (0x4a0818, 0xff3d5c, 'Aero'),
        (0xb9c2cc, 0xff5470, 'Oval'),
        (0x9a0f2e, 0xff6a80, 'Box'),
      ],
    ),
    (
      'FJORD',
      [
        (0x0a3f86, 0x35c2ff, 'Oval'),
        (0xe6f5fb, 0x6fd0ff, 'Box'),
        (0x2a9bdc, 0xa8e6ff, 'Isometric'),
      ],
    ),
    (
      'COMET',
      [
        (0x23201f, 0xe9b44c, 'Box'),
        (0xd9b46a, 0xf3d79a, 'Isometric'),
        (0xb5280f, 0xffb21e, 'Aero'),
      ],
    ),
    (
      'VESPER',
      [
        (0x241560, 0xeba58c, 'Isometric'),
        (0xcdb8ff, 0xc9a7ff, 'Aero'),
        (0x5a2fb0, 0xff8fb8, 'Oval'),
      ],
    ),
    (
      'SOLSTICE',
      [
        (0x101522, 0xd8fe50, 'Aero'),
        (0xd5dbe2, 0xd8fe4f, 'Oval'),
        (0x15181f, 0xffd166, 'Box'),
      ],
    ),
    // One of a kind, above every series.
    ('ECLIPSE', [(0x050507, 0xfff1c9, 'Aero')]),
  ];

  /// The make sold in this finish, which no two of them share.
  static _Make? of(Finish f) {
    for (final (tier, (name, plays)) in _range.indexed) {
      for (final (play, look) in plays.indexed) {
        if (look == (f.base, f.trim, f.shape)) {
          return _Make._(f, tier, name, _Play.values[play]);
        }
      }
    }
    return null;
  }

  int get trim => finish.trim;

  /// The racket every player starts with, the only one that is not for sale.
  bool get loan => tier == 0;

  /// The one racket above every series.
  bool get single => tier == 8;

  /// The richer the series, the more work in its grip.
  _Wrap get wrap => _Wrap.values[max(0, tier - 1)];

  /// The names on the frame.
  String get model => single
      ? 'NOIR'
      : '${finish.shape == 'Isometric' ? 'ISO' : finish.shape.toUpperCase()} '
            '${play.name.toUpperCase()}';

  // ── Build ─────────────────────────────────────────────────────────────
  /// Half the width of the head, and how far its shoulders and its lower
  /// corners are pushed out toward a square.
  late final (double wide, double shoulder, double hip) head =
      switch (finish.shape) {
        'Oval' => (.0985, 0, 0),
        'Isometric' => (.1000, .055, .020),
        'Box' => (.1008, .092, .038),
        _ => (.0975, 0, 0),
      };

  /// Gale frames are ground like a blade: two broad slopes to a fine ridge.
  bool get bladed => tier == 3;

  /// The frame's eight corners: (outward, forward) in metres, front first. A
  /// real frame is about 7 mm across and 10 mm deep.
  late final List<(double, double)> section = () {
    final size = switch (play) {
      _Play.force => tier == 5 ? 1.10 : 1.0,
      _Play.line => .88,
      _Play.endure => .95,
    };
    final h = .0037 * size, d = .0050 * size;
    final front = bladed
        ? [(h, .0006), (-h * .10, d * 1.06), (-h * .34, d * 1.04), (-h, .0012)]
        : switch (finish.shape) {
            'Aero' => [
              (h, .0011 * size), (h * .30, d), (-h * .55, d * .94), //
              (-h, .0020 * size),
            ],
            'Box' => [
              (h, d * .66), (h * .66, d), (-h * .52, d), (-h, d * .58), //
            ],
            'Isometric' => [
              (h, d * .38), (h * .50, d), (-h * .50, d * .97), //
              (-h, d * .45),
            ],
            _ => [
              (h, d * .38), (h * .42, d * .92), (-h * .42, d * .92), //
              (-h, d * .38),
            ],
          };
    return [...front, for (final (x, y) in front.reversed) (x, -y)];
  }();

  /// Whether the frame is a round tube rather than cut in flats.
  bool get tube => finish.shape == 'Oval' && !bladed;

  /// The corners either side of the facet that carries the names.
  ((double, double), (double, double)) get lettered =>
      bladed ? (section[0], section[1]) : (section[1], section[2]);

  /// The shaft marks lean on a Force and lie level on the others.
  double get lean => play == _Play.force ? .0022 : 0;

  // ── Finish ────────────────────────────────────────────────────────────
  late final _Look look = switch (tier) {
    0 => _yard(),
    1 => _mica(),
    2 => _kite(),
    3 => _gale(),
    4 => _fjord(),
    5 => _comet(),
    6 => _vesper(),
    7 => _solstice(),
    _ => _eclipse(),
  };

  /// Glossy lacquer.
  static _Mat _paint(int color, {int? pearl, double gloss = 1}) =>
      _mat(color, gloss: gloss, metal: .05, glow: .06, pearl: pearl);
  static _Mat _shine(int color, [double metal = .93]) =>
      _mat(color, gloss: 1, metal: metal);
  static _Mat _hair(int color) => _mat(color, gloss: .4, glow: .3);
  static _Mat _wrap(int color) => _mat(color, gloss: .25);

  /// Woven carbon dyed in [color] as it is, for light and bright shafts.
  static _Mat _dyed(int color) =>
      _mat(color, gloss: 1, metal: .15, glow: .06, grain: _Grain.twill);

  /// The colour a fraction [t] along a row of colours.
  static int _run(double t, List<int> colors) {
    final at = t.clamp(0.0, 1.0) * (colors.length - 1);
    final i = min(at.floor(), colors.length - 2);
    return _mixRgb(colors[i], colors[i + 1], at - i);
  }

  static bool _inner(int facet) => facet >= 2 && facet <= 4;
  static bool _back(int facet) => facet >= 4 && facet <= 6;

  static const _silver = 0xdfe7ef, _gold = 0xe9b44c, _rose = 0xf0a58c;

  /// The loan racket: painted aluminium on a steel shaft.
  _Look _yard() {
    final body = _mat(0x4f5d72, gloss: .3), steel = _mat(0x7d8795, metal: .55);
    final plastic = _mat(0x2b323e, gloss: .15);
    return _Look(
      cuts: const [0, .34, .92, 1.36, 2.32, pi],
      slant: 0,
      paint: (b, s, side, f) =>
          b == 1 && f != 3 ? _mat(trim, gloss: .25) : body,
      rod: (x, y, z) => z > .262 ? body : steel,
      metal: plastic,
      accent: steel,
      cone: plastic,
      blade: body,
      string: 0xb9b8ab,
      grip: _mat(0x424b59, gloss: .08),
      gripEdge: _mat(0x343c49, gloss: .08),
    );
  }

  /// White jade: pearl, and green as deep as a carved stone.
  _Look _mica() {
    const ivory = 0xf3f5f0, green = 0x0b6656;
    final pearl = _paint(ivory, pearl: 0xb4eadb);
    final jade = _paint(green, pearl: 0x31c9a6);
    final thin = _hair(0x14a88a), silver = _shine(_silver);
    final white = _dyed(0xeaf0f2);
    return switch (play) {
      _Play.force => _Look(
        cuts: const [0, .60, .635, 2.40, 2.435, pi],
        paint: (b, s, side, f) => b == 1 || b == 3
            ? silver
            : b == 0 || _inner(f)
            ? pearl
            : jade,
        rod: (x, y, z) => _dyed(0x1c8570),
        metal: silver,
        accent: pearl,
        ink: 0xffffff,
        string: 0xf2f4ee,
        grip: _wrap(0xeef0ea),
        gripEdge: _hair(green),
      ),
      _Play.line => _Look(
        cuts: const [0, .30, .325, 2.42, 2.445, pi],
        paint: (b, s, side, f) => b == 1 || b == 3 ? thin : pearl,
        lines: [
          (.40, 1.30, .55, .00055, thin),
          (2.50, 3.00, .55, .00055, thin),
        ],
        rod: (x, y, z) => white,
        metal: silver,
        accent: thin,
        blade: pearl,
        cone: _shine(0xcfd8df),
        ink: 0x0b7d68,
        plate: true,
        string: 0xe6f1ec,
        grip: _wrap(0xf4f5f1),
        gripEdge: _hair(0x9fdccb),
      ),
      _Play.endure => _Look(
        cuts: const [0, .92, .945, pi],
        slant: 0,
        paint: (b, s, side, f) => b == 1
            ? silver
            : _paint(
                _run(ease(2.15, 2.95, s), const [ivory, 0x58bfa6, green]),
                pearl: 0x8fe0c9,
              ),
        rod: (x, y, z) => _dyed(
          _run(ease(.10, .25, z), const [0xeaf0f2, 0x74cbb5, 0x1c8570]),
        ),
        metal: silver,
        accent: jade,
        ink: 0x0b7d68,
        string: 0xf2f4ee,
        string2: 0x7fd6bd,
        grip: _wrap(0xf0f2ec),
        grip2: _wrap(0x14806c),
        gripEdge: _hair(0xcfeee4),
      ),
    };
  }

  /// Two faces: turn it and it is another racket.
  _Look _kite() {
    const navy = 0x15338a, orange = 0xff7414, cream = 0xf5efe2;
    final silver = _shine(_silver);
    final blue = _paint(navy, pearl: 0x3f78ff);
    final hot = _paint(orange, pearl: 0xffb03a), pale = _paint(cream);
    _Mat cloth(bool b) => _dyed(b ? 0x2f58cc : 0xff8a35);
    return switch (play) {
      _Play.force => _Look(
        cuts: const [0, .56, .595, 2.40, 2.435, pi],
        paint: (b, s, side, f) => b == 1 || b == 3 || f == 7 || f == 3
            ? silver
            : (b == 0) != _back(f)
            ? hot
            : blue,
        rod: (x, y, z) => cloth(y >= 0),
        metal: silver,
        accent: silver,
        string: 0xe9edf5,
        string2: 0xff9a4d,
        grip: _wrap(0x1c3580),
        grip2: _wrap(0xf07a24),
        gripEdge: _hair(0xdfe7ef),
      ),
      _Play.line => _Look(
        cuts: const [0, 1.30, 2.36, pi],
        paint: (b, s, side, f) => f == 7 || f == 3
            ? blue
            : _back(f)
            ? pale
            : hot,
        lines: [
          (.10, 1.28, .5, .00060, _hair(0xffffff)),
          (2.42, 3.00, .5, .00060, _hair(0xffffff)),
        ],
        rod: (x, y, z) => y >= 0 ? cloth(false) : _dyed(0xf3ede0),
        metal: silver,
        accent: blue,
        ink: 0x10286e,
        plate: true,
        string: 0xf6f0e4,
        grip: _wrap(0xf0eadd),
        grip2: _wrap(0xf58230),
        gripEdge: _hair(navy),
      ),
      _Play.endure => _Look(
        cuts: const [0, .03, 2.36, 2.39, pi],
        slant: 0,
        paint: (b, s, side, f) => b == 0 || b == 2 || f == 3
            ? silver
            : (side > 0) != _back(f)
            ? blue
            : hot,
        rod: (x, y, z) => cloth((x > 0) == (y >= 0)),
        metal: silver,
        accent: silver,
        blade: silver,
        string: 0x7d9cf0,
        string2: 0xffa25c,
        grip: _wrap(0x2f5fd6),
        grip2: _wrap(0x14245c),
        gripEdge: _hair(0xff9a4d),
      ),
    };
  }

  /// The blade: ground slopes, a polished ridge and black strings.
  _Look _gale() {
    const crimson = 0xc8102e, black = 0x17080d;
    bool ridge(int f) => f == 1 || f == 5;
    final red = _paint(crimson, pearl: 0xff3b52);
    final steel = _shine(0x8d97a4), ink = _paint(black);
    return switch (play) {
      _Play.force => _Look(
        cuts: const [0, 1.26, 1.30, 2.36, pi],
        slant: 1.6,
        paint: (b, s, side, f) => ridge(f) || b == 1
            ? _mat(0xff4058, gloss: 1, metal: .75, glow: .12)
            : _paint(
                _run(ease(.30, 1.12, s), const [0xd9142f, 0x5c0817, black]),
                pearl: 0x3a0812,
              ),
        rod: (x, y, z) => _carbon(0x2a0a12),
        metal: steel,
        accent: red,
        cone: _shine(0x4b525d),
        string: 0x4f5561,
        grip: _wrap(0x14161c),
        gripEdge: _hair(0xe0203f),
      ),
      _Play.line => _Look(
        cuts: const [0, 1.30, 2.36, pi],
        paint: (b, s, side, f) => ridge(f)
            ? _mat(0xf0213f, gloss: .8, glow: .3)
            : _mat(0xc6ced7, gloss: 1, metal: .72),
        rod: (x, y, z) => _dyed(0xc4ccd6),
        metal: _shine(crimson, .7),
        accent: red,
        cone: _shine(0xaab3be),
        ink: 0x8a0c24,
        plate: true,
        string: 0x5a606c,
        grip: _wrap(0x9a1029),
        gripEdge: _hair(0xd5dbe2),
      ),
      _Play.endure => _Look(
        cuts: const [
          0, .74, .82, .88, .96, 1.02, 1.10, 2.44, 2.52, 2.58, 2.66, pi, //
        ],
        slant: 2.4,
        paint: (b, s, side, f) => ridge(f)
            ? _shine(_silver)
            : b == 1 || b == 3 || b == 5 || b == 8 || b == 10
            ? ink
            : red,
        rod: (x, y, z) => _dyed(0xc2183a),
        metal: steel,
        accent: ink,
        string: 0x4f5561,
        string2: 0xb02a42,
        grip: _wrap(0xa81430),
        grip2: _wrap(0x17191f),
        gripEdge: _hair(0xd5dbe2),
      ),
    };
  }

  /// Melting ice: one long fade from deep water to white.
  _Look _fjord() {
    const deep = 0x06246e, sea = 0x1a86e0, ice = 0xe2f5fd;
    final silver = _shine(0xd8ecf8), pale = _paint(ice, pearl: 0x7fd0ff);
    return switch (play) {
      _Play.force => _Look(
        cuts: const [0, 1.30, 2.36, pi],
        slant: 0,
        paint: (b, s, side, f) => _paint(
          _run(ease(.2, 2.95, s), const [deep, 0x0c46a8, sea, 0x86d3f7, ice]),
          pearl: 0x3fb4ff,
        ),
        rod: (x, y, z) =>
            _dyed(_run(ease(.09, .27, z), const [0x1f5fc4, 0x58b8f0, ice])),
        metal: silver,
        accent: pale,
        plate: true,
        string: 0xa9ddf7,
        fade: (0xe6f7ff, 0x4aa4ee),
        grip: _wrap(0x072a78),
        grip2: _wrap(0x2f9ae6),
        gripEdge: _hair(0x8fdcff),
      ),
      _Play.line => _Look(
        cuts: const [0, .42, .445, 2.42, 2.445, pi],
        paint: (b, s, side, f) => b == 1 || b == 3
            ? _paint(sea)
            : _inner(f)
            ? _paint(0x8ed5f6)
            : pale,
        lines: [
          (.52, 1.30, .6, .00055, _hair(sea)),
          (2.52, 3.00, .6, .00055, _hair(sea)),
        ],
        rod: (x, y, z) => _dyed(0xe6f3fa),
        metal: silver,
        accent: _paint(sea),
        cone: _shine(0xc9dcea),
        ink: 0x0d55b0,
        plate: true,
        string: 0xd8f0fb,
        fade: (0xc4ebff, 0xffffff),
        grip: _wrap(0xf0f8fc),
        grip2: _wrap(0xa9dcf5),
        gripEdge: _hair(0x45b4f0),
      ),
      _Play.endure => _Look(
        cuts: const [0, 1.30, 2.36, pi],
        slant: 0,
        paint: (b, s, side, f) => _paint(
          _run(ease(.15, 2.7, s), const [ice, 0x7cd0f6, sea, 0x0c46a8, deep]),
          pearl: 0x46d6ff,
        ),
        rod: (x, y, z) =>
            _dyed(_run(ease(.09, .27, z), const [ice, 0x58b8f0, 0x1f5fc4])),
        metal: silver,
        accent: pale,
        string: 0xd8f0fb,
        fade: (0x3f98e8, 0xeefaff),
        string2: 0x6cc2f2,
        grip: _wrap(0xe2f3fb),
        grip2: _wrap(0x1668c4),
        gripEdge: _hair(0x0c46a8),
      ),
    };
  }

  /// Lava: forged carbon like split rock, with gold run into the cracks.
  _Look _comet() {
    final rock = _mat(
      0xf6ebe0,
      gloss: 1.1,
      metal: .1,
      glow: .22,
      grain: _Grain.forged,
    );
    final gold = _shine(_gold, .9);
    return switch (play) {
      _Play.force => _Look(
        cuts: const [0, .50, .54, 1.30, 2.40, 2.44, pi],
        paint: (b, s, side, f) =>
            b == 1 || b == 4 || f < 1 || f > 5 || f == 3 ? gold : rock,
        rod: (x, y, z) => _carbon(0x1c1512),
        metal: gold,
        accent: gold,
        cone: _shine(0x54473c),
        ink: 0xffd98a,
        string: 0xe9b86a,
        fade: (0xff8a2a, 0xffdf9a),
        grip: _wrap(0x2a201b),
        gripEdge: _hair(_gold),
      ),
      _Play.line => _Look(
        cuts: const [0, .46, .49, 2.40, 2.43, pi],
        paint: (b, s, side, f) => b == 1 || b == 3
            ? _paint(0x2a1d14)
            : b == 0 || b == 4
            ? rock
            : _mat(0xe3c078, gloss: 1, metal: .72),
        rod: (x, y, z) => _dyed(0xdcb870),
        metal: gold,
        accent: _paint(0x3a281b),
        cone: gold,
        ink: 0x3a2412,
        plate: true,
        string: 0xf3e0b8,
        fade: (0xe0a850, 0xfff3d8),
        grip: _wrap(0x6b4526),
        gripEdge: _hair(0xf0cf8a),
      ),
      _Play.endure => _Look(
        cuts: const [0, 1.22, 1.255, pi],
        slant: 0,
        paint: (b, s, side, f) => b == 1
            ? gold
            : b == 0
            ? rock
            : _paint(
                _run(ease(1.3, 3.0, s), const [
                  0xa81a0a, 0xc92a0c, 0xf4600f, 0xffb21e, //
                ]),
                pearl: 0xffa51e,
              ),
        rod: (x, y, z) => _dyed(
          _run(ease(.09, .27, z), const [0x9c1d0c, 0xe0480f, 0xffb02a]),
        ),
        metal: gold,
        accent: gold,
        cone: gold,
        plate: true,
        ink: 0xfff3dc,
        string: 0xffbb55,
        fade: (0xff3d14, 0xffc857),
        string2: 0xff7a2e,
        grip: _wrap(0x9c1d0c),
        grip2: _wrap(0x241a16),
        gripEdge: _hair(0xffb21e),
      ),
    };
  }

  /// The night sky, set with stars and trimmed in rose gold.
  _Look _vesper() {
    _Mat sky(int color) =>
        _mat(color, gloss: .9, metal: .05, glow: .35, grain: _Grain.stars);
    final night = sky(0xf0e8ff), rose = _shine(_rose, .88);
    return switch (play) {
      _Play.force => _Look(
        cuts: const [0, .50, .53, 1.30, 2.40, 2.43, pi],
        paint: (b, s, side, f) =>
            b == 1 || b == 4 || f < 1 || f > 5 || f == 3 ? rose : night,
        rod: (x, y, z) => _dyed(0x4a35a8),
        metal: rose,
        accent: rose,
        cone: _shine(0x4a3f73),
        ink: 0xffd2c2,
        string: 0xa98cf5,
        fade: (0x7f5cf0, 0xc9a4ff),
        grip: _wrap(0x6d4ad2),
        grip2: _wrap(0x33207a),
        gripEdge: _hair(_rose),
      ),
      _Play.line => _Look(
        cuts: const [0, .46, .49, 2.44, 2.47, pi],
        paint: (b, s, side, f) => b == 1 || b == 3
            ? rose
            : b == 0 || b == 4
            ? night
            : _paint(0xd6c6ff, pearl: 0xffb9dc),
        rod: (x, y, z) => _dyed(0xd3c3fb),
        metal: rose,
        accent: rose,
        cone: rose,
        ink: 0x4a2a98,
        plate: true,
        string: 0xe0d4ff,
        fade: (0xb394ff, 0xf6ecff),
        grip: _wrap(0xe2d6fb),
        grip2: _wrap(0xcdbdf2),
        gripEdge: _hair(_rose),
      ),
      _Play.endure => _Look(
        cuts: const [0, 1.24, 1.27, pi],
        slant: 0,
        paint: (b, s, side, f) => b == 1
            ? rose
            : b == 0
            ? night
            : _paint(
                _run(ease(1.4, 2.95, s), const [
                  0x4a22a8, 0x7a35c4, 0xd860b8, 0xff9cbc, //
                ]),
                pearl: 0xff9ad8,
              ),
        rod: (x, y, z) => _dyed(
          _run(ease(.09, .27, z), const [0x5a34c0, 0xb458c8, 0xff9cbc]),
        ),
        metal: rose,
        accent: rose,
        cone: rose,
        plate: true,
        string: 0xb79aff,
        fade: (0xff8fbe, 0x8a5cf5),
        string2: 0xff9fc8,
        grip: _wrap(0x45269a),
        grip2: _wrap(0xe07fae),
        gripEdge: _hair(0xffd2c2),
      ),
    };
  }

  /// The high sun: a black mirror with one ring of light round the strings.
  _Look _solstice() {
    final gold = _shine(_gold, .9);
    final black = _mat(0x06080c, gloss: 2.7);
    final ring = _mat(0xd8fe50, gloss: .3, glow: .85);
    return switch (play) {
      _Play.force => _Look(
        cuts: const [0, .44, .47, 2.40, 2.43, pi],
        paint: (b, s, side, f) => _inner(f)
            ? ring
            : b == 1 || b == 3
            ? gold
            : black,
        rod: (x, y, z) => _carbon(0x0c1018),
        metal: gold,
        accent: ring,
        cone: gold,
        string: 0x8b98a9,
        grip: _wrap(0x3a414e),
        gripEdge: ring,
      ),
      _Play.line => _Look(
        cuts: const [0, 1.30, 2.36, pi],
        paint: (b, s, side, f) =>
            _inner(f) ? ring : _mat(0xe6ebf1, gloss: 1.1, metal: .95),
        rod: (x, y, z) => _dyed(0xd9dfe6),
        metal: gold,
        accent: _paint(0x10141c),
        blade: ring,
        cone: gold,
        ink: 0x10141c,
        plate: true,
        string: 0xc6ced8,
        grip: _wrap(0xe4e8ec),
        gripEdge: _hair(0x9ec410),
      ),
      _Play.endure => _Look(
        cuts: const [0, .60, .64, 2.40, 2.44, pi],
        slant: 0,
        paint: (b, s, side, f) => _inner(f)
            ? ring
            : b == 2
            ? black
            : b == 1 || b == 3
            ? _paint(0x06080c)
            : gold,
        rod: (x, y, z) => z > .195 ? _dyed(0xe9b44c) : _carbon(0x0c1018),
        metal: gold,
        accent: gold,
        cone: gold,
        plate: true,
        ink: 0xffdf9a,
        string: 0x8b98a9,
        string2: 0xd9b566,
        grip: _wrap(0xb08a45),
        gripEdge: _mat(0x0b0d12, gloss: .8),
      ),
    };
  }

  /// The light behind the dark: how a corona burns at [t], from the last
  /// ember (0) to white (1).
  static _Mat corona(double t) => _mat(
    // Kept deep until the end: lit up, a paler gold would turn to lemon.
    _run(t, const [0x6b3208, 0xc97a1e, 0xda9650, 0xe6bd96, 0xfff6e8]),
    gloss: .15,
    glow: .12 + .7 * pow(t.clamp(0, 1), 4),
  );

  /// The total eclipse: a body that gives no light back, and round its outer
  /// edge one line of fire that starts at the grip and burns white at the tip.
  _Look _eclipse() {
    final night = _mat(0x050506, gloss: .55);
    return _Look(
      cuts: const [0, 1.30, 2.36, pi],
      slant: 0,
      paint: (b, s, side, f) => f == 7 || f == 0 || f == 6
          ? corona(1 - .62 * ease(.35, 3.0, s))
          : night,
      rod: (x, y, z) => x.abs() > .94
          ? corona(.06 + .34 * ease(.08, .29, z)).on(_Grain.twill)
          : _dyed(0x1b1b1f),
      metal: _shine(0xf3dfb4, .9),
      accent: night,
      blade: corona(.40),
      cone: _mat(0x0a0a0c, gloss: 1.5, metal: .3),
      ink: 0xffe7b4,
      string: 0x8f8778,
      fade: (0x4d463b, 0xfff3d9),
      grip: _mat(0x0c0c0f, gloss: .75),
      gripEdge: corona(.8),
    );
  }
}
