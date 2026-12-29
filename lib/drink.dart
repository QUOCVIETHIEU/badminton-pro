part of 'main.dart';

// The energy drinks: six packs, each a form of its own with its own print.

abstract final class _DrinkSheet {
  static final body = _bit(.01, .01, .98, .60);
  static final top = _bit(.01, .63, .60, .13);
  static final foot = _bit(.01, .78, .60, .06);
  static final ring = _bit(.01, .86, .60, .04);
  static final extra = _bit(.01, .92, .60, .07);
  static final face = _bit(.64, .63, .35, .35);
}

/// A smooth outline through (radius, height) pairs, [fine] steps to each.
List<(double, double)> _flow(List<(double, double)> at, [int fine = 6]) {
  final knots = [for (final (r, z) in at) P(r, z)];
  final steps = fine * (at.length - 1);
  return [
    for (var k = 0; k <= steps; k++)
      () {
        final p = _through(knots, k / steps);
        return (max(.00002, p.x), p.y);
      }(),
  ];
}

/// Upright flutes round a cap: how far out its skin is at [u].
double _flutes(double u, int many, double deep) =>
    deep * pow(cos(u * pi * many).abs(), .5);

abstract final class _Pack {
  static void build(_Prop p, _Kind kind) => switch (kind) {
    _Kind.can => _can(p),
    _Kind.squeeze => _squeeze(p),
    _Kind.pouch => _pouch(p),
    _Kind.shot => _shot(p),
    _Kind.alloy => _alloy(p),
    _ => _twist(p),
  };

  /// A cap with flutes round it, from [low] to [high], [r] wide.
  static void _cap(
    _Prop p,
    double r,
    double low,
    double high, {
    int many = 36,
    double deep = .0014,
    double hole = .00002,
    Rect? on,
  }) {
    const soft = .004;
    final cut = [
      (hole, high), (r * .55, high), (r - soft * 1.6, high - .0004), //
      (r - soft * .5, high - soft * .35), (r, high - soft),
      (r, high - soft * 1.6), (r, (low + high) / 2), (r, low + soft),
      (r - .001, low + .0008), (r - .004, low),
    ];
    final long = <double>[0];
    for (var k = 1; k < cut.length; k++) {
      final (a, b) = (cut[k - 1], cut[k]);
      long.add(long.last + (Offset(a.$1, a.$2) - Offset(b.$1, b.$2)).distance);
    }
    p.sheet(
      many * 6,
      cut.length - 1,
      (u, v) {
        final k = (v * (cut.length - 1)).round();
        final (rr, z) = cut[k];
        final out = k >= 5 && k <= 7 ? _flutes(u, many, deep) - deep : 0.0;
        final (x, y) = _round(u, rr + out, rr + out);
        return _at(x, y, z);
      },
      on ?? _DrinkSheet.top,
      core: (_) => _at(0, 0, (low + high) / 2),
      round: true,
      uv: (u, v) => Offset(u, long[(v * (cut.length - 1)).round()] / long.last),
    );
  }

