part of 'main.dart';

/// How a racket plays, and so how it is built: Force stands thick and wedge
/// cut with its colour up at the head, Line is slim with long sharp lines,
/// Endure is rounded with its colour spread in even arcs.
enum _Play { force, line, endure }

/// What a racket is made of and how it is finished. The store sells two
/// classes, both bare carbon with cut metal: fine (tiers 1 to 4) and ultra
/// (5 to 7). The play decides the build and the pattern; the shape decides
/// the head.
class _Make {
  _Make._(this.finish, this.tier, this.series, this.play);

  final Finish finish;
  final int tier;
  final String series;
  final _Play play;

  static const _series = [
    (0x334155, 'YARD', ['', '', 'Oval']),
    (0x0a2e36, 'MICA', ['Box', 'Isometric', 'Aero']),
    (0x0f1c3f, 'KITE', ['Isometric', 'Aero', 'Oval']),
    (0x2a0a1c, 'GALE', ['Aero', 'Oval', 'Box']),
    (0x06263f, 'FJORD', ['Oval', 'Box', 'Isometric']),
    (0x2c0a08, 'COMET', ['Box', 'Isometric', 'Aero']),
    (0x1a1038, 'VESPER', ['Isometric', 'Aero', 'Oval']),
    (0x101522, 'SOLSTICE', ['Aero', 'Oval', 'Box']),
  ];

  /// The make sold in this finish: a series never uses a shape twice.
  static _Make? of(Finish f) {
    for (final (tier, (base, name, shapes)) in _series.indexed) {
      final play = shapes.indexOf(f.shape);
      if (base == f.base && play >= 0) {
        return _Make._(f, tier, name, _Play.values[play]);
      }
    }
    return null;
  }

  int get base => finish.base;
  int get trim => finish.trim;

  /// The club's loan racket, the only one that is not for sale.
  bool get loan => tier == 0;

  /// The top class, tiers 5 to 7: liquid paint, precious metal and the mark
  /// on the strings.
  bool get ultra => tier >= 5;

  /// The names on the frame.
  String get model =>
      '${finish.shape == 'Isometric' ? 'ISO' : finish.shape.toUpperCase()} '
      '${play.name.toUpperCase()}';

  // ── Materials ─────────────────────────────────────────────────────────
  /// What painted colour fades into.
  int get dark => base;

  /// Bare frame, throat and shaft. Everything for sale is lacquered carbon;
  /// the loan racket is painted aluminium on a steel shaft.
  late final _Mat body = loan
      ? _mat(_mixRgb(base, 0x7c8aa0, .35), gloss: .3)
      : _carbon(base);
  late final _Mat shaft = loan
      ? _mat(0x7d8795, gloss: .45, metal: .55)
      : _carbon(base);

  /// The colour paint turns to as the racket moves, from tier 4 up: ice to
  /// mint, red to amber, violet to rose.
  late final int? shift = switch (tier) {
    4 => 0x37f0c8,
    5 => 0xffb21e,
    6 => 0xff5cc4,
    _ => null,
  };

  /// Tip and lower corners: matt carbon, then deep liquid paint.
  late final _Mat tone = switch (tier) {
    0 => body,
    4 || 5 || 6 => _mat(
      _mixRgb(base, trim, .42),
      gloss: 1,
      metal: .4,
      glow: .06,
      pearl: _mixRgb(base, shift!, .62),
    ),
    _ => _carbon(base, gloss: .5),
  };

  late final _Mat accent = loan
      ? _mat(trim, gloss: .25)
      : _mat(trim, gloss: .95, metal: .1, pearl: shift);

  /// The blade along each side of the throat.
  late final _Mat blade = _mat(
    trim,
    gloss: .8,
    metal: .15,
    glow: .1,
    pearl: shift,
  );

  /// Fine lines glow a little, to read at their width.
  late final _Mat line = _mat(trim, gloss: .4, glow: .3);

  /// Turned metal: gunmetal, silver, platinum, gold, rose gold, gold.
  late final _Mat? pin = switch (tier) {
    0 => null,
    1 => _mat(0x8b9bb0, gloss: 1, metal: .95),
    2 || 3 => _mat(0xc3d0e0, gloss: 1, metal: .95),
    4 => _mat(0xe6edf5, gloss: 1, metal: .95),
    6 => _mat(0xf0a58c, gloss: 1, metal: .9),
    _ => _mat(0xe9b44c, gloss: 1, metal: .9),
  };

  /// The cone and butt cap: plastic on the loan racket, else cut metal.
  late final _Mat cap = loan
      ? _mat(0x2b323e, gloss: .15)
      : _mat(0x3a4457, gloss: 1, metal: .85);

  /// The bright step of the cone.
  late final _Mat collar = switch (tier) {
    0 => cap,
    5 || 6 => pin!,
    _ => _mat(0x8f9db2, gloss: 1, metal: .95),
  };

  /// The wound grip, and the edge that shows at each turn.
  late final _Mat grip = loan
      ? _mat(0x424b59, gloss: .08)
      : _mat(0x232c3d, gloss: .22);
  late final _Mat grip2 = tier >= 4 && tier < 7
      ? _mat(_mixRgb(base, trim, .22), gloss: .3)
      : grip;
  late final _Mat gripEdge = loan
      ? _mat(0x343c49, gloss: .08)
      : _mat(trim, gloss: .3, glow: .15);

