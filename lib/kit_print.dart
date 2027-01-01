part of 'main.dart';

/// A nation's flag cut from its emoji, square at the corners as it is sewn
/// on a shirt, with the two colours that lead in it.
class _FlagArt {
  _FlagArt(this.image, this.first, this.second);
  final ui.Image image;
  final Color first, second;

  static final _made = <String, _FlagArt?>{};
  static final _wanted = <String>{};

  /// Tells each time a flag asked for with [of] is ready.
  static final arrivals = ValueNotifier(0);

  static bool ready(String nation) =>
      nation.isEmpty || _made.containsKey(nation);

  /// The flag of [nation]. The first time it is only sent for: null until
  /// then, and for good where the system has no picture of it.
  static _FlagArt? of(String nation) {
    if (!ready(nation) && _wanted.add(nation)) unawaited(_cut(nation));
    return _made[nation];
  }

  static Future<void> _cut(String nation) async {
    _FlagArt? art;
    try {
      art = await _read(nation);
    } catch (_) {
      // Without its flag a shirt still has all the rest.
    }
    _made[nation] = art;
    arrivals.value++;
  }

  static Future<_FlagArt?> _read(String nation) async {
    const side = 400;
    final glyph = TextPainter(
      text: TextSpan(
        text: _flag(nation),
        style: const TextStyle(fontSize: 260),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final recorder = ui.PictureRecorder();
    glyph.paint(
      Canvas(recorder),
      Offset((side - glyph.width) / 2, (side - glyph.height) / 2),
    );
    final picture = recorder.endRecording();
    final whole = await picture.toImage(side, side);
    picture.dispose();
    final data = await whole.toByteData();
    if (data == null) return null;
    // Where the flag itself is, past its waves and rounded corners.
    var left = side, right = -1, top = side, bottom = -1;
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        if (data.getUint8(4 * (y * side + x) + 3) < 200) continue;
        left = min(left, x);
        right = max(right, x);
        top = min(top, y);
        bottom = max(bottom, y);
      }
    }
    if (right - left < 60 || bottom - top < 30) return null;
    final seen = Rect.fromLTRB(left + .0, top + .0, right + 1, bottom + 1);
    final cut = Rect.fromCenter(
      center: seen.center,
      width: min(seen.width * .92, seen.height * .76 * 1.6),
      height: seen.height * .76,
    );
    // Leading colours, by how much of the flag they fill.
    final share = <int, (int, int, int, int)>{};
    for (var y = cut.top.ceil(); y < cut.bottom; y += 2) {
      for (var x = cut.left.ceil(); x < cut.right; x += 2) {
        final i = 4 * (y * side + x);
        final r = data.getUint8(i),
            g = data.getUint8(i + 1),
            b = data.getUint8(i + 2);
        share.update(
          r >> 6 << 4 | g >> 6 << 2 | b >> 6,
          (s) => (s.$1 + r, s.$2 + g, s.$3 + b, s.$4 + 1),
          ifAbsent: () => (r, g, b, 1),
        );
      }
    }
    final colors = [
      for (final s
          in share.values.toList()..sort((a, b) => b.$4.compareTo(a.$4)))
        Color.fromARGB(255, s.$1 ~/ s.$4, s.$2 ~/ s.$4, s.$3 ~/ s.$4),
    ];
    // A shirt leads with colour, not with white or black.
    final strong = colors.take(4).where((c) {
      final hsv = HSVColor.fromColor(c);
      return hsv.saturation > .4 && hsv.value > .3;
    });
    final first = strong.firstOrNull ?? colors.first;
    double apart(Color c) =>
        (c.r - first.r).abs() + (c.g - first.g).abs() + (c.b - first.b).abs();
    final second = colors.skip(0).where((c) => apart(c) > .7).firstOrNull;
    final flat = _CasePainter._picture(
      const Size(240, 160),
      1,
      (c) => c.drawImageRect(
        whole,
        cut,
        const Rect.fromLTWH(0, 0, 240, 160),
        Paint()..filterQuality = FilterQuality.medium,
      ),
    );
    whole.dispose();
    return _FlagArt(flat, first, second ?? white);
  }
}

/// The colours of one kit: its ground from collar to hem, the second cloth,
/// the trim, the marks on it, the shorts, and the thread of its piping.
class _KitLook {
  const _KitLook(
    this.top,
    this.foot,
    this.second,
    this.trim,
    this.ink,
    this.shorts,
  );
  final int top, foot, second, trim, ink, shorts;

  /// Force, Line and Endure of each series, in step with [_Make._range].
  static const range = [
    [_KitLook(0x3b4a60, 0x2c394c, 0x263243, 0xe2e8f0, 0xf4f8ff, 0x1c2533)],
    [
      _KitLook(0x0f6d5b, 0x07443a, 0x063a32, 0x6fe3c6, 0xf5fffb, 0x06352e),
      _KitLook(0xeff4f3, 0xd6e4e1, 0xc9e6de, 0x19b795, 0x0b4a40, 0x0b4a40),
      _KitLook(0xf4f9f7, 0x0e6b59, 0x0b5a4c, 0x2fbf9d, 0x0b4a40, 0x0a4a3f),
    ],
    [
      _KitLook(0x1a3b92, 0x102763, 0xff7a1a, 0xffffff, 0xffffff, 0x0f2358),
      _KitLook(0xff8a2a, 0xf4761a, 0xf6f0e4, 0x14307a, 0x14307a, 0x14307a),
      _KitLook(0x2248b4, 0x17348c, 0xff8432, 0xffe3c8, 0xffffff, 0x15307f),
    ],
    [
      _KitLook(0x5a0a20, 0x25040d, 0x1a0309, 0xff3d5c, 0xffffff, 0x1b050b),
      _KitLook(0xe6ebef, 0xb4bfca, 0x8f9cab, 0xf0405f, 0x3a0d18, 0x2b1118),
      _KitLook(0xb3143a, 0x7a0b26, 0x250610, 0xff8c9c, 0xffffff, 0x25070f),
    ],
    [
      _KitLook(0x0a3472, 0x2fb4f2, 0x072655, 0x8fe2ff, 0xffffff, 0x08244f),
      _KitLook(0xeef7fb, 0xa4dbf4, 0x8ed2f2, 0x2f9fe0, 0x0b3f80, 0x0d3f7f),
      _KitLook(0x1f87cc, 0xe9f9ff, 0x0f5c9e, 0xe6f8ff, 0xffffff, 0x0e4d88),
    ],
    [
      _KitLook(0x2b2725, 0x191615, 0x120f0e, 0xe9b44c, 0xfff0cf, 0x151211),
      _KitLook(0xe9cb8a, 0xc79a48, 0x2a2320, 0x3a2c1c, 0x2a1c0c, 0x231d1a),
      _KitLook(0xc23113, 0x5a1006, 0x2a0a05, 0xffb21e, 0xfff1d0, 0x2a0b06),
    ],
    [
      _KitLook(0x2a1a70, 0x100a36, 0x0c0728, 0xeba58c, 0xffe9df, 0x0f0a30),
      _KitLook(0xd9caff, 0x9a86e6, 0x5b44b0, 0x5a3fb8, 0x2a1866, 0x2a1866),
      _KitLook(0x6b38c4, 0x2b1062, 0x1f0a4c, 0xff9fc0, 0xffeef5, 0x1f0b4a),
    ],
    [
      _KitLook(0x1a2132, 0x0d111b, 0x080b12, 0xd8fe50, 0xf6ffe0, 0x0d111b),
      _KitLook(0xeef1f4, 0xc9d1da, 0x1b2230, 0x9fd40a, 0x151b28, 0x161c29),
      _KitLook(0x20242e, 0x101319, 0x0a0c10, 0xffd166, 0xfff4d8, 0x101319),
    ],
    [_KitLook(0x0d0d10, 0x08080a, 0x0a0a0c, 0xe39a3c, 0xfff1d8, 0x0b0b0d)],
  ];
}

