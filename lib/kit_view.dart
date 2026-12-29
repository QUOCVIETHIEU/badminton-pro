part of 'main.dart';

/// Paints the kit with nobody in it, as large as [area] allows. Returns its
/// middle and how many pixels a metre of the scene around it takes.
(Offset, double) _paintGarment(
  Canvas canvas,
  Finish finish,
  Rect area, {
  bool bottoms = true,
  double turn = .30,
}) {
  final body = Body(true, detail: true, outfit: {'Kit': finish})
    ..garment(bottoms: bottoms);
  Offset project(P p) {
    final a = p.yaw(turn);
    return Offset(-a.x, .10 * a.y - a.z);
  }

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
    P(0, 1, .10).yaw(-turn).unit,
    shine: true,
    sheet: _KitPrint.card,
  );
  return (area.center, area.longestSide / .67);
}

/// The quick views of the kit viewer: how far the player is turned, the
/// height looked at and how many metres of it fill the stage.
enum _KitView {
  full('Outfit', -.30, 1.07, 1.52),
  front('Front', 0, 1.14, 1.18),
  back('Rear', pi, 1.14, 1.18),
  chest('Chest', .10, 1.30, .50),
  sleeve('Sleeve', 1.18, 1.32, .50),
  shorts('Shorts', -.62, .80, .62);

  const _KitView(this.label, this.turn, this.at, this.tall);
  final String label;
  final double turn, at, tall;
  bool get close => index > back.index;
}

/// The store's close look at a kit, worn by the player: drag to turn, pinch,
/// scroll or use the buttons to zoom, double-tap to put it back.
class _KitViewer extends StatefulWidget {
  const _KitViewer(
    this.item,
    this.body, {
    required this.mirrored,
    required this.best,
    required this.reach,
    required this.road,
    this.worn,
    this.onTake,
  });
  final RowData item;
  final Body body;

  /// Left-handers are drawn as in a mirror.
  final bool mirrored;

  /// The kit in use, to compare with, and the most stamina any kit has.
  final RowData? worn;
  final int best;

  /// How many of the [road]'s events this kit is good enough for.
  final int reach, road;

  /// Buys the kit, or wears one already owned. Null while it is in use.
  final VoidCallback? onTake;

  static const _stories = [
    'CLUB SHIRT', 'JADE MARBLE', 'TWO FACES', 'BLADE CUTS', //
    'MELTING ICE', 'LIVING LAVA', 'NIGHT SKY', 'RING OF LIGHT', //
    'TOTAL ECLIPSE',
  ];

  @override
  State<_KitViewer> createState() => _KitViewerState();
}

/// Where the camera is: the turn, the zoom, the height looked at and how far
/// the player stands aside (1) for the plate.
typedef _KitShot = ({double turn, double zoom, double at, double aside});

