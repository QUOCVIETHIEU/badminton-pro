part of 'main.dart';

/// One number an item changes: what it is now, what it would be, and the
/// best any item gives. With [share] it is a count out of [top] instead.
typedef _Gain = ({String label, int had, int now, int top, bool share});

/// The light of a class: its own colour where the metal is plain silver.
Color _classLight(int tier) => switch (tier) {
  1 => const Color(0xff84f0ca),
  2 => const Color(0xffffb26b),
  3 => const Color(0xffff8a9c),
  4 => const Color(0xff86ccff),
  5 => const Color(0xffffdc82),
  6 => const Color(0xffffcbb6),
  7 => const Color(0xffffe894),
  8 => const Color(0xfffff3d6),
  _ => const Color(0xffc5d3e6),
};

/// The heavy slanted type of the game's numbers and labels.
TextStyle _sport(double size, [Color color = white]) => TextStyle(
  fontSize: size,
  height: 1.15,
  fontWeight: FontWeight.w900,
  fontStyle: FontStyle.italic,
  color: color,
  fontFeatures: const [ui.FontFeature.tabularFigures()],
);

/// A [_Gain] as a stat bar of slanted blocks, one for each point. What the
/// worn item gives is white, the points this one adds run on in lime and the
/// points it loses stay as red outlines.
class _GainBar extends StatelessWidget {
  const _GainBar(this.gain, this.light);
  final _Gain gain;
  final Color light;

  @override
  Widget build(BuildContext context) {
    final (:label, :had, :now, :top, :share) = gain;
    final step = share ? 0 : now - had;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _T(
                      label.toUpperCase(),
                      maxLines: 1,
                      style: _sport(11, const Color(0xffb9c6d8)),
                    ),
                  ),
                  if (step != 0)
                    Text(
                      '${step > 0 ? '▲' : '▼'}${step.abs()}',
                      style: _sport(12, step > 0 ? lime : _danger),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              TweenAnimationBuilder<double>(
                tween: Tween(
                  begin: share ? 0 : had + .0,
                  end: max(had, now) + .0,
                ),
                duration: const Duration(milliseconds: 750),
                curve: const Interval(.25, 1, curve: Curves.easeOut),
                builder: (_, shown, _) => CustomPaint(
                  size: const Size.fromHeight(11),
                  painter: _BlocksPainter(gain, shown, share ? light : white),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          width: 62,
          child: Text.rich(
            TextSpan(
              text: share ? '$now' : '+$now',
              children: [
                if (share) TextSpan(text: '/$top', style: _sport(12, _muted)),
              ],
            ),
            maxLines: 1,
            textAlign: TextAlign.right,
            style: _sport(25).copyWith(height: 1),
          ),
        ),
      ],
    );
  }
}

class _BlocksPainter extends CustomPainter {
  const _BlocksPainter(this.gain, this.shown, this.color);
  final _Gain gain;
  final double shown;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final (label: _, :had, :now, :top, :share) = gain;
    final h = size.height, lean = h * .45;
    final step = (size.width - lean) / top, gap = min(3.0, step * .24);
    for (var k = 0; k < top; k++) {
      final x = k * step;
      final block = Path()
        ..addPolygon([
          Offset(x + lean, 0),
          Offset(x + lean + step - gap, 0),
          Offset(x + step - gap, h),
          Offset(x, h),
        ], true);
      final lost = !share && k >= now && k < had;
      final lit = k < shown && !lost;
      canvas.drawPath(
        block,
        Paint()
          ..color = lost
              ? _danger.withAlpha(120)
              : !lit
              ? const Color(0x24ffffff)
              : !share && k >= had
              ? lime
              : color,
      );
    }
  }

  @override
  bool shouldRepaint(_BlocksPainter old) =>
      old.shown != shown || old.gain != gain || old.color != color;
}