  late final int string = switch (tier) {
    0 => 0xb9b8ab,
    3 || 4 => _mixRgb(0x8797a8, trim, .3),
    _ => 0x8797a8,
  };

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

  /// The frame's eight corners: (outward, forward) in metres, front first. A
  /// real frame is about 7 mm across and 10 mm deep.
  late final List<(double, double)> section = () {
    final size = switch (play) {
      _Play.force => 1.0,
      _Play.line => .88,
      _Play.endure => .95,
    };
    final h = .0037 * size, d = .0050 * size;
    final front = switch (finish.shape) {
      // Sharp on the outside, like a blade.
      'Aero' => [
        (h, .0011 * size), (h * .30, d), (-h * .62, d * .94), //
        (-h, .0022 * size),
      ],
      'Box' => [(h, d * .66), (h * .66, d), (-h * .66, d), (-h, d * .66)],
      'Isometric' => [
        (h, d * .38), (h * .50, d), (-h * .60, d * .97), //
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
  bool get tube => finish.shape == 'Oval';

  /// Colour blocks along the frame, by the angle from the tip.
  late final List<double> cuts = switch (play) {
    _Play.force => const [
      0.0, .50, .56, .60, 1.16, 1.20, 1.25, 1.29, 1.34, 1.38, 1.41, //
      2.30, 2.36, 2.82, pi,
    ],
    _Play.line => const [0.0, .34, .375, 1.31, 1.345, 2.30, 2.335, 2.84, pi],
    _Play.endure => const [
      0.0, .30, .34, .92, .96, 1.36, 1.40, 2.28, 2.32, 2.86, pi, //
    ],
  };

  /// Cuts slant across the frame, except between the calm arcs of Endure.
  double get slant => play == _Play.endure ? 0 : 1;

  /// Paint of a [facet] (0 outer bevel, 1 front, 2 inner bevel, 3 inside,
  /// 4 to 6 the same behind, 7 outside), [step] of [steps] along a block.
  /// Metal comes with the tier: slim pins on the frame from tier 2, a metal
  /// edge under the names from tier 5.
  _Mat paint(int block, int facet, int step, int steps) {
    if (loan) {
      return play == _Play.endure && block == 2 && facet != 3 ? accent : body;
    }
    final inner = facet == 2 || facet == 3 || facet == 4;
    final edge = facet == 7;
    final metal = tier < 2 ? body : pin!;
    final painted = facet == 3 ? body : tone;
    _Mat fade(double t) =>
        _mat(_mixRgb(trim, dark, t), gloss: .7, metal: .15, glow: .08);
    // Soft at both ends.
    double swell() => 1 - sin(pi * step / (steps - 1));
    return switch ((play, block)) {
      (_Play.force, 0) => inner ? body : tone,
      (_Play.force, 1 || 11) => metal,
      (_Play.force, 3 || 5 || 7 || 9) => inner ? body : accent,
      (_Play.force, 10) => edge && ultra ? pin! : body,
      (_Play.force, 12) =>
        inner || edge ? body : fade(.85 * ease(0, 13, step.toDouble())),
      (_Play.force, 13) => shift == null ? body : painted,
      (_Play.line, 0) => accentTip ? (inner ? body : accent) : painted,
      (_Play.line, 7) => painted,
      (_Play.line, 1 || 3 || 5) => metal,
      (_Play.line, 2 || 6) => edge || facet == 0 || facet == 6 ? accent : body,
      (_Play.line, 4) => edge && ultra ? pin! : body,
      (_Play.endure, 0 || 9) => painted,
      (_Play.endure, 1 || 3 || 5 || 7) => metal,
      (_Play.endure, 2 || 8) => inner ? body : fade(.8 * swell()),
      (_Play.endure, 4) => inner ? body : accent,
      (_Play.endure, 6) => edge && ultra ? pin! : body,
      _ => body,
    };
  }

  /// A Line without shifting paint carries its colour at the tip.
  bool get accentTip => shift == null;

  /// Fine lines inlaid along the front of a Line frame: from and to by
  /// angle, how far across (0 inside, 1 outside), half width in metres.
  late final List<(double, double, double, double, _Mat)> stripes =
      play != _Play.line
      ? const []
      : [
          (.44, 1.27, .60, .00080, line),
          (2.39, 2.80, .60, .00080, line),
          (.56, 1.27, .20, .00036, pin ?? line),
          (2.39, 2.66, .20, .00036, pin ?? line),
        ];

  /// Paint of a band of the shaft. The three marks halfway up lean on a
  /// Force, stand as one long mark on a Line and lie level on an Endure.
  _Mat band(int b) => switch (b) {
    _ when loan => shaft,
    1 || 3 => pin!,
    5 || 7 || 9 when play != _Play.line => accent,
    6 when play == _Play.line => accent,
    8 when play == _Play.line => pin!,
    _ => shaft,
  };
  double get lean => play == _Play.force ? .0022 : 0;
}
