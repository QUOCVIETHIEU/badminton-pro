part of 'main.dart';

// Where the parts of each accessory lie on its print.
Rect _bit(double x, double y, double w, double h) => Rect.fromLTWH(x, y, w, h);

abstract final class _GripSheet {
  static final tape = _bit(.01, .01, .98, .156);
  static final face = _bit(.01, .18, .30, .30);
  static final cap = _bit(.33, .18, .20, .20);
  static final tail = _bit(.33, .40, .60, .25);
  static final rim = _bit(.55, .18, .40, .04);
  static final edge = _bit(.55, .24, .40, .02);
}

abstract final class _BandSheet {
  static final outer = _bit(.01, .01, .98, .27);
  static final lining = _bit(.01, .30, .98, .20);
}

abstract final class _HeadSheet {
  static final outer = _bit(.01, .01, .98, .17);
  static final lining = _bit(.01, .20, .98, .10);
}

abstract final class _TowelSheet {
  static final fold = _bit(.01, .01, .56, .94);
  static final roll = _bit(.59, .01, .40, .53);
  static final layers = _bit(.59, .56, .20, .20);
  static final spiral = _bit(.81, .56, .18, .18);
  static final strap = _bit(.59, .78, .08, .20);
  static final plate = _bit(.70, .78, .21, .19);
}

abstract final class _FlaskSheet {
  static final body = _bit(.01, .01, .72, .57);
  static final boot = _bit(.01, .60, .72, .14);
  static final neck = _bit(.01, .76, .30, .05);
  static final cap = _bit(.01, .83, .72, .14);
  static final loop = _bit(.76, .01, .10, .97);
}

abstract final class _SleeveSheet {
  static final outer = _bit(.01, .01, .78, .92);
  static final lining = _bit(.81, .01, .17, .90);
}

abstract final class _AnkleSheet {
  static final outer = _bit(.01, .01, .70, .80);
  static final lining = _bit(.73, .01, .26, .40);
  static final strap = _bit(.01, .83, .70, .07);
  static final cuff = _bit(.01, .91, .70, .08);
  static final plate = _bit(.73, .45, .25, .20);
}

abstract final class _KneeSheet {
  static final outer = _bit(.01, .01, .78, .65);
  static final lining = _bit(.81, .01, .18, .40);
  static final gel = _bit(.01, .68, .60, .06);
  static final stay = _bit(.01, .76, .60, .08);
  static final strap = _bit(.01, .86, .78, .10);
  static final plate = _bit(.81, .45, .18, .16);
}

abstract final class _BagSheet {
  static final body = _bit(.01, .01, .98, .34);
  static final zip = _bit(.01, .365, .98, .03);
  static final puller = _bit(.01, .41, .05, .12);
  static final plate = _bit(.08, .41, .47, .14);
  static final strap = _bit(.01, .57, .08, .40);
  static final anchor = _bit(.11, .57, .17, .16);
  static final satin = _bit(.31, .57, .24, .22);
  static final lining = _bit(.11, .82, .44, .10);
  static final binding = _bit(.11, .94, .44, .03);
  static final shoes = _bit(.57, .41, .42, .42);
}

/// The pair packed in the shoe bag: light ones, which show in any bag.
abstract final class _ShoeBagPair {
  static const base = 0xe6f5fb, trim = 0x6fd0ff, shape = 'Glide';
}

abstract final class _WatchSheet {
  static final strap = _bit(.01, .01, .12, .97);
  static final lining = _bit(.15, .01, .12, .97);
  static final glass = _bit(.30, .01, .50, .93);
  static final shell = _bit(.82, .01, .17, .30);
  static final crown = _bit(.82, .35, .17, .10);
}

abstract final class _RacketBagSheet {
  static final body = _bit(.01, .01, .72, .78);
  static final lid = _bit(.01, .80, .72, .06);
  static final zip = _bit(.01, .87, .72, .025);
  static final pocket = _bit(.75, .01, .24, .33);
  static final puller = _bit(.75, .54, .10, .04);
  static final shoulder = _bit(.87, .64, .12, .34);
  static final collar = _bit(.01, .91, .72, .075);
  static final cap = _bit(.75, .36, .15, .15);
  static final lining = _bit(.92, .36, .07, .15);
  static final patch = _bit(.87, .54, .055, .08);
  static final satin = _bit(.935, .54, .055, .08);
  static final pad = _bit(.75, .79, .11, .17);
  static final binding = _bit(.01, .91, .72, .016);
  static final grip = _bit(.75, .60, .05, .17);
  static final grip2 = _bit(.81, .60, .05, .17);
}

abstract final class _ChalkSheet {
  static final side = _bit(.01, .01, .98, .24);
  static final rim = _bit(.01, .27, .98, .02);
  static final powder = _bit(.01, .31, .32, .32);
  static final ball = _bit(.36, .31, .62, .32);
  static final face = _bit(.01, .66, .32, .32);
  static final edge = _bit(.36, .66, .62, .06);
  static final back = _bit(.36, .75, .22, .22);
  static final cord = _bit(.62, .75, .04, .23);
}

abstract final class _TourSheet {
  static final body = _bit(.01, .01, .98, .42);
  static final pocket = _bit(.01, .45, .60, .23);
  static final zip = _bit(.01, .70, .72, .025);
  static final puller = _bit(.75, .70, .10, .04);
  static final grip = _bit(.01, .75, .30, .20);
  static final tab = _bit(.35, .75, .10, .14);
  static final webbing = _bit(.88, .45, .08, .53);
}

/// Prints the materials of an accessory: its cloth, leather, gel or metal.
/// Asked for its [foil], it draws only what shines, as [_KitPainter] does.
class _PropPainter extends _KitPainter {
  _PropPainter(Finish finish, Canvas c, {required super.foil})
    : super(finish, c, null);

  late final _Kind kind = _Kind.of(finish.shape);

  /// The mark in its own colours: whatever is printed under it is dark.
  @override
  void _mark(
    Offset at,
    double size, {
    Color? color,
    Color? letter,
    bool shine = false,
  }) {
    for (final (n, facet) in _markFacets.indexed) {
      final path = Path()
        ..addPolygon([
          for (final (x, y) in facet.shape) at + Offset(x, -y) * size,
        ], true);
      final paint = n == 10 || n == 11 ? const Color(0xffd4ff49) : white;
      foil
          ? c.drawPath(path, Paint()..color = Colors.black)
          : fill(path, paint);
      line(path, size * .012, paint);
    }
  }

  /// The size of the part being drawn, in metres.
  double w = 1, h = 1;

  static const _gold = [
    Color(0xfffff1c2),
    Color(0xffd29d3a),
    Color(0xffffdf8c),
    Color(0xff8d5d18), //
  ];
  static const _copper = [
    Color(0xffffdcc6),
    Color(0xffc9764a),
    Color(0xffffbd97),
    Color(0xff7f3f22), //
  ];
  static const _rose = [
    Color(0xffffe9e0),
    Color(0xffcf8f7b),
    Color(0xffffcdbc),
    Color(0xff8b5143), //
  ];
  static const _steel = [
    Color(0xfff6faff),
    Color(0xff9aa9bb),
    Color(0xffdfe8f1),
    Color(0xff56657a), //
  ];

  @override
  List<Color> get _metal => switch (kind) {
    _Kind.flask => _copper,
    _Kind.shoeBag => _rose,
    _Kind.towel || _Kind.racketBag || _Kind.shot || _Kind.twist => _gold,
    _ => _steel,
  };

  Color get _base => tint(finish.base);
  Color get _trim => tint(finish.trim);