/// The wall behind the words of the purchase dialog: night blue, cut by two
/// slabs of the class's colour.
class _WallPainter extends CustomPainter {
  const _WallPainter(this.tier);
  final int tier;

  @override
  void paint(Canvas canvas, Size size) {
    final (w, h) = (size.width, size.height);
    final color = switch (tier) {
      5 => const Color(0xffb4501a),
      6 => const Color(0xff3a5fc4),
      7 => const Color(0xff1f7f9e),
      8 => const Color(0xffb08a4a),
      _ => _classFill(tier).$1,
    };
    canvas
      ..drawRect(
        Offset.zero & size,
        Paint()..color = Color.lerp(const Color(0xff0a111e), color, .1)!,
      )
      ..drawPath(
        Path()..addPolygon([
          Offset(w * .7, 0),
          Offset(w, 0),
          Offset(w, h),
          Offset(w * .7 - h * .45, h),
        ], true),
        Paint()..color = color.withAlpha(30),
      )
      ..drawPath(
        Path()..addPolygon([
          Offset(w * .87, 0),
          Offset(w, 0),
          Offset(w, h),
          Offset(w * .87 - h * .45, h),
        ], true),
        Paint()..color = color.withAlpha(34),
      );
  }

  @override
  bool shouldRepaint(_WallPainter old) => old.tier != tier;
}

/// The price as a solid slanted block: a white face that catches the light
/// from above, on a thick side in the colour of the class.
class _PriceBlock extends StatelessWidget {
  const _PriceBlock(this.price, this.side);
  final String price;
  final Color side;

  /// How far the block stands out.
  static const depth = 6.0;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BlockPainter(side),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20 + depth * .5, depth),
      child: Center(
        child: Text(
          price,
          style: _sport(24, navy).copyWith(
            // Pressed into the face: light along its lower edge.
            shadows: const [
              Shadow(color: Color(0xffffffff), offset: Offset(0, 1.3)),
              Shadow(color: Color(0x4d0b1a31), offset: Offset(0, -.6)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _BlockPainter extends CustomPainter {
  const _BlockPainter(this.side);
  final Color side;

  @override
  void paint(Canvas canvas, Size size) {
    const depth = _PriceBlock.depth, push = Offset(depth * .5, depth);
    final w = size.width - push.dx, h = size.height - push.dy, lean = h * .3;
    final a = Offset(lean, 0), b = Offset(w, 0);
    final c = Offset(w - lean, h), d = Offset(0, h);
    Path shape(List<Offset> points) => Path()..addPolygon(points, true);
    final face = shape([a, b, c, d]);
    canvas
      ..drawPath(
        face.shift(push + const Offset(1, 4)),
        Paint()
          ..color = const Color(0xb3000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      // The end turned from the lamp, then the foot below the face.
      ..drawPath(
        shape([b, b + push, c + push, c]),
        Paint()..color = Color.lerp(side, Colors.black, .62)!,
      )
      ..drawPath(
        shape([d, c, c + push, d + push]),
        Paint()
          ..shader = ui.Gradient.linear(d, d + Offset(0, push.dy), [
            Color.lerp(side, Colors.black, .22)!,
            Color.lerp(side, Colors.black, .5)!,
          ]),
      )
      ..drawPath(
        face,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, h),
            const [Color(0xffffffff), Color(0xfff1f6fb), Color(0xffc3cfde)],
            const [0, .5, 1],
          ),
      )
      // A bevel: bright along the top and left, shaded at the foot.
      ..drawPath(
        Path()..addPolygon([
          d + const Offset(1.6, -1),
          a + const Offset(.6, 1),
          b + const Offset(-1.6, 1),
        ], false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = white,
      )
      ..drawLine(
        d + const Offset(1, -.6),
        c + const Offset(-.4, -.6),
        Paint()
          ..strokeWidth = 1.2
          ..color = const Color(0xff97a6ba),
      );
  }

  @override
  bool shouldRepaint(_BlockPainter old) => old.side != side;
}