/// Draws the whole sheet of a kit (see [KitSheet]) in metres. Asked for its
/// [foil], it draws only what shines: metal thread bright, satin faint, and
/// the rest black.
class _KitPainter {
  _KitPainter(this.finish, this.c, this.flag, {required this.foil}) {
    var set = false;
    for (final (t, (_, plays)) in _Make._range.indexed) {
      if (t >= _KitLook.range.length) break;
      for (final (p, (base, trim, _)) in plays.indexed) {
        if (base == finish.base && trim == finish.trim && base != 0) {
          tier = t;
          play = _Play.values[p];
          look = _KitLook.range[t][min(p, _KitLook.range[t].length - 1)];
          set = true;
        }
      }
    }
    if (set) return;
    // A team or a rival: its own two colours.
    national = finish.shape == 'National';
    tier = national ? 5 : 0;
    play = _Play.endure;
    final base = national && flag != null
        ? flag!.first.toARGB32() & 0xffffff
        : finish.base;
    final trim = national && flag != null
        ? flag!.second.toARGB32() & 0xffffff
        : finish.trim;
    final light = Color(0xff000000 | base).computeLuminance() > .42;
    int dim(double by) =>
        Color.lerp(
          Color(0xff000000 | base),
          const Color(0xff05070d),
          by,
        )!.toARGB32() &
        0xffffff;
    look = _KitLook(
      base,
      dim(.22),
      dim(.42),
      trim,
      light ? 0x14203a : 0xffffff,
      light ? 0x18202b : dim(.6),
    );
  }

  final Finish finish;
  final Canvas c;
  final _FlagArt? flag;
  final bool foil;
  late final int tier;
  late final _Play play;
  late final _KitLook look;
  bool national = false;

  late var _dice = Random(finish.base * 31 ^ finish.trim);
  double any(double from, double to) => from + (to - from) * _dice.nextDouble();

  /// Once round the shirt, in metres; the middle of the back is half of it.
  static const round = 1 / KitSheet.metre, back = round / 2;
  static const left = -round / 4, right = round * 3 / 4;
  static const tall = KitSheet.shirtHeight;

  Color tint(int color, [double alpha = 1]) =>
      Color(0xff000000 | finish.dyed(color)).withValues(alpha: alpha);

  void draw(double side) {
    c.scale(side);
    c.drawRect(const Rect.fromLTWH(0, 0, 1, 1), Paint()..color = Colors.black);
    _part(
      const Rect.fromLTWH(
        0,
        0,
        1,
        KitSheet.shirtTop + tall * KitSheet.metre + .004,
      ),
      Offset(.25, KitSheet.shirtTop),
      _shirt,
    );
    for (final side in [1, -1]) {
      const s = KitSheet.sleeve, l = KitSheet.leg;
      final sx = s.x + (side > 0 ? 0 : s.apart);
      _part(
        Rect.fromLTWH(sx - .006, s.y - .01, s.wide + .012, s.tall + .024),
        Offset(sx, s.y),
        () => _sleeve(side),
      );
      final lx = l.x + (side > 0 ? 0 : l.apart);
      _part(
        Rect.fromLTWH(lx - .006, l.y - .01, l.wide + .012, l.tall + .024),
        Offset(lx, l.y),
        () => _leg(side),
      );
    }
    Rect spot(({double x, double y}) at) =>
        Rect.fromCenter(center: Offset(at.x, at.y), width: .06, height: .06);
    if (foil) return _satin(spot(KitSheet.shorts));
    c.drawRect(spot(KitSheet.shorts), Paint()..color = tint(look.shorts));
    c.drawRect(
      spot(KitSheet.lining),
      Paint()..color = Color.lerp(tint(look.second), Colors.black, .35)!,
    );
    c.drawRect(spot(KitSheet.blank), Paint()..color = white);
  }

  void _part(Rect clip, Offset origin, void Function() draw) {
    c
      ..save()
      ..clipRect(clip)
      ..translate(origin.dx, origin.dy)
      ..scale(KitSheet.metre);
    draw();
    c.restore();
  }

