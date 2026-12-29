part of 'main.dart';

/// Draws the sheet of a pair of shoes (see [ShoeSheet]) in metres, in the
/// colours and the story of its series. Asked for its [foil], it draws only
/// what shines, as [_KitPainter] does.
class _ShoePainter extends _KitPainter {
  _ShoePainter(Finish finish, Canvas c, {required super.foil})
    : super(finish, c, null);

  late final _last = ShoeLast.of(finish.shape, 2);

  /// Drawing the upper that is seen with its toe to the left.
  bool _turned = false;

  bool get _black => tier >= 7 && play != _Play.line;
  bool get _pale => tint(look.top).computeLuminance() > .5;

  /// The rubber under the shoe: gum, or in the colour of the series.
  int get _gum => switch (tier) {
    0 || 3 || 5 => 0xb9854a,
    1 => 0x12806a,
    2 => play == _Play.line ? 0x14307a : 0xff7a1a,
    4 => 0x2a93dc,
    6 => play == _Play.line ? 0x5b44b0 : 0xd98a78,
    7 => play == _Play.endure ? 0xd9a33a : 0xb6df2c,
    _ => 0x131317,
  };
  int get _foam => _black
      ? 0x181b23
      : switch (tier) {
          0 => 0xe9eef4,
          5 => play == _Play.line ? 0xf3e6cc : 0x241d1a,
          6 => play == _Play.line ? 0xf4efff : 0xf6e7e4,
          _ => 0xf6f9fc,
        };

  void drawPair() {
    c.drawRect(
      Offset.zero & const Size.square(ShoeSheet.side),
      Paint()..color = Colors.black,
    );
    for (final turned in [false, true]) {
      _turned = turned;
      // The same dice for both, so they meet along the middle.
      _roll();
      _region(
        Rect.fromLTWH(0, turned ? ShoeSheet.apart : 0, .338, ShoeSheet.apart),
        Offset(
          ShoeSheet.upper.x,
          ShoeSheet.upper.y + (turned ? ShoeSheet.apart : 0),
        ),
        _side,
      );
    }
    _region(
      const Rect.fromLTRB(0, .2365, .338, .2875),
      Offset(ShoeSheet.wall.x, ShoeSheet.wall.y),
      _wall,
    );
    _region(
      const Rect.fromLTRB(0, .2885, .338, .41),
      Offset(ShoeSheet.tread.x, ShoeSheet.tread.y),
      _tread,
    );
    _region(
      const Rect.fromLTRB(.340, 0, .41, .1415),
      Offset(ShoeSheet.tongue.x, ShoeSheet.tongue.y),
      _tongue,
    );
    void spot(({double x, double y}) at, Color color, [double shine = 0]) {
      c.drawRect(
        Rect.fromCenter(center: Offset(at.x, at.y), width: .068, height: .036),
        Paint()..color = foil ? Color.lerp(Colors.black, white, shine)! : color,
      );
    }

    spot(
      ShoeSheet.lining,
      Color.lerp(
        tint(
          tier == 8
              ? 0x0f6a54
              : _pale
              ? look.trim
              : look.second,
        ),
        Colors.black,
        tier == 8 ? .35 : .30,
      )!,
      .03,
    );
    if (finish.dials) {
      _closure();
    } else {
      // Laces with the least shade of their own.
      spot(ShoeSheet.lace, _cordColor, tier >= 5 ? .10 : .02);
    }
    if (!foil && !finish.dials) {
      for (var k = 0; k < 20; k++) {
        final y = ShoeSheet.lace.y - .018 + k * .0018;
        line(
          poly([
            (ShoeSheet.lace.x - .034, y),
            (ShoeSheet.lace.x + .034, y + .004),
          ], close: false),
          .0004,
          const Color(0x26000000),
        );
      }
    }
    spot(ShoeSheet.blank, white);
  }

  Color get _cordColor => switch (tier) {
    8 => tint(0x1c1c21),
    7 => play == _Play.line ? tint(0x1b2230) : tint(look.trim),
    _ => _pale ? tint(look.trim) : tint(0xf4f7fb),
  };

  void _roll() => _dice = Random(finish.base * 31 ^ finish.trim);

  void _region(Rect clip, Offset origin, void Function() draw) {
    c
      ..save()
      ..clipRect(clip)
      ..translate(origin.dx, origin.dy)
      ..scale(1, -1);
    draw();
    c.restore();
  }

  // ── Drawing on the form ───────────────────────────────────────────────
  Offset _on(double q, double v) {
    // Past the edges it runs straight on, so that no gap is left there.
    final (x, y) = _last.print(q.clamp(0, 1), v.clamp(0, 1));
    return Offset(x, y + (v - v.clamp(0, 1)) * .08);
  }

  /// A smooth line through stations and heights of the upper, and on past
  /// the seams at the toe and the heel.
  List<Offset> _run(List<(double, double)> at) {
    // Square to the seam, which is where the other half goes on.
    Offset past((double, double) end) {
      final (q, v) = end;
      final along = _on(q, v + .04) - _on(q, v - .04);
      final way = Offset(-along.dy, along.dx) / max(1e-9, along.distance);
      final inward = _on(q == 0 ? .04 : .96, v) - _on(q, v);
      final off = way.dx * inward.dx + way.dy * inward.dy > 0 ? -.02 : .02;
      return _on(q, v) + way * off;
    }

    return [
      if (at.first.$1 == 0 || at.first.$1 == 1) past(at.first),
      ..._smooth(at),
      if (at.last.$1 == 0 || at.last.$1 == 1) past(at.last),
    ];
  }