  void print(double side) {
    c
      ..scale(side)
      ..drawRect(
        const Rect.fromLTWH(0, 0, 1, 1),
        Paint()..color = foil ? Colors.black : _base,
      );
    switch (kind) {
      case _Kind.grip:
        _grip();
      case _Kind.wristband:
        _wristband();
      case _Kind.headband:
        _headband();
      case _Kind.towel:
        _towel();
      case _Kind.flask:
        _flask();
      case _Kind.sleeves:
        _sleeves();
      case _Kind.ankle:
        _ankle();
      case _Kind.knee:
        _knee();
      case _Kind.shoeBag:
        _shoeBag();
      case _Kind.smartBand:
        _smartBand();
      case _Kind.racketBag:
        _racketBag();
      case _Kind.tourBag:
        _tourBag();
      case _Kind.chalk:
        _chalk();
      default:
        _drink();
    }
  }

  /// Draws a part [wide] by [high] metres in its place on the sheet, with a
  /// little over the edge.
  void _on(Rect at, double wide, double high, void Function() draw) {
    w = wide;
    h = high;
    c
      ..save()
      ..clipRect(at.inflate(.0035))
      ..translate(at.left, at.top)
      ..scale(at.width / wide, at.height / high);
    draw();
    c.restore();
  }

  Path get _whole =>
      Path()..addRect(Rect.fromLTRB(-w * .1, -h * .1, w * 1.1, h * 1.1));

  /// Covers the part, with a [sheen] of its own.
  void _ground(List<Color> colors, {double sheen = 0, bool across = false}) {
    fill(
      _whole,
      colors.first,
      shader: colors.length == 1
          ? null
          : ui.Gradient.linear(
              Offset.zero,
              across ? Offset(w, 0) : Offset(0, h),
              colors,
              [for (var k = 0; k < colors.length; k++) k / (colors.length - 1)],
            ),
    );
    if (sheen > 0) _sheen(sheen);
  }

  void _sheen(double by) {
    if (!foil) return;
    c.drawPath(_whole, Paint()..color = Color.fromRGBO(210, 222, 240, by));
  }

  /// Polished metal over the whole part.
  void _forged([List<Color>? metal]) {
    final m = metal ?? _metal;
    if (foil) {
      c.drawPath(_whole, Paint()..color = m[2].withValues(alpha: .85));
    } else {
      _ground([m[1], m[2], m[1], m[3]]);
    }
  }

  Path _row(double y, [double from = -.1, double to = 1.1]) => Path()
    ..moveTo(w * from, y)
    ..lineTo(w * to, y);

  Path _band(double y, double high) =>
      Path()..addRect(Rect.fromLTRB(-w * .1, y, w * 1.1, y + high));

  /// Rows of small stitches, each a V, as a knitting machine makes them.
  void _knit(double step, Color color, {double width = .18}) {
    if (foil) return;
    final pen = _pen(step * width, color, 0);
    for (var y = -step; y < h + step; y += step) {
      final path = Path();
      for (var x = -step; x < w + step; x += step) {
        path
          ..moveTo(x, y)
          ..lineTo(x + step / 2, y + step * .55)
          ..lineTo(x + step, y);
      }
      c.drawPath(path, pen);
    }
  }

  /// The loops of a terry cloth: short strokes that never line up.
  void _terry(double step, Color light, Color dark) {
    if (foil) return;
    for (final (color, off) in [(dark, .0), (light, .5)]) {
      final path = Path();
      for (var y = -step; y < h + step; y += step) {
        for (var x = -step; x < w + step; x += step) {
          final a = x + step * (off + any(-.3, .3));
          final b = y + step * (off + any(-.3, .3));
          path
            ..moveTo(a, b)
            ..lineTo(a + step * any(-.25, .25), b + step * .62);
        }
      }
      c.drawPath(path, _pen(step * .34, color, 0));
    }
  }

  /// Twill of carbon: small slanted blocks that catch the light in turn.
  void _carbon(double cell, Color light, Color dark, {double shine = 0}) {
    final a = Path(), b = Path();
    for (var j = -1; j * cell < h + cell; j++) {
      for (var i = -1; i * cell < w + cell; i++) {
        final k = (i + j) % 4;
        final to = k < 2 ? a : b;
        to.addRect(Rect.fromLTWH(i * cell, j * cell, cell * .94, cell * .94));
      }
    }
    if (foil) {
      if (shine > 0) {
        c.drawPath(a, Paint()..color = Color.fromRGBO(200, 220, 240, shine));
      }
      return;
    }
    c
      ..drawPath(a, Paint()..color = light)
      ..drawPath(b, Paint()..color = dark);
  }