  // ── Tools ─────────────────────────────────────────────────────────────
  void fill(Path path, Color color, {Shader? shader, double blur = 0}) {
    if (foil) return;
    final paint = Paint()
      ..color = color
      ..shader = shader;
    if (blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    c.drawPath(path, paint);
  }

  Paint _pen(double width, Color color, double blur) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = color;
    if (blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    return paint;
  }

  void line(Path path, double width, Color color, {double blur = 0}) {
    if (!foil) c.drawPath(path, _pen(width, color, blur));
  }

  /// A thread of the class metal: a line that answers the light.
  void thread(Path path, double width, {Color? color, double shine = 1}) {
    final metal = _metal;
    if (foil) {
      c.drawPath(
        path,
        _pen(width, (color ?? metal[2]).withValues(alpha: shine), 0),
      );
    } else {
      c.drawPath(path, _pen(width, color ?? metal[1], 0));
    }
  }

  /// Printed metal: a filled shape that answers the light.
  void gild(Path path, {Color? color}) {
    c.drawPath(path, Paint()..color = color ?? _metal[foil ? 2 : 1]);
  }

  List<Color> get _metal => switch (tier) {
    7 =>
      play == _Play.endure
          ? _classMetal(7)
          : [
              tint(0xf6ffd0), tint(0xc4ee35), tint(0xe2ff7a), //
              tint(0x7d9c12), tint(0xd8fe50),
            ],
    _ => _classMetal(max(1, tier)),
  };

  Path poly(List<(double, double)> at, {bool close = true}) =>
      Path()..addPolygon([for (final (x, y) in at) Offset(x, y)], close);

  Shader down(double from, double to, List<Color> colors, [List<double>? at]) =>
      ui.Gradient.linear(
        Offset(0, from),
        Offset(0, to),
        colors,
        at ?? [for (var k = 0; k < colors.length; k++) k / (colors.length - 1)],
      );

  Rect get _all =>
      const Rect.fromLTRB(left - .01, -.02, right + .01, tall + .02);

  /// The same on the front and on the back; [draw] is told which it is.
  void both(void Function(bool behind) draw) {
    for (final at in [0.0, back]) {
      c
        ..save()
        ..clipRect(Rect.fromLTRB(at - round / 4, -.03, at + round / 4, 1))
        ..translate(at, 0);
      draw(at > 0);
      c.restore();
    }
  }

  void _satin(Rect rect) {
    if (!foil) return;
    // Cloth of the higher series has a sheen of its own.
    final glow = const [0, .03, .05, .06, .09, .08, .13, .11, .03][tier];
    // White cloth is bright enough as it is.
    final white = tint(look.top).computeLuminance() > .5 ? .35 : 1.0;
    c.drawRect(
      rect,
      Paint()..color = Color.fromRGBO(200, 215, 240, glow * white),
    );
  }

  // ── Parts ─────────────────────────────────────────────────────────────
  void _shirt() {
    final all = Path()..addRect(_all);
    _satin(_all);
    fill(all, white, shader: down(0, tall, [tint(look.top), tint(look.foot)]));
    _story(_all, _Part.shirt);
    _cutShirt();
    _finishShirt();
    _marks();
  }

  static const _arm = Rect.fromLTRB(-.02, -.02, .26, .21);
  void _sleeve(int side) {
    _satin(_arm);
    final raglan = finish.shape == 'Raglan' && tier != 2;
    fill(
      Path()..addRect(_arm),
      white,
      shader: down(0, .18, [
        tint(raglan ? look.second : look.top),
        tint(
          raglan
              ? look.second
              : Color.lerp(tint(look.top), tint(look.foot), .4)!.toARGB32() &
                    0xffffff,
        ),
      ]),
    );
    if (!raglan) _story(_arm, _Part.sleeve, side: side);
    const hem = .179;
    // The cuff.
    if (finish.shape == 'Fade' || finish.shape == 'Chevron') {
      for (var k = 0; k < 3; k++) {
        final y = hem - .028 - k * .014;
        fill(
          Path()..addRect(Rect.fromLTRB(-.02, y, .26, y + .008 - k * .002)),
          tint(look.trim, .85 - k * .25),
        );
      }
    }
    fill(
      Path()..addRect(
        Rect.fromLTRB(-.02, hem - (tier == 8 ? .0052 : .012), .26, hem + .001),
      ),
      tier == 8 ? _fire(.62) : tint(look.trim),
    );
    if (tier == 8) {
      fill(
        Path()..addRect(const Rect.fromLTRB(-.02, hem - .055, .26, hem - .005)),
        white,
        shader: down(hem - .055, hem - .005, [_fire(.3, 0), _fire(.4, .42)]),
      );
    } else if (tier >= 3) {
      thread(
        Path()
          ..moveTo(-.02, hem - .0165)
          ..lineTo(.26, hem - .0165),
        .0022,
      );
    }
    // Under the arm and into the shoulder it is darker; inside, darker yet.
    fill(
      Path()..addRect(_arm),
      white,
      shader: ui.Gradient.linear(const Offset(.09, 0), const Offset(.22, 0), [
        const Color(0x00000000),
        const Color(0x55000008),
      ]),
    );
    fill(
      Path()..addRect(const Rect.fromLTRB(-.02, hem + .001, .26, .21)),
      tint(0x05070d, .75),
    );
  }

  static const _thigh = Rect.fromLTRB(-.02, -.02, .34, .30);
  void _leg(int side) {
    _satin(_thigh);
    fill(Path()..addRect(_thigh), tint(look.shorts));
    const hem = .2685;
    c
      ..save()
      ..clipRect(const Rect.fromLTRB(-.02, -.02, .34, hem));
    // A blade that opens down the outer line, in the series' own print.
    final blade = poly([(-.02, .02), (.012, .02), (.075, hem), (-.02, hem)]);
    c
      ..save()
      ..clipPath(blade);
    fill(blade, white, shader: down(0, hem, [tint(look.top), tint(look.foot)]));
    _story(const Rect.fromLTRB(0, 0, .09, hem), _Part.leg, side: side);
    c.restore();
    final edge = poly([(.012, .02), (.075, hem)], close: false);
    if (tier == 8) {
      // Where the fire starts: an ember at the knee.
      for (var k = 0; k < 24; k++) {
        final at = .036 * k / 24;
        fill(
          poly([
            (.012 - at, .02), (.0138 - at, .02), //
            (.0768 - at, hem), (.075 - at, hem),
          ]),
          white,
          shader: _burn(.02, hem, .4, .1, .5 * pow(1 - k / 24, 2.2).toDouble()),
        );
      }
      c.drawPath(
        poly([(.0095, .02), (.0145, .02), (.0775, hem), (.0725, hem)]),
        Paint()..shader = _burn(.02, hem, .5, .12, foil ? .5 : 1),
      );
    } else {
      line(edge, .0045, tint(look.trim));
    }
    if (tier >= 3 && tier < 8) {
      thread(poly([(.019, .02), (.084, hem)], close: false), .0018);
    }
    c.restore();
    line(
      poly([(-.02, hem - .012), (.34, hem - .012)], close: false),
      .0012,
      const Color(0x40000000),
    );
    fill(
      Path()..addRect(_thigh),
      white,
      shader: ui.Gradient.linear(const Offset(.25, 0), const Offset(.32, 0), [
        const Color(0x00000000),
        const Color(0x30000006),
      ]),
    );
    fill(
      Path()..addRect(const Rect.fromLTRB(-.02, hem, .34, .30)),
      tint(0x05070d, .8),
    );
  }

  // ── Stories ───────────────────────────────────────────────────────────
  /// What the series is about, over the ground of one part.
  void _story(Rect area, _Part part, {int side = 1}) {
    if (national) return _banner(area, part);
    if (part == _Part.shirt && tier != 2 && tier != 8) {
      _undertone(area);
      return _spare(() => _tell(area, part, side));
    }
    _tell(area, part, side);
  }

  /// The broad tones under a pattern, which run on behind the mark.
  void _undertone(Rect area) {
    if (tier == 3 && play == _Play.endure) {
      both(
        (_) => fill(
          poly([(-.4, .60), (-.4, .37), (.4, .16), (.4, .60)]),
          tint(look.second),
        ),
      );
    } else if (tier == 5 && play != _Play.line) {
      fill(
        Path()..addRect(area),
        white,
        shader: down(area.bottom * .5, area.bottom, [
          tint(0xff6a10, 0),
          tint(0xff6a10, .42),
        ]),
      );
    }
  }

  /// Draws a pattern that fades away round the name and the mark on the back,
  /// so nothing runs through them.
  void _spare(void Function() draw) {
    c.saveLayer(_all, Paint());
    draw();
    final gone = Paint()
      ..blendMode = BlendMode.dstOut
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .010);
    c
      ..drawPath(
        Path.combine(
          PathOperation.union,
          Path()..addRRect(
            RRect.fromLTRBR(
              back - .175,
              .078,
              back + .175,
              .188,
              const Radius.circular(.03),
            ),
          ),
          Path()..addOval(
            Rect.fromCircle(
              center: const Offset(back, _markAt),
              radius: _markSize * 1.5,
            ),
          ),
        ),
        gone,
      )
      ..restore();
  }

  /// Where the mark sits on the back, just above the shorts, and its size.
  static const _markAt = .468, _markSize = .036;

  void _tell(Rect area, _Part part, int side) {
    switch (tier) {
      case 1:
        _jade(area, part);
      case 2:
        _faces(area, part, side);
      case 3:
        _cuts(area, part);
      case 4:
        _ice(area, part);
      case 5:
        _lava(area, part);
      case 6:
        _night(area, part);
      case 7:
        _light(area, part);
      case 8:
        _eclipse(area, part);
      default:
        if (part == _Part.shirt) {
          // Plain cloth, one quiet band across the chest.
          both(
            (_) => fill(
              poly([(-.4, .235), (.4, .235), (.4, .262), (-.4, .262)]),
              tint(look.second, .55),
            ),
          );
        }
    }
  }