  /// A slim can: a rolled rim, a lid with its ring, a domed foot.
  static void _can(_Prop p) {
    const r = .064;
    p
      ..lathe(
        [
          (.0520, .1580), (.0525, .1570), (.0540, .1540), (.0575, .1470), //
          (.0610, .1390), (.0632, .1310), (r, .1230),
          for (var k = 1; k <= 24; k++) (r, .1230 - .2630 * k / 24),
          (.0633, -.1470), (.0610, -.1535), (.0575, -.1590), (.0540, -.1630),
        ],
        _DrinkSheet.body,
        cols: 108,
      )
      ..lathe(
        [
          (.0465, .1530), (.0480, .1560), (.0492, .1620), (.0505, .1655), //
          (.0525, .1668), (.0545, .1658), (.0550, .1635), (.0546, .1600),
          (.0520, .1580),
        ],
        _DrinkSheet.ring,
        cols: 96,
      )
      ..lathe(
        [
          (.0540, -.1630), (.0525, -.1660), (.0505, -.1672), (.0485, -.1655), //
          (.0440, -.1590), (.0300, -.1545), (.00002, -.1530),
        ],
        _DrinkSheet.foot,
        cols: 72,
      )
      // The lid, printed flat so its ring and mouth stay true.
      ..sheet(
        72,
        8,
        (u, v) {
          final (x, y) = _round(u, .0468 * v, .0468 * v);
          return _at(x, y, .1535 + .0008 * (1 - v));
        },
        _DrinkSheet.face,
        core: (_) => _at(0, 0, 0),
        round: true,
        uv: (u, v) {
          final a = (u - .5) * 2 * pi;
          return Offset(.5 + .5 * v * sin(a), .5 + .5 * v * cos(a));
        },
      );
    // The ring one pulls: a loop with a finger hole, held by a rivet.
    P loop(double u, double grow) {
      final (x, y) = _round(u, .0128 - grow, .0185 - grow, 2.6, 1);
      return _at(x, y - .013, .1590);
    }

    p
      ..sheet(
        48,
        10,
        (u, v) {
          final a = v * 2 * pi;
          return loop(u, .0028 - .0028 * cos(a)) + P(0, 0, .0016 * sin(a));
        },
        _DrinkSheet.ring,
        core: (_) => _at(0, -.013, .1590),
        round: true,
        lift: .006,
      )
      ..lathe(
        [(.00002, .1618), (.0050, .1614), (.0072, .1598), (.0076, .1560)],
        _DrinkSheet.ring,
        cols: 28,
        middle: _at(0, .0055, 0),
      );
    p.body.lifts.add((
      start: p.body.points.length - 29 * 4,
      end: p.body.points.length,
      by: .007,
    ));
  }

  /// A squeeze bottle: a waist to hold, a wide cap and a soft spout.
  static void _squeeze(_Prop p) {
    p
      ..lathe(
        [
          ..._flow(const [
            (.0480, .1180), (.0560, .1120), (.0640, .0960), (.0660, .0760), //
            (.0655, .0540), (.0590, .0330), (.0560, .0080), (.0565, -.0180),
            (.0610, -.0400), (.0660, -.0580), (.0668, -.0900), (.0668, -.1500),
          ], 7),
          (.0662, -.1610),
          (.0635, -.1690),
          (.0590, -.1730),
        ],
        _DrinkSheet.body,
        cols: 108,
      )
      ..lathe([
        (.0590, -.1730), (.0520, -.1745), (.0440, -.1700), (.00002, -.1660), //
      ], _DrinkSheet.foot);
    _cap(p, .0535, .1150, .1520, many: 44);
    p
      ..lathe(
        _flow(const [
          (.0170, .1840), (.0205, .1790), (.0215, .1700), (.0230, .1600), //
          (.0300, .1530), (.0340, .1515),
        ]),
        _DrinkSheet.extra,
        cols: 60,
      )
      // The spout is drawn up, ready to drink from.
      ..lathe(
        [
          (.00002, .2120), (.0050, .2120), (.0062, .2150), (.0105, .2165), //
          (.0150, .2150), (.0168, .2105), (.0160, .2060), (.0135, .2020),
          (.0128, .1940), (.0128, .1830),
        ],
        _DrinkSheet.ring,
        cols: 56,
      );
  }