  /// A seam: a groove with stitches along it.
  void _seam(
    Path path,
    Color thread, {
    double wide = .0011,
    double gap = .004,
  }) {
    if (foil) return;
    c.drawPath(path, _pen(wide * 2.6, const Color(0x55000000), 0));
    final dash = Path();
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += gap) {
        dash.addPath(m.extractPath(d, d + gap * .62), Offset.zero);
      }
    }
    c.drawPath(dash, _pen(wide, thread, 0));
  }

  /// Lays [color] over what is there, its shine too.
  void _over(Path path, Color color) =>
      c.drawPath(path, Paint()..color = foil ? Colors.black : color);

  /// Slanted blades from [from] to [to], thinning out as they go.
  void _blades(
    double from,
    double to,
    int count,
    Color color, {
    double lean = .5,
    bool metal = false,
  }) {
    final step = (to - from) / count;
    for (var k = 0; k < count; k++) {
      final x = from + step * k, wide = step * .72 * (1 - .82 * k / count);
      final path = poly([
        (x + h * lean, -.001), (x + h * lean + wide, -.001), //
        (x + wide, h + .001), (x, h + .001),
      ]);
      metal ? gild(path) : fill(path, color);
    }
  }

  void _teeth(Color teeth, Color tape) {
    _ground([tape]);
    fill(_band(h * .30, h * .40), const Color(0xff05070b));
    const step = .0052;
    for (var x = 0.0; x < w; x += step) {
      final tooth = Path()
        ..addRect(Rect.fromLTWH(x, h * .34, step * .55, h * .32));
      foil
          ? c.drawPath(tooth, Paint()..color = _metal[2].withValues(alpha: .7))
          : fill(tooth, teeth);
    }
  }

  // ── Overgrip ──────────────────────────────────────────────────────────
  void _grip() {
    void tape() {
      _ground([_base], sheen: .07);
      final deep = tint(0xcfded8), step = .0062;
      if (!foil) {
        // Small holes in a slanted grid let it breathe.
        for (var j = 0; j * step < h; j++) {
          for (var i = 0; i * step < w; i++) {
            final o = Offset((i + (j.isOdd ? .5 : 0)) * step, (j + .5) * step);
            c
              ..drawCircle(o, .00085, Paint()..color = tint(0x9fb8af))
              ..drawCircle(
                o + const Offset(.0003, .0004),
                .00055,
                Paint()..color = deep,
              );
          }
        }
      }
      for (final y in [0.0, h - .017]) {
        fill(_band(y, .017), _trim);
      }
      for (final y in [.0205, h - .0205]) {
        line(_row(y), .0016, _trim);
      }
    }

    _on(_GripSheet.tape, .94, .15, () {
      tape();
      for (var k = 0; k < 6; k++) {
        final x = w * (k + .5) / 6;
        fill(
          poly([
            (x - .040, .026), (x + .050, .026), (x + .040, h - .026), //
            (x - .050, h - .026),
          ]),
          tint(0x0c3b30),
        );
        _mark(Offset(x, h / 2), .030);
      }
    });
    _on(_GripSheet.tail, .36, .15, () {
      tape();
      // The strip that closes the wrap.
      fill(
        poly([(.262, -.01), (.40, -.01), (.40, .16), (.236, .16)]),
        tint(0x0c3b30),
      );
      line(poly([(.258, -.01), (.232, .16)], close: false), .0026, _trim);
      _mark(Offset(.314, h / 2), .034);
    });
    _on(_GripSheet.face, .284, .284, () {
      _ground([tint(0xe4efeb)], sheen: .05);
      // Each turn of the tape shows as a ring, with its film between.
      if (foil) return;
      final middle = Offset(w / 2, h / 2);
      for (var r = .058; r < .143; r += .0036) {
        c
          ..drawCircle(middle, r, _pen(.0011, tint(0x62b79d), 0))
          ..drawCircle(middle, r + .0014, _pen(.0008, white, 0));
      }
    });
    _on(_GripSheet.rim, .3, .02, () => _forged());
    _on(_GripSheet.cap, .09, .09, () {
      _ground([tint(0x0f4437), tint(0x07231c)], sheen: .10);
      line(
        Path()..addOval(
          Rect.fromCircle(center: Offset(w / 2, h / 2), radius: .0405),
        ),
        .0014,
        _trim,
      );
      _mark(Offset(w / 2, h / 2), .029);
    });
    _on(_GripSheet.edge, .3, .01, () => _ground([tint(0xbfd9d0)]));
  }

  // ── Wristbands ────────────────────────────────────────────────────────
  void _wristband() {
    _on(_BandSheet.outer, .63, .17, () {
      _ground([tint(0x16307c), _base, tint(0x0a1440)]);
      _terry(.0034, tint(0x3c5cc4, .55), tint(0x030824, .6));
      // A flat woven belt round the middle.
      final belt = _band(.052, .066);
      fill(belt, tint(0x081236));
      c
        ..save()
        ..clipPath(belt);
      for (final (at, flip) in [(.0, false), (w / 2, true)]) {
        for (var k = 0; k < 9; k++) {
          final x = at + (flip ? w / 2 - .02 - k * .022 : .02 + k * .022);
          final wide = .017 * (1 - k * .095), way = flip ? -1 : 1;
          fill(
            poly([
              (x + .02 * way, .05), (x + (.02 + wide) * way, .05), //
              (x + wide * way, .12), (x, .12),
            ]),
            Color.lerp(_trim, tint(0x1546d8), k / 9)!,
          );
        }
      }
      c.restore();
      _threads(.052, .118);
      for (final y in [.0515, .1185]) {
        thread(_row(y), .0022, color: foil ? null : tint(0xbfe4ff));
      }
      for (final y in [.0145, h - .0145]) {
        line(_row(y), .0040, tint(0x030824, .55));
      }
      _mark(Offset(w / 2, .085), .026);
    });
    _on(_BandSheet.lining, .5, .17, () {
      _ground([tint(0x13255f)]);
      _terry(.0040, tint(0x2c479c, .5), tint(0x030824, .5));
    });
  }

  /// Fine weave between two heights.
  void _threads(double from, double to) {
    if (foil) return;
    for (var y = from; y < to; y += .0016) {
      c.drawPath(_row(y), _pen(.0005, const Color(0x2a000010), 0));
    }
  }

  // ── Headband ──────────────────────────────────────────────────────────
  void _headband() {
    _on(_HeadSheet.outer, 1.04, .088, () {
      _ground([tint(0x23262f), _base, tint(0x101218)], sheen: .05);
      _knit(.0034, tint(0x3a3e4a, .8));
      // Blades sweep back from the mark on both sides.
      for (final way in [1.0, -1.0]) {
        c
          ..save()
          ..translate(w / 2, 0)
          ..scale(way, 1);
        for (var k = 0; k < 10; k++) {
          final x = .060 + k * .030, wide = .021 * (1 - k * .085);
          final path = poly([
            (x + .026, -.001), (x + .026 + wide, -.001), //
            (x + wide, h + .001), (x, h + .001),
          ]);
          fill(path, Color.lerp(_trim, tint(0x5a0a1c), k / 10)!);
          if (foil && k < 5) {
            c.drawPath(path, Paint()..color = _trim.withValues(alpha: .20));
          }
        }
        c.restore();
      }
      for (final y in [.0045, h - .0045]) {
        fill(_band(y - .0045, .009), tint(0x0b0c11));
        line(_row(y + (y < .04 ? .0046 : -.0046)), .0011, _trim);
      }
      _mark(Offset(w / 2, h / 2), .029);
    });
    _on(_HeadSheet.lining, .95, .088, () {
      _ground([tint(0x2a2d37)]);
      _terry(.0044, tint(0x4a4f5e, .6), tint(0x0a0b10, .5));
      // A line of soft silicone keeps it from sliding.
      final wave = Path()..moveTo(-.01, h / 2);
      for (var x = -.01; x < w + .01; x += .004) {
        wave.lineTo(x, h / 2 + .014 * sin(x * 130));
      }
      line(wave, .0032, _trim);
    });
  }

  // ── Towel ─────────────────────────────────────────────────────────────
  void _towel() {
    final navyCloth = tint(finish.trim);
    void border(double y, double way) {
      // A woven border: navy, with a chain of gold diamonds in it.
      final a = min(y, y + way * .056);
      fill(_band(a, .056), navyCloth);
      _threads(a, a + .056);
      for (var x = -.01; x < w + .02; x += .026) {
        final m = Offset(x, y + way * .028);
        final cut = poly([
          (m.dx - .0105, m.dy), (m.dx, m.dy - .0125), //
          (m.dx + .0105, m.dy), (m.dx, m.dy + .0125),
        ]);
        thread(cut, .0014);
        gild(
          poly([
            (m.dx - .0040, m.dy), (m.dx, m.dy - .0048), //
            (m.dx + .0040, m.dy), (m.dx, m.dy + .0048),
          ]),
        );
      }
      for (final k in [.005, .051]) {
        thread(_row(y + way * k), .0016);
      }
      thread(_row(y + way * .064), .0009);
    }

    void pile() => _terry(.0044, const Color(0xb8ffffff), tint(0xb9ab8c, .55));

    _on(_TowelSheet.fold, .43, .70, () {
      _ground([_base]);
      pile();
      // Two folds show along the front edge.
      for (final y in [.500, .527]) {
        line(_row(y), .0034, tint(0x5d5138, .6), blur: .0012);
        line(_row(y + .003), .0012, const Color(0x90ffffff));
      }
      border(.415, 1);
    });
    _on(_TowelSheet.layers, .30, .084, () {
      _ground([tint(0xe6dcc6)]);
      pile();
      for (var k = 1; k < 6; k++) {
        line(_row(h * k / 6), .0022, tint(0x5d5138, .7));
        line(_row(h * k / 6 + .0022), .0010, const Color(0x90ffffff));
      }
    });
    _on(_TowelSheet.roll, .30, .41, () {
      _ground([navyCloth]);
      _terry(.0044, tint(0x35508c, .6), tint(0x040a1c, .6));
      // The free edge has a woven border too.
      fill(_band(.252, .030), _base);
      for (final y in [.2555, .2785]) {
        thread(_row(y), .0018);
      }
      line(_row(.2500), .0030, tint(0x02060f, .8), blur: .0010);
    });
    _on(_TowelSheet.spiral, .13, .13, () {
      _ground([navyCloth]);
      if (foil) return;
      final middle = Offset(w / 2, h / 2), path = Path();
      for (var a = 0.0; a < 2 * pi * 4.6; a += .12) {
        final r = .062 * a / (2 * pi * 4.6);
        final o = middle + Offset(sin(a), cos(a)) * r;
        a == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      c
        ..drawPath(path, _pen(.0056, tint(0x35508c), 0))
        ..drawPath(path, _pen(.0020, tint(0x040a1c), 0));
    });
    _on(_TowelSheet.strap, .06, .47, () {
      _ground([tint(0x7a4a24), tint(0x5a3216)], sheen: .10);
      for (final x in [.006, w - .006]) {
        _seam(
          poly([(x, -.01), (x, h + .01)], close: false),
          tint(0xf0d9a8),
          gap: .0065,
        );
      }
    });
    _on(_TowelSheet.plate, .072, .066, () {
      _forged();
      line(
        Path()..addRRect(
          RRect.fromLTRBR(
            .006,
            .006,
            w - .006,
            h - .006,
            const Radius.circular(.004),
          ),
        ),
        .0010,
        _metal[3],
      );
      _etch(Offset(w / 2, h / 2), .021);
    });
  }

  /// The mark cut dark into metal.
  void _etch(Offset at, double size, [int color = 0x1b130a]) {
    final ink = tint(color);
    for (final facet in _markFacets) {
      final path = Path()
        ..addPolygon([
          for (final (x, y) in facet.shape) at + Offset(x, -y) * size,
        ], true);
      c.drawPath(path, Paint()..color = foil ? Colors.black : ink);
    }
  }

  // ── Flask ─────────────────────────────────────────────────────────────
  void _flask() {
    _on(_FlaskSheet.body, .39, .31, () {
      // Powder coat, deep blue that sinks into black.
      _ground([tint(0x27407c), _base, tint(0x0a1022)], sheen: .10);
      if (!foil) {
        for (var k = 0; k < 5200; k++) {
          c.drawCircle(
            Offset(any(0, w), any(0, h)),
            any(.0002, .0005),
            Paint()
              ..color = k.isEven
                  ? const Color(0x1effffff)
                  : const Color(0x30000000),
          );
        }
      }
      // Ridges of a mountain lake, one behind the other, edged in copper.
      for (var k = 0; k < 4; k++) {
        final y = h * (.62 + .105 * k), path = Path()..moveTo(-.02, h + .02);
        final edge = Path();
        for (var x = -.02; x <= w + .021; x += .0025) {
          final t = x / w * 2 * pi;
          final up =
              .020 * sin(t * 2 + k * 1.7) +
              .011 * sin(t * 5 + k * 2.6) +
              .005 * sin(t * 11 + k);
          final at = y - up;
          path.lineTo(x, at);
          x < -.019 ? edge.moveTo(x, at) : edge.lineTo(x, at);
        }
        path
          ..lineTo(w + .02, h + .02)
          ..close();
        fill(path, Color.lerp(tint(0x5a4a6a), tint(0x0a0f20), k / 3)!);
        thread(edge, .0017 - k * .0002);
      }
      _mark(Offset(w / 2, .098), .036);
    });
    _on(_FlaskSheet.boot, .41, .12, () {
      _ground([tint(0x141a2b), tint(0x0b0f1a)]);
      for (var x = 0.0; x < w; x += .0068) {
        line(
          poly([(x, .010), (x + .004, .056)], close: false),
          .0016,
          tint(0x2b3550),
        );
      }
      thread(_row(.0045), .0022);
    });
    _on(_FlaskSheet.neck, .3, .02, () => _forged());
    _on(_FlaskSheet.cap, .276, .09, () {
      _ground([tint(0x2a3348), tint(0x111727), tint(0x111727)], sheen: .12);
      thread(_row(.046), .0024);
    });
    _on(_FlaskSheet.loop, .06, .28, () {
      _ground([tint(0x1a2236)], sheen: .05);
      _knit(.0040, tint(0x39466a, .9));
      for (final x in [.012, w * .5 + .012, w * .5 - .012, w - .012]) {
        thread(poly([(x, -.01), (x, h + .01)], close: false), .0016);
      }
    });
  }

  // ── Arm sleeves ───────────────────────────────────────────────────────
  void _sleeves() {
    _on(_SleeveSheet.outer, .38, .45, () {
      _ground([tint(0x3a3f4e), _base, tint(0x1b1e28)], sheen: .07);
      _knit(.0036, tint(0x565d70, .65));
      // Bands of firmer knit follow the muscles, elbow to wrist.
      for (final (from, bend, wide) in [
        (.05, .11, .020), (.19, -.11, .020), (.33, .11, .020), //
      ]) {
        for (final (off, color, by) in [
          (.0, tint(0x5a2bd0), 1.0),
          (.016, _trim, .42),
          (.027, tint(0xd9c2ff), .16),
        ]) {
          final path = Path()..moveTo(from + off, -.01);
          for (var y = 0.0; y <= h + .011; y += .01) {
            final x = from + off + bend * sin(y / h * pi * 1.15) * .85;
            path.lineTo(x, y);
          }
          line(path, wide * by, color);
          if (foil && by < .5) {
            c.drawPath(
              path,
              _pen(wide * by * .5, _trim.withValues(alpha: .55), 0),
            );
          }
        }
      }
      // Mesh behind the elbow.
      if (!foil) {
        for (var j = 0; j < 14; j++) {
          for (var i = 0; i < 9; i++) {
            final o = Offset(
              w / 2 - .034 + i * .0085 + (j.isOdd ? .004 : 0),
              .150 + j * .0075,
            );
            c.drawCircle(o, .0019, Paint()..color = const Color(0xcc090a10));
          }
        }
      }
      // Hems: silicone dots inside a glossy band.
      for (final (y, high) in [(.0, .034), (h - .022, .022)]) {
        fill(_band(y, high), tint(0x15171f));
        thread(_row(y == 0 ? high : y), .0016, color: foil ? null : _trim);
      }
      _mark(Offset(w / 2, .082), .027);
    });
    _on(_SleeveSheet.lining, .33, .45, () {
      _ground([tint(0x242835)]);
      _knit(.0050, tint(0x3f465a, .7));
    });
  }

  // ── Ankle brace ───────────────────────────────────────────────────────
  void _ankle() {
    final warm = _trim;
    _on(_AnkleSheet.outer, .34, .42, () {
      _ground([tint(0x343a48), _base, tint(0x232734)], sheen: .04);
      _knit(.0040, tint(0x555d70, .7));
      // Air mesh over the instep.
      final instep = Path()
        ..addOval(
          Rect.fromCenter(center: Offset(w / 2, .25), width: .12, height: .26),
        );
      fill(instep, tint(0x14171f));
      if (!foil) {
        c
          ..save()
          ..clipPath(instep);
        for (var j = 0; j < 40; j++) {
          for (var i = 0; i < 20; i++) {
            c.drawCircle(
              Offset(
                w / 2 - .066 + (i + (j.isOdd ? .5 : 0)) * .007,
                .11 + j * .0068,
              ),
              .0021,
              Paint()..color = tint(0x3d4457),
            );
          }
        }
        c.restore();
      }
      line(instep, .0024, warm);
      for (final y in [.006, h - .008]) {
        fill(_band(y - .008, .015), tint(0x12141b));
      }
      line(_row(h - .0165), .0018, warm);
    });
    _on(_AnkleSheet.lining, .3, .4, () {
      _ground([tint(0x1c1f29)]);
      _knit(.0060, tint(0x363c4c, .8));
    });
    _on(_AnkleSheet.strap, .35, .044, () {
      _ground([tint(0x2b303d), tint(0x171a23)], sheen: .10);
      _threads(0, h);
      fill(_band(h * .36, h * .28), warm);
      for (final y in [h * .1, h * .9]) {
        _seam(_row(y), warm, wide: .0008, gap: .004);
      }
    });
    _on(_AnkleSheet.cuff, .38, .046, () {
      _ground([warm, tint(0xd9480a)], sheen: .14);
      _threads(0, h);
      for (final y in [h * .12, h * .88]) {
        _seam(_row(y), tint(0x2a1206), wide: .0008, gap: .004);
      }
    });
    _on(_AnkleSheet.plate, .053, .038, () {
      _ground([tint(0x2a2f3c), tint(0x0e1017)], sheen: .22);
      thread(
        Path()..addRRect(
          RRect.fromLTRBR(
            .0032,
            .0032,
            w - .0032,
            h - .0032,
            const Radius.circular(.004),
          ),
        ),
        .0011,
      );
      _mark(Offset(w / 2, h / 2), .0125);
    });
  }

  // ── Knee brace ────────────────────────────────────────────────────────
  void _knee() {
    final glow = _trim;
    _on(_KneeSheet.outer, .52, .43, () {
      _ground([tint(0x242935), _base, tint(0x1a1e28)], sheen: .05);
      _knit(.0042, tint(0x434b5d, .75));
      // Firmer zones run round the kneecap and up the thigh.
      for (final way in [1.0, -1.0]) {
        c
          ..save()
          ..translate(w / 2, 0)
          ..scale(way, 1);
        for (var k = 0; k < 6; k++) {
          final path = Path()
            ..moveTo(.030 + k * .013, -.01)
            ..cubicTo(
              .040 + k * .012,
              .08,
              .098 + k * .010,
              .12,
              .098 + k * .010,
              .20,
            )
            ..cubicTo(
              .098 + k * .010,
              .28,
              .040 + k * .012,
              .33,
              .028 + k * .013,
              .44,
            );
          line(
            path,
            .0050 - k * .0006,
            Color.lerp(glow, tint(0x123a5a), k / 5)!,
          );
          if (foil && k < 3) {
            c.drawPath(path, _pen(.0022, glow.withValues(alpha: .5), 0));
          }
        }
        c.restore();
      }
      // A soft window over the kneecap itself.
      final cap = Path()
        ..addOval(
          Rect.fromCenter(
            center: Offset(w / 2, h * .465),
            width: .098,
            height: .115,
          ),
        );
      fill(cap, tint(0x0f1219));
      c
        ..save()
        ..clipPath(cap);
      if (!foil) {
        for (var j = 0; j < 18; j++) {
          for (var i = 0; i < 16; i++) {
            c.drawCircle(
              Offset(
                w / 2 - .054 + (i + (j.isOdd ? .5 : 0)) * .0072,
                h * .465 - .060 + j * .0070,
              ),
              .0021,
              Paint()..color = tint(0x343c4e),
            );
          }
        }
      }
      c.restore();
      _mark(Offset(w / 2, h * .465), .027);
      for (final (y, high) in [(.0, .014), (h - .014, .014)]) {
        fill(_band(y, high), tint(0x0c0e14));
        line(_row(y == 0 ? high : y), .0018, glow);
      }
    });
    _on(_KneeSheet.lining, .4, .43, () {
      _ground([tint(0x1a1d27)]);
      _knit(.0060, tint(0x333a4a, .8));
    });
    _on(_KneeSheet.gel, .42, .03, () {
      // Clear gel: bright where it is thin, deep in the middle.
      _ground([
        tint(0xa8f4ff), glow, tint(0x0a8fb4), glow, tint(0xa8f4ff), //
      ], sheen: .45);
      for (var x = .004; x < w; x += .0105) {
        fill(
          poly([
            (x, h * .32),
            (x + .004, h * .32),
            (x + .0056, h * .68),
            (x + .0016, h * .68),
          ]),
          tint(0xd9fbff, .7),
        );
      }
    });
    _on(_KneeSheet.stay, .30, .032, () {
      _carbon(.0040, tint(0x39414f), tint(0x1c212b), shine: .10);
      thread(
        Path()..addRRect(
          RRect.fromLTRBR(
            .004,
            .004,
            w - .004,
            h - .004,
            const Radius.circular(.012),
          ),
        ),
        .0013,
      );
      for (final x in [.020, w - .020]) {
        final dot = Path()
          ..addOval(Rect.fromCircle(center: Offset(x, h / 2), radius: .0048));
        gild(dot);
        line(
          poly([(x - .003, h / 2), (x + .003, h / 2)], close: false),
          .0012,
          const Color(0xff2a303b),
        );
      }
    });
    _on(_KneeSheet.strap, .55, .050, () {
      _ground([tint(0x2a2f3b), tint(0x151821)], sheen: .10);
      _threads(0, h);
      _blades(.03, .21, 7, glow, lean: .35);
      _blades(.34, .50, 6, glow, lean: .35);
      for (final y in [h * .10, h * .90]) {
        _seam(_row(y), glow, wide: .0009, gap: .0045);
      }
    });
    _on(_KneeSheet.plate, .055, .043, () {
      _ground([tint(0x2b3240), tint(0x0d1017)], sheen: .22);
      thread(
        Path()..addRRect(
          RRect.fromLTRBR(
            .0034,
            .0034,
            w - .0034,
            h - .0034,
            const Radius.circular(.004),
          ),
        ),
        .0011,
      );
      for (var k = 0; k < 3; k++) {
        final x = w * .30 + k * .0085;
        fill(
          poly([
            (x + .006, .013),
            (x + .0105, .013),
            (x + .0045, h - .013),
            (x, h - .013),
          ]),
          Color.lerp(glow, white, k * .25)!,
        );
      }
    });
  }

  // ── Shoe bag ──────────────────────────────────────────────────────────
  /// The fine grain of leather.
  void _leather(Color dark, Color light, int many) {
    if (foil) return;
    for (var k = 0; k < many; k++) {
      final o = Offset(any(0, w), any(0, h)), r = any(.0009, .0020);
      c
        ..drawCircle(o, r, _pen(.00045, dark, 0))
        ..drawCircle(
          o - Offset(r * .3, r * .3),
          r * .3,
          Paint()..color = light,
        );
    }
  }

  void _shoeBag() {
    _on(_BagSheet.body, 1.15, .337, () {
      _ground([
        tint(0x223a72),
        tint(0x1c3064),
        _base,
        tint(0x0c1730),
      ], sheen: .08);
      _leather(tint(0x060d20, .55), tint(0x5a78bd, .35), 15000);
      // Quilted panels at both sides of the plate.
      for (final from in [.31, .655]) {
        final panel = Rect.fromLTRB(from, .112, from + .185, .256);
        c
          ..save()
          ..clipRRect(
            RRect.fromRectAndRadius(panel, const Radius.circular(.012)),
          );
        for (var k = -8; k < 16; k++) {
          for (final way in [1.0, -1.0]) {
            final x = panel.left + k * .024;
            _seam(
              poly([
                (x, way > 0 ? panel.top : panel.bottom), //
                (x + .144, way > 0 ? panel.bottom : panel.top),
              ], close: false),
              _metal[foil ? 2 : 1],
              wide: .0007,
              gap: .0036,
            );
          }
        }
        c.restore();
      }
      // Vents at the ends let the shoes breathe.
      for (final at in [w * .25, w * .75]) {
        for (var j = 0; j < 4; j++) {
          for (var i = 0; i < 5; i++) {
            final o = Offset(at - .036 + i * .018, .150 + j * .020);
            gild(Path()..addOval(Rect.fromCircle(center: o, radius: .0050)));
            c.drawCircle(o, .0031, Paint()..color = const Color(0xff04070f));
          }
        }
      }
      // The base is a darker boot with a metal thread over it.
      fill(_band(.268, .09), tint(0x0a1226));
      thread(_row(.2675), .0017);
      _seam(_row(.2745), _metal[1], wide: .0008);
      _seam(_row(.1075), _metal[1], wide: .0008);
    });
    _on(_BagSheet.zip, 1.15, .014, () => _teeth(_metal[2], tint(0x0d1833)));
    _on(_BagSheet.puller, .025, .04, () {
      _forged();
      fill(
        Path()..addRRect(
          RRect.fromLTRBR(.007, .012, .018, .032, const Radius.circular(.004)),
        ),
        tint(0x1a2d5c),
      );
    });
    _on(_BagSheet.plate, .196, .0575, () {
      _forged();
      final edge = RRect.fromLTRBR(
        .0045,
        .0045,
        w - .0045,
        h - .0045,
        const Radius.circular(.006),
      );
      line(Path()..addRRect(edge), .0011, _metal[3]);
      final dark = Path()..addRRect(edge.deflate(.0032));
      if (foil) {
        c.drawPath(dark, Paint()..color = Colors.black);
      }
      fill(dark, white, shader: down(0, h, [tint(0x1f3466), tint(0x0a1226)]));
      _mark(Offset(w / 2, h / 2), .0195);
      for (final x in [.020, w - .020]) {
        gild(
          Path()
            ..addOval(Rect.fromCircle(center: Offset(x, h / 2), radius: .0036)),
        );
      }
      for (final way in [1, -1]) {
        for (var k = 0; k < 3; k++) {
          final x = w / 2 + way * (.032 + k * .009);
          thread(
            poly([(x + .004, h * .36), (x - .004, h * .64)], close: false),
            .0016 - k * .0003,
          );
        }
      }
    });
    _on(_BagSheet.strap, .07, .42, () {
      _ground([tint(0x1c3064)], sheen: .08);
      _leather(tint(0x060d20, .5), tint(0x5a78bd, .3), 1800);
      for (final x in [
        w * .25 - .010,
        w * .25 + .010,
        w * .75 - .010,
        w * .75 + .010,
      ]) {
        _seam(poly([(x, -.01), (x, h + .01)], close: false), _metal[1]);
      }
    });
    // Quilted satin, soft on the shoes.
    _on(_BagSheet.satin, .56, .38, () {
      _ground([tint(0x35508f), tint(0x24396f)], sheen: .16);
      for (var k = -11; k < 16; k++) {
        for (final way in [1.0, -1.0]) {
          final x = k * .038;
          _seam(
            poly([
              (x, way > 0 ? 0 : h), (x + h, way > 0 ? h : 0), //
            ], close: false),
            _metal[foil ? 2 : 1],
            wide: .0008,
            gap: .0036,
          );
        }
      }
    });
    _on(_BagSheet.lining, 1.1, .12, () {
      _ground([tint(0x35508f), tint(0x1a2b58)], sheen: .10);
    });
    _on(_BagSheet.binding, 1.1, .010, () {
      _ground([tint(0x14224a)], sheen: .10);
    });
    c
      ..save()
      ..clipRect(_BagSheet.shoes)
      ..translate(_BagSheet.shoes.left, _BagSheet.shoes.top)
      ..scale(_BagSheet.shoes.width / ShoeSheet.side);
    _ShoePainter(
      (
        base: _ShoeBagPair.base,
        trim: _ShoeBagPair.trim,
        shape: _ShoeBagPair.shape,
        detail: 6,
        nation: '',
        name: '',
        dials: false,
        dye: finish.dye,
      ),
      c,
      foil: foil,
    ).drawPair();
    c.restore();
    _on(_BagSheet.anchor, .056, .052, () {
      _forged();
      line(
        Path()..addOval(
          Rect.fromCircle(center: Offset(w / 2, h / 2), radius: .009),
        ),
        .0024,
        _metal[3],
      );
    });
  }

  // ── Smart band ────────────────────────────────────────────────────────
  void _smartBand() {
    for (final (at, inner) in [
      (_WatchSheet.strap, false),
      (_WatchSheet.lining, true),
    ]) {
      _on(at, .084, .68, () {
        _ground([tint(inner ? 0x1a1d25 : 0x171a21)], sheen: inner ? 0 : .10);
        // Channels moulded across the strap.
        for (var y = .004; y < h; y += .0125) {
          final far = (y - h / 2).abs();
          if (far < .10) continue;
          line(
            Path()
              ..moveTo(w * .20, y + .005)
              ..lineTo(w * .5, y)
              ..lineTo(w * .80, y + .005),
            .0034,
            tint(inner ? 0x0d0f14 : 0x07080b),
          );
          line(
            Path()
              ..moveTo(w * .20, y + .0075)
              ..lineTo(w * .5, y + .0025)
              ..lineTo(w * .80, y + .0075),
            .0007,
            tint(0x3c4250),
          );
        }
        if (inner) return;
        for (final x in [w * .085, w * .915]) {
          line(poly([(x, -.01), (x, h + .01)], close: false), .0026, _trim);
        }
        // The clasp at the back.
        for (final y in [.0, h]) {
          gild(
            Path()..addRect(Rect.fromLTRB(-.01, y - .024, w + .01, y + .024)),
          );
          _etch(Offset(w / 2, y == 0 ? .0 : h), .012);
        }
      });
    }
    _on(_WatchSheet.shell, .097, .177, () {
      _ground([tint(0x3a404c), tint(0x14161c), tint(0x2a2f39)], sheen: .34);
      // A polished bezel, just outside the glass.
      thread(
        Path()..addRRect(
          RRect.fromLTRBR(
            .0050,
            .0070,
            w - .0050,
            h - .0070,
            const Radius.circular(.014),
          ),
        ),
        .0022,
      );
    });
    _on(_WatchSheet.crown, .055, .02, () {
      _forged();
      for (var x = 0.0; x < w; x += .0030) {
        line(poly([(x, .006), (x, h)], close: false), .0009, _metal[3]);
      }
      line(_row(.0055), .0018, _trim);
    });
    _on(_WatchSheet.glass, .085, .158, _screen);
  }

  void _screen() {
    if (foil) {
      _sheen(.16);
      return;
    }
    _ground([const Color(0xff05070a)]);
    final lit = _trim;
    void words(String text, Offset at, double high, Color color) {
      const em = 100.0;
      final line = TextPainter(
        text: TextSpan(
          text: text,
          style: _sport(em, color).copyWith(letterSpacing: 0),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      c
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(high / em);
      line.paint(c, Offset(-line.width / 2, -line.height / 2));
      c.restore();
      line.dispose();
    }

    _mark(Offset(w / 2, .0205), .0088);
    words('21:08', Offset(w / 2, .0445), .0215, white);
    // The beat of the heart.
    final beat = Path()..moveTo(.007, .079);
    for (final (x, y) in const [
      (.021, .079), (.0245, .0755), (.028, .079), (.0325, .079), //
      (.0355, .0835), (.0405, .0610), (.0460, .0915), (.0495, .079),
      (.0555, .079), (.0595, .0745), (.0640, .079), (.078, .079),
    ]) {
      beat.lineTo(x, y);
    }
    line(beat, .0046, lit.withValues(alpha: .28), blur: .0022);
    line(beat, .0017, lit);
    words('128', Offset(w * .585, .1105), .0255, lit);
    final heart = Path()
      ..moveTo(.0165, .1190)
      ..cubicTo(.0040, .1095, .0100, .0990, .0165, .1050)
      ..cubicTo(.0230, .0990, .0290, .1095, .0165, .1190);
    fill(heart, tint(0xff4660));
    // How hard the match is, block by block.
    for (var k = 0; k < 9; k++) {
      final x = .0085 + k * .0076;
      fill(
        poly([
          (x + .0022, .1345),
          (x + .0078, .1345),
          (x + .0056, .1435),
          (x, .1435),
        ]),
        k < 6
            ? Color.lerp(tint(0x24d6a0), lit, k / 5)!
            : const Color(0xff262b34),
      );
    }
    // The light of a window on the glass.
    fill(
      poly([(w * .62, 0), (w * 1.1, 0), (w * 1.1, h * .52)]),
      const Color(0x0fffffff),
    );
  }

  // ── Racket bag ────────────────────────────────────────────────────────
  void _racketBag() {
    void weave(double cell) =>
        _carbon(cell, tint(0x1c5560), tint(0x0c2f38), shine: .07);
    _on(_RacketBagSheet.body, .90, .94, () {
      weave(.0046);
      fill(
        _whole,
        white,
        shader: down(.12, .90, [
          const Color(0x302fb7c4), const Color(0x8c01090c), //
        ]),
      );
      final m = w / 2;
      // Plain leather sweeps down the front and round the sides.
      final sweep = poly([
        (m + .135, .10), (m + .30, .10), (m + .30, .85), //
        (m - .30, .85), (m - .30, .52), (m - .02, .44),
      ]);
      fill(sweep, tint(0x08181d));
      thread(
        poly([(m + .135, .10), (m - .02, .44), (m - .30, .52)], close: false),
        .0026,
      );
      for (var k = 1; k < 4; k++) {
        final by = .012 * k;
        thread(
          poly([
            (m + .081 - by * 1.3, .218), (m - .02 - by * 1.3, .44 - by * .9), //
            (m - .22, .4965 - by * 1.25),
          ], close: false),
          .0036 - k * .0007,
        );
      }
      _mark(Offset(m - .074, .276), .036);
      // The reinforced foot and crown.
      _over(_band(.755, .3), tint(0x071317));
      thread(_row(.754), .0022);
      _seam(_row(.766), _metal[1]);
      _over(_band(-.1, .292), tint(0x071317));
      _seam(_row(.176), _metal[1]);
    });
    _on(
      _RacketBagSheet.zip,
      .76,
      .016,
      () => _teeth(_metal[2], tint(0x081519)),
    );
    _on(_RacketBagSheet.pocket, .225, .30, () {
      weave(.0042);
      fill(
        _whole,
        white,
        shader: down(0, h, [
          const Color(0x4030a0a8), const Color(0x00000000), //
          const Color(0x7001090c),
        ]),
      );
      final rim = RRect.fromLTRBR(
        .012,
        .014,
        w - .012,
        h - .014,
        const Radius.circular(.016),
      );
      thread(Path()..addRRect(rim), .0022);
      _seam(Path()..addRRect(rim.deflate(.0055)), _metal[1], wide: .0008);
      // Its own zip, near the top.
      final zip = Rect.fromLTRB(.030, .052, w - .030, .064);
      fill(Path()..addRect(zip), const Color(0xff05090b));
      for (var x = zip.left; x < zip.right; x += .0052) {
        gild(Path()..addRect(Rect.fromLTWH(x, .0550, .0029, .0060)));
      }
      // Slanted bars, longer and longer.
      for (var k = 0; k < 6; k++) {
        final x = w - .034 - k * .015, y = h - .036;
        thread(
          poly([(x - .010, y), (x + .010, y - .072 + k * .010)], close: false),
          .0052 - k * .0007,
        );
      }
    });
    _on(_RacketBagSheet.puller, .05, .02, () {
      _forged();
    });
    _on(_RacketBagSheet.shoulder, .09, .62, () {
      _ground([tint(0x0d2229)], sheen: .05);
      _knit(.0050, tint(0x21505a, .8));
      for (final x in [
        w * .25 - .014,
        w * .25 + .014,
        w * .75 - .014,
        w * .75 + .014,
      ]) {
        _seam(poly([(x, -.01), (x, h + .01)], close: false), _metal[1]);
      }
    });
    _on(_RacketBagSheet.patch, .062, .049, () {
      _ground([tint(0x0a1c22)], sheen: .05);
      _seam(
        Path()..addRRect(
          RRect.fromLTRBR(
            .008,
            .008,
            w - .008,
            h - .008,
            const Radius.circular(.004),
          ),
        ),
        _metal[1],
      );
    });
    _on(_RacketBagSheet.collar, .60, .060, () {
      // The leather of the crown, which it grows out of.
      _ground([tint(0x071317)]);
      // A ribbon of ribbed satin binds the rim, sewn down along its edge.
      _over(_band(-.1, .1165), tint(0x030c0f));
      _over(_band(-.1, .1155), tint(0x23727c));
      if (!foil) {
        final ribs = Path();
        for (var x = 0.0; x < w; x += .0017) {
          ribs
            ..moveTo(x, -.01)
            ..lineTo(x, .0155);
        }
        c.drawPath(ribs, _pen(.0006, tint(0x15525b), 0));
      }
      _seam(_row(.0122), _metal[1], wide: .0008, gap: .0036);
    });
    _on(_RacketBagSheet.lid, .66, .16, () {
      _ground([tint(0x071317)], sheen: .04);
      c
        ..save()
        ..clipRect(Rect.fromLTRB(-.1, .108, w + .1, h + .1));
      weave(.0042);
      c.restore();
      thread(_row(.108), .0016);
      _seam(_row(.101), _metal[1]);
    });
    _on(_RacketBagSheet.satin, .10, .10, () {
      _ground([tint(0x16474f)], sheen: .06);
    });
    // Mesh over foam, sewn all round.
    _on(_RacketBagSheet.pad, .086, .108, () {
      _ground([tint(0x10313a), tint(0x0b242b)]);
      if (!foil) {
        final holes = Path();
        const step = .0034;
        for (var j = 0; j * step < h; j++) {
          for (var i = 0; i * step < w; i++) {
            holes.addOval(
              Rect.fromCircle(
                center: Offset((i + (j.isOdd ? .5 : 0)) * step, j * step),
                radius: .00095,
              ),
            );
          }
        }
        c.drawPath(holes, Paint()..color = tint(0x2f7884));
      }
      final rim = RRect.fromLTRBR(
        .008,
        .009,
        w - .008,
        h - .009,
        const Radius.circular(.010),
      );
      _seam(Path()..addRRect(rim), _metal[1], wide: .0008);
    });
    _on(_RacketBagSheet.lining, .10, .05, () => _ground([tint(0x03090c)]));
    // Tape wound round each grip, one turn over the other.
    for (final (at, tape, edge) in [
      (_RacketBagSheet.grip, tint(0xf1efe8), tint(0xa9a498)),
      (_RacketBagSheet.grip2, tint(0x1b8f98), tint(0x0a4a52)),
    ]) {
      _on(at, .10, .095, () {
        _ground([tape], sheen: .05);
        for (var y = -.022; y < h + .022; y += .022) {
          line(
            poly([(-.01, y - .0022), (w + .01, y + .0242)], close: false),
            .0016,
            edge,
          );
        }
        _over(_band(-.1, .108), tint(0x0b1114));
        thread(_row(.0085), .0016);
      });
    }
    _on(_RacketBagSheet.cap, .036, .036, () {
      _ground([tint(0x0b1114)]);
      _mark(Offset(w / 2, h / 2), .0105);
    });
  }

  // ── Hand chalk ────────────────────────────────────────────────────────
  void _chalk() {
    const snow = Color(0xfff6fafd);
    // Ribs cut in dark metal, for a good hold.
    void ribs(double from, double to, double step) {
      for (var x = 0.0; x < w; x += step) {
        final rib = Path()..addRect(Rect.fromLTRB(x, from, x + step * .5, to));
        foil
            ? c.drawPath(rib, Paint()..color = const Color(0x50c8dcf0))
            : fill(rib, tint(0x3a4656));
      }
    }

    // Dark metal, so the powder stays the brightest thing.
    void dull() => _ground([
      tint(0x5b6b7d),
      tint(0x74879b),
      tint(0x46546a), //
    ], sheen: .30);

    _on(_ChalkSheet.side, .74, .222, () {
      _ground([tint(0x2b3543), _base, tint(0x10151c)], sheen: .16);
      ribs(.0800, .0935, .0037);
      thread(_row(.0775), .0014);
      thread(_row(.0960), .0014);
      // Mountains of ice run round the tin.
      for (var k = 0; k < 3; k++) {
        final edge = Path(), n = 14 - 2 * k, base = .0755;
        for (var i = 0; i <= n; i++) {
          final x = w * i / n, high = (i.isOdd ? .020 : .006) - k * .0045;
          final y = base - high - (i % 4 == 1 ? .009 : 0);
          i == 0 ? edge.moveTo(x, y) : edge.lineTo(x, y);
        }
        final hill = Path.from(edge)
          ..lineTo(w, base)
          ..lineTo(0, base)
          ..close();
        fill(hill, Color.lerp(tint(0x4f7896), tint(0x18222e), k / 2.4)!);
        if (k == 0) line(edge, .0009, _trim);
      }
      for (final x in [w * .5, w * .0, w, w * .25, w * .75]) {
        _mark(Offset(x, .0320), .0165);
      }
    });
    _on(_ChalkSheet.rim, .74, .015, dull);
    _on(_ChalkSheet.powder, .215, .215, () {
      _ground([snow]);
      if (!foil) {
        for (var k = 0; k < 9000; k++) {
          c.drawCircle(
            Offset(any(0, w), any(0, h)),
            any(.0002, .0009),
            Paint()
              ..color = k % 3 == 0
                  ? const Color(0x409fb4c8)
                  : const Color(0x90ffffff),
          );
        }
      }
    });
    _on(_ChalkSheet.ball, .34, .20, () {
      _ground([snow, const Color(0xffe6eef5)]);
      // A fine net over the powder.
      if (!foil) {
        const step = .34 / 48;
        final net = Path();
        for (var x = -h; x < w + h; x += step) {
          net
            ..moveTo(x, 0)
            ..lineTo(x + h, h)
            ..moveTo(x + h, 0)
            ..lineTo(x, h);
        }
        c.drawPath(net, _pen(.0011, const Color(0x8f7f9db8), 0));
      }
    });
    _on(_ChalkSheet.face, .233, .233, () {
      _ground([tint(0x2f3a49), _base], sheen: .16);
      // Brushed metal.
      if (!foil) {
        for (var k = 0; k < 900; k++) {
          final y = any(0, h), x = any(-.05, w);
          line(
            poly([(x, y), (x + any(.02, .09), y)], close: false),
            .0003,
            k.isEven ? const Color(0x16ffffff) : const Color(0x22000000),
          );
        }
      }
      for (var k = 0; k < 3; k++) {
        final x = w * .765 + k * .015;
        fill(
          poly([(x + .060, 0), (x + .069, 0), (x - .035, h), (x - .044, h)]),
          _trim.withValues(alpha: .55 - .15 * k),
        );
      }
      _mark(Offset(w * .43, h * .5), .044);
    });
    _on(_ChalkSheet.edge, .76, .034, () {
      _ground([tint(0x222b37)], sheen: .12);
      ribs(.0095, .0285, .0040);
      thread(_row(.0060), .0016);
    });
    _on(_ChalkSheet.back, .24, .24, dull);
    _on(_ChalkSheet.cord, .02, .10, () {
      _ground([_trim]);
      for (var y = -.02; y < h; y += .004) {
        line(poly([(0, y), (w, y + .02)], close: false), .0011, _base);
      }
    });
  }

  // ── Tour bag ──────────────────────────────────────────────────────────
  void _tourBag() {
    final red = _trim, night = tint(0x14161c);
    _on(_TourSheet.body, 1.58, .40, () {
      _ground([white, _base, tint(0xd9dee6)], sheen: .10);
      _leather(tint(0xaab2be, .26), const Color(0x70ffffff), 16000);
      // The same on the back, so both sides are worth a look.
      for (final m in [w / 2, 0.0, w]) {
        c
          ..save()
          ..clipRect(Rect.fromLTRB(m - w * .25, -.02, m + w * .25, h + .02))
          ..translate(m, 0);
        // Black carbon sweeps in from the end of the heads.
        final dark = poly([
          (-.50, .02), (-.245, .02), (-.135, .345), (-.50, .345), //
        ]);
        c
          ..save()
          ..clipPath(dark)
          ..translate(-.5, 0);
        _ground([night]);
        _carbon(.0048, tint(0x343944), tint(0x171a21), shine: .07);
        c.restore();
        // Blades of red fly along the side, thinner and thinner.
        for (var k = 0; k < 7; k++) {
          final x = -.232 + k * (.034 - k * .0014), wide = .024 - k * .0030;
          fill(
            poly([
              (x, .02), (x + wide, .02), //
              (x + wide + .110, .345), (x + .110, .345),
            ]),
            Color.lerp(red, tint(0x7d0c1f), k / 9)!,
          );
        }
        // The far end is capped in black, edged in metal.
        fill(poly([(.300, .02), (.50, .02), (.50, .345), (.365, .345)]), night);
        thread(poly([(.297, .02), (.362, .345)], close: false), .0024);
        c.restore();
      }
      // A tough black base, and the top between the zips.
      _over(_band(.318, .2), night);
      thread(_row(.317), .0022);
      _seam(_row(.327), red, wide: .0010);
      _over(_band(-.1, .186), night);
      _seam(_row(.078), red, wide: .0010);
    });
    _on(_TourSheet.pocket, .310, .100, () {
      _ground([night]);
      _carbon(.0040, tint(0x3a404c), tint(0x181b22), shine: .08);
      final rim = RRect.fromLTRBR(
        .008,
        .008,
        w - .008,
        h - .008,
        const Radius.circular(.012),
      );
      thread(Path()..addRRect(rim), .0018);
      _seam(Path()..addRRect(rim.deflate(.0048)), red, wide: .0008);
      final zip = Rect.fromLTRB(.026, .0185, w - .026, .0260);
      fill(Path()..addRect(zip), const Color(0xff050609));
      for (var x = zip.left; x < zip.right; x += .0048) {
        gild(Path()..addRect(Rect.fromLTWH(x, .0202, .0027, .0041)));
      }
      _mark(Offset(w / 2, .0585), .0265);
      for (final way in [1, -1]) {
        for (var k = 0; k < 5; k++) {
          final x = w / 2 + way * (.052 + k * .0140), lean = .009;
          fill(
            poly([
              (x + lean, .045), (x + lean + .0072 - k * .0010, .045), //
              (x - lean + .0072 - k * .0010, .072), (x - lean, .072),
            ]),
            Color.lerp(red, tint(0x5a0a18), k / 6)!,
          );
        }
      }
    });
    _on(_TourSheet.zip, .68, .016, () => _teeth(_metal[2], night));
    _on(_TourSheet.puller, .040, .016, () {
      _forged();
      fill(poly([(.012, .005), (.034, .005), (.030, .011), (.008, .011)]), red);
    });
    _on(_TourSheet.webbing, .036, .56, () {
      _ground([night], sheen: .05);
      _knit(.0036, tint(0x3a404c, .8));
      for (final x in [w * .25, w * .75]) {
        line(poly([(x, -.01), (x, h + .01)], close: false), .0052, red);
      }
    });
    _on(_TourSheet.grip, .072, .12, () {
      _ground([tint(0x23262f), tint(0x14161c)], sheen: .08);
      _leather(tint(0x05060a, .6), tint(0x4a5060, .4), 500);
      for (final x in [.006, w - .006]) {
        _seam(poly([(x, -.01), (x, h + .01)], close: false), red);
      }
    });
    _on(_TourSheet.tab, .050, .050, () {
      _forged();
      fill(
        Path()..addRRect(
          RRect.fromLTRBR(
            .013,
            .016,
            w - .013,
            .032,
            const Radius.circular(.004),
          ),
        ),
        const Color(0xff0b0d12),
      );
    });
  }
}

/// The printed sheets of the accessories, made when first seen and kept.
abstract final class _PropPrint {
  static final _sheets = <(Finish, int, bool), (ui.Image, Shader)>{};

  static Shader of(Finish finish, int size, {bool foil = false}) {
    final key = (finish, size, foil);
    final kept = _sheets.remove(key);
    if (kept != null) {
      _sheets[key] = kept;
      return kept.$2;
    }
    final image = _CasePainter._picture(
      Size.square(size + .0),
      1,
      (c) => _PropPainter(finish, c, foil: foil).print(size + .0),
    );
    final sheet = ui.ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.medium,
    );
    _sheets[key] = (image, sheet);
    // The close-up sheets are large: only the last few stay.
    final alike = _sheets.keys.where((k) => k.$2 == size).toList();
    if (alike.length > 4) {
      final old = _sheets.remove(alike.first)!;
      old.$2.dispose();
      old.$1.dispose();
    }
    return sheet;
  }
}