  Path _wander(Offset at, double way, double step, int count, double bend) {
    final path = Path()..moveTo(at.dx, at.dy);
    var o = at, turn = way;
    for (var k = 0; k < count; k++) {
      turn += any(-bend, bend) + (way - turn) * .3;
      final next = o + Offset.fromDirection(turn, step * any(.6, 1.4));
      final half = (o + next) / 2;
      path.quadraticBezierTo(o.dx, o.dy, half.dx, half.dy);
      o = next;
    }
    return path;
  }

  /// Jade marble: clouds in the stone and veins that wander down it.
  void _jade(Rect area, _Part part) {
    final many = area.width / .06;
    final pale = play == _Play.force ? 0x9ff5dd : 0x0f8a70;
    for (var k = 0; k < many; k++) {
      final path = _wander(
        Offset(any(area.left, area.right), any(-.08, area.bottom * .7)),
        any(.7, 1.2),
        .055,
        9,
        .5,
      );
      final strong = play == _Play.line ? .5 : 1.0;
      line(path, any(.02, .05), tint(pale, .13 * strong), blur: .012);
      line(path, any(.003, .007), tint(pale, .30 * strong), blur: .0022);
      line(path, any(.0008, .0016), tint(pale, .85 * strong));
      if (k % 3 == 0) thread(path, .0009, shine: .7);
    }
  }

  /// Two faces: one colour meets the other on a slant that never closes.
  void _faces(Rect area, _Part part, int side) {
    final other = tint(look.second);
    switch (part) {
      case _Part.shirt:
        // Endure is parted front from back; the others left from right.
        if (play == _Play.endure) {
          const a = round / 4;
          fill(
            poly([
              (a - .035, -.05), (a + round / 2 + .035, -.05), //
              (a + round / 2 - .03, .6), (a + .03, .6),
            ]),
            other,
          );
          both((behind) {
            // Higher on the back, clear of the mark there.
            if (behind) c.translate(0, -.085);
            fill(
              poly([(-.4, .30), (.4, .47), (.4, .505), (-.4, .335)]),
              tint(look.trim, .9),
            );
            fill(
              poly([(-.4, .352), (.4, .522), (.4, .53), (-.4, .360)]),
              tint(look.trim, .55),
            );
          });
          return;
        }
        void halves(void Function() draw) {
          for (final (at, way) in [(0.0, 1.0), (back, -1.0)]) {
            c
              ..save()
              ..clipRect(Rect.fromLTRB(at - round / 4, -.05, at + round / 4, 1))
              ..translate(at, 0)
              ..scale(way, 1);
            draw();
            c.restore();
          }
        }

        // From the right shoulder of the wearer down to the left hip.
        halves(
          () => fill(
            poly([(-.078, -.05), (-.4, -.05), (-.4, .62), (.155, .62)]),
            other,
          ),
        );
        void slant(double aside, double wide, Color color) => line(
          poly([(-.078 + aside, -.05), (.155 + aside, .62)], close: false),
          wide,
          color,
        );
        _spare(
          () => halves(() {
            slant(0, play == _Play.force ? .013 : .005, tint(look.trim));
            if (play == _Play.force) {
              for (var k = 1; k < 5; k++) {
                slant(
                  .012 + .017 * k,
                  .0062 - .0012 * k,
                  tint(look.second, 1 - .16 * k),
                );
              }
            } else {
              for (var k = 1; k < 3; k++) {
                slant(-.013 * k, .0016, tint(look.top));
              }
            }
          }),
        );
      case _Part.sleeve:
        // Each arm wears the colour of the other side.
        if (play == _Play.endure ? true : side > 0) {
          fill(Path()..addRect(area), other);
        }
      case _Part.leg:
        fill(Path()..addRect(area), other);
    }
  }

  /// Cuts of a blade, thicker toward the hem, all on one slant.
  void _cuts(Rect area, _Part part) {
    final many = (area.width * (part == _Part.shirt ? 52 : 40)).round();
    const way = Offset(.56, -.83), across = Offset(.83, .56);
    if (play == _Play.endure && part == _Part.shirt) {
      // The edge of the dark half, cut away in one stroke.
      both((_) {
        line(
          poly([(-.4, .37), (.4, .16)], close: false),
          .004,
          tint(look.trim),
        );
        thread(poly([(-.4, .380), (.4, .170)], close: false), .0016);
      });
    }
    for (var k = 0; k < many; k++) {
      final t = pow(_dice.nextDouble(), .55).toDouble();
      final o = Offset(
        any(area.left - .05, area.right),
        area.top +
            (area.height + .06) * (part == _Part.shirt ? .35 + .7 * t : t),
      );
      final long = any(.05, .24) * (play == _Play.force ? 1.15 : .9);
      final wide =
          any(.002, .013) *
          (play == _Play.force
              ? 1.2
              : play == _Play.line
              ? .75
              : .8);
      final a = o - way * (long * .5), b = o + way * (long * .5);
      final path = Path()
        ..addPolygon([
          a,
          o + across * wide - way * (long * .12),
          b,
          o - across * (wide * .25),
        ], true);
      final kind = k % 5;
      if (kind == 0) {
        gild(path, color: foil ? null : tint(look.trim));
      } else {
        fill(
          path,
          white,
          shader: ui.Gradient.linear(a, b, [
            tint(kind == 1 ? look.second : look.trim, .05),
            tint(kind == 1 ? look.second : look.trim, kind == 1 ? .9 : .8),
          ]),
        );
      }
    }
  }

  /// Melting ice: facets that show at the hem and thin out upward.
  void _ice(Rect area, _Part part) {
    const cell = .062;
    final wide = (area.width / cell).ceil(), high = (area.height / cell).ceil();
    final knots = [
      for (var y = 0; y <= high; y++)
        for (var x = 0; x <= wide; x++)
          Offset(
            area.left + (x + (x % wide == 0 ? 0 : any(-.42, .42))) * cell,
            area.top + (y + any(-.42, .42)) * cell,
          ),
    ];
    for (var y = 0; y < high; y++) {
      for (var x = 0; x < wide; x++) {
        final k = y * (wide + 1) + x, d = k + wide + 1;
        for (final f in [
          [k, k + 1, d],
          [k + 1, d + 1, d],
        ]) {
          final middle = (knots[f[0]] + knots[f[1]] + knots[f[2]]) / 3;
          final low = ((middle.dy - area.top) / area.height).clamp(.0, 1.0);
          final show = part == _Part.shirt ? ease(.26, .8, low) : .3 + .6 * low;
          final bright = _dice.nextDouble();
          final path = Path()..addPolygon([for (final n in f) knots[n]], true);
          fill(
            path,
            (bright > .5 ? white : tint(look.second)).withValues(
              alpha: show * (bright - .5).abs() * 1.15,
            ),
          );
          if (bright > .3) {
            line(path, .0009, white.withValues(alpha: .55 * show));
          }
          if (bright > .72 && show > .15) {
            thread(
              Path()
                ..moveTo(knots[f[0]].dx, knots[f[0]].dy)
                ..lineTo(knots[f[1]].dx, knots[f[1]].dy),
              .0013,
              color: foil ? null : white.withValues(alpha: show),
              shine: show,
            );
          }
        }
      }
    }
  }