  /// A soft pouch that stands on its own, with a spout.
  static void _pouch(_Prop p) {
    double wide(double v) => .098 - .006 * sin(pi * v) + .003 * v;
    // Flat where it is sealed on top, full below.
    double deep(double v) =>
        .0022 + .040 * _ease3(.02, .62, v) + .008 * _ease3(.55, 1, v);
    double high(double v) => .130 - .290 * v;
    Offset flat(double u, double v) {
      // The print runs evenly across the front, not round the bend.
      final s = sin((u - .5) * 2 * pi);
      final x = u < .25
          ? -.25 * s
          : u > .75
          ? 1 - .25 * s
          : .5 + .25 * s;
      return Offset(x, v);
    }

    p
      ..sheet(
        112,
        44,
        (u, v) {
          final (x, y) = _round(u, wide(v), deep(v));
          final side = (x / wide(v)).abs();
          // Soft: it dents a little toward the seams.
          final dent = .0022 * sin(v * 9 + side * 5) * side * sin(pi * v);
          // Its lower edge dips in the middle, as a folded foot does.
          final sag = .010 * (1 - side * side) * _ease3(.80, 1, v);
          return _at(x, y * (1 - dent * 14), high(v) - sag);
        },
        _DrinkSheet.body,
        core: (v) => _at(0, 0, high(v)),
        round: true,
        uv: flat,
      )
      ..sheet(
        112,
        8,
        (u, v) {
          final (x, y) = _round(u, wide(1) * (1 - v), deep(1) * (1 - v));
          final side = (x / wide(1)).abs();
          return _at(x, y, high(1) - .010 * (1 - side * side) + .012 * v);
        },
        _DrinkSheet.foot,
        core: (_) => _at(0, 0, 0),
        round: true,
      )
      // The spout stands in the top seam.
      ..lathe(
        [
          (.0125, .1620), (.0125, .1500), (.0185, .1490), (.0195, .1470), //
          (.0195, .1450), (.0180, .1435), (.0125, .1425), (.0125, .1240),
        ],
        _DrinkSheet.ring,
        cols: 48,
      );
    _cap(p, .0235, .1530, .1890, many: 22, deep: .0016);
  }

  /// A small, strong one: thick glass and a wide cap.
  static void _shot(_Prop p) {
    p
      ..lathe(
        [
          ..._flow(const [
            (.0350, .0720), (.0365, .0660), (.0450, .0570), (.0580, .0440), //
            (.0640, .0260), (.0650, .0060),
          ], 7),
          for (var k = 1; k <= 14; k++) (.0650, .0060 - .1060 * k / 14),
          (.0642, -.1080),
          (.0615, -.1150),
          (.0570, -.1190),
        ],
        _DrinkSheet.body,
        cols: 108,
      )
      ..lathe([
        (.0570, -.1190), (.0500, -.1200), (.0420, -.1160), (.00002, -.1130), //
      ], _DrinkSheet.foot)
      // The torn-off band under the cap.
      ..lathe([
        (.0360, .0800), (.0425, .0795), (.0430, .0785), (.0430, .0720), //
        (.0424, .0712), (.0350, .0705),
      ], _DrinkSheet.ring);
    _cap(p, .0435, .0820, .1300, many: 40, deep: .0016);
  }

  /// A bottle drawn from one piece of aluminium, long in the shoulder.
  static void _alloy(_Prop p) {
    p
      ..lathe(
        [
          ..._flow(const [
            (.0225, .1480), (.0232, .1360), (.0262, .1180), (.0340, .0920), //
            (.0450, .0640), (.0530, .0380), (.0560, .0120),
          ], 8),
          for (var k = 1; k <= 20; k++) (.0560, .0120 - .1870 * k / 20),
          (.0552, -.1830),
          (.0528, -.1900),
          (.0490, -.1940),
        ],
        _DrinkSheet.body,
        cols: 108,
      )
      ..lathe([
        (.0490, -.1940), (.0450, -.1950), (.0400, -.1900), (.00002, -.1860), //
      ], _DrinkSheet.foot)
      ..lathe([
        (.0215, .1590), (.0262, .1585), (.0272, .1570), (.0272, .1530), //
        (.0262, .1512), (.0225, .1505),
      ], _DrinkSheet.ring);
    _cap(p, .0272, .1600, .1960, many: 30, deep: .0012);
  }