  List<Offset> _smooth(List<(double, double)> at, [int steps = 14]) => [
    for (var k = 0; k < at.length - 1; k++)
      for (var i = 0; i < steps + (k == at.length - 2 ? 1 : 0); i++)
        () {
          final u = i / steps, u2 = u * u, u3 = u2 * u;
          final a = at[k], b = at[k + 1];
          final o = at[max(0, k - 1)], d = at[min(at.length - 1, k + 2)];
          double way(double Function((double, double)) f) {
            final m = (f(b) - f(o)) / (k == 0 ? 1 : 2);
            final n = (f(d) - f(a)) / (k == at.length - 2 ? 1 : 2);
            return f(a) * (2 * u3 - 3 * u2 + 1) +
                m * (u3 - 2 * u2 + u) +
                f(b) * (3 * u2 - 2 * u3) +
                n * (u3 - u2);
          }

          return _on(way((p) => p.$1), way((p) => p.$2));
        }(),
  ];

  Path _curve(List<(double, double)> at) => Path()..addPolygon(_run(at), false);

  /// A panel with straight edges and sharp corners, cut from sheet.
  Path _panel(List<(double, double)> at) => Path()
    ..addPolygon([
      for (var k = 0; k < at.length; k++)
        for (var i = 0; i < 8; i++)
          () {
            final a = at[k], b = at[(k + 1) % at.length], u = i / 8;
            final q = a.$1 + (b.$1 - a.$1) * u, v = a.$2 + (b.$2 - a.$2) * u;
            // Past the seams at the toe and the heel, as in [_run].
            return _on(q, v) +
                Offset(q < 0 ? .02 : 0, q < 0 ? .004 : 0) -
                Offset(q > 1 ? .02 : 0, 0);
          }(),
    ], true);

  Path _between(List<(double, double)> a, List<(double, double)> b) =>
      Path()..addPolygon([..._run(a), ..._run(b).reversed], true);

  /// Down in the [_KitPainter]'s own sense, for its prints: [scale] times as
  /// small as on a shirt.
  void _upright(double scale, void Function(Rect area) draw) {
    c
      ..save()
      ..translate(0, .096)
      ..scale(scale, -scale);
    draw(Rect.fromLTRB(-.118 / scale, 0, .206 / scale, .096 / scale));
    c.restore();
  }

  /// A part laid over the rest, which hides what shines below it.
  void _cover(Path path, Color color) {
    c.drawPath(path, Paint()..color = foil ? Colors.black : color);
  }