  /// Forged carbon with gold running in its cracks, hottest at the hem.
  void _lava(Rect area, _Part part) {
    // Chips of the forging.
    for (var k = 0; k < area.width * area.height * 1500; k++) {
      final o = Offset(any(area.left, area.right), any(area.top, area.bottom));
      final way = Offset.fromDirection(any(0, pi), any(.008, .022));
      final side = Offset.fromDirection(way.direction + any(.6, 1.6), .009);
      fill(
        Path()..addPolygon([o, o + way, o + way + side, o + side * .7], true),
        (k.isEven ? white : Colors.black).withValues(alpha: any(.02, .085)),
      );
    }
    final hot = play == _Play.line ? 0x4a2c12 : 0xff6a10;
    final heart = play == _Play.line ? 0x1c120b : look.trim;
    void crack(Offset at, double way, int count, double wide) {
      final path = Path()..moveTo(at.dx, at.dy);
      var o = at;
      for (var k = 0; k < count; k++) {
        o += Offset.fromDirection(way + any(-1, 1), any(.010, .024));
        path.lineTo(o.dx, o.dy);
        if (wide > .0014 && k % 4 == 2) {
          crack(o, way + (k % 8 == 2 ? .85 : -.85), count ~/ 2, wide * .56);
        }
      }
      line(path, wide * 5, tint(hot, .30), blur: wide * 2.2);
      line(path, wide * 1.7, tint(hot, .9));
      thread(path, wide, color: foil ? null : tint(heart));
    }

    final many = (area.width / .105).round();
    for (var k = 0; k < many; k++) {
      crack(
        Offset(
          area.left + area.width * (k + any(.2, .8)) / many,
          area.bottom + .01,
        ),
        -pi / 2 + any(-.3, .3),
        part == _Part.shirt ? 13 + k % 3 * 5 : 8,
        play == _Play.line ? .0020 : .0030,
      );
    }
  }

  /// Night sky: stars thick along one slanted band, and a few of them tied
  /// into a figure in metal.
  void _night(Rect area, _Part part) {
    final star = play == _Play.line ? 0x4a2fa8 : 0xfff3ea;
    if (part == _Part.shirt) {
      both((_) {
        for (final (wide, alpha) in [(.12, .16), (.05, .22)]) {
          line(
            poly([(-.4, .55), (.4, .19)], close: false),
            wide,
            tint(play == _Play.line ? 0xffffff : look.trim, alpha),
            blur: .03,
          );
        }
      });
    }
    for (var k = 0; k < area.width * area.height * 2300; k++) {
      final x = any(area.left, area.right);
      final band = .55 - .45 * (((x + round / 4) % (round / 2)));
      final y = part == _Part.shirt && k % 3 > 0
          ? band + any(-1, 1) * any(0, .10)
          : any(area.top, area.bottom);
      final size = pow(_dice.nextDouble(), 5) * .0021 + .0005;
      final dot = Path()
        ..addOval(Rect.fromCircle(center: Offset(x, y), radius: size));
      if (size > .0014) {
        gild(dot, color: tint(star));
      } else {
        fill(dot, tint(star, any(.35, .95)));
      }
    }
    if (part != _Part.shirt) return;
    both((behind) {
      if (behind) c.translate(0, -.085);
      const figure = [
        (-.21, .47), (-.12, .395), (-.045, .425), (.03, .34), //
        (.115, .355), (.20, .265),
      ];
      thread(poly(figure, close: false), .0011, shine: .8);
      thread(
        poly(const [(.03, .34), (.075, .455), (.16, .48)], close: false),
        .0011,
        shine: .8,
      );
      for (final (n, (x, y)) in [...figure, (.075, .455), (.16, .48)].indexed) {
        // Four points, long and slim.
        final r = n % 3 == 0 ? .0125 : .0075, w = r * .16;
        gild(
          poly([
            (x, y - r), (x + w, y - w), (x + r, y), (x + w, y + w), //
            (x, y + r), (x - w, y + w), (x - r, y), (x - w, y - w),
          ]),
        );
      }
    });
  }

  /// A ring of light round the body: one razor line, the glow it throws
  /// on the cloth below, and fine echoes of it that thin out. A Chevron
  /// bends it to a point; on the others it rises toward the heart.
  void _light(Rect area, _Part part) {
    final ray = tint(look.trim);
    if (part == _Part.leg) {
      fill(
        Path()..addRect(area),
        white,
        shader: down(area.height * .35, area.bottom, [
          ray.withValues(alpha: 0),
          ray.withValues(alpha: .75),
        ]),
      );
    }
    if (part != _Part.shirt) return;
    final pointed = finish.shape == 'Chevron';
    double at(double x) {
      if (pointed) {
        final o = ((x + round / 4) % (round / 2) - round / 4).abs();
        return .345 - .120 * o / (round / 4);
      }
      // Over the mark on the back, it swings up.
      final a = 2 * pi * x / round, lift = max(0, -cos(a));
      return .385 - .050 * cos(a) - .075 * sin(a) - .090 * lift * lift;
    }

    // From one height below the line to another, all the way round.
    Path band(double from, double to) {
      const steps = 240;
      final xs = [
        for (var k = 0; k <= steps; k++) left + (right - left) * k / steps,
      ];
      return Path()..addPolygon([
        for (final x in xs) Offset(x, at(x) + from),
        for (final x in xs.reversed) Offset(x, at(x) + to),
      ], true);
    }

    final slim = play == _Play.line;
    // The glow lies on the cloth below the line in many thin coats.
    final reach = slim ? .055 : .125, strength = slim ? .30 : .62;
    const coats = 48;
    for (var k = 0; k < coats; k++) {
      final t = k / coats;
      fill(
        band(reach * t, reach * (t + 1.04 / coats)),
        ray.withValues(alpha: strength * pow(1 - t, 2.2)),
      );
    }
    // A breath of it above.
    if (!slim) {
      line(band(-.004, -.002), .012, ray.withValues(alpha: .35), blur: .010);
    }
    var y = .016;
    for (var k = 0; k < (slim ? 3 : 7); k++) {
      final wide = (slim ? .0016 : .0030) * pow(.82, k);
      fill(
        band(y, y + wide),
        ray.withValues(alpha: .85 * pow(.80, k).toDouble()),
      );
      y += .0105 + .0022 * k;
    }
    gild(
      band(0, slim ? .0034 : .0062),
      color: foil ? null : Color.lerp(ray, white, slim ? 0 : .45),
    );
  }

  /// The light behind the dark, from the last ember (0) to white (1), as on
  /// the racket (see [_Make.corona]).
  Color _fire(double t, [double alpha = 1]) {
    final c = _ember(t, 1);
    return tint(c.toARGB32() & 0xffffff, alpha);
  }

  static Color _ember(double t, [double alpha = 1]) {
    const run = [0x7a3006, 0xd0761a, 0xeda348, 0xffd7a0, 0xfffaf0];
    final at = t.clamp(0.0, 1.0) * (run.length - 1);
    final k = min(at.floor(), run.length - 2);
    return Color.lerp(
      Color(0xff000000 | run[k]),
      Color(0xff000000 | run[k + 1]),
      at - k,
    )!.withValues(alpha: alpha);
  }

