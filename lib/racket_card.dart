part of 'main.dart';

/// The metal a class of racket is framed in: plain steel for the loan, silver
/// for tiers 1 to 4, then gold, rose gold and gold again.
List<Color> _classMetal(int tier) => switch (tier) {
  0 => const [Color(0xff5d6b80), Color(0xff39465a), Color(0xff5d6b80)],
  6 => const [
    Color(0xffffeae0), Color(0xffc07a62), Color(0xffffd3c2), //
    Color(0xff8f4c3c), Color(0xfff6b9a2),
  ],
  5 || 7 => const [
    Color(0xfffff3c4), Color(0xffc08a2a), Color(0xffffe390), //
    Color(0xff8f5c14), Color(0xfff6d074),
  ],
  _ => const [
    Color(0xfff4f9ff), Color(0xff8797ad), Color(0xffe6eef6), //
    Color(0xff5f7086), Color(0xffc9d5e2),
  ],
};

/// A racket in the Store: a display case that shows its class before a word
/// is read. The scene behind the racket tells the story of its series, and
/// the frame, the marks and the light on it grow richer with the tier.
class _RacketCard extends StatelessWidget {
  const _RacketCard({
    super.key,
    required this.item,
    required this.finish,
    required this.color,
    required this.note,
    required this.open,
    required this.button,
    required this.tight,
  });
  final RowData item;
  final Finish finish;

  /// The colour of its rarity.
  final Color color;

  /// What follows the rarity, such as the price during an event.
  final String note;
  final VoidCallback open;
  final Widget button;
  final bool tight;

  @override
  Widget build(BuildContext context) {
    final tier = item.numAt('tier').toInt();
    final metal = _classMetal(tier);
    final name = item.str('name'), cut = name.indexOf(' ');
    Widget engraved(Widget child) => tier < 5
        ? child
        : ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (r) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [metal[0], metal[4], metal[1]],
              stops: const [.1, .55, 1],
            ).createShader(r),
            child: child,
          );
    final pad = tight ? 11.0 : 16.0;
    return Semantics(
      label: name,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: _CasePainter(finish, tier, tight)),
          ),
          if (tier >= 5) const IgnorePointer(child: _Gleam()),
          Material(
            type: MaterialType.transparency,
            child: InkWell(customBorder: _cut, onTap: open),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(pad + 2, pad, pad + 2, pad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                IgnorePointer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 5,
                    children: [
                      _fit(
                        DefaultTextStyle.merge(
                          style: const TextStyle(
                            shadows: [
                              Shadow(color: Color(0xe6000000), blurRadius: 4),
                              Shadow(color: Color(0xb3000000), blurRadius: 9),
                            ],
                          ),
                          child: _caption('${item['rarity']}$note', color),
                        ),
                      ),
                      if (tier > 0)
                        CustomPaint(
                          size: const Size(50, 5),
                          painter: _PipPainter(tier, metal),
                        ),
                    ],
                  ),
                ),
                const Spacer(),
                IgnorePointer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: engraved(
                              _fit(
                                Text(
                                  (cut < 0 ? name : name.substring(0, cut))
                                      .toUpperCase(),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                    fontSize: tight ? 19 : 25,
                                    height: 1.15,
                                    letterSpacing: 1.6,
                                    color: white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.threed_rotation,
                            color: _ice,
                            size: 18,
                          ),
                        ],
                      ),
                      _fit(
                        Text(
                          cut < 0 ? '' : name.substring(cut + 1),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: tight ? 11.5 : 14,
                            letterSpacing: .4,
                            color: const Color(0xffd5dfeb),
                          ),
                        ),
                      ),
                      SizedBox(height: tight ? 3 : 6),
                      _fit(
                        _T(
                          _itemStats(item),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: tight ? 11 : 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: tight ? 6 : 10),
                SizedBox(height: tight ? 33 : 44, child: button),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The button: lime when it can be pressed, else dark glass edged in the
  /// metal of the class, so a price out of reach still looks its worth.
  static ButtonStyle buttonStyle(int tier) {
    final metal = _classMetal(tier);
    return FilledButton.styleFrom(
      shape: _cut,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: lime,
      foregroundColor: navy,
      disabledBackgroundColor: const Color(0xa6050911),
      disabledForegroundColor: tier == 0 ? _muted : metal[2],
      side: BorderSide(color: metal[1].withAlpha(150)),
      textStyle: const TextStyle(
        fontWeight: FontWeight.w900,
        fontStyle: FontStyle.italic,
        fontSize: 14,
      ),
    );
  }
}

