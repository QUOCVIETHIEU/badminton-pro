part of 'main.dart';

/// Where the camera is; [aside] is how far the item makes room (1) for the
/// plate.
typedef _OrbitShot = ({double turn, double tilt, double zoom, double aside});

/// A quick view: a place of the camera with a name.
typedef _OrbitView = ({String label, double turn, double tilt, double zoom});

/// Turning an item in a close look: drag to turn and tilt, pinch, scroll or
/// use the buttons to zoom, double-tap to put it back.
mixin _Orbit<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  static const _minZoom = .7, _maxZoom = 5.0, _steep = 1.45;

  /// The row of controls covers the foot of the stage.
  static const bar = 62.0;

  /// The first one is where it starts, turning by itself.
  List<_OrbitView> get views;

  /// Draws the item as [shot] sees it.
  CustomPainter scene();

  /// Lets something move on the item itself, [dt] seconds on.
  void pass(double dt) {}

  late final Ticker ticker;
  Duration last = Duration.zero;
  late _OrbitShot shot = _of(0);
  double _zoomFrom = 1, spin = 0;
  bool auto = true, held = false;
  double? _goal;
  int? view = 0;
  ({_OrbitShot from, _OrbitShot to})? _flight;
  double _flown = 0;

  _OrbitShot _of(int k) {
    final v = views[k];
    return (turn: v.turn, tilt: v.tilt, zoom: v.zoom, aside: 1);
  }

  void _open(int v) {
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
      auto = v == 0;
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
      pass(dt);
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

  /// Closer in, the item moves to the middle of the stage.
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

  Widget orbitStage(Size size) => Listener(
    onPointerSignal: (e) {
      if (e is! PointerScrollEvent) return;
      _goal = null;
      _flight = null;
      view = null;
      _zoomTo(shot.zoom * exp(-e.scrollDelta.dy * .002));
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: () => _open(0),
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
      child: CustomPaint(size: size, painter: scene()),
    ),
  );

  Widget controls(int tier) => _ViewBar(
    tier: tier,
    labels: [for (final v in views) v.label],
    lit: view,
    onView: _open,
    auto: auto,
    onAuto: () => setState(() {
      _flight = null;
      auto = !auto;
      spin = 0;
    }),
    zoom: shot.zoom,
    onOut: (_goal ?? shot.zoom) > _minZoom + .001 ? () => _step(1 / 1.5) : null,
    onIn: (_goal ?? shot.zoom) < _maxZoom - .001 ? () => _step(1.5) : null,
  );

  /// The room sinks into the dark behind the controls.
  static void sink(Canvas canvas, Size size) {
    final foot = size.height - bar;
    canvas.drawRect(
      Rect.fromLTRB(0, foot - 14, size.width, size.height),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, foot - 14),
          Offset(0, foot + 40),
          const [Color(0x00060b14), Color(0xff060b14)],
        ),
    );
  }
}
