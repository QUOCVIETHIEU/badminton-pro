part of 'main.dart';

/// Turns points the way an accessory is seen: by [turn] round the upright,
/// from [tilt] above, leaning by [roll]. Gives right and down on the screen.
({P eye, Offset Function(P p) on}) _propEye(
  double turn,
  double tilt, [
  double roll = 0,
]) {
  final eye = P(sin(turn) * cos(tilt), cos(turn) * cos(tilt), sin(tilt));
  final right = P(-cos(turn), sin(turn)), top = right.cross(eye * -1);
  final a = cos(roll), b = sin(roll);
  return (
    eye: eye,
    on: (p) {
      final x = p.dot(right), y = -p.dot(top);
      return Offset(x * a - y * b, x * b + y * a);
    },
  );
}

/// Draws an accessory as large as [area] lets it, at its best angle; gives
/// its middle and the size of a metre.
(Offset, double) _paintProp(
  Canvas canvas,
  Finish finish,
  Rect area, {
  int sheet = _KitPrint.card,
}) {
  final kind = _Kind.of(finish.shape), body = kind.body;
  final (:eye, :on) = _propEye(kind.turn, kind.tilt, kind.roll);
  var seen = Rect.fromPoints(on(body.points.first), on(body.points.last));
  for (final p in body.points) {
    final q = on(p);
    seen = seen.expandToInclude(Rect.fromPoints(q, q));
  }
  final scale = min(area.width / seen.width, area.height / seen.height);
  final middle = area.center;
  drawBody(
    canvas,
    body,
    (p) => middle + (on(p) - seen.center) * scale,
    eye,
    shine: true,
    prop: finish,
    sheet: sheet,
  );
  return (middle, scale);
}

/// The store's close look at an accessory.
class _PropViewer extends StatefulWidget {
  const _PropViewer(
    this.item,
    this.finish, {
    required this.take,
    required this.onTake,
    this.gains = const [],
  });
  final RowData item;
  final Finish finish;

  /// The words on the button and what it does; null once an accessory that
  /// is not worn is owned.
  final String take;
  final VoidCallback? onTake;

  /// The energy of a drink.
  final List<_Gain> gains;

  @override
  State<_PropViewer> createState() => _PropViewerState();
}

class _PropViewerState extends State<_PropViewer>
    with SingleTickerProviderStateMixin, _Orbit {
  late final _Kind kind = _Kind.of(widget.finish.shape);

  /// Long things stay clear of the plate.
  late final _near = kind.reach.wide > 1.6 * kind.reach.high ? .92 : 1.1;

  @override
  late final views = [
    (label: 'All of it', turn: kind.turn, tilt: kind.tilt + .06, zoom: 1.0),
    (label: 'Front', turn: 0.0, tilt: .06, zoom: _near),
    (label: 'Side', turn: pi / 2, tilt: .10, zoom: _near),
    (label: 'Rear', turn: pi, tilt: .10, zoom: _near),
    (label: 'From above', turn: kind.turn, tilt: 1.15, zoom: 1.0),
    (
      label: 'Detail',
      turn: kind.turn * .5,
      // Down into the shoe bag, onto the pair in it.
      tilt: kind == _Kind.shoeBag ? .72 : .16,
      zoom: kind == _Kind.shoeBag ? 1.9 : 2.4,
    ),
  ];

  @override
  CustomPainter scene() => _PropStage(
    widget.finish,
    shot,
    _flap?.body ?? kind.body,
    Curves.easeInOutCubic.transform(_ajar),
  );

  /// Some bags have a lid to try: 1 is open, 0 shut.
  late final _flap = kind.opens ? _Flap(kind) : null;
  bool _lidOpen = true;
  double _ajar = 1;

  @override
  void pass(double dt) {
    final goal = _lidOpen ? 1.0 : 0.0;
    if (_ajar == goal) return;
    final by = dt / _flap!.time;
    setState(() {
      _ajar = (_ajar + (_lidOpen ? by : -by)).clamp(0.0, 1.0);
      _flap.turn(Curves.easeInOutCubic.transform(_ajar));
    });
  }

  @override
  Widget build(BuildContext context) {
    final tier = _classOf(widget.item);
    return _ViewerCase(
      tier: tier,
      closeUp: shot.aside < .5,
      stage: orbitStage,
      item: widget.item,
      take: widget.take,
      onTake: widget.onTake,
      option: _flap == null
          ? null
          : _optionTabs(
              tier,
              const ['Lid open', 'Lid closed'],
              _lidOpen ? 0 : 1,
              (i) => setState(() => _lidOpen = i == 0),
            ),
      style: kind.drink ? kind.label : kind.use,
      gains: widget.gains,
      effects: [
        (kind.drink ? 'Taste' : 'Material', _tr(kind.made)),
        kind.drink
            ? ('Owned', '×${widget.item['owned']}')
            : ('Feature', _tr(kind.does)),
      ],
      bar: controls(tier),
    );
  }
}

class _PropStage extends CustomPainter {
  _PropStage(this.finish, this.shot, this.body, this.open);
  final Finish finish;
  final _OrbitShot shot;
  final Body body;

  /// How far its lid is open, which the [body] already shows.
  final double open;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size, kind = _Kind.of(finish.shape);
    final (:heart, :wide, :high) = kind.reach;
    final tall = size.height - _Orbit.bar - 12;
    canvas
      ..save()
      ..clipRect(rect)
      ..drawRect(rect, Paint()..color = const Color(0xff060b14));
    final middle = Offset(size.width * (.5 + .165 * shot.aside), 12 + tall / 2);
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
    lamp(middle, size.width * .55, const Color(0xff3c5672));
    lamp(
      middle + Offset(size.width * .14, -size.height * .3),
      size.width * .35,
      Color(0xff000000 | finish.edge).withAlpha(34),
    );
    final scale =
        min(tall * .96 / (2 * high + .5 * wide), size.width * .5 / (2 * wide)) *
        shot.zoom;
    final (:eye, :on) = _propEye(shot.turn, shot.tilt);
    // What it stands on, as long as it is seen from above.
    final floor = (shot.tilt / .25).clamp(0.0, 1.0);
    if (floor > 0) {
      canvas.drawPath(
        Path()..addPolygon([
          for (var k = 0; k < 32; k++)
            middle +
                on(
                      P(
                        cos(k * pi / 16) * wide * .72,
                        sin(k * pi / 16) * wide * .5,
                        -high,
                      ),
                    ) *
                    scale,
        ], true),
        Paint()
          ..color = Colors.black.withValues(alpha: .5 * floor)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, .03 * scale),
      );
    }
    drawBody(
      canvas,
      body,
      (p) => middle + on(p - heart) * scale,
      eye,
      shine: true,
      prop: finish,
    );
    _Orbit.sink(canvas, size);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PropStage old) =>
      old.shot != shot || old.open != open || old.finish != finish;
}
