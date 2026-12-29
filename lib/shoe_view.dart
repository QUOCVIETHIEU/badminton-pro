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

/// Where the camera is; [aside] is how far the pair makes room (1) for the
/// plate.
typedef _ShoeShot = ({double turn, double tilt, double zoom, double aside});

class _ShoeViewerState extends State<_ShoeViewer>
    with SingleTickerProviderStateMixin {
  static const _minZoom = .7, _maxZoom = 5.0, _steep = 1.45;
  late final Ticker ticker;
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

  Duration last = Duration.zero;
  _ShoeShot shot = _of(_ShoeView.pair);
  double _zoomFrom = 1, spin = 0;
  bool auto = true, held = false;
  double? _goal;
  _ShoeView? view = _ShoeView.pair;
  ({_ShoeShot from, _ShoeShot to})? _flight;
  double _flown = 0;

  static _ShoeShot _of(_ShoeView v) => (
    turn: v.turn,
    tilt: v.tilt,
    zoom: _ShoeView.pair.wide / v.wide,
    aside: 1,
  );

  void _open(_ShoeView v) {
    final to = _of(v);
    // The short way round.
    var turn = to.turn;
    while (turn - shot.turn > pi) {
      turn -= 2 * pi;
    }
    while (turn - shot.turn < -pi) {
      turn += 2 * pi;
    }
    setState(() {
      view = v;
      auto = v == _ShoeView.pair;
      spin = 0;
      _goal = null;
      _flown = 0;
      _flight = (
        from: shot,
        to: (turn: turn, tilt: to.tilt, zoom: to.zoom, aside: to.aside),
      );
    });
  }

  @override
  void initState() {
    super.initState();
    ticker = createTicker((now) {
      final dt = min(.05, (now - last).inMicroseconds / 1e6);
      last = now;
      if (_flight case (:final from, :final to)?) {
        _flown = min(1, _flown + dt / .6);
        final t = Curves.easeInOutCubic.transform(_flown);
        double way(double a, double b) => a + (b - a) * t;
        setState(() {
          shot = (
            turn: way(from.turn, to.turn),
            tilt: way(from.tilt, to.tilt),
            zoom: from.zoom * pow(to.zoom / from.zoom, t),
            aside: way(from.aside, to.aside),
          );
          if (_flown == 1) _flight = null;
        });
        return;
      }
      if (_goal case final goal?) {
        final near = (goal / shot.zoom - 1).abs() < .004;
        _zoomTo(
          near
              ? goal
              : shot.zoom * pow(goal / shot.zoom, 1 - exp(-13 * dt)).toDouble(),
        );
        if (near) _goal = null;
      }
      if (auto && !held) {
        _turn(.45 * dt);
      } else if (!held && spin != 0) {
        _turn(spin * dt);
        spin = spin.abs() < .03 ? 0 : spin * exp(-2.4 * dt);
      }
    })..start();
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  void _turn(double by, [double tilt = 0]) => setState(() {
    shot = (
      turn: shot.turn + by,
      tilt: (shot.tilt + tilt).clamp(-_steep, _steep),
      zoom: shot.zoom,
      aside: shot.aside,
    );
  });

  /// Closer in, the pair moves to the middle of the stage.
  void _zoomTo(double to) => setState(() {
    final zoom = to.clamp(_minZoom, _maxZoom);
    shot = (
      turn: shot.turn,
      tilt: shot.tilt,
      zoom: zoom,
      aside: (1 - (zoom - 1.65) / .7).clamp(0.0, 1.0),
    );
  });

  void _step(double by) => setState(() {
    final from = _goal ?? shot.zoom;
    final to = (from * by).clamp(_minZoom, _maxZoom);
    // The buttons always stop at 1.0× on their way past it.
    _goal = (from - 1) * (to - 1) < -1e-6 ? 1 : to;
    _flight = null;
    view = null;
  });

  Widget _stage(Size size) => Listener(
    onPointerSignal: (e) {
      if (e is! PointerScrollEvent) return;
      _goal = null;
      _flight = null;
      view = null;
      _zoomTo(shot.zoom * exp(-e.scrollDelta.dy * .002));
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: () => _open(_ShoeView.pair),
      onScaleStart: (_) {
        held = true;
        _goal = null;
        _flight = null;
        spin = 0;
        _zoomFrom = shot.zoom;
      },
      onScaleUpdate: (d) {
        view = null;
        if (d.pointerCount > 1) {
          _zoomTo(_zoomFrom * d.scale);
        } else {
          auto = false;
          final by = .011 / sqrt(shot.zoom);
          _turn(d.focalPointDelta.dx * by, d.focalPointDelta.dy * by * .8);
        }
      },
      onScaleEnd: (d) {
        held = false;
        final flick = d.velocity.pixelsPerSecond.dx * .009 / sqrt(shot.zoom);
        spin = d.pointerCount > 0 || flick.abs() < .4
            ? 0
            : flick.clamp(-9.0, 9.0);
      },
      child: CustomPaint(size: size, painter: _ShoeStage(body, shot)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final tier = item.numAt('tier').toInt();
    final speed = item.numAt('speed').toInt();
    return _ViewerCase(
      tier: tier,
      closeUp: shot.aside < .5,
      stage: _stage,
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
      bar: _ViewBar(
        tier: tier,
        labels: [for (final v in _ShoeView.values) v.label],
        lit: view?.index,
        onView: (i) => _open(_ShoeView.values[i]),
        auto: auto,
        onAuto: () => setState(() {
          _flight = null;
          auto = !auto;
          spin = 0;
        }),
        zoom: shot.zoom,
        onOut: (_goal ?? shot.zoom) > _minZoom + .001
            ? () => _step(1 / 1.5)
            : null,
        onIn: (_goal ?? shot.zoom) < _maxZoom - .001 ? () => _step(1.5) : null,
      ),
    );
  }
}

class _ShoeStage extends CustomPainter {
  _ShoeStage(this.body, this.shot);
  final Body body;
  final _ShoeShot shot;

  /// The row of controls covers the foot of the stage.
  static const _bar = 62.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(rect)
      ..drawRect(rect, Paint()..color = const Color(0xff060b14));
    final middle = Offset(
      size.width * (.5 + .165 * shot.aside),
      12 + (size.height - _bar - 12) / 2,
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
        min((size.height - _bar - 12) / .235, size.width * .46 / .36) *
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
    // The room sinks into the dark behind the controls.
    final foot = size.height - _bar;
    canvas
      ..drawRect(
        Rect.fromLTRB(0, foot - 14, size.width, size.height),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, foot - 14),
            Offset(0, foot + 40),
            const [Color(0x00060b14), Color(0xff060b14)],
          ),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ShoeStage old) => old.shot != shot || old.body != body;
}