  void _stitch(Path path, Color color, {double wide = .0006}) {
    if (foil) return;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += .0030) {
        c.drawPath(m.extractPath(d, d + .0019), _pen(wide, color, 0));
      }
    }
  }

  // ── The upper ─────────────────────────────────────────────────────────
  static const _all2 = Rect.fromLTRB(-.12, -.01, .21, .115);

  void _side() {
    final all = Path()..addRect(_all2);
    _satin(_all2);
    fill(
      all,
      white,
      shader: ui.Gradient.linear(
        const Offset(-.09, .06),
        const Offset(.18, 0),
        [tint(look.top), tint(look.foot)],
      ),
    );
    _knit();
    _tale();
    _signature();
    _guards();
    _eyestay();
    _shade();
    _badge();
  }

  /// The holes of the mesh, finer than thread.
  void _knit() {
    if (foil) return;
    const step = .0021;
    final dark = <Offset>[], light = <Offset>[];
    for (var row = 0; row < 52; row++) {
      for (var k = 0; k < 158; k++) {
        final o = Offset(
          -.12 + (k + (row.isOdd ? .5 : 0)) * step,
          -.004 + row * step * .95,
        );
        dark.add(o);
        light.add(o + const Offset(.00025, -.0004));
      }
    }
    Paint pen(Color color) => Paint()
      ..color = color
      ..strokeWidth = .00095
      ..strokeCap = StrokeCap.round;
    final deep = _pale ? .10 : .30;
    c
      ..drawPoints(
        ui.PointMode.points,
        light,
        pen(white.withValues(alpha: .07)),
      )
      ..drawPoints(
        ui.PointMode.points,
        dark,
        pen(Colors.black.withValues(alpha: deep)),
      );
  }

  /// What the series is about, on the upper.
  void _tale() {
    switch (tier) {
      case 1:
        _upright(.55, (a) => _jade(a, _Part.sleeve));
      case 2:
        // The back of the shoe is the other colour, cut on the slant.
        fill(
          _between(
            const [(.42, -.05), (.50, .5), (.60, 1.05)],
            const [(1, -.05), (1, .5), (1, 1.05)],
          ),
          tint(look.second),
        );
        for (var k = 0; k < (play == _Play.line ? 2 : 4); k++) {
          final o = .030 * k + .012;
          line(
            _curve([(.42 - o, -.05), (.50 - o, .5), (.60 - o, 1.05)]),
            .0034 - .0007 * k,
            tint(k == 0 ? look.trim : look.second, 1 - .17 * k),
          );
        }
      case 3:
        _upright(.42, (a) => _cuts(a, _Part.sleeve));
      case 4:
        _upright(.40, (a) => this._ice(a, _Part.sleeve));
      case 5:
        _upright(.45, (a) => _lava(a, _Part.sleeve));
      case 6:
        _upright(.45, (a) => _night(a, _Part.sleeve));
      case 8:
        _upright(.48, (a) => _eclipse(a, _Part.sleeve));
    }
  }

  /// The line down the side: each shape has its own.
  void _signature() {
    // The two top series wear the same parts tone on tone, below their line
    // of light.
    final quiet = tier >= 7, pale = play == _Play.line;
    final ink = tier == 8
        ? tint(0x34343e)
        : tier == 7
        ? tint(pale ? 0xaab4bf : 0x343d50)
        : tint(look.trim);
    final metal = tier >= 3 && !quiet;
    void part(Path path, Color color, [bool edged = true]) {
      line(path, .003, const Color(0x48000008), blur: .0013);
      _cover(path, color);
      if (metal && edged) {
        thread(path, .0007, shine: .8);
      } else if (!foil) {
        line(
          path,
          quiet ? .0007 : .0005,
          quiet
              ? (tier == 8 ? _KitPainter._fire(.4, .8) : tint(look.trim, .55))
              : white.withValues(alpha: .25),
        );
      }
    }

    // The panel that ties the arch to the laces, on every shoe.
    part(
      _panel(const [
        (.665, -.05), (.60, .36), (.545, .80), (.40, .80), (.43, .42), //
        (.50, .22), (.51, -.05),
      ]),
      quiet
          ? tint(tier == 7 && pale ? 0xc3cbd4 : 0x14161c)
          : Color.lerp(tint(look.second), Colors.black, .10)!,
    );
    switch (finish.shape) {
      // Three blades that lean into the sprint.
      case 'Dash':
        for (var k = 0; k < 3; k++) {
          final o = -.118 * k, s = 1 - .13 * k;
          part(
            _panel([
              (.650 + o, .02), (.580 + o, .02), (.505 + o, .34 * s), //
              (.405 + o, .84 * s), (.560 + o, .42 * s),
            ]),
            ink.withValues(alpha: 1 - .14 * k),
          );
        }
      // A cage from the sole to the laces, open where it need not hold.
      case 'Pivot':
        final cage = _panel(const [
          (.63, .0), (.59, .40), (.535, .76), (.33, .76), (.27, .50), //
          (.215, .0),
        ]);
        for (final hole in const [
          [(.565, .13), (.545, .40), (.505, .62), (.485, .62), (.505, .13)],
          [(.465, .13), (.465, .62), (.415, .62), (.395, .13)],
          [(.355, .13), (.375, .62), (.35, .62), (.315, .46), (.275, .13)],
        ]) {
          cage.addPath(_panel(hole), Offset.zero);
        }
        cage.fillType = PathFillType.evenOdd;
        part(cage, ink);
      // A blade that sweeps from the arch to the toes, and its edge.
      case 'Glide':
        part(
          _panel(const [
            (.655, .02), (.545, .40), (.40, .66), (.17, .45), (.375, .49), //
            (.485, .29), (.555, .02),
          ]),
          ink,
        );
        part(
          _panel(const [
            (.525, .02), (.455, .24), (.365, .39), (.20, .35), (.35, .30), //
            (.415, .18), (.455, .02),
          ]),
          ink.withValues(alpha: .7),
          false,
        );
      // Scales that slide over each other as the foot folds.
      default:
        for (var row = 0; row < 3; row++) {
          for (var k = 0; k < 6 - row; k++) {
            final q = .60 - k * .066 - row * .030, v = .05 + row * .235;
            part(
              _panel([
                (q, v), (q - .045, v), (q - .068, v + .10), //
                (q - .050, v + .20), (q - .006, v + .20), (q - .023, v + .10),
              ]),
              ink.withValues(alpha: 1 - k * .10 - row * .12),
              (k + row).isEven,
            );
          }
        }
    }
    if (tier == 7) _razor();
    if (tier == 8) _corona();
  }

  /// Solstice: one razor line of light, and the glow it throws below it.
  void _razor() {
    final ray = tint(look.trim);
    final slim = play == _Play.line;
    List<(double, double)> at(double by) => switch (finish.shape) {
      'Dash' => [
        (1, .56 + by), (.88, .34 + by), (.74, .13 + by), (.56, .22 + by), //
        (.36, .44 + by), (.14, .30 + by), (0, .24 + by),
      ],
      'Pivot' => [
        (1, .30 + by), (.86, .16 + by), (.72, .16 + by), (.58, .50 + by), //
        (.46, .34 + by), (.26, .20 + by), (0, .28 + by),
      ],
      _ => [
        (1, .44 + by), (.88, .24 + by), (.74, .11 + by), (.58, .17 + by), //
        (.40, .34 + by), (.20, .46 + by), (0, .34 + by),
      ],
    };
    const coats = 26;
    final reach = slim ? .16 : .30;
    for (var k = 0; k < coats; k++) {
      final t = k / coats;
      fill(
        _between(at(-reach * t), at(-reach * (t + 1.06 / coats))),
        ray.withValues(alpha: (slim ? .28 : .60) * pow(1 - t, 2.1).toDouble()),
      );
    }
    for (var k = 0; k < (slim ? 2 : 4); k++) {
      line(
        _curve(at(-.055 - .045 * k)),
        .0011 - .0002 * k,
        ray.withValues(alpha: .8 - .17 * k),
      );
    }
    if (!slim) {
      line(_curve(at(.01)), .004, ray.withValues(alpha: .4), blur: .003);
    }
    final edge = slim ? .016 : .030;
    gild(
      _between(at(0), at(-edge)),
      color: foil ? null : Color.lerp(ray, white, slim ? 0 : .45),
    );
  }

  /// Eclipse: a dark body, and along its foot one line of fire from an ember
  /// at the toe to white at the heel.
  void _corona() {
    const line0 = [
      (.0, .30), (.16, .27), (.36, .16), (.56, .10), (.74, .11), //
      (.88, .34), (1.0, .50),
    ];
    List<(double, double)> at(double by) => [
      for (final (q, v) in line0) (q, v + by),
    ];
    // Above the line all is dark.
    fill(
      _between(at(0), const [
        (.0, 1.1), (.16, 1.1), (.36, 1.1), (.56, 1.1), (.74, 1.1), //
        (.88, 1.1), (1.0, 1.1),
      ]),
      tint(0x0a0a0c, .42),
    );
    Shader burn(double alpha) => ui.Gradient.linear(
      const Offset(.19, 0),
      const Offset(-.09, 0),
      [
        for (var k = 0; k <= 6; k++)
          _KitPainter._fire(.12 + .82 * k / 6, alpha),
      ],
      [for (var k = 0; k <= 6; k++) k / 6],
    );
    const coats = 26, reach = .30;
    for (var k = 0; k < coats; k++) {
      final t = k / coats;
      fill(
        _between(at(-reach * t), at(-reach * (t + 1.06 / coats))),
        white,
        shader: burn(.62 * pow(1 - t, 2.2).toDouble()),
      );
    }
    c.drawPath(
      _between(at(0), at(-.030)),
      Paint()..shader = burn(foil ? .55 : 1),
    );
  }

  /// The toe guard and the shell round the heel.
  void _guards() {
    final shell = tier == 8
        ? tint(0x0d0d10)
        : tier == 7
        ? tint(play == _Play.line ? 0x1b2230 : 0x07090e)
        : tint(look.second);
    // Cut to corners, thick over the toes that drag.
    const over = [
      (.0, .42),
      (.075, .40),
      (.135, .24),
      (.21, .27),
      (.29, .10),
      (.40, -.02),
    ];
    const back = [
      (.70, -.05),
      (.755, .24),
      (.845, .28),
      (.895, .60),
      (1.0, .66),
    ];
    final toe = _panel([(-.01, .42), ...over, (.40, -.2), (-.01, -.2)]);
    final heel = _panel([...back, (1.01, .66), (1.01, -.2), (.70, -.2)]);
    Path edge(List<(double, double)> at, double by) => Path()
      ..addPolygon([
        for (var k = 0; k < at.length - 1; k++)
          for (var i = 0; i <= 8; i++)
            _on(
              at[k].$1 + (at[k + 1].$1 - at[k].$1) * i / 8,
              at[k].$2 + (at[k + 1].$2 - at[k].$2) * i / 8 + by,
            ),
      ], false);
    if (tier != 7 && tier != 8) {
      for (final part in [toe, heel]) {
        line(part, .0028, const Color(0x38000008), blur: .0012);
        _cover(part, shell);
      }
    }
    // Ribs in the guard where the foot drags.
    if (!foil) {
      c
        ..save()
        ..clipPath(toe);
      for (var k = 0; k < 9; k++) {
        line(
          _curve([(0, .02 + k * .036), (.2, k * .036), (.44, -.05 + k * .036)]),
          .0007,
          Colors.black.withValues(alpha: tier >= 7 ? .5 : .22),
        );
      }
      c.restore();
    }
    if (tier < 7) {
      for (final (at, by) in [(over, .025), (back, .025)]) {
        tier >= 3
            ? thread(edge(at, by), .0012)
            : line(edge(at, by), .0010, tint(look.trim, .9));
      }
      // Fins on the heel shell.
      for (var k = 0; k < 3; k++) {
        final v = .06 + k * .13;
        fill(
          _panel([
            (.80 + k * .035, v), (1.01, v + .03), (1.01, v + .085), //
            (.815 + k * .035, v + .055),
          ]),
          tint(look.trim, .85 - .2 * k),
        );
      }
    } else if (tier == 7) {
      for (final (at, by) in [(over, .0), (back, .0)]) {
        line(edge(at, by), .0010, tint(look.trim, .45));
      }
    }
    if (tier == 8) _jadeTab();
    // Breathing holes over the toes.
    if (foil) return;
    for (var row = 0; row < 5; row++) {
      for (var k = 0; k < 7; k++) {
        final at = _on(.012 + .030 * k, .53 + .065 * row);
        final r = .00125 * (1 - .10 * row);
        c
          ..drawCircle(
            at + const Offset(.0003, -.0004),
            r,
            Paint()..color = white.withValues(alpha: .14),
          )
          ..drawCircle(at, r, Paint()..color = const Color(0xb0000006));
      }
    }
  }

  /// The strip the laces pull on, and the edge round the ankle.
  void _eyestay() {
    final stay = tier == 8
        ? tint(0x101014)
        : tier == 7
        ? tint(play == _Play.line ? 0x1b2230 : 0x05070b)
        : Color.lerp(tint(look.second), Colors.black, .12)!;
    const foot = [
      (.0, .80), (.10, .77), (.20, .70), (.34, .69), (.48, .70), //
      (.545, .84), (.58, 1.06),
    ];
    const top = [
      (.0, 1.06), (.10, 1.06), (.20, 1.06), (.34, 1.06), (.48, 1.06), //
      (.545, 1.06), (.58, 1.06),
    ];
    final strip = _between(foot, top);
    line(strip, .0028, const Color(0x40000008), blur: .0012);
    _cover(strip, stay);
    final under = _curve([for (final (q, v) in foot) (q, v + .022)]);
    if (tier >= 3) {
      thread(
        _curve(foot),
        .0010,
        color: tier == 8 && !foil ? _KitPainter._fire(.42) : null,
      );
    }
    _stitch(under, tint(tier >= 7 ? 0x6b7078 : look.trim, .75));
    // The rim of the padded ankle.
    final rim = _curve(const [(.60, 1), (.72, 1), (.85, 1), (1, 1)]);
    if (tier == 8) {
      line(rim, .0040, tint(0x0d0d10));
    } else {
      line(rim, .0050, tint(tier == 7 ? look.trim : look.second));
      line(
        _curve(const [(.60, .92), (.72, .92), (.85, .93), (1, .94)]),
        .0008,
        tint(look.trim, .8),
      );
    }
    // Webbing that pulls from the laces down into the upper.
    if (tier != 8 && !finish.dials) {
      for (var k = 1; k < ShoeLast.eyelets; k++) {
        final q = ShoeLast.eyelet(k);
        final loop = _panel([
          (q - .010, .90), (q + .010, .90), (q + .021, .60), (q + .007, .60), //
        ]);
        line(loop, .0016, const Color(0x40000008), blur: .0008);
        _cover(loop, tint(look.trim));
      }
    }
    if (finish.dials) {
      // Low guides the cable slides through.
      for (final q in ShoeLast.guides) {
        final guide = _panel([
          (q - .009, .83), (q + .009, .83), (q + .007, .98), (q - .007, .98), //
        ]);
        line(guide, .0016, const Color(0x50000008), blur: .0008);
        _cover(guide, tint(tier == 8 ? 0x2a2a32 : look.trim));
      }
      return;
    }
    for (var k = 0; k < ShoeLast.eyelets; k++) {
      final at = _on(ShoeLast.eyelet(k), .885);
      final ring = Path()..addOval(Rect.fromCircle(center: at, radius: .0027));
      gild(
        ring,
        color: tier == 0 ? (foil ? Colors.black : tint(0xaab6c6)) : null,
      );
      c.drawCircle(at, .0015, Paint()..color = const Color(0xff050609));
    }
  }

  /// Jade set in two fine lines of metal down the heel, and three tiny
  /// diamonds sunk above it.
  void _jadeTab() {
    final box = _between(
      const [(.905, .66), (.95, .675), (1, .68)],
      const [(.905, .77), (.95, .785), (1, .79)],
    );
    gild(box);
    const jade = [0x0a5a47, 0x0f7a60, 0x14906f, 0x0b6a53, 0x23a884];
    for (var k = 0; k < 9; k++) {
      final a = .908 + k * .0102, b = a + .0088;
      final tile = _between(
        [(a, .68 + .02 * (a - .905) * 10), (b, .68 + .02 * (b - .905) * 10)],
        [(a, .755 + .02 * (a - .905) * 10), (b, .755 + .02 * (b - .905) * 10)],
      );
      final tone = tint(jade[(k * 3) % 5]);
      c.drawPath(
        tile,
        Paint()..color = foil ? Color.lerp(Colors.black, tone, .3)! : tone,
      );
    }
    for (final (q, v) in const [(.938, .885), (.968, .89), (1.0, .895)]) {
      final at = _on(q, v);
      const r = .0017;
      gild(Path()..addOval(Rect.fromCircle(center: at, radius: r * 1.25)));
      for (var k = 0; k < 8; k++) {
        Offset rim(num n, double by) =>
            at + Offset.fromDirection(pi / 8 + n * pi / 4, r * by);
        c.drawPath(
          Path()..addPolygon([rim(k, 1), rim(k + 1, 1), at], true),
          Paint()
            ..color = tint(
              const [0xffffff, 0xb9d3ea, 0xe9f4ff, 0x86a6c4][k % 4],
            ),
        );
      }
    }
  }

  void _shade() {
    // Dark where the upper sinks into the sole and into the lacing.
    for (var k = 0; k < 8; k++) {
      line(
        _curve([for (var i = 0; i <= 10; i++) (i / 10, .02)]),
        .014 - k * .0016,
        const Color(0x0d000008),
      );
    }
  }

  void _badge() {
    // On the quarter, below the ankle.
    final at = _on(.745, .62);
    c
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(_turned ? -1 : 1, -1);
    _mark(
      Offset.zero,
      .0118,
      color: tier == 7 ? tint(look.ink) : null,
      shine: tier >= 6 && !_pale,
    );
    c.restore();
  }

  // ── The sole ──────────────────────────────────────────────────────────
  static const double _long = .310, _tall = .034;

  Path _strip(List<(double, double)> a, List<(double, double)> b) {
    Iterable<Offset> run(List<(double, double)> at) sync* {
      for (var k = 0; k <= 80; k++) {
        final u = at.first.$1 + (at.last.$1 - at.first.$1) * k / 80;
        var i = 0;
        while (i < at.length - 2 && u > at[i + 1].$1) {
          i++;
        }
        final t = (u - at[i].$1) / (at[i + 1].$1 - at[i].$1);
        final s = t * t * (3 - 2 * t);
        yield Offset(
          u * _long,
          (at[i].$2 + (at[i + 1].$2 - at[i].$2) * s) * _tall,
        );
      }
    }

    return Path()..addPolygon([...run(a), ...run(b).toList().reversed], true);
  }

  void _wall() {
    const all = Rect.fromLTRB(-.01, -.004, .32, .045);
    final foam = tint(_foam);
    final trim = tint(look.trim);
    fill(
      Path()..addRect(all),
      white,
      shader: ui.Gradient.linear(const Offset(0, .034), const Offset(0, .008), [
        foam,
        Color.lerp(foam, _black ? Colors.black : tint(0x8c98aa), .28)!,
      ]),
    );
    Path facet(List<(double, double)> at) =>
        poly([for (final (u, h) in at) (u * _long, h * _tall)]);
    // The foam is cut in planes: lit above, dark below.
    final shadow = Colors.black.withValues(alpha: _black ? .45 : .13);
    for (final plane in const [
      [(.12, .28), (.19, .58), (.47, .50), (.52, .28)],
      [(.66, .28), (.73, .56), (1.03, .50), (1.03, .28)],
      [(.30, 1.05), (.37, .74), (.50, .84), (.55, 1.05)],
    ]) {
      fill(facet(plane), shadow);
    }
    if (tier == 8) {
      // The fire runs round the shoe here too, hottest at the heel.
      final fire = _strip(
        const [(-.03, .52), (.3, .50), (.6, .56), (1.03, .70)],
        const [(-.03, .575), (.3, .56), (.6, .63), (1.03, .80)],
      );
      Shader run(double alpha) => ui.Gradient.linear(
        Offset.zero,
        const Offset(_long, 0),
        [
          for (var k = 0; k <= 6; k++)
            _KitPainter._fire(.12 + .82 * k / 6, alpha),
        ],
        [for (var k = 0; k <= 6; k++) k / 6],
      );
      if (!foil) {
        c.drawPath(
          fire,
          Paint()
            ..shader = run(.55)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .003),
        );
      }
      c.drawPath(fire, Paint()..shader = run(foil ? .5 : 1));
    } else if (tier == 7) {
      final ray = _strip(
        const [(-.03, .52), (.3, .48), (.6, .56), (1.03, .56)],
        const [(-.03, .60), (.3, .56), (.6, .65), (1.03, .68)],
      );
      line(ray, .002, trim.withValues(alpha: .5), blur: .002);
      gild(ray, color: foil ? null : trim);
    } else {
      // A cradle holds the heel; a wedge below it takes the landing.
      final color = _pale ? trim : tint(tier == 2 ? look.second : look.top);
      final cradle = facet(const [
        (.60, 1.1), (.665, .70), (.76, .62), (.80, .78), (1.03, .66), //
        (1.03, 1.1),
      ]);
      fill(cradle, color);
      final wedge = facet(const [
        (.70, .28), (.75, .46), (.86, .42), (.89, .53), (1.03, .49), //
        (1.03, .28),
      ]);
      fill(wedge, _pale ? tint(look.second) : trim);
      for (final path in [cradle, wedge]) {
        tier >= 3 ? thread(path, .0009) : line(path, .0008, trim);
      }
    }
    // Sculpted lines in the foam.
    final groove = Colors.black.withValues(alpha: _black ? .55 : .20);
    final lit = white.withValues(alpha: _black ? .10 : .65);
    void cut(Path path, [double wide = .0011]) {
      line(path.shift(const Offset(0, -.0008)), wide, lit);
      line(path, wide, groove);
    }

    Path along(double Function(double u) at, double from, double to) =>
        Path()..addPolygon([
          for (var k = 0; k <= 80; k++)
            Offset(
              (from + (to - from) * k / 80) * _long,
              at(from + (to - from) * k / 80) * _tall,
            ),
        ], false);
    switch (finish.shape) {
      case 'Dash':
        for (var k = 0; k < 5; k++) {
          cut(
            along((u) => .40 + .07 * k + .10 * (u - .1), .06 + .05 * k, .44),
            .0009,
          );
        }
      case 'Pivot':
        for (var k = 0; k < 13; k++) {
          final u = .10 + k * .026;
          cut(
            Path()..addPolygon([
              Offset(u * _long, .33 * _tall),
              Offset((u - .008) * _long, .60 * _tall),
              Offset((u + .006) * _long, .84 * _tall),
            ], false),
          );
        }
      case 'Glide':
        for (var k = 0; k < 3; k++) {
          cut(
            along((u) => .46 + .13 * k + .09 * sin(u * 13 + k * .5), .04, .72),
          );
        }
      default:
        for (var k = 0; k < 16; k++) {
          final u = .06 + k * .040;
          cut(
            Path()..addPolygon([
              Offset(u * _long, .32 * _tall),
              Offset(u * _long, .86 * _tall),
            ], false),
            .0013,
          );
        }
    }
    // The plate that keeps the arch from twisting.
    if (tier >= 4) {
      final plate = _strip(
        const [(.47, .28), (.53, .28), (.62, .28), (.68, .28)],
        const [(.47, .30), (.53, .84), (.60, .84), (.68, .30)],
      );
      _carbon(plate, .0042);
      thread(plate, .0009);
    }
    // The rubber, and the line where it is glued on. It climbs over the
    // toes, and grips the side the foot pushes off from.
    final gum = tint(_gum);
    final sole = facet(const [
      (-.03, -.2), (1.03, -.2), (1.03, .27), (.30, .27), (.255, .40), //
      (.135, .40), (.075, 1.1), (-.03, 1.1),
    ]);
    if (foil) c.drawPath(sole, Paint()..color = Colors.black);
    fill(
      sole,
      white,
      shader: ui.Gradient.linear(const Offset(0, .75 * _tall), Offset.zero, [
        gum,
        Color.lerp(gum, Colors.black, .30)!,
      ]),
    );
    line(sole, .0007, const Color(0x60000000));
    for (var k = 0; k < 74; k++) {
      final x = k * .0043;
      line(
        poly([(x, -.004), (x, .15 * _tall)], close: false),
        .0009,
        const Color(0x38000000),
      );
    }
  }

  /// Woven carbon inside [shape], as on the rackets.
  void _carbon(Path shape, double tow) {
    c
      ..save()
      ..clipPath(shape);
    final box = shape.getBounds();
    c.drawRect(
      box,
      Paint()..color = foil ? const Color(0xff101216) : tint(0x15171c),
    );
    final rows = (box.height / tow).ceil() + 1;
    final cols = (box.width / tow).ceil() + 1;
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final across = (x + y) % 4 < 2;
        final cell = Rect.fromLTWH(
          box.left + x * tow,
          box.top + y * tow,
          tow * .94,
          tow * .94,
        );
        c.drawRect(
          cell,
          Paint()
            ..shader = ui.Gradient.linear(
              cell.topLeft,
              across ? cell.topRight : cell.bottomLeft,
              foil
                  ? const [
                      Color(0xff08090b),
                      Color(0xff2c3038),
                      Color(0xff08090b),
                    ]
                  : const [
                      Color(0xff16181d),
                      Color(0xff3c414b),
                      Color(0xff16181d),
                    ],
              const [0, .5, 1],
            ),
        );
      }
    }
    c.restore();
  }

  void _tread() {
    const all = Rect.fromLTRB(-.09, -.062, .22, .062);
    final gum = tint(_gum);
    fill(Path()..addRect(all), Color.lerp(gum, Colors.black, .12)!);
    // Herringbone that grips whichever way the foot pushes.
    for (var row = 0; row < 38; row++) {
      final x = -.092 + row * .0082;
      line(
        Path()..addPolygon([
          for (var k = 0; k <= 18; k++)
            Offset(x + (k.isEven ? 0 : .0052), -.063 + k * .007),
        ], false),
        .0030,
        Color.lerp(gum, white, .16)!,
      );
      line(
        Path()..addPolygon([
          for (var k = 0; k <= 18; k++)
            Offset(x + .0036 + (k.isEven ? 0 : .0052), -.063 + k * .007),
        ], false),
        .0012,
        Color.lerp(gum, Colors.black, .45)!,
      );
    }
    // The point it turns on, under the ball of the foot.
    const ball = Offset(.112, 0);
    for (var k = 3; k > 0; k--) {
      final r = .0075 * k;
      fill(
        Path()..addOval(Rect.fromCircle(center: ball, radius: r)),
        k.isOdd ? Color.lerp(gum, Colors.black, .42)! : gum,
      );
    }
    fill(
      Path()..addOval(Rect.fromCircle(center: ball, radius: .003)),
      tint(look.trim),
    );
    // The arch, with the mark of the house.
    final arch = Path()
      ..moveTo(-.012, -.07)
      ..quadraticBezierTo(.012, 0, -.012, .07)
      ..lineTo(.072, .07)
      ..quadraticBezierTo(.048, 0, .072, -.07)
      ..close();
    if (tier >= 4) {
      _carbon(arch, .0052);
    } else {
      fill(arch, tint(_foam == 0xf6f9fc ? look.second : look.top));
    }
    if (tier >= 3) {
      thread(arch, .0016);
    } else {
      line(arch, .0018, tint(look.trim));
    }
    c
      ..save()
      ..translate(.030, 0)
      ..scale(1, -1);
    _mark(
      Offset.zero,
      .0165,
      color: tier >= 4 ? white : null,
      shine: tier >= 6,
    );
    c.restore();
  }

  void _tongue() {
    const all = Rect.fromLTRB(-.034, -.02, .034, .13);
    _satin(all);
    final cloth = tier >= 7
        ? tint(play == _Play.line && tier == 7 ? 0xdfe4ea : 0x0b0d12)
        : _pale
        ? tint(look.foot)
        : Color.lerp(tint(look.top), Colors.black, .18)!;
    fill(Path()..addRect(all), cloth);
    if (!foil) {
      for (var k = 0; k < 40; k++) {
        line(
          poly([(-.034, k * .0024), (.034, k * .0024)], close: false),
          .0009,
          Colors.black.withValues(alpha: _pale ? .06 : .22),
        );
      }
      // The laces throw their shade on it.
      fill(
        Path()..addRect(const Rect.fromLTRB(-.034, 0, .034, .078)),
        const Color(0x30000008),
      );
    }
    if (finish.dials) {
      // Moulded ribs under the cable. The strap has the mark.
      for (var k = 0; k < 7; k++) {
        final y = .004 + k * .0105;
        final rib = poly([
          (-.021, y + .007), (0, y), (.021, y + .007), //
          (.021, y + .012), (0, y + .005), (-.021, y + .012),
        ]);
        fill(rib, Color.lerp(cloth, _pale ? Colors.black : white, .13)!);
        line(rib, .0005, const Color(0x50000008));
      }
      thread(poly(const [(-.0175, .108), (.0175, .108)], close: false), .0012);
      return;
    }
    // The label at its free end, with the mark: seen from ahead, so turned.
    const middle = .101;
    final label = poly(const [
      (-.0175, middle - .0115), (.0215, middle - .0115), //
      (.0175, middle + .0115), (-.0215, middle + .0115),
    ]);
    fill(label, tier >= 7 ? tint(0x050609) : tint(look.second));
    if (tier >= 3) {
      thread(label, .0010);
    } else {
      line(label, .0010, tint(look.trim));
    }
    c
      ..save()
      ..translate(0, middle)
      ..scale(-1, -1);
    _mark(
      Offset.zero,
      .0088,
      color: tint(look.second).computeLuminance() > .5 && tier < 7
          ? tint(look.ink)
          : white,
      shine: tier >= 5,
    );
    c.restore();
  }

  // ── Strap, cable and dials ────────────────────────────────────────────
  void _closure() {
    // The strap, squeezed along its length, as seen from ahead.
    const strap = ShoeSheet.strap;
    _region(
      Rect.fromCenter(
        center: Offset(strap.x, strap.y),
        width: .072,
        height: .036,
      ),
      Offset(strap.x, strap.y),
      () {
        c.scale(-ShoeSheet.squeeze, -1);
        const all = Rect.fromLTRB(-.07, -.02, .07, .02);
        final band = Path()..addRect(all);
        final body = tier >= 7
            ? tint(play == _Play.line && tier == 7 ? 0x1b2230 : 0x101218)
            : tint(look.second);
        _satin(all);
        _cover(band, body);
        fill(
          band,
          white,
          shader: ui.Gradient.linear(
            const Offset(0, -.015),
            const Offset(0, .015),
            const [Color(0x30000000), Color(0x26ffffff)],
          ),
        );
        // Slanted blades at both ends, in the colour of the series.
        for (final s in [1.0, -1.0]) {
          for (var k = 0; k < 3; k++) {
            final x = .022 + k * .0072, w = .0042 - k * .0011;
            _cover(
              poly([
                (s * x, -.016), (s * (x + w), -.016), //
                (s * (x + w + .008), .016), (s * (x + .008), .016),
              ]),
              tint(look.trim, 1 - .22 * k),
            );
          }
        }
        for (final y in [-.0128, .0128]) {
          final edge = poly([(-.07, y), (.07, y)], close: false);
          tier >= 3
              ? thread(edge, .0009)
              : line(edge, .0009, tint(look.trim, .8));
        }
        _mark(
          Offset.zero,
          .0098,
          color: body.computeLuminance() > .5 ? tint(look.ink) : white,
          shine: tier >= 5,
        );
      },
    );
    // Steel cable.
    c.drawRect(
      Rect.fromCenter(
        center: Offset(ShoeSheet.cable.x, ShoeSheet.cable.y),
        width: .068,
        height: .034,
      ),
      Paint()..color = foil ? const Color(0xff6a727c) : const Color(0xffaab3bf),
    );
    const dial = ShoeSheet.dial;
    _region(
      Rect.fromCenter(
        center: Offset(dial.x, dial.y),
        width: .072,
        height: .080,
      ),
      Offset(dial.x, dial.y),
      _dial,
    );
  }

  /// A dial from its middle out: the cap with the mark, a ring of metal, the
  /// grip and the foot it stands on.
  void _dial() {
    double at(double k) {
      final n = k.floor(), r = ShoeLast.rings;
      return (n + 1 < r.length ? r[n] + (r[n + 1] - r[n]) * (k - n) : r[n]) *
          ShoeLast.turned;
    }

    Path disc(double r) =>
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
    _cover(
      Path()..addRect(const Rect.fromLTRB(-.04, -.045, .04, .045)),
      const Color(0xff0d0f14),
    );
    // The foot, and the shade the grip throws on it.
    _cover(disc(at(9)), const Color(0xff171a22));
    line(disc(at(7.6)), .0010, tint(look.trim));
    _cover(disc(at(6.6)), const Color(0xff050609));
    // Grip: ridges that match the form.
    _cover(disc(at(5.6)), const Color(0xff262b36));
    if (!foil) {
      for (var k = 0; k < ShoeLast.grips; k++) {
        final a = 2 * pi * k / ShoeLast.grips;
        final way = Offset(cos(a), sin(a));
        c.drawLine(
          way * at(2.8),
          way * at(5.4),
          _pen(.0011, const Color(0xff56606f), 0),
        );
      }
    }
    // A bevelled ring of metal round the cap.
    gild(disc(at(2.5)), color: tier < 3 && !foil ? tint(0xb9c3cf) : null);
    _cover(disc(at(1.25)), const Color(0xff0b0d13));
    if (!foil) {
      c.drawPath(
        disc(at(1.2)),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(-at(1), at(1)),
            Offset(at(1), -at(1)),
            const [Color(0xff333b4a), Color(0xff0a0c11)],
          ),
      );
    }
    c
      ..save()
      ..scale(1, -1);
    _mark(Offset.zero, at(1) * .80, color: white, shine: tier >= 5);
    c.restore();
  }
}