  Shader _burn(double from, double to, double low, double high, double alpha) =>
      down(from, to, [
        for (var k = 0; k <= 6; k++) _fire(low + (high - low) * k / 6, alpha),
      ]);

  /// How far from the middle the line of fire runs at a height: in from the
  /// hem to the waist, out under the arm, then over the shoulder to the
  /// collar.
  static double _rim(double y) {
    const at = [
      (-.06, .010), (.0, .064), (.06, .118), (.12, .164), (.18, .190), //
      (.26, .184), (.36, .156), (.46, .168), (.562, .212), (.66, .270),
    ];
    var k = 1;
    while (k < at.length - 3 && y > at[k + 1].$1) {
      k++;
    }
    final (y0, a) = at[k];
    final (y1, b) = at[k + 1];
    final u = (y - y0) / (y1 - y0), wide = y1 - y0;
    final m = (b - at[k - 1].$2) / (y1 - at[k - 1].$1) * wide;
    final n = (at[k + 2].$2 - a) / (at[k + 2].$1 - y0) * wide;
    final u2 = u * u, u3 = u2 * u;
    return a * (2 * u3 - 3 * u2 + 1) +
        m * (u3 - 2 * u2 + u) +
        b * (3 * u2 - 2 * u3) +
        n * (u3 - u2);
  }

  /// The total eclipse: cloth that gives no light back, and round its outer
  /// edge one line of fire, an ember at the hem and white at the collar. Its
  /// glow falls outward only, on black cut stone with fire in a few seams.
  void _eclipse(Rect area, _Part part) {
    const cell = .058;
    final wide = (area.width / cell).ceil(), high = (area.height / cell).ceil();
    final knots = [
      for (var row = 0; row <= high; row++)
        [
          for (var k = 0; k <= wide; k++)
            Offset(
              area.left + (k + any(-.32, .32)) * cell,
              area.top + (row + any(-.32, .32)) * cell,
            ),
        ],
    ];
    final seams = <Path>[];
    for (var row = 0; row < high; row++) {
      for (var k = 0; k < wide; k++) {
        final a = knots[row][k], b = knots[row][k + 1];
        final d = knots[row + 1][k], e = knots[row + 1][k + 1];
        for (final stone
            in _dice.nextBool()
                ? [
                    [a, b, e],
                    [a, e, d],
                  ]
                : [
                    [a, b, d],
                    [b, e, d],
                  ]) {
          final path = Path()..addPolygon(stone, true);
          final tone = Color.lerp(
            tint(0x09090b),
            tint(0x26262d),
            pow(_dice.nextDouble(), 1.6).toDouble(),
          )!;
          fill(path, tone);
          line(path, .0006, tint(0x3a3a42, .5));
        }
        if (_dice.nextDouble() < .16) {
          seams.add(Path()..addPolygon([a, _dice.nextBool() ? b : d], false));
        }
      }
    }
    for (final seam in seams) {
      line(seam, .006, _fire(.25, .30), blur: .004);
      line(seam, .0010, _fire(.42, .85));
    }
    if (part != _Part.shirt) return;

    const steps = 90, low = -.03, tip = tall + .02;
    // A strip along the line, from so far outside it to so far.
    Path strip(double side, double from, double to) {
      final ys = [
        for (var k = 0; k <= steps; k++) low + (tip - low) * k / steps,
      ];
      return Path()..addPolygon([
        for (final y in ys) Offset(side * (_rim(y) + from), y),
        for (final y in ys.reversed) Offset(side * (_rim(y) + to), y),
      ], true);
    }

    both((_) {
      final ys = [
        for (var k = 0; k <= steps; k++) low + (tip - low) * k / steps,
      ];
      final dark = Path()
        ..addPolygon([
          for (final y in ys) Offset(_rim(y), y),
          for (final y in ys.reversed) Offset(-_rim(y), y),
        ], true);
      fill(
        dark,
        white,
        shader: down(0, tall, [tint(look.top), tint(look.foot)]),
      );
      for (final side in [-1.0, 1.0]) {
        const reach = .075, coats = 40;
        for (var k = 0; k < coats; k++) {
          final t = k / coats;
          fill(
            strip(side, reach * t, reach * (t + 1.04 / coats)),
            white,
            shader: _burn(0, tall, .72, .12, .60 * pow(1 - t, 2.4).toDouble()),
          );
        }
        c.drawPath(
          strip(side, 0, .0052),
          Paint()..shader = _burn(0, tall, 1, .22, foil ? .55 : 1),
        );
      }
    });
  }

  /// Jade tiles in two fine rings of metal, and three tiny diamonds sunk
  /// below them at the throat.
  void _inlay() {
    const top = .0165, foot = .0246, count = 104, step = round / count;
    gild(Path()..addRect(const Rect.fromLTRB(left, top, right, foot)));
    const jade = [0x0a5a47, 0x0f7a60, 0x14906f, 0x0b6a53, 0x23a884];
    for (var k = 0; k < count; k++) {
      final x = left + k * step;
      final tile = Rect.fromLTRB(
        x + .0004,
        top + .0015,
        x + step - .0004,
        foot - .0015,
      );
      final tone = tint(jade[(k * 7 + k ~/ 3) % jade.length]);
      c.drawRect(
        tile,
        Paint()..color = foil ? Color.lerp(Colors.black, tone, .28)! : tone,
      );
      fill(
        Path()..addRect(
          Rect.fromLTRB(tile.left, tile.top, tile.right, top + .0030),
        ),
        const Color(0x50e8fff6),
      );
    }
    for (final x in [-.0125, .0, .0125]) {
      final at = Offset(x, .0365), size = x == 0 ? .0046 : .0036;
      Offset rim(num k, double by) =>
          at + Offset.fromDirection(pi / 8 + k * pi / 4, size * by);
      gild(Path()..addOval(Rect.fromCircle(center: at, radius: size * 1.16)));
      for (var k = 0; k < 8; k++) {
        final tone = tint(
          const [0xffffff, 0xb9d3ea, 0xe9f4ff, 0x86a6c4][k % 4],
        );
        c.drawPath(
          Path()..addPolygon([
            rim(k, 1),
            rim(k + 1, 1),
            rim(k + 1, .5),
            rim(k, .5),
          ], true),
          Paint()..color = tone,
        );
      }
      c.drawPath(
        Path()..addPolygon([for (var k = 0; k < 8; k++) rim(k, .5)], true),
        Paint()..color = tint(0xf4faff),
      );
    }
  }

  /// The team shirt: the two colours of its flag in broad wings.
  void _banner(Rect area, _Part part) {
    if (part != _Part.shirt) return;
    both((_) {
      fill(
        poly([(-.4, .175), (0, .320), (.4, .175), (.4, .6), (-.4, .6)]),
        tint(look.second, .55),
      );
      for (final (at, wide, alpha) in [
        (.0, .030, 1.0),
        (.046, .013, .8),
        (.068, .006, .6),
      ]) {
        fill(
          poly([
            (-.4, .175 + at), (0, .320 + at), (.4, .175 + at), //
            (.4, .175 + at + wide), (0, .320 + at + wide),
            (-.4, .175 + at + wide),
          ]),
          tint(look.trim, alpha),
        );
      }
      thread(poly([(-.4, .169), (0, .314), (.4, .169)], close: false), .0022);
    });
  }

