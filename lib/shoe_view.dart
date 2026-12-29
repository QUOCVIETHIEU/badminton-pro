part of 'main.dart';

/// Paints a pair of shoes as large as [area] allows: the near one from its
/// side, the other above it, turned to show its laces. Returns its middle
/// and how many pixels a metre of the scene around it takes.
(Offset, double) _paintShoes(
  Canvas canvas,
  Finish finish,
  Rect area, {
  bool pair = true,
}) {
  final body = Body(true, detail: true, outfit: {'Shoes': finish});
  // Each hangs in the air: which way its toe points, and how far it has
  // rolled over toward the eye.
  void hang(P at, int side, P toe, double roll) {
    final forward = toe.unit;
    final out = forward.cross(Body.up).unit, top = out.cross(forward);
    body.placeShoe(at, side, forward, top * cos(roll) + out * sin(roll));
  }

  if (pair) {
    hang(const P(-.050, 0, .165), -1, const P(.80, .42, -.42), -.62);
    hang(const P(-.095, .10, 0), 1, const P(.88, .20, -.46), -.10);
  } else {
    hang(const P(0, 0), 1, const P(.93, .30, -.10), -.22);
  }
  const eye = P(0, 1, .16);
  Offset project(P p) => Offset(-p.x, .16 * p.y - p.z);
  var bounds = Rect.fromPoints(
    project(body.points.first),
    project(body.points.last),
  );
  for (final p in body.points) {
    final at = project(p);
    bounds = bounds.expandToInclude(Rect.fromPoints(at, at));
  }
  final scale = min(area.width / bounds.width, area.height / bounds.height);
  drawBody(
    canvas,
    body,
    (p) => area.center + (project(p) - bounds.center) * scale,
    eye.unit,
    shine: true,
    sheet: _KitPrint.card,
  );
  return (area.center, area.longestSide / .67);
}

/// The quick views of the shoe viewer: the turn and the tilt of the camera,
/// and how many metres fill the stage.
enum _ShoeView {
  pair('Pair', .62, .34, .36),
  side('Side', pi / 2, .08, .30),
  front('Toe', .10, .42, .27),
  heel('Heel', 2.75, .24, .22),
  top('From above', .02, 1.38, .36),
  sole('Sole', pi / 2, -1.30, .37);

  const _ShoeView(this.label, this.turn, this.tilt, this.wide);
  final String label;
  final double turn, tilt, wide;
}

/// The store's close look at a pair of shoes: drag to turn and tilt, pinch,
/// scroll or use the buttons to zoom, double-tap to put it back.
class _ShoeViewer extends StatefulWidget {
  const _ShoeViewer(
    this.item,
    this.finish, {
    required this.onDials,
    required this.best,
    required this.reach,
    required this.road,
    this.worn,
    this.onTake,
  });
  final RowData item;
  final Finish finish;

  /// Told whether the player wants dials instead of laces.
  final ValueChanged<bool> onDials;

  /// The shoes in use, to compare with, and the most speed any pair has.
  final RowData? worn;
  final int best;

  /// How many of the [road]'s events this pair is good enough for.
  final int reach, road;

  /// Buys the pair, or puts on one already owned. Null while it is in use.
  final VoidCallback? onTake;

  static const _stories = [
    'CLUB SHOES', 'JADE MARBLE', 'TWO FACES', 'BLADE CUTS', //
    'MELTING ICE', 'LIVING LAVA', 'NIGHT SKY', 'RING OF LIGHT', //
    'TOTAL ECLIPSE',
  ];

  @override
  State<_ShoeViewer> createState() => _ShoeViewerState();
}