  /// Eight faces that wind up the bottle, under a cap of metal.
  static const faces = 8, wind = .16;
  static void _twist(_Prop p) {
    const cut = [
      (.0310, .1220), (.0335, .1130), (.0430, .0990), (.0560, .0800), //
      (.0640, .0560), (.0655, .0200), (.0625, -.0350), (.0610, -.0800),
      (.0640, -.1300), (.0650, -.1580), (.0615, -.1700), (.0560, -.1740),
    ];
    final line = [for (final (r, z) in cut) P(r, z)];
    final long = <double>[0];
    const rows = 66;
    for (var k = 1; k <= rows; k++) {
      long.add(
        long.last +
            (_through(line, k / rows) - _through(line, (k - 1) / rows)).length,
      );
    }
    p
      ..sheet(
        faces * 20,
        rows,
        (u, v) {
          final q = _through(line, v);
          final way = long[(v * rows).round()] / long.last;
          // Flat faces, whose edges fade out at the neck and the foot.
          final a = ((u - wind * way) * faces) % 1 - .5;
          final edge = cos(pi / faces) / cos(a * 2 * pi / faces);
          final cutIn = _ease3(.02, .24, v) * (1 - _ease3(.92, 1, v));
          final r = q.x * (1 + (edge - .962) * 1.25 * cutIn);
          final (x, y) = _round(u, r, r);
          return _at(x, y, q.y);
        },
        _DrinkSheet.body,
        core: (v) => _at(0, 0, _through(line, v).y),
        round: true,
        uv: (u, v) => Offset(u, long[(v * rows).round()] / long.last),
      )
      ..lathe([
        (.0560, -.1740), (.0500, -.1750), (.0420, -.1700), (.00002, -.1670), //
      ], _DrinkSheet.foot)
      ..lathe([
        (.0300, .1330), (.0372, .1325), (.0384, .1305), (.0384, .1255), //
        (.0372, .1235), (.0310, .1220),
      ], _DrinkSheet.ring);
    _cap(p, .0385, .1345, .1800, many: 32, deep: .0016);
  }
}

/// The prints of the drinks.
extension _DrinkPrint on _PropPainter {
  /// [text] up the side, its feet to the right, [high] tall and no longer
  /// than [long], in the letters of the shirts.
  void _word(
    String text,
    Offset at,
    double high,
    double long,
    Color color, {
    bool upright = false,
  }) {
    const em = 100.0, capital = em * .66;
    final line = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Kanit',
          fontSize: em,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          letterSpacing: 1,
          color: foil ? Colors.black : color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final scale = min(high / capital, long / line.width);
    c
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(upright ? 0 : -pi / 2)
      ..scale(scale);
    line.paint(
      c,
      Offset(
        -line.width / 2,
        capital / 2 -
            line.computeDistanceToActualBaseline(TextBaseline.alphabetic),
      ),
    );
    c.restore();
    line.dispose();
  }

  /// Blades in a band of the part only.
  void _bladesIn(double from, double to, int count, Color color, double lean) {
    c
      ..save()
      ..clipRect(Rect.fromLTRB(-.02, from, w + .02, to));
    _blades(-.02, w + .05, count, color, lean: lean);
    c.restore();
  }

  /// The front, and the same again on the back.
  void _faces2(void Function(double x) draw) {
    for (final x in [w / 2, 0.0, w]) {
      draw(x);
    }
  }

  void _dew(int many, double low) {
    if (foil) return;
    for (var k = 0; k < many; k++) {
      final o = Offset(any(0, w), any(low, h)), r = any(.0004, .0016);
      c
        ..drawCircle(o, r, Paint()..color = const Color(0x2e001018))
        ..drawCircle(
          o - Offset(r * .25, r * .3),
          r * .62,
          Paint()..color = const Color(0x55ffffff),
        );
    }
  }

  void _drink() {
    switch (kind) {
      case _Kind.can:
        _canPrint();
      case _Kind.squeeze:
        _squeezePrint();
      case _Kind.pouch:
        _pouchPrint();
      case _Kind.shot:
        _shotPrint();
      case _Kind.alloy:
        _alloyPrint();
      default:
        _twistPrint();
    }
  }

  /// Metal of a whole part, less bright than [_forged].
  void _soft(Rect at, [List<Color>? metal]) {
    final m = metal ?? _metal;
    _on(at, .3, .05, () {
      _ground([m[2], Color.lerp(m[1], m[2], .35)!, m[1], m[3]], sheen: .30);
    });
  }

  void _bare(Rect at, List<Color> colors, {double sheen = .1}) =>
      _on(at, .3, .05, () => _ground(colors, sheen: sheen));

  static const _lid = [
    Color(0xffd5dfea),
    Color(0xff8493a6),
    Color(0xffb4c0ce),
    Color(0xff56657a), //
  ];
  static const _brass = [
    Color(0xffe8c069),
    Color(0xffa8751f),
    Color(0xffc48f35),
    Color(0xff6e430d), //
  ];