class _KitViewerState extends State<_KitViewer>
    with SingleTickerProviderStateMixin {
  static const _minZoom = .7, _maxZoom = 5.0;
  late final Ticker ticker;
  Duration last = Duration.zero;
  _KitShot shot = _of(_KitView.full);
  double _zoomFrom = 1, spin = 0;
  bool auto = true, held = false;
  double? _goal;
  _KitView? view = _KitView.full;
  ({_KitShot from, _KitShot to})? _flight;
  double _flown = 0;

  static _KitShot _of(_KitView v) => (
    turn: v.turn,
    zoom: _KitView.full.tall / v.tall,
    at: v.at,
    aside: v.close ? 0 : 1,
  );

  void _open(_KitView v) {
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
      auto = v == _KitView.full;
      spin = 0;
      _goal = null;
      _flown = 0;
      _flight = (
        from: shot,
        to: (turn: turn, zoom: to.zoom, at: to.at, aside: to.aside),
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
            zoom: from.zoom * pow(to.zoom / from.zoom, t),
            at: way(from.at, to.at),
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

  void _turn(double by) => setState(() {
    shot = (
      turn: shot.turn + by,
      zoom: shot.zoom,
      at: shot.at,
      aside: shot.aside,
    );
  });

  /// Closer in, the player moves to the middle of the stage.
  void _zoomTo(double to, {double lift = 0}) => setState(() {
    final zoom = to.clamp(_minZoom, _maxZoom);
    shot = (
      turn: shot.turn,
      zoom: zoom,
      at: (shot.at + lift).clamp(.25, 1.75),
      aside: (1 - (zoom - 1.3) / .7).clamp(0.0, 1.0),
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
      onDoubleTap: () => _open(_KitView.full),
      onScaleStart: (_) {
        held = true;
        _goal = null;
        _flight = null;
        spin = 0;
        _zoomFrom = shot.zoom;
      },
      onScaleUpdate: (d) {
        view = null;
        // A drag turns the player and slides the view up or down.
        final lift = d.focalPointDelta.dy / _KitStage.metre(size, shot.zoom);
        if (d.pointerCount > 1) {
          _zoomTo(_zoomFrom * d.scale, lift: lift);
        } else {
          auto = false;
          _turn(d.focalPointDelta.dx * .011 / sqrt(shot.zoom));
          if (shot.zoom > 1.05) _zoomTo(shot.zoom, lift: lift);
        }
      },
      onScaleEnd: (d) {
        held = false;
        final flick = d.velocity.pixelsPerSecond.dx * .009 / sqrt(shot.zoom);
        spin = d.pointerCount > 0 || flick.abs() < .4
            ? 0
            : flick.clamp(-9.0, 9.0);
      },
      child: CustomPaint(
        size: size,
        painter: _KitStage(widget.body, shot, widget.mirrored),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final tier = item.numAt('tier').toInt();
    final stamina = 2 * item.numAt('endurance').toInt();
    return _ViewerCase(
      tier: tier,
      closeUp: shot.zoom > 1.45,
      stage: _stage,
      item: item,
      onTake: widget.onTake,
      style: _KitViewer._stories[tier],
      gains: [
        (
          label: 'Stamina',
          // White is what the player has now, lime what this kit adds.
          had: 2 * (widget.worn?.numAt('endurance') ?? 0).toInt(),
          now: stamina,
          top: 2 * widget.best,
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
      // See _CareerMatch: stamina slows how fast a rally tires the player.
      effects: [('Energy drain', '−${(.7 * stamina).toStringAsFixed(1)}%')],
      bar: _ViewBar(
        tier: tier,
        labels: [for (final v in _KitView.values) v.label],
        lit: view?.index,
        onView: (i) => _open(_KitView.values[i]),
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

class _KitStage extends CustomPainter {
  _KitStage(this.body, this.shot, this.mirrored)
    : super(repaint: _FlagArt.arrivals);
  final Body body;
  final _KitShot shot;
  final bool mirrored;

  /// The row of controls covers the foot of the stage.
  static const _bar = 62.0;
  static double metre(Size size, double zoom) =>
      (size.height - _bar - 12) / _KitView.full.tall * zoom;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(rect)
      ..drawRect(rect, Paint()..color = const Color(0xff060b14));
    // The racket's room: one soft lamp, and a breath of the kit's colour.
    final middle = Offset(
      size.width * (.5 + .185 * shot.aside),
      12 + (size.height - _bar - 12) / 2,
    );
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
    lamp(middle, size.width * .55, const Color(0xff2a4058));
    lamp(
      middle + Offset(size.width * .14, -size.height * .3),
      size.width * .35,
      Color(0xff000000 | body.accent).withAlpha(26),
    );
    final scale = metre(size, shot.zoom);
    final turn = mirrored ? -shot.turn : shot.turn;
    drawBody(
      canvas,
      body,
      (p) {
        final v = p.yaw(turn);
        return middle +
            Offset(mirrored ? v.x : -v.x, shot.at - v.z + v.y * .06) * scale;
      },
      const P(0, 1, .06).yaw(-turn).unit,
      mirrored: mirrored,
      shine: true,
    );
    // The room sinks into the dark behind the controls.
    final floor = size.height - _bar;
    canvas
      ..drawRect(
        Rect.fromLTRB(0, floor - 14, size.width, size.height),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, floor - 14),
            Offset(0, floor + 40),
            const [Color(0x00060b14), Color(0xff060b14)],
          ),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_KitStage old) =>
      old.shot != shot || old.body != body || old.mirrored != mirrored;
}
