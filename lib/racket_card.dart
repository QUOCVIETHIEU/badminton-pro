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
  8 => const [
    Color(0xfffffdf6), Color(0xffc9ac74), Color(0xfffff4d8), //
    Color(0xff8a7040), Color(0xfff7e4b8),
  ],
  _ => const [
    Color(0xfff4f9ff), Color(0xff8797ad), Color(0xffe6eef6), //
    Color(0xff5f7086), Color(0xffc9d5e2),
  ],
};

/// The top series and Eclipse are shown the way a fine watch is: dark cut
/// stone, a thread of metal on a few of its edges, and nothing else.
bool _isQuiet(int tier) => tier >= 6;

/// A racket or a kit in the Store: a display case that shows its class before a word
/// is read. The scene behind it tells the story of its series, and
/// the frame, the marks and the light on it grow richer with the tier.
class _RacketCard extends StatelessWidget {
  const _RacketCard({
    super.key,
    required this.item,
    required this.finish,
    required this.open,
    required this.button,
    required this.tight,
    this.onDials,
  });
  final RowData item;
  final Finish finish;
  final VoidCallback open;
  final Widget button;

  /// Changes a pair of shoes from laces to dials and back.
  final VoidCallback? onDials;
  final bool tight;

  @override
  Widget build(BuildContext context) {
    final tier = _classOf(item);
    final metal = _classMetal(tier);
    final name = _gearName(item);
    final pad = tight ? 11.0 : 16.0;
    final quiet = _isQuiet(tier);
    return Semantics(
      label: name,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _CasePainter(
                finish,
                tier,
                tight,
                slot: item.str('category'),
              ),
            ),
          ),
          if (tier >= 5)
            IgnorePointer(
              child: Opacity(opacity: quiet ? .4 : 1, child: const _Gleam()),
            ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(customBorder: _cut, onTap: open),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(pad + 2, pad, pad + 2, pad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _words(tier, metal),
            ),
          ),
          // From the edge of the case. Sized by the card, never by the word,
          // so every rarity has the same height; the longest one still stops
          // short of the racket's head.
          Positioned.fill(
            left: 1,
            top: tight ? 17 : 22,
            child: IgnorePointer(
              child: LayoutBuilder(
                builder: (_, c) => Align(
                  alignment: Alignment.topLeft,
                  child: _RarityBadge(
                    _badgeOf(item),
                    size: min(13, c.maxWidth * .047),
                    inset: pad + 1,
                  ),
                ),
              ),
            ),
          ),
          if (onDials case final change?)
            Positioned(
              right: tight ? 3 : 7,
              top: tight ? 5 : 9,
              child: _DialButton(
                on: finish.dials,
                finish: finish,
                tier: tier,
                onTap: change,
              ),
            ),
        ],
      ),
    );
  }

  /// The words of the case: the name, the numbers and the button, on the
  /// dark floor.
  List<Widget> _words(int tier, List<Color> metal) {
    final small = TextStyle(
      fontWeight: FontWeight.w500,
      fontSize: tight ? 11 : 13.5,
      letterSpacing: .3,
      color: const Color(0xffc9ced8),
    );
    Widget figure(String label, Object value) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 5,
      children: [
        _T(
          label,
          style: small.copyWith(
            fontSize: tight ? 10 : 12,
            color: const Color(0xff9298a6),
          ),
        ),
        Text(
          '+$value',
          style: small.copyWith(
            fontWeight: FontWeight.w700,
            color: metal[2],
            fontFeatures: const [ui.FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
    return [
      const Spacer(),
      IgnorePointer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SeriesName(
              _gearName(item),
              tier,
              size: tight ? 18 : 24,
              end: const Icon(
                Icons.threed_rotation,
                color: Color(0xff9298a6),
                size: 15,
              ),
            ),
            Container(
              height: .7,
              margin: EdgeInsets.symmetric(vertical: tight ? 5 : 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [metal[1], metal[1].withAlpha(0)],
                ),
              ),
            ),
            _fit(
              Row(
                spacing: tight ? 12 : 18,
                children: [
                  if (item['category'] == 'Drink') ...[
                    figure('Energy', item['recovery']),
                    if (item.numAt('owned') > 0)
                      _T(
                        '${_tr('Owned')} ×${item['owned']}',
                        style: small.copyWith(
                          fontSize: tight ? 10 : 12,
                          fontWeight: FontWeight.w700,
                          color: lime,
                        ),
                      )
                    else
                      _T(
                        _kindOf(item).label,
                        style: small.copyWith(
                          fontSize: tight ? 10 : 12,
                          color: const Color(0xffb4bac6),
                        ),
                      ),
                  ] else if (item['category'] == 'Accessory')
                    for (final fact in [_kindOf(item).made, _kindOf(item).does])
                      _T(
                        fact,
                        style: small.copyWith(
                          fontSize: tight ? 10 : 12,
                          color: const Color(0xffb4bac6),
                        ),
                      )
                  else if (item['category'] == 'Kit')
                    figure('Stamina', 2 * item.numAt('endurance'))
                  else if (item['category'] == 'Shoes')
                    figure('Speed', item['speed'])
                  else ...[
                    figure('Power', item['power']),
                    figure('Accuracy', item['accuracy']),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      SizedBox(height: tight ? 7 : 11),
      SizedBox(height: tight ? 31 : 42, child: button),
    ];
  }
}

/// The very dial of the shoes, small, in the corner of their card: lit while
/// they close with dials, dimmed while they are laced.
class _DialButton extends StatelessWidget {
  const _DialButton({
    required this.on,
    required this.finish,
    required this.tier,
    required this.onTap,
  });
  final bool on;
  final Finish finish;
  final int tier;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: on,
    label: _tr('Dials'),
    child: Tooltip(
      message: _tr(on ? 'Laces' : 'Dials'),
      excludeFromSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // The finger gets more room than the eye sees.
        child: SizedBox.square(
          dimension: 44,
          child: Center(
            child: AnimatedOpacity(
              opacity: on ? 1 : .5,
              duration: const Duration(milliseconds: 220),
              // It turns as it is switched, and ends upright.
              child: AnimatedRotation(
                turns: on ? 1 : 0,
                duration: const Duration(milliseconds: 520),
                curve: Curves.easeOutCubic,
                child: CustomPaint(
                  size: const Size.square(21),
                  painter: _DialIcon(finish.edge, _classMetal(tier), on),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A dial as it sits on the shoe: the foot with its ring in the [trim] of the
/// pair, the grip, a ring of [metal] and the cap with the mark.
class _DialIcon extends CustomPainter {
  const _DialIcon(this.trim, this.metal, this.on);
  final int trim;
  final List<Color> metal;
  final bool on;

  @override
  void paint(Canvas canvas, Size size) {
    final o = size.center(Offset.zero), r = size.shortestSide / 2;
    final ring = Color(0xff000000 | trim);
    Shader fall(double r, List<Color> colors) => ui.Gradient.linear(
      o + Offset(-r * .6, -r),
      o + Offset(r * .6, r),
      colors,
      [for (var k = 0; k < colors.length; k++) k / (colors.length - 1)],
    );
    canvas
      ..drawCircle(
        o,
        r,
        Paint()
          ..color = on ? ring.withAlpha(150) : const Color(0x99000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .28),
      )
      ..drawCircle(o, r, Paint()..color = const Color(0xff11141b))
      ..drawCircle(
        o,
        r * .93,
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .08,
      )
      ..drawPath(
        Path()..addPolygon([
          for (var k = 0; k < 144; k++)
            o +
                Offset.fromDirection(
                  k * pi / 72,
                  r * (.80 + .035 * cos(k * pi / 72 * ShoeLast.grips)),
                ),
        ], true),
        Paint()
          ..shader = fall(r * .8, const [Color(0xff4c5565), Color(0xff0c0e13)]),
      )
      ..drawCircle(o, r * .66, Paint()..shader = fall(r * .66, metal))
      ..drawCircle(
        o,
        r * .53,
        Paint()
          ..shader = fall(r * .53, const [
            Color(0xff2b3240),
            Color(0xff07080c),
          ]),
      );
    for (final facet in _markFacets) {
      canvas.drawPath(
        Path()..addPolygon([
          for (final (x, y) in facet.shape) o + Offset(x, -y) * (r * .44),
        ], true),
        Paint()..color = white,
      );
    }
  }

  @override
  bool shouldRepaint(_DialIcon old) =>
      old.trim != trim || old.metal != metal || old.on != on;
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
  _CasePainter(
    this.finish,
    this.tier,
    this.tight, {
    this.bare = false,
    this.slot = 'Racket',
  }) : super(
         repaint: switch (slot) {
           'Kit' => _FlagArt.arrivals,
           'Racket' => _Gear.arrivals,
           _ => null,
         },
       );
  final Finish finish;
  final int tier;
  final bool tight;

  /// Only the item and its scene: no room for words, no frame.
  final bool bare;

  /// What kind of gear it is: a racket, a kit, shoes or an accessory.
  final String slot;

  static const _kept = 24;
  static final _cases =
      <(Finish, Size, double, bool, bool, String), ui.Image>{};

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final sharp = ui.PlatformDispatcher.instance.views.first.devicePixelRatio;
    final key = (finish, size, sharp, tight, bare, slot);
    final ready = switch (slot) {
      'Kit' => _FlagArt.ready(finish.nation),
      'Racket' => _Gear.ready(finish),
      _ => true,
    };
    if (!_cases.containsKey(key) && !ready) {
      // An empty case until the racket is built or the flag is cut.
      slot == 'Kit'
          ? _FlagArt.of(finish.nation)
          : _Gear.prepare(finish, urgent: true);
      final shape = _outline(size);
      canvas.drawPath(shape, Paint()..color = const Color(0xff060b14));
      if (!bare) _frame(canvas, size, shape);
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

  Path _outline(Size size) {
    final rect = Offset.zero & size;
    return bare ? (Path()..addRect(rect)) : _cut.getOuterPath(rect);
  }

  /// Accessories and drinks stand in a photo booth of their own colour.
  bool get _booths => slot == 'Accessory' || slot == 'Drink';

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
    final quiet = _isQuiet(tier);
    final foot = bare
        ? 12.0
        : tight
        ? 108.0
        : 144.0;
    final area = Rect.fromLTRB(12, 14, size.width - 14, size.height - foot - 3);
    var head = area.center, metre = 1.0;
    final racket = _picture(size, fine, (c) {
      if (_booths) {
        final top = bare
            ? 44.0
            : tight
            ? 26.0
            : 34.0;
        (head, metre) = _paintProp(
          c,
          finish,
          Rect.fromLTRB(
            area.left + (bare ? 14 : 4),
            area.top + top,
            area.right - (bare ? 12 : 2),
            area.bottom - (bare ? 14 : 6),
          ),
        );
        return;
      }
      if (slot == 'Shoes') {
        (head, metre) = _paintShoes(
          c,
          finish,
          Rect.fromLTRB(
            area.left + 4,
            area.top +
                (bare
                    ? 40
                    : tight
                    ? 24
                    : 30),
            area.right - 2,
            area.bottom - (bare ? 8 : 2),
          ),
        );
        return;
      }
      if (slot == 'Kit') {
        // Whole where there is room; on a card the shirt alone, larger.
        (head, metre) = _paintGarment(
          c,
          finish,
          // Below the badge.
          bare
              ? Rect.fromLTRB(
                  area.left + 8,
                  area.top + 32,
                  area.right - 6,
                  area.bottom - 4,
                )
              : Rect.fromLTRB(
                  area.left + 4,
                  area.top + (tight ? 20 : 24),
                  area.right,
                  area.bottom + 5,
                ),
          bottoms: bare,
        );
        return;
      }
      (head, metre) = _paintRacket(
        c,
        _Gear.closeUp(finish),
        finish,
        area,
        spin: .30,
        roll: null,
        density: fine / sharp,
        glints: const [0, 0, 1, 1, 2, 3, 0, 0, 0][tier],
      );
    });
    final from = Offset.zero & Size(racket.width + .0, racket.height + .0);
    final rect = Offset.zero & size, shape = _outline(size);
    final image = _picture(size, sharp, (c) {
      c
        ..save()
        ..clipPath(shape);
      // The scene turns to the chosen colour with the item.
      final turned = finish.dye != 0 && !_booths && tier != 2;
      if (turned) c.saveLayer(rect, Paint()..colorFilter = _turned(finish));
      _scene(c, size, head, metre);
      if (turned) c.restore();
      // Words and button stand on a dark floor.
      if (!bare) {
        c.drawRect(
          rect,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(0, size.height - foot - 34),
              Offset(0, size.height),
              const [Color(0x00040810), Color(0xdc040810), Color(0xf6040810)],
              const [0, .42, 1],
            ),
        );
      }
      if (tier >= 5 && !quiet && !bare) _corner(c, rect);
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
      // Light spills from the brightest parts; round Eclipse it hangs like
      // the glow about a covered sun.
      void spill(double reach, double strength) => lay(
        Offset.zero,
        Paint()
          ..blendMode = BlendMode.plus
          ..imageFilter = ui.ImageFilter.blur(sigmaX: reach, sigmaY: reach)
          ..color = Color.fromRGBO(255, 255, 255, strength),
      );
      if (tier == 8) {
        spill(2, .55);
        spill(9, .95);
      } else {
        spill(3.5, quiet ? .15 : .16 + .05 * tier);
      }
      c.restore();
      if (!bare) _frame(c, size, shape);
    });
    racket.dispose();
    return image;
  }

  /// Turns the light of a scene to the colour picked for [finish].
  ColorFilter _turned(Finish finish) {
    final to = shadeOf(finish.dye);
    // What each scene is lit with; the one in two colours goes by the item.
    final from = switch (tier) {
      0 => shadeOf(0x34465e),
      1 => shadeOf(0x1d5e51),
      3 => shadeOf(0x7c1226),
      4 => shadeOf(0x1f78c4),
      5 => shadeOf(0xff7a18),
      6 => shadeOf(0x223f86),
      7 => shadeOf(0x1a5a74),
      _ => shadeOf(0x6b5836),
    };
    final a = to.hue - from.hue, c = cos(a), s = sin(a);
    // How much colour is left: none for a grey one.
    final k = to.strong < .05 ? .12 : 1.0;
    const r = .213, g = .715, b = .072;
    return ColorFilter.matrix([
      r + k * (c * (1 - r) - s * r), g + k * (-c * g - s * g), //
      b + k * (-c * b + s * (1 - b)), 0, 0,
      r + k * (-c * r + s * .143), g + k * (c * (1 - g) + s * .140), //
      b + k * (-c * b - s * .283), 0, 0,
      r + k * (-c * r - s * (1 - r)), g + k * (-c * g + s * g), //
      b + k * (c * (1 - b) + s * b), 0, 0,
      0, 0, 0, 1, 0,
    ]);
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

    // Broad facets of dark crystal, each lit by how it leans. Only the few
    // edges that catch the lamp show a thread of the class metal.
    void obsidian(Color lit, Color deep) {
      const wide = 3, tall = 5;
      final knots = [
        for (var y = 0; y <= tall; y++)
          for (var x = 0; x <= wide; x++)
            P(
              (x + (x % wide == 0 ? 0 : any(-.38, .38))) * size.width / wide,
              (y + (y % tall == 0 ? 0 : any(-.38, .38))) * size.height / tall,
              any(-1, 1) * size.width * .14,
            ),
      ];
      Offset at(int k) => Offset(knots[k].x, knots[k].y);
      final lamp = const P(.55, -.62, .56).unit;
      final metal = _classMetal(tier);
      c.drawRect(rect, Paint()..color = const Color(0xff02050b));
      for (var y = 0; y < tall; y++) {
        for (var x = 0; x < wide; x++) {
          final k = y * (wide + 1) + x, down = k + wide + 1;
          for (final f
              in (x + y).isEven
                  ? [
                      [k, k + 1, down],
                      [k + 1, down + 1, down],
                    ]
                  : [
                      [k, k + 1, down + 1],
                      [k, down + 1, down],
                    ]) {
            final a = knots[f[0]], b = knots[f[1]] - a, d = knots[f[2]] - a;
            final n = P(
              b.y * d.z - b.z * d.y,
              b.z * d.x - b.x * d.z,
              b.x * d.y - b.y * d.x,
            ).unit;
            final light = ease(.12, .98, n.dot(lamp));
            final middle = (at(f[0]) + at(f[1]) + at(f[2])) / 3;
            // Brighter at the side nearer the lamp, as polished stone is.
            final reach = Offset(size.width * .22, -size.width * .24);
            c.drawPath(
              Path()..addPolygon([for (final v in f) at(v)], true),
              Paint()
                ..shader = ui.Gradient.linear(middle + reach, middle - reach, [
                  Color.lerp(deep, lit, .06 + .62 * light * light)!,
                  Color.lerp(const Color(0xff02050b), deep, .25 + .75 * light)!,
                ]),
            );
            final from = at(f[0]), to = at(f[1]);
            // Never behind the strings or the words at the top.
            final clear =
                [
                  for (var s = 0; s <= 8; s++) from + (to - from) * (s / 8),
                ].every(
                  (o) =>
                      (o - head).distance > metre * .17 &&
                      (o.dy > size.height * .12 || o.dx > size.width * .5),
                );
            if (light > .62 && clear) {
              c.drawLine(
                from,
                to,
                Paint()
                  ..strokeWidth = .7
                  ..shader = ui.Gradient.linear(
                    from,
                    to,
                    [
                      metal[1].withValues(alpha: 0),
                      metal[2].withValues(alpha: .75 * light),
                      metal[1].withValues(alpha: 0),
                    ],
                    const [0, .4, 1],
                  ),
              );
            }
          }
        }
      }
      // Mist behind the head lifts the racket off the stone, and the edges
      // of the case sink into the dark.
      glow(head, metre * .34, lit.withValues(alpha: .30));
      wash(const [
        Color(0x00000000), Color(0x00000000), Color(0xa6010308), //
      ], reach: .95);
    }

    if (_booths) return _booth(c, size);
    switch (tier) {
      // A slab of green marble.
      case 1:
        wash(const [Color(0xff1d5e51), Color(0xff0b2f2a), Color(0xff051615)]);
        for (var k = 0; k < 4; k++) {
          final path = vein(
            Offset(any(-20, size.width * .7), any(-10, size.height * .8)),
            any(.6, .9),
            44,
            8,
            .28,
            soft: true,
          );
          line(path, any(6, 14), const Color(0x1cc8fff0), 8);
          line(path, any(.4, .8), const Color(0x38e6fff8));
        }
      // Two skies, cut corner to corner.
      case 2:
        // Two colours that answer each other, as on the item itself.
        Color own(int rgb) => Color(0xff000000 | finish.dyed(rgb));
        wash([own(0x1f429f), own(0x112052), own(0x080f2a)]);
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
              [
                own(0xc4600f), own(0x74300a), own(0x2a1206), //
              ],
              const [0, .5, 1],
            ),
        );
        line(
          Path()
            ..moveTo(a.dx, a.dy)
            ..lineTo(b.dx, b.dy),
          1.2,
          own(0xffe9d2).withValues(alpha: .8),
        );
        glow(head, metre * .24, own(0xffd0a0).withValues(alpha: .25));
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
      // Cut obsidian: midnight blue for Vesper, a colder teal for Solstice.
      case 6:
        obsidian(const Color(0xff223f86), const Color(0xff090f28));
      case 7:
        obsidian(const Color(0xff1a5a74), const Color(0xff05141c));
      // Black silk in a room with no light but the racket's own.
      case 8:
        c.drawRect(rect, Paint()..color = const Color(0xff020203));
        const folds = [
          (-.10, .34, .13), (.16, .20, .07), (.34, .40, .17), //
          (.70, .22, .08), (.86, .44, .14),
        ];
        for (final (at, wide, light) in folds) {
          final x = size.width * at, w = size.width * wide;
          final h = size.height, lean = size.width * .55;
          final fold = Path()
            ..moveTo(x + lean, 0)
            ..cubicTo(
              x + lean * .2,
              h * .35,
              x + lean * .9,
              h * .6,
              x,
              h, //
            )
            ..lineTo(x + w, h)
            ..cubicTo(
              x + w + lean * .7,
              h * .6,
              x + w + lean * .3,
              h * .35, //
              x + w + lean,
              0,
            )
            ..close();
          c.drawPath(
            fold,
            Paint()
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)
              ..shader = ui.Gradient.linear(
                Offset(x + lean * .5, h * .4),
                Offset(x + lean * .5 + w, h * .5),
                [
                  const Color(0x00fff0d0),
                  Color.fromRGBO(255, 240, 214, light),
                  const Color(0x00fff0d0),
                ],
                const [0, .72, 1],
              ),
          );
        }
      default:
        wash(const [Color(0xff34465e), Color(0xff16243a), Color(0xff0a1424)]);
    }
    if (_isQuiet(tier)) return;
    // One lamp from above, on every other case.
    glow(
      Offset(size.width * .8, -size.height * .05),
      size.width * .8,
      const Color(0x30ffffff),
    );
  }

  /// A photo booth in the accessory's own colour, crossed by blades of light.
  void _booth(Canvas c, Size size) {
    final own = Color(0xff000000 | finish.edge);
    // Navy cloth is shown in the gold of its border.
    final hue = own.computeLuminance() < .05 ? const Color(0xffc9983e) : own;
    Color dim(double by) => Color.lerp(hue, const Color(0xff050a14), by)!;
    final rect = Offset.zero & size, w = size.width, h = size.height;
    c.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topRight,
          rect.bottomLeft,
          [dim(.50), dim(.78), dim(.93)],
          const [0, .5, 1],
        ),
    );
    for (final (at, wide, light) in const [
      (.02, .30, .10), (.40, .07, .20), (.52, .44, .13), (1.02, .16, .16), //
    ]) {
      final x = w * at, lean = h * .34;
      final blade = Path()
        ..addPolygon([
          Offset(x + lean, 0), Offset(x + lean + w * wide, 0), //
          Offset(x + w * wide - lean, h), Offset(x - lean, h),
        ], true);
      c.drawPath(
        blade,
        Paint()
          ..shader =
              ui.Gradient.linear(rect.topCenter, Offset(w / 2, h * .86), [
                Color.lerp(hue, white, .25)!.withValues(alpha: light * 1.7),
                hue.withValues(alpha: 0),
              ]),
      );
    }
    c.drawLine(
      Offset(w * .47 + h * .34, 0),
      Offset(w * .47 - h * .34, h),
      Paint()
        ..strokeWidth = 1.2
        ..shader = ui.Gradient.linear(rect.topCenter, Offset(w / 2, h * .8), [
          Color.lerp(hue, white, .6)!,
          hue.withValues(alpha: 0),
        ]),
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
    if (_isQuiet(tier)) {
      rule(.8, 1.6);
      rule(5, .5, flip: true, alpha: 105);
      return;
    }
    final thick = const [1.0, 1.2, 1.4, 1.7, 2.0, 2.6][tier];
    rule(thick / 2, thick, alpha: tier == 0 ? 160 : 255);
    if (tier < 3) return;
    // From tier 3 a second, finer rule.
    final second = thick + 2.4;
    rule(second, .8, flip: true, alpha: tier < 5 ? 130 : 220);
  }
}