  void _canPrint() {
    _on(_DrinkSheet.body, .402, .315, () {
      // Dark on top, and the fruit's own colour rises through it in blades.
      _ground([tint(0x0c1f10), _base, tint(0x0a1a0c)], sheen: .16);
      for (final x in [-.5, .0, .5]) {
        final o = w * x;
        for (final (k, (at, wide, color)) in [
          (.052, .062, _trim),
          (.120, .016, tint(0x7fd01c)),
          (.141, .007, _trim),
          (.041, .005, tint(0xffffff)),
        ].indexed) {
          final path = poly([
            (o + at + .150, -.01), (o + at + .150 + wide, -.01), //
            (o + at + wide - .040, h + .01), (o + at - .040, h + .01),
          ]);
          k == 3
              ? gild(path)
              : fill(
                  path,
                  color,
                  shader: down(0, h, [
                    color,
                    Color.lerp(color, tint(0x4c9a12), k == 0 ? .55 : .2)!,
                  ]),
                );
        }
      }
      _faces2((x) {
        // Clear of the blades: a dark plate with the mark and the name.
        final plate = poly([
          (x - .024, .034), (x + .052, .034), (x + .028, .282), //
          (x - .048, .282),
        ]);
        fill(plate, tint(0x0b1a0d));
        thread(plate, .0013);
        _mark(Offset(x + .009, .062), .019);
        _word('CITRUS', Offset(x + .001, .180), .037, .180, _trim);
      });
      thread(_row(.004), .003);
      thread(_row(h - .010), .0018);
      _dew(420, .05);
    });
    _soft(_DrinkSheet.ring, _lid);
    _soft(_DrinkSheet.foot);
    _on(_DrinkSheet.face, .094, .094, () {
      _ground([const Color(0xffa3b0c0), const Color(0xff7f8da0)], sheen: .20);
      final middle = Offset(w / 2, h / 2);
      final lid = Path()
        ..addOval(Rect.fromCircle(center: middle, radius: .041));
      line(lid, .0012, const Color(0x55000814));
      // The mouth, scored in front, and the panel the ring lies in.
      final mouth = Path()
        ..addOval(
          Rect.fromCenter(
            center: middle + const Offset(0, .021),
            width: .034,
            height: .027,
          ),
        );
      fill(mouth, const Color(0x22000814));
      line(mouth, .0010, const Color(0x99122030));
    });
  }

  void _squeezePrint() {
    _on(_DrinkSheet.body, .412, .330, () {
      // Frosted, with the drink showing through: darker where it is deep.
      _ground([
        tint(0xc9fbea), tint(0x4fdcb4), tint(0x23b08d), tint(0x128468), //
      ], sheen: .13);
      // Where the drink ends, under the shoulder.
      fill(
        Path()..addRect(Rect.fromLTRB(-.02, -.02, w + .02, .034)),
        tint(0xe6fff7),
      );
      line(_row(.034), .0022, tint(0x9af5d8));
      // Grooves for the fingers, on the waist.
      for (var k = 0; k < 6; k++) {
        final y = .092 + .0135 * k;
        line(_row(y), .0042, tint(0x0c6a55, .55));
        line(_row(y + .0026), .0012, tint(0xb8ffe9, .65));
      }
      // A dark sleeve carries the name.
      fill(_band(.186, .112), tint(0x07302c));
      _bladesIn(.186, .298, 22, tint(0x0d4a42), .28);
      thread(_row(.186), .0020);
      thread(_row(.298), .0020);
      _faces2((x) {
        fill(
          poly([
            (x - .066, .190), (x + .078, .190), (x + .066, .294), //
            (x - .078, .294),
          ]),
          tint(0x07302c),
        );
        _mark(Offset(x, .213), .0165);
        _word('MINT', Offset(x - .001, .262), .036, .092, _trim, upright: true);
      });
    });
    _on(_DrinkSheet.top, .33, .08, () {
      _ground([tint(0x14504a), tint(0x07302c), tint(0x052320)], sheen: .10);
      thread(_row(h * .52), .0016);
    });
    _bare(_DrinkSheet.extra, [tint(0x0e433d), tint(0x07302c)]);
    _bare(_DrinkSheet.ring, [tint(0xdffff5), tint(0x6fe9c6)], sheen: .2);
    _bare(_DrinkSheet.foot, [tint(0x128468), tint(0x0b5a48)]);
  }