/// Seven marks, as many of them lit as the racket's tier.
class _PipPainter extends CustomPainter {
  const _PipPainter(this.tier, this.metal);
  final int tier;
  final List<Color> metal;

  @override
  void paint(Canvas canvas, Size size) {
    final wide = size.width / 7;
    for (var k = 0; k < 7; k++) {
      final x = k * wide, on = k < tier;
      canvas.drawPath(
        Path()..addPolygon([
          Offset(x + 2, 0),
          Offset(x + wide - .5, 0),
          Offset(x + wide - 2.5, size.height),
          Offset(x, size.height),
        ], true),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, size.height),
            on
                ? [metal[0], metal[1]]
                : const [Color(0x38ffffff), Color(0x20ffffff)],
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_PipPainter old) => old.tier != tier;
}

/// A band of light that now and then crosses the richest cases.
class _Gleam extends StatefulWidget {
  const _Gleam();
  @override
  State<_Gleam> createState() => _GleamState();
}

class _GleamState extends State<_Gleam> with SingleTickerProviderStateMixin {
  // It only runs while the band is on the card. Between two sweeps nothing
  // moves, so the whole Store can rest instead of drawing every frame.
  late final sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1250),
  );
  Timer? _wait;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final off =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled;
    if (off) {
      _wait?.cancel();
      _wait = null;
      sweep.value = 0;
    } else if (_wait == null) {
      sweep.forward(from: 0);
      _wait = Timer.periodic(
        const Duration(milliseconds: 5200),
        (_) => sweep.forward(from: 0),
      );
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(child: CustomPaint(painter: _GleamPainter(sweep)));
}

class _GleamPainter extends CustomPainter {
  _GleamPainter(this.sweep) : super(repaint: sweep);
  final Animation<double> sweep;

  @override
  void paint(Canvas canvas, Size size) {
    final t = sweep.value;
    if (t <= 0 || t >= 1) return;
    final rect = Offset.zero & size, wide = size.width * .55;
    final x = -wide + (size.width + size.height * .4 + wide * 2) * t;
    canvas
      ..clipPath(_cut.getOuterPath(rect))
      ..drawRect(
        rect,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.linear(
            Offset(x - wide, 0),
            Offset(x, wide * .4),
            const [
              Color(0x00ffffff), Color(0x16ffffff), Color(0x4dffffff), //
              Color(0x16ffffff), Color(0x00ffffff),
            ],
            const [0, .36, .5, .64, 1],
          ),
      );
  }

  @override
  bool shouldRepaint(_GleamPainter old) => false;
}

/// The case itself, painted once for each racket and size and then kept as a
/// picture, so the shelf slides without drawing a mesh again.
class _CasePainter extends CustomPainter {
  _CasePainter(this.finish, this.tier, this.tight)
    : super(repaint: _Gear.arrivals);
  final Finish finish;
  final int tier;
  final bool tight;

