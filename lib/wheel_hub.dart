part of 'main.dart';

/// The middle of the lucky wheel, made like a jewel: one flat ring of green jade
/// laid into gold round a dark cut stone, with the mark on it. While the wheel turns,
/// light runs round the jade and the facets of the mark.
class _WheelHub extends StatelessWidget {
  const _WheelHub(this.radius, {this.seconds = 0, this.fire = 0});
  final double radius;

  /// Time into the spin, and how brightly it burns, from 0 to 1.
  final double seconds, fire;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: radius * 2,
    child: Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        const RepaintBoundary(
          child: CustomPaint(painter: _Baked(_JewelPainter())),
        ),
        Center(child: _BrandMark(radius * _Jewel.mark)),
        CustomPaint(painter: _FirePainter(seconds, fire)),
      ],
    ),
  );
}

/// The measures of the hub, in parts of its radius.
abstract final class _Jewel {
  static const inner = .82, outer = .925, dish = .76, mark = 1.14;
  static const middle = (inner + outer) / 2, wide = outer - inner;

  /// The flat face of the jade.
  static final face = Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(Rect.fromCircle(center: Offset.zero, radius: outer))
    ..addOval(Rect.fromCircle(center: Offset.zero, radius: inner));
}

class _JewelPainter extends CustomPainter {
  const _JewelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / 2);
    void disk(double radius, List<Color> colors) => canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(-radius * .7, -radius * .7),
          Offset(radius * .7, radius * .7),
          colors,
          [for (var i = 0; i < colors.length; i++) i / (colors.length - 1)],
        ),
    );
    canvas.drawCircle(
      const Offset(0, .07),
      1.02,
      Paint()
        ..color = const Color(0xb3000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .09),
    );
    // Polished gold: a bright outer edge, then the bed of the jade.
    disk(1, const [
      Color(0xfffff6d8), Color(0xffd9a13a), Color(0xff8a5606), //
      Color(0xffe9bd5c), Color(0xfffff0c2),
    ]);
    disk(.955, const [Color(0xff9c6812), Color(0xffffe7a6), Color(0xff8a5606)]);
    disk(.94, const [Color(0xff2a1a04), Color(0xff6b4408)]);
    _jade(canvas);
    disk(.805, const [
      Color(0xfffff6d8), Color(0xffc98a1c), Color(0xffffe7a6), //
      Color(0xff8a5606),
    ]);
    disk(_Jewel.dish, const [Color(0xff2a1a04), Color(0xff4a2e06)]);

    // The dark stone below the mark: facets round a flat table.
    const sides = 16, rim = _Jewel.dish - .02, table = rim * .76;
    for (var i = 0; i < sides; i++) {
      Offset on(double turn, double r) =>
          Offset.fromDirection((i + turn) * 2 * pi / sides, r);
      final light = cos((i + .5) * 2 * pi / sides + 3 * pi / 4) * .5 + .5;
      final tone = Color.lerp(
        const Color(0xff060c1a),
        const Color(0xff3d5f9e),
        light * light * (i.isEven ? 1 : .6),
      )!;
      canvas
        ..drawPath(
          Path()..addPolygon([on(0, rim), on(1, rim), on(.5, table)], true),
          Paint()..color = tone,
        )
        ..drawPath(
          Path()..addPolygon([on(0, rim), on(.5, table), on(-.5, table)], true),
          Paint()..color = Color.lerp(tone, const Color(0xff050a14), .45)!,
        );
    }
    canvas.drawPath(
      Path()..addPolygon([
        for (var i = 0; i < sides; i++)
          Offset.fromDirection((i + .5) * 2 * pi / sides, table + .004),
      ], true),
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(-.12, -.16),
          table * 1.25,
          const [Color(0xff1b2f55), Color(0xff0a1322), Color(0xff050912)],
          const [0, .6, 1],
        ),
    );
  }

  /// One ring cut from a single piece of imperial jade and ground flat: deep
  /// green with lighter clouds and fine pale veins, level with the gold.
  static void _jade(Canvas canvas) {
    final all = Rect.fromCircle(center: Offset.zero, radius: _Jewel.outer);
    canvas
      ..save()
      ..clipPath(_Jewel.face)
      ..drawRect(
        all,
        Paint()
          ..shader = ui.Gradient.sweep(
            Offset.zero,
            const [
              Color(0xff0a9a5a), Color(0xff046b3c), Color(0xff13b36c), //
              Color(0xff057a45), Color(0xff035a33), Color(0xff0fa863),
              Color(0xff04663a), Color(0xff0a9a5a),
            ],
            const [0, .13, .29, .44, .58, .74, .88, 1],
          ),
      );
    final chance = Random(11);
    Path vein(double from, double sweep, double r, double sway) {
      final path = Path();
      for (var i = 0; i <= 16; i++) {
        final t = i / 16;
        final at = Offset.fromDirection(
          from + sweep * t,
          r + sway * sin(t * 5 + from * 3),
        );
        i == 0 ? path.moveTo(at.dx, at.dy) : path.lineTo(at.dx, at.dy);
      }
      return path;
    }

    void draw(int count, double width, double blur, Color color) {
      for (var i = 0; i < count; i++) {
        canvas.drawPath(
          vein(
            (i + chance.nextDouble()) * 2 * pi / count,
            .35 + chance.nextDouble() * .55,
            _Jewel.middle + (chance.nextDouble() - .5) * _Jewel.wide * .8,
            (.1 + chance.nextDouble() * .2) * _Jewel.wide,
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = width * (.6 + chance.nextDouble() * .8)
            ..color = color
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
        );
      }
    }

    draw(9, .04, .018, const Color(0x8052e8a0));
    draw(7, .036, .018, const Color(0x80012f1b));
    draw(8, .014, .007, const Color(0x59c4ffdf));
    // Straight bands of light, as on any flat polished face.
    canvas
      ..rotate(-.62)
      ..drawRect(
        const Rect.fromLTRB(-.46, -1, -.16, 1),
        Paint()..color = const Color(0x38ffffff),
      )
      ..drawRect(
        const Rect.fromLTRB(-.11, -1, -.05, 1),
        Paint()..color = const Color(0x2effffff),
      )
      ..restore();
    // Sunk a hair below the gold: a fine dark line at both edges.
    for (final radius in const [_Jewel.outer, _Jewel.inner]) {
      canvas.drawCircle(
        Offset.zero,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .014
          ..color = const Color(0xb3011f11),
      );
    }
  }

  @override
  bool shouldRepaint(_JewelPainter old) => false;
}