  // ── Cut ───────────────────────────────────────────────────────────────
  /// How the shirt is put together: what its name calls it.
  void _cutShirt() {
    // Eclipse is cut along its line of fire.
    if (national || tier == 8) return;
    // The top series says it with its light alone.
    if (tier == 7 && finish.shape != 'Raglan' && finish.shape != 'Panel') {
      return;
    }
    final bold = switch (play) {
      _Play.force => 1.0,
      _Play.line => .4,
      _Play.endure => .75,
    };
    switch (finish.shape) {
      // Sleeves run up to the collar in the second cloth.
      case 'Raglan':
        both((_) {
          for (final s in [-1.0, 1.0]) {
            final seam = Path()
              ..moveTo(s * .052, -.02)
              ..quadraticBezierTo(s * .135, .055, s * .262, .175);
            if (tier != 2 || play == _Play.endure) {
              fill(
                Path.from(seam)
                  ..lineTo(s * .4, .175)
                  ..lineTo(s * .4, -.02)
                  ..close(),
                tint(look.second),
              );
            }
            line(seam, .0025 + .006 * bold, tint(look.trim));
            if (tier >= 3) {
              thread(seam.shift(Offset(-s * .010, .006)), .0018);
            }
          }
        });
      // An arrow across the chest.
      case 'Chevron':
        both((_) {
          for (final (k, (at, wide)) in [
            (.0, .034 * bold),
            (.034 * bold + .010, .012 * bold),
            (.046 * bold + .019, .005 * bold),
          ].indexed) {
            fill(
              poly([
                (-.4, .178 + at), (0, .30 + at), (.4, .178 + at), //
                (.4, .178 + at + wide), (0, .30 + at + wide),
                (-.4, .178 + at + wide),
              ]),
              tint(look.trim, 1 - .25 * k),
            );
          }
          if (tier >= 3) {
            thread(
              poly([(-.4, .172), (0, .294), (.4, .172)], close: false),
              .0020,
            );
          }
        });
      // A panel under each arm that follows the waist.
      case 'Panel':
        for (final x in [left, round / 4, right]) {
          Path side(double grow) => Path()
            ..moveTo(x - .030 - grow, .10)
            ..cubicTo(
              x - .115 - grow,
              .23,
              x - .040 - grow,
              .36, //
              x - .110 - grow,
              .60,
            )
            ..lineTo(x + .110 + grow, .60)
            ..cubicTo(
              x + .040 + grow,
              .36,
              x + .115 + grow,
              .23, //
              x + .030 + grow,
              .10,
            )
            ..close();
          fill(side(0), tint(look.second));
          line(side(0), .002 + .005 * bold, tint(look.trim));
          if (tier >= 3) thread(side(.0085), .0018);
        }
      // The trim rises from the hem in slanted bars that thin out.
      case 'Fade':
        _spare(() {
          for (var row = 0; row < 9; row++) {
            final y = tall - .012 - row * .0215;
            final high = (.0170 - row * .0018) * (.45 + .55 * bold);
            const step = round / 44;
            for (var k = 0; k < 44; k++) {
              final x = left + k * step + (row.isOdd ? step / 2 : 0);
              final w = step * (.92 - row * .075) * .5;
              fill(
                poly([
                  (x - w + high * .4, y - high),
                  (x + w + high * .4, y - high), //
                  (x + w - high * .4, y), (x - w - high * .4, y),
                ]),
                tint(look.trim, .95 - row * .085),
              );
            }
          }
        });
    }
  }

  // ── Making ────────────────────────────────────────────────────────────
  void _finishShirt() {
    final stitch = Color.lerp(tint(look.foot), Colors.black, .4)!;
    // Shade where cloth meets cloth: under the collar and along the sides.
    fill(
      Path()..addRect(_all),
      white,
      shader: down(.014, .075, const [Color(0x44000008), Color(0x00000000)]),
    );
    for (final x in [left, round / 4, right]) {
      line(
        poly([(x, .1), (x, .6)], close: false),
        .05,
        const Color(0x38000008),
        blur: .02,
      );
      line(poly([(x, .1), (x, .6)], close: false), .0014, stitch);
    }
    // Two rows of stitches hold the hem.
    for (final y in [tall - .016, tall - .012]) {
      line(
        poly([(left, y), (right, y)], close: false),
        .0008,
        stitch.withValues(alpha: .6),
      );
    }
    if (tier >= 5) {
      thread(
        poly([(left, tall - .006), (right, tall - .006)], close: false),
        .004,
        color: tier == 8 ? _fire(.24) : null,
        shine: tier == 8 ? .5 : 1,
      );
    }
    // The collar, a band of rib with an edge of trim.
    fill(
      Path()
        ..addRect(const Rect.fromLTRB(left - .01, -.03, right + .01, .0185)),
      Color.lerp(tint(look.second), tint(look.shorts), .5)!,
    );
    if (tier == 8) return _inlay();
    line(
      poly([(left, .0185), (right, .0185)], close: false),
      .0042,
      tint(look.trim),
    );
    if (tier >= 3) {
      thread(poly([(left, .0245), (right, .0245)], close: false), .0016);
    }
  }

