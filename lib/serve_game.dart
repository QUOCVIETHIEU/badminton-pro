part of 'main.dart';

enum _Aim { across, along, flight, landed }

/// Serve to the circle: six serves, from the right and the left in turn, into
/// the service court across the net. One touch stops the direction, the next
/// the depth.
class _ServeGame extends _MiniPage {
  const _ServeGame(super.menu);
  @override
  State<_ServeGame> createState() => _ServeGameState();
}

/// What the painter shows of a round, in metres on the far half: x across
/// from the middle, y away from the net.
class _Range extends ChangeNotifier {
  _Aim phase = _Aim.across;

  /// The side served to: 1 is the right of the picture.
  double side = 1;
  Offset target = const Offset(1.2, 4.4);
  double x = 0, y = 3.4;

  /// Seconds into the present phase.
  double t = 0;
  void moved() => notifyListeners();
}

class _ServeGameState extends State<_ServeGame>
    with SingleTickerProviderStateMixin, _MiniRound {
  static const serves = 6, flight = .62;
  final range = _Range(), dice = Random();
  final marks = <int>[];
  late final Ticker ticker;
  Duration last = Duration.zero;

  @override
  MiniGame get game => MiniGame.serve;
  @override
  String get title => 'Serve to the circle';
  @override
  IconData get icon => Icons.ads_click_rounded;
  @override
  Color get color => const Color(0xff17a673);
  @override
  int get score => marks.fold(0, (a, b) => a + b);

  @override
  void initState() {
    super.initState();
    ready();
    ticker = createTicker(_tick);
    begin();
  }

  @override
  void dispose() {
    ticker.dispose();
    range.dispose();
    sounds.dispose();
    super.dispose();
  }

  @override
  void begin() {
    marks.clear();
    _next();
    last = Duration.zero;
    if (!ticker.isActive) ticker.start();
  }

  void _next() {
    // From the right court first, always to the one diagonally across.
    final side = marks.length.isEven ? -1.0 : 1.0;
    range
      ..side = side
      ..target = Offset(
        side * (.75 + dice.nextDouble() * 1.05),
        3.1 + dice.nextDouble() * 2.7,
      )
      ..phase = _Aim.across
      ..t = dice.nextDouble() * 2;
  }

  /// To and fro between -1 and 1, a little faster with every serve.
  double _swing(double t) {
    final p = (t * (1 + .1 * marks.length) / 2.5) % 1;
    return p < .5 ? p * 4 - 1 : 3 - p * 4;
  }

  void _tick(Duration now) {
    final dt = min(.05, (now - last).inMicroseconds / 1e6);
    last = now;
    range.t += dt;
    switch (range.phase) {
      case _Aim.across:
        range.x = range.side * 1.3 + _swing(range.t) * 1.25;
      case _Aim.along:
        range.y = 4.3 + _swing(range.t) * 2.3;
      case _Aim.flight:
        if (range.t >= flight) _land();
      case _Aim.landed:
        if (range.t >= .85) {
          if (marks.length == serves) {
            ticker.stop();
            finish();
          } else {
            setState(_next);
          }
        }
    }
    range.moved();
  }

  void _touch() {
    if (over) return;
    switch (range.phase) {
      case _Aim.across:
        HapticFeedback.selectionClick();
        setState(() {
          range
            ..phase = _Aim.along
            ..t = dice.nextDouble() * 2;
        });
      case _Aim.along:
        HapticFeedback.lightImpact();
        play(CourtClip.shortClear, .9);
        setState(() {
          range
            ..phase = _Aim.flight
            ..t = 0;
        });
      case _:
        break;
    }
  }

  void _land() {
    final off = (range.target - Offset(range.x, range.y)).distance;
    final mark = _RangePainter.rings.indexWhere((r) => off <= r);
    play(mark == 0 ? CourtClip.applause : CourtClip.floor);
    if (mark == 0) HapticFeedback.mediumImpact();
    setState(() {
      marks.add(mark < 0 ? 0 : 3 - mark);
      range
        ..phase = _Aim.landed
        ..t = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final across = range.phase == _Aim.across;
    return shell([
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _touch(),
        child: RepaintBoundary(
          child: CustomPaint(painter: _RangePainter(range)),
        ),
      ),
      if (!over) ...[
        board(slots(marks, serves, 3)),
        Positioned(
          right: 26,
          bottom: 24,
          width: 220,
          height: 52,
          child: Opacity(
            opacity: range.phase.index < _Aim.flight.index ? 1 : .4,
            child: _ConfirmButton(
              label: across ? 'Set direction' : 'Set depth',
              icon: across ? Icons.swap_horiz_rounded : Icons.swap_vert_rounded,
              color: lime,
              text: navy,
              onTap: _touch,
            ),
          ),
        ),
        if (marks.isEmpty)
          hint('Tap to stop the line. First the direction, then the depth.'),
        if (range.phase == _Aim.landed)
          Align(
            // On the near court, so the ring and the shuttle stay in sight.
            alignment: const Alignment(-.12, .62),
            child: verdict(
              '${_tr(const ['Off target', 'On the edge', 'Very close', 'Bullseye!'][marks.last])}'
              '${marks.last > 0 ? '   +${marks.last}' : ''}',
              marks.last / 3,
              marks.length,
            ),
          ),
      ],
    ]);
  }
}

/// The far half of a court seen over the net, with the mark on it, the line
/// that is being aimed and the shuttle.
class _RangePainter extends CustomPainter {
  _RangePainter(_Range this.range) : super(repaint: range);
  const _RangePainter.still() : range = null;
  final _Range? range;

  /// The radii of the mark's three rings, in metres.
  static const rings = [.27, .52, .82];

  @override
  void paint(Canvas canvas, Size size) {
    final still = range == null;
    final w = size.width, h = size.height;
    // A camera 7 m up and 8 m behind the net.
    final f = still ? min(h * 2.4, w * 1.35) : h * 1.62;
    final sky = still ? -h * .42 : -h * .60;
    Offset at(double x, double y, [double z = 0]) {
      final k = f / (y + 8);
      return Offset(w / 2 + x * k, sky + (7 - z) * k);
    }

    Path quad(double x1, double y1, double x2, double y2) =>
        Path()
          ..addPolygon([at(x1, y1), at(x2, y1), at(x2, y2), at(x1, y2)], true);

    canvas
      ..drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), const [
            Color(0xff061521),
            Color(0xff0c3145),
          ]),
      )
      ..drawPath(
        quad(-4.4, -3.6, 4.4, 8.2),
        Paint()
          ..shader = ui.Gradient.linear(at(0, 8), at(0, -3), const [
            Color(0xff0c5a48),
            Color(0xff12856a),
          ]),
      );
    final line = Paint()..color = const Color(0xe6f5fcff);
    void across(double y) =>
        canvas.drawPath(quad(-3.05, y - .03, 3.05, y + .03), line);
    void along(double x, double from, double to) =>
        canvas.drawPath(quad(x - .025, from, x + .025, to), line);
    across(6.7);
    across(5.94);
    across(1.98);
    across(-1.98);
    for (final x in [-3.05, -2.59, 2.59, 3.05]) {
      along(x, -3.6, 6.7);
    }
    along(0, 1.98, 6.7);
    along(0, -3.6, -1.98);

    final r = range;
    // The court to serve into.
    final side = r?.side ?? 1;
    canvas.drawPath(
      quad(side * .03, 1.98, side * 2.59, 6.7),
      Paint()..color = const Color(0x2ed4ff49),
    );

    // The mark: three rings painted on the floor.
    final mark = r?.target ?? const Offset(1.25, 4.6);
    Path ring(double radius) => Path()
      ..addPolygon([
        for (var i = 0; i < 48; i++)
          at(
            mark.dx + radius * cos(i * pi / 24),
            mark.dy + radius * sin(i * pi / 24),
          ),
      ], true);
    for (final (i, color) in const [
      Color(0xfff2603a),
      Color(0xfff5fcff),
      lime,
    ].indexed) {
      canvas.drawPath(ring(rings[2 - i]), Paint()..color = color);
    }

    if (r != null && r.phase.index <= _Aim.flight.index) {
      canvas.drawPath(
        quad(r.x - .05, .05, r.x + .05, 6.7),
        Paint()..color = lime.withAlpha(r.phase == _Aim.across ? 255 : 150),
      );
      if (r.phase != _Aim.across) {
        canvas.drawPath(
          quad(side * .03, r.y - .06, side * 2.59, r.y + .06),
          Paint()..color = lime.withAlpha(r.phase == _Aim.along ? 255 : 110),
        );
      }
    }

    // The net, with the court seen through it.
    final mesh = Path()
      ..addPolygon([
        at(-3.05, 0, 1.55), at(3.05, 0, 1.55), at(3.05, 0, .76), //
        at(-3.05, 0, .76),
      ], true);
    canvas.drawPath(mesh, Paint()..color = const Color(0x3d04101c));
    final thread = Paint()
      ..color = const Color(0x40dfe9f5)
      ..strokeWidth = .6;
    for (var x = -3.0; x < 3.05; x += .15) {
      canvas.drawLine(at(x, 0, 1.55), at(x, 0, .76), thread);
    }
    for (var z = .76; z < 1.5; z += .15) {
      canvas.drawLine(at(-3.05, 0, z), at(3.05, 0, z), thread);
    }
    canvas.drawPath(
      Path()..addPolygon([
        at(-3.05, 0, 1.55), at(3.05, 0, 1.55), at(3.05, 0, 1.47), //
        at(-3.05, 0, 1.47),
      ], true),
      Paint()..color = white,
    );
    for (final x in [-3.08, 3.08]) {
      canvas.drawLine(
        at(x, 0, 1.58),
        at(x, 0),
        Paint()
          ..color = const Color(0xffc9d6e4)
          ..strokeWidth = f * .008,
      );
    }

    if (r == null) return;
    // From the racket below the picture to where it was aimed.
    (Offset, double) place(double k) {
      final y = -4.2 + (r.y + 4.2) * k;
      final x = -r.side * .7 * (1 - k) + r.x * k;
      final z = .8 * (1 - k) + 4 * 2.5 * k * (1 - k);
      return (at(x, y, z), f / (y + 8) * .16);
    }

    if (r.phase == _Aim.flight) {
      final k = (r.t / _ServeGameState.flight).clamp(0.0, 1.0);
      for (var i = 8; i > 0; i--) {
        final (a, wide) = place(max(0, k - i * .025));
        final (b, _) = place(max(0, k - (i - 1) * .025));
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = white.withAlpha(110 - i * 12)
            ..strokeWidth = wide * (1 - i * .09),
        );
      }
      final (here, wide) = place(k);
      final (then, _) = place(min(1, k + .03));
      _shuttle(canvas, here, (then - here).direction, wide);
    } else if (r.phase == _Aim.landed) {
      final here = at(r.x, r.y);
      final k = (r.t / .35).clamp(0.0, 1.0);
      // A short burst of chips where it came down.
      if (k < 1) {
        for (var i = 0; i < 8; i++) {
          final way = Offset.fromDirection(i * pi / 4 + .3);
          final from = Offset(way.dx, way.dy * .6) * (8 + 26 * k);
          canvas.drawLine(
            here + from,
            here + from * 1.35,
            Paint()
              ..color = white.withAlpha((220 * (1 - k)).round())
              ..strokeWidth = 2.4,
          );
        }
      }
      _shuttle(canvas, here, .9, f / (r.y + 8) * .16);
    }
  }

  /// A shuttle flying towards [way], cork first.
  static void _shuttle(Canvas canvas, Offset at, double way, double u) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(way)
      ..drawPath(
        Path()..addPolygon([
          Offset(0, -u * .34),
          Offset(-u * 1.7, -u * .95),
          Offset(-u * 1.55, 0),
          Offset(-u * 1.7, u * .95),
          Offset(0, u * .34),
        ], true),
        Paint()..color = white,
      );
    final rib = Paint()
      ..color = const Color(0xff9fb0c4)
      ..strokeWidth = u * .08;
    for (final y in [-.5, 0.0, .5]) {
      canvas.drawLine(Offset(0, u * y * .5), Offset(-u * 1.6, u * y), rib);
    }
    canvas
      ..drawLine(Offset(-u * .85, -u * .62), Offset(-u * .85, u * .62), rib)
      ..drawArc(
        Rect.fromCircle(center: Offset(u * .02, 0), radius: u * .38),
        -pi / 2,
        pi,
        true,
        Paint()..color = const Color(0xfff3e3c3),
      )
      ..drawRect(
        Rect.fromLTRB(-u * .12, -u * .38, u * .04, u * .38),
        Paint()..color = const Color(0xff1f8a5f),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_RangePainter old) => old.range != range;
}