/// The light on the jewel.
class _FirePainter extends CustomPainter {
  const _FirePainter(this.seconds, this.fire);
  final double seconds, fire;

  /// The light on the mark: white, and the green of the jade.
  static const _gleam = [
    white, Color(0xffa9ffd2), white, //
    Color(0xffd8ffe9), white, Color(0xff7dffc0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / 2);
    Offset on(double angle) => Offset.fromDirection(angle, _Jewel.middle);
    // At rest the jade catches the light of the room.
    if (fire == 0) {
      _star(canvas, on(-2.36), .28, white, .9);
      _star(canvas, on(1.05), .18, white, .7);
      return;
    }

    // A breath of light around the whole, and none over it: the dark stone
    // has to stay dark for the rest to shine.
    canvas.drawCircle(
      Offset.zero,
      1.45,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          1.45,
          [
            const Color(0x00fff1c9),
            const Color(0x00fff1c9),
            const Color(0xfffff1c9).withAlpha((120 * fire).round()),
            const Color(0x00fff1c9),
          ],
          const [0, .67, .69, 1],
        ),
    );

    // Each facet of the mark flashes when the light comes round to it, and a
    // bright band crosses all of them.
    canvas
      ..save()
      ..scale(_Jewel.mark / 2 * .96);
    final band = (seconds * .75 % 1) * 3.6 - 1.8;
    for (final (n, facet) in _markFacets.indexed) {
      var x = .0, y = .0;
      for (final (px, py) in facet.shape) {
        x += px / facet.shape.length;
        y -= py / facet.shape.length;
      }
      final turn = atan2(y, x) + n * .9;
      final flash = pow(max(.0, cos(turn - seconds * 4.4)), 5).toDouble();
      final swept = max(.0, 1 - (x + y * .6 - band).abs() * 2.6);
      final glow = (max(flash * .8, swept) * fire).clamp(.0, 1.0);
      if (glow < .02) continue;
      canvas.drawPath(
        Path()..addPolygon([
          for (final (px, py) in facet.shape) Offset(px, -py),
        ], true),
        Paint()..color = _gleam[n % 6].withAlpha((235 * glow).round()),
      );
    }
    canvas.restore();

    // Two lights chase each other round the ring, each with a long tail.
    final head = seconds * 4.4 % (2 * pi);
    canvas
      ..save()
      ..clipPath(_Jewel.face)
      ..rotate(head)
      ..drawCircle(
        Offset.zero,
        1,
        Paint()
          ..shader = ui.Gradient.sweep(
            Offset.zero,
            [
              for (var i = 0; i < 2; i++) ...[
                const Color(0x0036ff9c),
                const Color(0xff36ff9c).withAlpha((150 * fire).round()),
                const Color(0xfff0fff7).withAlpha((245 * fire).round()),
                const Color(0x0036ff9c),
              ],
            ],
            const [0, .34, .485, .5, .5, .84, .985, 1],
          ),
      )
      ..restore();
    for (final side in const [.485, .985]) {
      _star(canvas, on(head + side * 2 * pi), .40 * fire, white, fire);
    }

    // Large glints on the points of the mark, one after another.
    for (var i = 0; i < 3; i++) {
      final beat = seconds * 1.9 + i / 3;
      final k = sin(beat % 1 * pi) * fire;
      final (x, y) = _markFacets[(beat.floor() * 5 + i * 4) % 12].shape.first;
      final tip = Offset(x, -y) * (_Jewel.mark / 2 * .92);
      _star(canvas, tip, .44 * k, white, k, beat % 1 * .5);
    }
  }

  /// A glint with four long points and a soft heart.
  static void _star(
    Canvas canvas,
    Offset at,
    double r,
    Color color,
    double alpha, [
    double turn = 0,
  ]) {
    if (r <= 0) return;
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..drawCircle(
        Offset.zero,
        r * .62,
        Paint()
          ..shader = ui.Gradient.radial(Offset.zero, r * .62, [
            color.withAlpha((170 * alpha).round()),
            color.withAlpha(0),
          ]),
      )
      ..rotate(turn)
      ..drawPath(
        Path()..addPolygon([
          for (var i = 0; i < 8; i++)
            Offset.fromDirection(i * pi / 4, i.isEven ? r : r * .10),
        ], true),
        Paint()..color = Colors.white.withAlpha((255 * alpha).round()),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_FirePainter old) =>
      old.seconds != seconds || old.fire != fire;
}