  // ── Marks ─────────────────────────────────────────────────────────────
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
      final tail = n == 10 || n == 11;
      final paint =
          (n >= 12 ? letter : null) ??
          color ??
          (tail && look.ink > 0x888888
              ? (tier == 8 ? tint(look.trim) : const Color(0xffd4ff49))
              : tint(look.ink));
      if (shine) {
        thread(path, size * .012, color: foil ? null : paint, shine: .8);
        gild(path, color: foil ? null : paint);
      } else {
        fill(path, paint);
        line(path, size * .012, paint);
      }
    }
  }

  void _marks() {
    // The nation over the heart, always, whatever the shirt, and the mark of
    // the house across from it: level, as far from the middle, and smaller.
    const aside = .078, chest = .138, wide = .075, high = .050;
    final badge = Rect.fromCenter(
      center: const Offset(aside, chest),
      width: wide,
      height: high,
    );
    final art = flag;
    if (art != null) {
      if (!foil) {
        c.drawRect(
          badge.inflate(.004).shift(const Offset(0, .002)),
          Paint()
            ..color = const Color(0x70000008)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .004),
        );
      }
      final edge = badge.inflate(.0026);
      c.drawRect(
        edge,
        Paint()
          ..color = tier >= 3
              ? _metal[foil ? 2 : 0]
              : (foil ? Colors.black : white),
      );
      if (foil) {
        c.drawRect(badge, Paint()..color = Colors.black);
      } else {
        c.drawImageRect(
          art.image,
          Offset.zero & Size(art.image.width + .0, art.image.height + .0),
          badge,
          Paint()..filterQuality = FilterQuality.medium,
        );
      }
    }
    _mark(const Offset(-aside, chest), .024);
    // As in tournaments: the player's name across the shoulders, the nation's
    // below it and the mark of the house below both. A shirt of nobody in
    // particular has the nation's name alone. Letters stand on the line [y],
    // capitals [high], and shrink to keep within [wide].
    void words(String text, double y, double high, double wide, int spaced) {
      const em = 100.0, capital = em * .66;
      final line = TextPainter(
        text: TextSpan(
          text: text.toUpperCase(),
          style: TextStyle(
            fontFamily: 'Kanit',
            fontSize: em,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            color: foil ? Colors.black : tint(look.ink),
            letterSpacing: spaced + .0,
            // Keeps light letters clear of a light stripe under them.
            shadows: [
              if (!foil && look.ink > 0x888888)
                for (final blur in [6.0, 16.0])
                  Shadow(color: tint(look.shorts, .85), blurRadius: blur),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final long = line.width - spaced;
      final scale = min(high / capital, wide / long);
      c
        ..save()
        ..translate(back, y - (high - capital * scale) / 2)
        ..scale(scale);
      line.paint(
        c,
        Offset(
          -long / 2,
          -line.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        ),
      );
      c.restore();
      line.dispose();
    }

    final nation = _countryNames[finish.nation]?.$1;
    final player = finish.name.trim();
    if (player.isEmpty) {
      if (nation != null) words(nation, .160, .044, .300, 3);
    } else {
      // Clear of the seams that run up to the collar.
      final room = tier == 8 || finish.shape == 'Raglan' ? .285 : .330;
      words(player, .139, .044, room, 2);
      if (nation != null) words(nation, .180, .019, .200, 14);
    }
    // In its own colours; in metal at the top, unless the cloth is so light
    // that the shine would wash it out.
    const at = Offset(back, _markAt);
    final pale = tint(look.top).computeLuminance() > .5;
    if (look.ink > 0x888888) {
      for (final facet in _markFacets) {
        fill(
          Path()..addPolygon([
            for (final (x, y) in facet.shape) at + Offset(x, -y) * _markSize,
          ], true),
          tint(look.shorts, .6),
          blur: .005,
        );
      }
    }
    if (tier >= 6 && !pale) {
      _mark(
        at,
        _markSize,
        color: tint(look.trim, .95),
        letter: tier == 8 ? white : null,
        shine: true,
      );
    } else {
      _mark(at, _markSize);
    }
  }
}

enum _Part { shirt, sleeve, leg }

/// The pictures of real skin, eyes and brows that players wear close up. See
/// tool/anatomy.py.
abstract final class _SkinArt {
  static const _names = [
    'asian-male',
    'asian-female',
    'caucasian-male',
    'caucasian-female',
    'african-male',
    'african-female',
  ];
  static List<ui.Image>? _skins;
  static ui.Image? _small;
  static bool get ready => _skins != null;

  static Future<void> load() async {
    Future<ui.Image> read(String file) async {
      final data = await rootBundle.load('assets/skin/$file');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      return (await codec.getNextFrame()).image;
    }

    final all = await Future.wait([
      for (final name in _names) read('$name.jpg'),
      read('small.png'),
    ]);
    _small = all.removeLast();
    _skins = all;
  }

  /// Draws the strip for [ground] across a sheet [size] wide, below the kit.
  static void lay(Canvas c, int ground, double size) {
    final skin = _skins![ground], small = _small!;
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..blendMode = BlendMode.src;
    final k = size / skin.width;
    c.drawImageRect(
      skin,
      Offset.zero & Size(skin.width + .0, skin.height + .0),
      Rect.fromLTWH(0, size, size, size / 2),
      paint,
    );
    // The eyes, brows and lashes have the corner the head leaves free.
    const wide = 1384.0;
    c.drawImageRect(
      small,
      Rect.fromLTWH(0, 0, wide, small.height + .0),
      Rect.fromLTWH(
        0,
        size + (skin.height - small.height) * k,
        wide * k,
        small.height * k,
      ),
      paint,
    );
  }
}

/// Gets the pictures of real skin ready, before anyone is shown.
Future<void> loadSkins() => _SkinArt.load();

/// The printed sheet of a kit and shoes, made once for each use and kept.
abstract final class _KitPrint {
  static const court = 512, card = 1024, close = 2048;
  static final _sheets =
      <(Finish?, Finish?, int, bool, int?), (ui.Image, Shader)>{};

  /// The sheet for [kit] with [shoes] on it, or for [shoes] by themselves,
  /// [size] pixels a side; null until its flag is here. [foil] is what
  /// shines on it. With [skin] it has that picture of skin below the kit.
  static Shader? of(
    Finish? kit,
    int size, {
    Finish? shoes,
    bool foil = false,
    int? skin,
  }) {
    final nation = kit?.nation ?? '';
    final art = _FlagArt.of(nation);
    if (!_FlagArt.ready(nation)) return null;
    final key = (kit, shoes, size, foil, skin);
    final kept = _sheets.remove(key);
    if (kept != null) {
      _sheets[key] = kept;
      return kept.$2;
    }
    // Players with no shoes of their own wear white ones with a touch of
    // their kit.
    final pair =
        shoes ??
        (
          base: 0xf3f6fa,
          trim: kit!.body,
          shape: 'Glide',
          detail: 0,
          nation: '',
          name: '',
          dials: false,
          dye: 0,
        );
    final tall = skin == null ? size : size * 1.5;
    final image = _CasePainter._picture(Size(size + .0, tall + .0), 1, (c) {
      c.save();
      if (kit != null) {
        _KitPainter(kit, c, art, foil: foil).draw(size + .0);
        const on = ShoeSheet.onKit;
        c
          ..translate(on.x, on.y)
          ..scale(on.scale);
      } else {
        c.scale(size / ShoeSheet.side);
      }
      _ShoePainter(pair, c, foil: foil).drawPair();
      c.restore();
      if (skin != null) _SkinArt.lay(c, skin, size + .0);
    });
    final sheet = ui.ImageShader(
      image,
      TileMode.repeated,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: size == court ? FilterQuality.low : FilterQuality.medium,
    );
    _sheets[key] = (image, sheet);
    // The close-up sheets are large: only the last few stay.
    final alike = _sheets.keys.where((k) => k.$3 == size).toList();
    if (alike.length > (size == court ? 12 : 4)) {
      final old = _sheets.remove(alike.first)!;
      old.$2.dispose();
      old.$1.dispose();
    }
    return sheet;
  }
}

/// A kit in its two colours with the flag of [nation], for players who are
/// not the career player. A rival keeps to gold, or to crimson when the
/// player's own kit [against] it is a warm one; [ally] is blue.
Outfit _plainKit(
  String nation, {
  String name = '',
  Finish? against,
  bool ally = false,
}) {
  final own = HSVColor.fromColor(Color(0xff000000 | (against?.body ?? 0)));
  final warm = own.saturation > .3 && own.hue > 14 && own.hue < 75;
  final (base, trim) = ally
      ? (0x185393, 0x97dfed)
      : warm && own.value > .5
      ? (0xb3203a, 0xffd9dc)
      : (0xffd459, 0xfff6d8);
  return {
    'Kit': (
      base: base,
      trim: trim,
      shape: 'Plain',
      detail: 0,
      nation: nation,
      name: name,
      dials: false,
      dye: 0,
    ),
  };
}

/// Whose flag a guest wears: that of the phone's region.
String _homeNation() {
  final region = ui.PlatformDispatcher.instance.locale.countryCode;
  return _countries.containsKey(region) ? region! : 'VN';
}