class _ShoeViewerState extends State<_ShoeViewer>
    with SingleTickerProviderStateMixin, _Orbit {
  late bool dials = widget.finish.dials;
  late Body body = _pair();

  Body _pair() {
    final own = widget.finish;
    final Finish finish = (
      base: own.base,
      trim: own.trim,
      shape: own.shape,
      detail: own.detail,
      nation: own.nation,
      name: own.name,
      dials: dials,
    );
    final b = Body(true, detail: true, outfit: {'Shoes': finish});
    for (final side in [1, -1]) {
      final toe = P(side * .09, 1).unit;
      b.placeShoe(P(side * .073, -.062, .064), side, toe, Body.up);
    }
    return b;
  }

  void _close(bool on) {
    if (on == dials) return;
    setState(() {
      dials = on;
      body = _pair();
    });
    widget.onDials(on);
  }

  @override
  List<_OrbitView> get views => [
    for (final v in _ShoeView.values)
      (
        label: v.label,
        turn: v.turn,
        tilt: v.tilt,
        zoom: _ShoeView.pair.wide / v.wide,
      ),
  ];

  @override
  CustomPainter scene() => _ShoeStage(body, shot);

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final tier = item.numAt('tier').toInt();
    final speed = item.numAt('speed').toInt();
    return _ViewerCase(
      tier: tier,
      closeUp: shot.aside < .5,
      stage: orbitStage,
      item: item,
      onTake: widget.onTake,
      option: Align(
        alignment: Alignment.centerLeft,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: const Color(0xff101929),
            shape: _Lean(
              side: BorderSide(color: _classLight(tier).withAlpha(90)),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            child: _LeanTabs(
              tier: tier,
              labels: const ['Laces', 'Dials'],
              lit: dials ? 1 : 0,
              onPick: (i) => _close(i == 1),
            ),
          ),
        ),
      ),
      style: _ShoeViewer._stories[tier],
      gains: [
        (
          label: 'Speed',
          // White is what the player has now, lime what this pair adds.
          had: (widget.worn?.numAt('speed') ?? 0).toInt(),
          now: speed,
          top: widget.best,
          share: false,
        ),
        (
          label: 'Good up to milestone',
          had: 0,
          now: widget.reach,
          top: widget.road,
          share: true,
        ),
      ],
      // See _CareerMatch: shoes make every step quicker.
      effects: [('Footwork', '+${(.7 * speed).toStringAsFixed(1)}%')],
      bar: controls(tier),
    );
  }
}

class _ShoeStage extends CustomPainter {
  _ShoeStage(this.body, this.shot);
  final Body body;
  final _OrbitShot shot;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(rect)
      ..drawRect(rect, Paint()..color = const Color(0xff060b14));
    final middle = Offset(
      size.width * (.5 + .165 * shot.aside),
      12 + (size.height - _Orbit.bar - 12) / 2,
    );
    final trim = body.outfit!['Shoes']!.trim;
    void lamp(Offset at, double reach, Color color) => canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(
          at,
          reach,
          [color, color.withAlpha(color.a * 255 ~/ 3), color.withAlpha(0)],
          const [0, .45, 1],
        ),
    );
    // Black shoes need more light behind them to stand out.
    final dark = body.outfit!['Shoes']!.base < 0x202030;
    lamp(middle, size.width * .55, Color(dark ? 0xff4a6684 : 0xff2a4058));
    lamp(
      middle + Offset(size.width * .14, -size.height * .3),
      size.width * .35,
      Color(0xff000000 | trim).withAlpha(26),
    );
    final scale =
        min((size.height - _Orbit.bar - 12) / .235, size.width * .46 / .36) *
        shot.zoom;
    final (:turn, :tilt, zoom: _, aside: _) = shot;
    final eye = P(sin(turn) * cos(tilt), cos(turn) * cos(tilt), sin(tilt));
    final right = P(-cos(turn), sin(turn));
    final top = right.cross(eye * -1);
    const heart = P(0, 0, .046);
    Offset project(P p) {
      final q = p - heart;
      return middle + Offset(q.dot(right), -q.dot(top)) * scale;
    }

    // What the pair stands on, as long as it is seen from above.
    final floor = (tilt / .25).clamp(0.0, 1.0);
    if (floor > 0) {
      for (final side in [1.0, -1.0]) {
        canvas.drawPath(
          Path()..addPolygon([
            for (var k = 0; k < 32; k++)
              project(
                P(
                  side * (.076 + .005 * cos(k * pi / 16)) +
                      .052 * cos(k * pi / 16),
                  .146 * sin(k * pi / 16),
                ),
              ),
          ], true),
          Paint()
            ..color = Colors.black.withValues(alpha: .55 * floor)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, .010 * scale),
        );
      }
    }
    drawBody(canvas, body, project, eye, shine: true);
    _Orbit.sink(canvas, size);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShoeStage old) => old.shot != shot || old.body != body;
}