  void _pouchPrint() {
    _on(_DrinkSheet.body, .400, .290, () {
      // Foil that turns from violet to pink.
      _ground([tint(0x2b0a3a), tint(0x6a1466), tint(0xd92f7c)], sheen: .22);
      // Shards of fruit ice climb from the foot.
      for (var k = 0; k < 46; k++) {
        final low = pow(_dice.nextDouble(), .6).toDouble();
        final o = Offset(any(0, w), h * (.38 + .66 * low));
        final a = Offset.fromDirection(any(-2.2, -.9), any(.018, .050));
        final b = Offset.fromDirection(
          a.direction + any(.4, .9),
          any(.01, .03),
        );
        final path = Path()..addPolygon([o, o + a, o + a * .55 + b], true);
        fill(
          path,
          (k % 3 == 0 ? tint(0xffd0e6) : _trim).withValues(
            alpha: any(.16, .55),
          ),
        );
        if (k % 4 == 0) thread(path, .0007, shine: .8);
      }
      _faces2((x) {
        final plate = poly([
          (x - .030, .040), (x + .050, .040), (x + .030, .250), //
          (x - .050, .250),
        ]);
        fill(plate, tint(0x24072f));
        thread(plate, .0013);
        _mark(Offset(x + .008, .069), .0205);
        _word('BERRY', Offset(x - .001, .170), .042, .145, tint(0xffc2dd));
      });
      // The seals: pressed ribs on top and down both sides.
      fill(_band(-.01, .030), tint(0x1d0628));
      for (var k = 0; k < 5; k++) {
        thread(_row(.004 + .0050 * k), .0011, shine: .7);
      }
      for (final x in [w * .25, w * .75]) {
        fill(
          Path()..addRect(Rect.fromLTRB(x - .0065, -.01, x + .0065, h + .01)),
          tint(0x1d0628, .75),
        );
      }
    });
    _on(_DrinkSheet.top, .15, .06, () {
      _ground([tint(0xffa6cc), _trim, tint(0xc42a6a)], sheen: .10);
    });
    _bare(_DrinkSheet.ring, [tint(0xffe6f1), tint(0xe7a9c6)]);
    _bare(_DrinkSheet.foot, [tint(0x8a1a58), tint(0x4b0d3c)]);
  }

  void _shotPrint() {
    _on(_DrinkSheet.body, .408, .205, () {
      // Amber glass, lit from behind through what is in it.
      _ground([
        tint(0x5a2a08), tint(0xb8620f), tint(0x8a420a), tint(0x4a1f05), //
      ], sheen: .30);
      for (final x in [.16, .34, .66, .84]) {
        fill(
          Path()..addRect(Rect.fromLTRB(w * x - .010, -.01, w * x + .010, h)),
          tint(0xffc25a, .28),
          blur: .006,
        );
      }
      // The label, wrapped round, with roots cut into its edge.
      const from = .074, to = .180;
      fill(_band(from, to - from), _base);
      _bladesIn(from, to, 26, tint(0x3a2210), .30);
      thread(_row(from), .0022);
      thread(_row(to), .0022);
      line(_row(from + .0055), .0012, _trim);
      line(_row(to - .0055), .0012, _trim);
      _faces2((x) {
        fill(
          poly([
            (x - .076, from + .009), (x + .090, from + .009), //
            (x + .076, to - .009), (x - .090, to - .009),
          ]),
          _base,
        );
        _mark(Offset(x, from + .031), .0165);
        _word(
          'GINGER',
          Offset(x - .001, from + .074),
          .034,
          .106,
          _trim,
          upright: true,
        );
      });
    });
    _on(_DrinkSheet.top, .27, .09, () {
      _ground([tint(0x2c2420), tint(0x14100e), tint(0x0c0908)], sheen: .10);
      thread(_row(h * .47), .0018);
    });
    _bare(_DrinkSheet.ring, [tint(0x2c2420), tint(0x14100e)]);
    _bare(_DrinkSheet.foot, [tint(0x4a1f05), tint(0x2a1203)], sheen: .2);
  }