  static const _kept = 24;
  static final _cases = <(Finish, Size, double, bool), ui.Image>{};

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final sharp = ui.PlatformDispatcher.instance.views.first.devicePixelRatio;
    final key = (finish, size, sharp, tight);
    if (!_cases.containsKey(key) && !_Gear.ready(finish)) {
      // An empty case until the racket is built.
      _Gear.prepare(finish, urgent: true);
      final shape = _cut.getOuterPath(Offset.zero & size);
      canvas.drawPath(shape, Paint()..color = const Color(0xff060b14));
      _frame(canvas, size, shape);
      return;
    }
    // Taken out and put back, so the oldest key is the one least used.
    final image = _cases.remove(key) ?? _make(size, sharp);
    _cases[key] = image;
    if (_cases.length > _kept) _cases.remove(_cases.keys.first)?.dispose();
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width + .0, image.height + .0),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(_CasePainter old) =>
      old.finish != finish || old.tight != tight;

  static ui.Image _picture(
    Size size,
    double scale,
    void Function(Canvas canvas) draw,
  ) {
    final recorder = ui.PictureRecorder();
    draw(Canvas(recorder)..scale(scale));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (size.width * scale).ceil(),
      (size.height * scale).ceil(),
    );
    picture.dispose();
    return image;
  }

  ui.Image _make(Size size, double sharp) {
    // The racket is drawn larger and shrunk, which keeps its strings and
    // edges fine and even.
    final fine = min(sharp * 2.5, 3000 / size.longestSide);
    final foot = tight ? 98.0 : 134.0;
    final area = Rect.fromLTRB(6, 13, size.width - 10, size.height - foot + 2);
    var head = area.center, metre = 1.0;
    final racket = _picture(size, fine, (c) {
      (head, metre) = _paintRacket(
        c,
        _Gear.closeUp(finish),
        finish,
        area,
        spin: .30,
        roll: null,
        density: fine / sharp,
        glints: const [0, 0, 1, 1, 2, 3, 3, 4][tier],
      );
    });
    final from = Offset.zero & Size(racket.width + .0, racket.height + .0);
    final rect = Offset.zero & size, shape = _cut.getOuterPath(rect);
    final image = _picture(size, sharp, (c) {
      c
        ..save()
        ..clipPath(shape);
      _scene(c, size, head, metre);
      // Words and button stand on a dark floor.
      c.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, size.height - foot - 34),
            Offset(0, size.height),
            const [Color(0x00040810), Color(0xb8040810), Color(0xf0040810)],
            const [0, .42, 1],
          ),
      );
      if (tier >= 5) _corner(c, rect);
      void lay(Offset by, Paint paint) => c.drawImageRect(
        racket,
        from,
        rect.shift(by),
        paint..filterQuality = FilterQuality.medium,
      );
      lay(
        const Offset(5, 8),
        Paint()
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4)
          ..colorFilter = const ColorFilter.mode(
            Color(0xb0000000),
            BlendMode.srcIn,
          ),
      );
      lay(Offset.zero, Paint());
      // Light spills from the brightest parts.
      lay(
        Offset.zero,
        Paint()
          ..blendMode = BlendMode.plus
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5)
          ..color = Color.fromRGBO(255, 255, 255, .16 + .05 * tier),
      );
      c.restore();
      _frame(c, size, shape);
    });
    racket.dispose();
    return image;
  }

  // ── Scenes ────────────────────────────────────────────────────────────
  void _scene(Canvas c, Size size, Offset head, double metre) {
    final rect = Offset.zero & size;
    final dice = Random(finish.base ^ finish.trim);
    double any(double from, double to) =>
        from + (to - from) * dice.nextDouble();
    Offset spot() => Offset(any(0, size.width), any(0, size.height));
    void wash(List<Color> colors, {Offset? at, double reach = 1.05}) =>
        c.drawRect(
          rect,
          Paint()
            ..shader = ui.Gradient.radial(
              at ?? head,
              size.longestSide * reach,
              colors,
              [for (var k = 0; k < colors.length; k++) k / (colors.length - 1)],
            ),
        );
    void glow(Offset at, double reach, Color color) => c.drawCircle(
      at,
      reach,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(at, reach, [
          color,
          color.withValues(alpha: 0),
        ]),
    );
    // A crooked line that wanders on in one direction.
    Path vein(
      Offset at,
      double way,
      double step,
      int count,
      double bend, {
      bool soft = false,
    }) {
      final path = Path()..moveTo(at.dx, at.dy);
      var o = at, turn = way;
      for (var k = 0; k < count; k++) {
        turn = way + any(-bend, bend);
        final next = o + Offset.fromDirection(turn, step * any(.6, 1.4));
        if (soft) {
          final half = (o + next) / 2;
          path.quadraticBezierTo(o.dx, o.dy, half.dx, half.dy);
        } else {
          path.lineTo(next.dx, next.dy);
        }
        o = next;
      }
      return path;
    }

    void line(Path path, double width, Color color, [double blur = 0]) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = color;
      if (blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
      c.drawPath(path, paint);
    }

    switch (tier) {
      // A slab of green marble.
      case 1:
        wash(const [Color(0xff1d5e51), Color(0xff0b2f2a), Color(0xff051615)]);
        for (var k = 0; k < 9; k++) {
          final path = vein(
            Offset(any(-20, size.width * .7), any(-10, size.height * .8)),
            any(.5, 1.0),
            22,
            9,
            .7,
            soft: true,
          );
          line(path, any(3, 8), const Color(0x16c8fff0), 5);
          line(path, any(.4, 1.1), const Color(0x4de6fff8));
        }
      // Two skies, cut corner to corner.
      case 2:
        wash(const [Color(0xff1f429f), Color(0xff112052), Color(0xff080f2a)]);
        final a = Offset(size.width, size.height * .02);
        final b = Offset(0, size.height * .74);
        c.drawPath(
          Path()..addPolygon([
            a,
            b,
            Offset(0, size.height),
            Offset(size.width, size.height),
          ], true),
          Paint()
            ..shader = ui.Gradient.linear(
              a,
              Offset(0, size.height),
              const [
                Color(0xffc4600f), Color(0xff74300a), Color(0xff2a1206), //
              ],
              const [0, .5, 1],
            ),
        );
        line(
          Path()
            ..moveTo(a.dx, a.dy)
            ..lineTo(b.dx, b.dy),
          1.2,
          const Color(0xccffe9d2),
        );
        glow(head, metre * .24, const Color(0x40ffd0a0));
      // Cuts of a blade through the dark.
      case 3:
        wash(const [Color(0xff7c1226), Color(0xff2b0810), Color(0xff0c0407)]);
        for (var k = 0; k < 15; k++) {
          final o = spot(), long = any(40, 150), wide = any(.6, 5);
          final way = Offset.fromDirection(-.86, long);
          final side = Offset.fromDirection(-.86 + pi / 2, wide);
          c.drawPath(
            Path()..addPolygon([o, o + way * .5 + side, o + way], true),
            Paint()
              ..blendMode = BlendMode.plus
              ..shader = ui.Gradient.linear(
                o,
                o + way,
                [
                  const Color(0x00ff4058),
                  k % 4 == 0
                      ? const Color(0x99ffd5da)
                      : const Color(0x66ff3550),
                  const Color(0x00ff4058),
                ],
                const [0, .5, 1],
              ),
          );
        }
      // The inside of a glacier.
      case 4:
        wash(const [Color(0xff1f78c4), Color(0xff0c3a7a), Color(0xff051836)]);
        const wide = 5, tall = 7;
        final knots = [
          for (var y = 0; y <= tall; y++)
            for (var x = 0; x <= wide; x++)
              Offset(
                (x + any(-.35, .35)) * size.width / wide,
                (y + any(-.35, .35)) * size.height / tall,
              ),
        ];
        for (var y = 0; y < tall; y++) {
          for (var x = 0; x < wide; x++) {
            final k = y * (wide + 1) + x;
            for (final f in [
              [k, k + 1, k + wide + 1],
              [k + 1, k + wide + 2, k + wide + 1],
            ]) {
              final path = Path()
                ..addPolygon([for (final n in f) knots[n]], true);
              c.drawPath(
                path,
                Paint()
                  ..color = (dice.nextBool() ? white : const Color(0xff021230))
                      .withValues(alpha: any(0, .17)),
              );
              line(path, .5, const Color(0x30e0f6ff));
            }
          }
        }
      // Rock split by what burns under it.
      case 5:
        wash(const [Color(0xff4a2a1a), Color(0xff1d1310), Color(0xff0b0807)]);
        glow(
          Offset(size.width * .5, size.height * .62),
          size.width * .8,
          const Color(0x66ff5a10),
        );
        // Cracks fork from a few deep ones and thin out as they climb.
        void crack(Offset at, double way, int count, double wide) {
          final path = Path()..moveTo(at.dx, at.dy);
          var o = at;
          for (var k = 0; k < count; k++) {
            o += Offset.fromDirection(way + any(-1.1, 1.1), any(3, 8));
            path.lineTo(o.dx, o.dy);
            if (wide > .5 && k % 4 == 2) {
              crack(o, way + (k % 8 == 2 ? .9 : -.9), count ~/ 2, wide * .55);
            }
          }
          line(path, wide * 4, const Color(0x55ff4a08), 3);
          line(path, wide, const Color(0xffff7a18));
          line(path, wide * .35, const Color(0xffffe7a0));
        }

        for (var k = 0; k < 5; k++) {
          crack(
            Offset(size.width * (k + any(.1, .9)) / 5, size.height * .78),
            -pi / 2 + any(-.4, .4),
            10 + k % 3 * 5,
            1.5,
          );
        }
        for (var k = 0; k < 34; k++) {
          final o = spot();
          glow(o, any(1.2, 3.4), const Color(0xccffa838));
        }
      // Night, with the moon rising behind the racket.
      case 6:
        c.drawRect(
          rect,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset.zero,
              Offset(0, size.height),
              const [
                Color(0xff130a3a), Color(0xff3c1f8a), Color(0xffa8489c), //
                Color(0xff1a0c2c),
              ],
              const [0, .36, .62, .9],
            ),
        );
        for (var k = 0; k < 90; k++) {
          final o = spot(), r = .25 + 1.1 * pow(dice.nextDouble(), 4);
          c.drawCircle(
            o,
            r,
            Paint()..color = white.withValues(alpha: any(.3, 1)),
          );
          if (r > .8) glow(o, r * 5, const Color(0x99e8d8ff));
        }
        final moon = head, size0 = metre * .156;
        glow(moon, size0 * 1.7, const Color(0x80ffc4e4));
        c.drawCircle(
          moon,
          size0,
          Paint()
            ..shader = ui.Gradient.linear(
              moon - Offset(size0, size0),
              moon + Offset(size0, size0),
              const [Color(0xffffe9dd), Color(0xffd98a9a), Color(0xff4a2a7c)],
              const [0, .4, .85],
            ),
        );
        c.drawCircle(
          moon + Offset(size0 * .10, size0 * .10),
          size0 * .93,
          Paint()..color = const Color(0xff1c0f4c),
        );
      // The eclipse: the head of the racket hides the sun.
      case 7:
        wash(const [Color(0xff2e2712), Color(0xff0d0c0c), Color(0xff030507)]);
        final r = metre * .152;
        glow(head, r * 2.5, const Color(0x66ffc04a));
        for (var k = 0; k < 110; k++) {
          final a = any(0, 2 * pi), long = r * (1.15 + 1.5 * pow(any(0, 1), 3));
          final from = head + Offset.fromDirection(a, r);
          final to =
              head + Offset.fromDirection(a + any(-.05, .05), long * 1.25);
          c.drawLine(
            from,
            to,
            Paint()
              ..blendMode = BlendMode.plus
              ..strokeWidth = any(.4, 1.8)
              ..shader = ui.Gradient.linear(from, to, [
                (k % 5 == 0 ? const Color(0xffe6ff7a) : const Color(0xffffcf5a))
                    .withValues(alpha: any(.25, .8)),
                const Color(0x00d8fe50),
              ]),
          );
        }
        final sun = Path()..addOval(Rect.fromCircle(center: head, radius: r));
        line(sun, 9, const Color(0xaaffcf5a), 6);
        c.drawPath(
          sun,
          Paint()
            ..shader = ui.Gradient.radial(head, r, const [
              Color(0xff10151c), Color(0xff05070a), //
            ]),
        );
        line(sun, 2.2, const Color(0xfff1ffb0));
        // The last of the sun, where the ring breaks.
        final bead = head + Offset.fromDirection(-.75, r);
        glow(bead, r * .55, const Color(0xffffffff));
      default:
        wash(const [Color(0xff34465e), Color(0xff16243a), Color(0xff0a1424)]);
    }
    // One lamp from above, on every case.
    glow(
      Offset(size.width * .8, -size.height * .05),
      size.width * .8,
      const Color(0x30ffffff),
    );
  }

  /// Stepped lines in the square corner behind the head, and a small stone.
  void _corner(Canvas c, Rect rect) {
    final metal = _classMetal(tier);
    Offset on(double x, double y) => rect.topRight + Offset(-x, y);
    for (var k = 0; k < tier - 2; k++) {
      final inset = 8.0 + k * 2.8, long = 40.0 - k * 6;
      c.drawPath(
        Path()..addPolygon([
          on(inset + long, inset),
          on(inset, inset),
          on(inset, inset + long),
        ], false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..shader = ui.Gradient.linear(
            on(inset + long, inset),
            on(inset, inset + long),
            [metal[1], metal[0], metal[1]],
            const [0, .5, 1],
          ),
      );
    }
  }

  // ── Frame ─────────────────────────────────────────────────────────────
  void _frame(Canvas c, Size size, Path shape) {
    final metal = _classMetal(tier), rect = Offset.zero & size;
    Shader polish([bool flip = false]) => ui.Gradient.linear(
      flip ? rect.bottomRight : rect.topLeft,
      flip ? rect.topLeft : rect.bottomRight,
      metal,
      [for (var k = 0; k < metal.length; k++) k / (metal.length - 1)],
    );
    // The case's edge, [inset] from the outside.
    Path edge(double inset) => _cut.getOuterPath(rect.deflate(inset));
    void rule(
      double inset,
      double width, {
      bool flip = false,
      int alpha = 255,
    }) => c.drawPath(
      edge(inset),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = Color.fromARGB(alpha, 255, 255, 255)
        ..shader = polish(flip),
    );
    final thick = const [1.0, 1.2, 1.4, 1.7, 2.0, 2.6, 2.8, 3.2][tier];
    rule(thick / 2, thick, alpha: tier == 0 ? 160 : 255);
    if (tier < 3) return;
    // From tier 3 a second, finer rule.
    final second = thick + 2.4;
    rule(second, .8, flip: true, alpha: tier < 5 ? 130 : 220);
    if (tier < 5) return;
    if (tier < 7) return;
    // The flagship's case is lit from inside the frame.
    c.drawPath(
      edge(second + 1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..blendMode = BlendMode.plus
        ..color = const Color(0x66d8fe50)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
  }
}