  void _alloyPrint() {
    _on(_DrinkSheet.body, .352, .350, () {
      // Bare brushed metal above, deep ice below, met in broken floes.
      _ground([
        tint(0xb9c8d8), tint(0x8ba0b6), tint(0xc3d2e0), tint(0x7f95ac), //
      ], sheen: .30);
      if (!foil) {
        for (var k = 0; k < 900; k++) {
          final y = any(0, h);
          line(
            poly([(any(-.05, w), y), (any(0, w + .05), y)], close: false),
            .0003,
            k.isEven ? const Color(0x16ffffff) : const Color(0x14102840),
          );
        }
      }
      for (var k = 0; k < 4; k++) {
        final top = .100 + .025 * k, edge = <Offset>[];
        const steps = 14;
        for (var s = 0; s <= steps; s++) {
          // The same at both ends, where the print meets itself.
          final j = s % steps;
          edge.add(
            Offset(
              w * s / steps,
              top + .020 * sin(j * 2.4 + k * 1.9) * (j.isEven ? 1 : -.7),
            ),
          );
        }
        _over(
          Path()..addPolygon([
            const Offset(0, .4), ...edge, Offset(w, .4), //
          ], true),
          Color.lerp(tint(0x4aa6e8), tint(0x071b3a), k / 3)!,
        );
        thread(
          Path()..addPolygon(edge, false),
          .0013,
          color: foil ? null : tint(0xd8f3ff),
        );
      }
      _faces2((x) {
        _mark(Offset(x, .222), .0170);
        _word(
          'POLAR',
          Offset(x - .001, .272),
          .034,
          .086,
          tint(0xe8f8ff),
          upright: true,
        );
      });
      line(_row(.300), .0030, _trim);
      line(_row(.307), .0012, _trim);
    });
    _on(_DrinkSheet.top, .17, .06, () {
      _ground([tint(0x2f74b8), tint(0x0f3a72), tint(0x071b3a)], sheen: .30);
    });
    _soft(_DrinkSheet.ring, _lid);
    _soft(_DrinkSheet.foot);
  }

  void _twistPrint() {
    _on(_DrinkSheet.body, .400, .325, () {
      _ground([tint(0x1d1518), _base, tint(0x2a0b06)], sheen: .20);
      double at(int k, double v) => w * (k / _Pack.faces + _Pack.wind * v);
      // Every other face glows from below, as coals do.
      for (var k = -3; k < _Pack.faces + 1; k++) {
        final face = poly([
          (at(k, 0), 0), (at(k + 1, 0), 0), (at(k + 1, 1), h), (at(k, 1), h), //
        ]);
        fill(
          face,
          white,
          shader: down(h * (k.isEven ? .30 : .58), h, [
            tint(0xff3c0c, 0),
            tint(0xff4a10, k.isEven ? .55 : .35),
            tint(0xffb03a, k.isEven ? .95 : .7),
          ]),
        );
      }
      for (var k = -3; k < _Pack.faces + 1; k++) {
        final edge = poly([
          (at(k, .05), h * .05),
          (at(k, .97), h * .97),
        ], close: false);
        line(edge, .0050, tint(0xff6a1f, .35), blur: .003);
        thread(edge, .0014);
      }
      _faces2((x) {
        // Down the face that looks ahead, leaning with it.
        final lean = w * _Pack.wind / h;
        double on(double y) => x + (y - h * .52) * lean;
        final plate = poly([
          (on(.080) - .025, .080), (on(.080) + .025, .080), //
          (on(.292) + .025, .292), (on(.292) - .025, .292),
        ]);
        _over(plate, tint(0x120b0d));
        thread(plate, .0013);
        _mark(Offset(on(.106), .106), .0180);
        c
          ..save()
          ..translate(on(.205), .205)
          ..rotate(-atan(lean));
        _word('EMBER', Offset.zero, .034, .142, _trim);
        c.restore();
      });
    });
    _soft(_DrinkSheet.top, _brass);
    _on(_DrinkSheet.ring, .3, .03, () {
      _ground([tint(0x241a1c), tint(0x120b0d)], sheen: .1);
    });
    _bare(_DrinkSheet.foot, [tint(0xa83208), tint(0x3a1004)]);
  }
}
