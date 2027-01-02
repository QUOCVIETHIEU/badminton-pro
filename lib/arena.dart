part of 'main.dart';

const white = Color(0xfff5fcff),
    lime = Color(0xffd4ff49),
    navy = Color(0xff091827);

/// Keeps the still part of the arena as one picture. The engine would
/// otherwise draw every seat and line of it again for each frame of play.
class _Setting {
  ui.Image? _image;
  Object? _key;

  /// Shows [area] of what [paint] draws, drawing it only when the [look] or
  /// the screen is another than last time.
  void draw(
    Canvas canvas,
    Rect area,
    Record look,
    void Function(Canvas) paint, {
    bool opaque = false,
  }) {
    if (area.isEmpty) return;
    final sharp = ui.PlatformDispatcher.instance.views.first.devicePixelRatio;
    // Whole pixels, so that each lands exactly where it was drawn.
    final left = (area.left * sharp).floor(), top = (area.top * sharp).floor();
    final width = (area.right * sharp).ceil() - left,
        height = (area.bottom * sharp).ceil() - top;
    final key = (left, top, width, height, sharp, look);
    if (_key != key) {
      dispose();
      final recorder = ui.PictureRecorder();
      paint(
        Canvas(recorder)
          ..translate(-left + .0, -top + .0)
          ..scale(sharp),
      );
      final picture = recorder.endRecording();
      _image = picture.toImageSync(width, height);
      picture.dispose();
      _key = key;
    }
    canvas.drawImageRect(
      _image!,
      Offset.zero & Size(width + .0, height + .0),
      Rect.fromLTWH(left / sharp, top / sharp, width / sharp, height / sharp),
      Paint()
        ..blendMode = opaque ? BlendMode.src : BlendMode.srcOver
        ..filterQuality = FilterQuality.none,
    );
  }

  void dispose() {
    _image?.dispose();
    _image = _key = null;
  }
}

class Arena extends CustomPainter {
  final Match g;
  final Listenable? frames;
  final int layout;
  final _Venue _venue;
  final bool _doubles;
  Arena(this.g, [this.frames])
    : layout = g.crowd.layout,
      _venue = g.crowd.venue,
      _doubles = g.doubles,
      super(repaint: frames);
  late Canvas c;
  late double w, h;
  late CourtCamera camera;
  late double _flightTime;
  late P _shuttlePosition;
  Body? _clasp;

  // Both participants use their physical right hand, even left-handed
  // racket players. Merge just those hands in court space so fingers
  // behind the other palm are occluded, independent of character order.
  void _offer(Body body, P Function(P) toCourt, double scale, int color) {
    final hand = body.offeredHand;
    if (hand == null) return;
    final mesh = _clasp ??= Body(false);
    final wrist = toCourt(hand.wrist);
    final axis = toCourt(hand.wrist + hand.axis) - wrist;
    final start = mesh.points.length;
    mesh.openHand(const P(0, 0), axis, 1, color, hand.curl);
    for (int i = start; i < mesh.points.length; i++) {
      mesh.points[i] = wrist + mesh.points[i] * scale;
    }
  }

  // Use the solved arc at display time rather than rounding every frame
  // down to the last replay step. Stop at a pending strike or landing.
  void _sampleShuttle() {
    _flightTime = g.elapsed;
    _shuttlePosition = g.ball;
    final match = g;
    if (!match.live) return;
    final f = match.flight!;
    final strike = match.requested == null
        ? f.duration
        : match.elapsed + match.swingIn;
    final limit = min(f.duration, strike);
    if (limit <= match.elapsed) return;
    final ahead = match is _CareerMatch ? match.frameRemainder : 0.0;
    var time = match.elapsed + ahead;
    // A swing covers half a metre from one frame to the next. Of every stroke
    // one frame, the nearest, shows the cork on the strings.
    const half = .5 / 60;
    if (match.requested != null && limit == strike && strike - time < half) {
      time = strike;
    } else if (time < half) {
      time = 0;
    }
    if (time == match.elapsed) return;
    _flightTime = min(limit, time);
    _shuttlePosition = f.at(_flightTime);
  }

  /// How far the picture is from the last step of the match. Racket and
  /// shuttle go by one clock.
  double get _lead => g.live ? _flightTime - g.elapsed : 0;

  Offset project(P p) {
    final point = camera.project(p);
    return Offset(point.x, point.y);
  }

  Paint ink(Color a) => Paint()..color = a;
  void line(Offset a, Offset b, Color color, double width) {
    c.drawLine(
      a,
      b,
      ink(color)
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  void path(List<Offset> pts, Paint paint) {
    c.drawPath(Path()..addPolygon(pts, true), paint);
  }

  void quad(double x, double y, double X, double Y, Color color) {
    path(
      [P(x, y), P(X, y), P(X, Y), P(x, Y)].map(project).toList(),
      ink(color),
    );
  }

  void oval(Offset o, double x, double y, Color col) {
    c.drawOval(
      Rect.fromCenter(center: o, width: x * 2, height: y * 2),
      ink(col),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    w = size.width;
    h = size.height;
    final event = _venue.event;
    camera = CourtCamera(w, h, distance: event.distance, pitch: event.pitch);
    if (frames != null) {
      _sampleShuttle();
      if (g case final _Feed feed) feed.paintFloor(this);
      _officials();
      if (g.phase == Phase.over) {
        // Until then both are part of the still picture below.
        _shuttleAttendant();
        _kitBags(c);
      }
      players();
      if (_clasp case final hands?) {
        drawBody(c, hands, project, P(0, -camera.depth, camera.vertical));
        _clasp = null;
      }
      return;
    }
    if (g.phase == Phase.over) {
      // The closing camera moves in, where a picture would blur.
      _setting(size);
      return;
    }
    g._setting.draw(
      canvas,
      Offset.zero & size,
      (layout, _venue, g.crowd.fill, _doubles),
      (own) {
        c = own;
        _setting(size);
        _shuttleAttendant();
        _kitBags(c);
      },
      opaque: true,
    );
  }

  /// Everything that stands still: the stands, the crowd and the court.
  void _setting(Size size) {
    _stands();
    g.crowd.paint(c, size, camera);
    // Dim the stands and aisle lights once, below the court and officials.
    c.drawColor(const Color(0x50020916), BlendMode.srcOver);
    _court();
    _kitStations();
  }

  void _court() {
    quad(-3.54, -7.3, 3.54, CourtCamera.matEnd + .06, const Color(0x44000b1a));
    quad(-3.5, -7.24, 3.5, CourtCamera.matEnd, _venue.border);
    final court = [
      const P(-3.05, -6.7),
      const P(3.05, -6.7),
      const P(3.05, 6.7),
      const P(-3.05, 6.7),
    ].map(project).toList();
    path(
      court,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _venue.mat,
        ).createShader(Rect.fromPoints(court.last, court[1])),
    );
    // Below the grain of the mat, its light and the shadow of the net.
    _matMark(const P(0, 0), .84);
    for (double y = -7; y < CourtCamera.matEnd; y += .24) {
      quad(-3.48, y, 3.48, y + .009, const Color(0x0effffff));
    }
    _matDetail(court);
    for (final x in [-3.05, -2.59, 2.59, 3.05]) {
      quad(x - .021, -6.72, x + .021, 6.72, white);
    }
    for (final d in [-1, 1]) {
      for (final y in [1.98, 5.94, 6.7]) {
        quad(-3.05, d * y - .023, 3.05, d * y + .023, white);
      }
      quad(-.021, d * 1.98, .021, d * 6.7, white);
    }
    // A soft shadow beneath the net marks its ground plane even where the
    // far forecourt is visible through the gap below the mesh.
    for (int i = 0; i < 8; i++) {
      final spread = .045 + i * .027;
      quad(-3.05, -spread, 3.05, spread, const Color(0x06002231));
    }
    for (final side in [-1.0, 1.0]) {
      _postBase(side);
    }
  }

  /// The QH mark sunk into the mat round [middle], [unit] metres to the tips
  /// of its blades. In the middle of the court it lies clear of every line and
  /// below the mesh of the net.
  void _matMark(P middle, double unit) {
    c.saveLayer(null, Paint()..color = const Color(0x2b000000));
    for (final (:color, :shape) in _markFacets) {
      final facet = Path()
        ..addPolygon([
          for (final (x, y) in shape) project(middle + P(x, y) * unit),
        ], true);
      final paint = ink(Color(0xff000000 | color));
      c
        ..drawPath(facet, paint)
        // A hairline of its own colour closes the seams between facets.
        ..drawPath(
          facet,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = .6,
        );
    }
    c.restore();
  }

  static const _socketHeight = .125;

  // Mirror the counterweight outwards from each doubles sideline. The
  // stationary base is painted with the court, below the moving athletes.
  void _postBase(double side) {
    Offset at(double x, double y, double z) =>
        project(P(side * (3.05 + x), y, z));
    final scale = camera.scale(P(side * 3.05, 0));
    shadow(at(.21, -.025, 0), scale * .43, .55, 205);

    // Chamfered rubber foot, graphite housing and inset metal lid.
    List<Offset> rim(double z, double inset) {
      final l = -.055 + inset, r = .475 - inset, d = .175 - inset;
      const b = .045;
      return [
        at(l, d - b, z),
        at(l + b, d, z),
        at(r - b, d, z),
        at(r, d - b, z),
        at(r, -d + b, z),
        at(r - b, -d, z),
        at(l + b, -d, z),
        at(l, -d + b, z),
      ];
    }

    final bottom = rim(0, 0),
        lip = rim(.088, .008),
        lid = rim(_socketHeight, .038);
    path(bottom, ink(const Color(0xff06111f)));
    for (final i in [3, 4, 5, 6, 7]) {
      final j = (i + 1) % 8;
      path([
        bottom[i],
        bottom[j],
        lip[j],
        lip[i],
      ], ink(i == 5 ? navy : const Color(0xff20374b)));
    }
    path(lip, ink(const Color(0xff24394c)));
    path([lip[6], lip[5], lid[5], lid[6]], ink(const Color(0xff8da6b8)));
    path([lip[7], lip[6], lid[6], lid[7]], ink(const Color(0xffd5e1e5)));
    path(
      lid,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff526b80), Color(0xff23394f)],
        ).createShader(Rect.fromPoints(lid[0], lid[4])),
    );
    // Recessed carrying grip and a gold strip wrapping over the nose.
    line(
      at(.14, 0, _socketHeight),
      at(.265, 0, _socketHeight),
      navy,
      scale * .056,
    );
    line(
      at(.14, -.025, _socketHeight),
      at(.265, -.025, _socketHeight),
      const Color(0xff91aabd),
      scale * .012,
    );
    path([
      at(.32, .137, _socketHeight),
      at(.375, .137, _socketHeight),
      at(.40, -.167, .088),
      at(.345, -.167, .088),
    ], ink(const Color(0xffffc137)));
    path([
      at(.345, -.167, .088),
      at(.40, -.167, .088),
      at(.40, -.175, .022),
      at(.345, -.175, .022),
    ], ink(const Color(0xffdc8a18)));
    oval(at(0, 0, _socketHeight), scale * .072, scale * .043, navy);
  }

  /// The paint of a shadow for each strength, a point from middle to edge.
  static final _shades = <int, Paint>{};
  void shadow(
    Offset center,
    double radius,
    double ratio,
    int opacity, {
    Canvas? canvas,
  }) {
    final c = canvas ?? this.c;
    c.save();
    c.translate(center.dx, center.dy);
    c.scale(radius, radius * ratio);
    const bounds = Rect.fromLTRB(-1, -1, 1, 1);
    c.drawOval(
      bounds,
      _shades[opacity] ??= Paint()
        ..shader = RadialGradient(
          colors: [Color.fromARGB(opacity, 0, 18, 28), const Color(0x0000121c)],
        ).createShader(bounds),
    );
    c.restore();
  }

  void players() {
    for (final p in g.players) {
      final o = project(p.pos), r = camera.scale(p.pos);
      shadow(o, r * .62 * athleteScale, .26, 93);
    }
    final showShuttle = g.phase != Phase.ready && g._closing.isEmpty;
    if (showShuttle) {
      final floor = _shuttlePosition.flat;
      final r = camera.scale(floor);
      final proximity = 1 - (_shuttlePosition.z / 3).clamp(0.0, 1.0);
      final width = max(2.0, r * (.046 + .023 * (1 - proximity)));
      oval(
        project(floor),
        width,
        width * camera.vertical,
        Color.fromARGB((75 + proximity * 98).round(), 0, 26, 34),
      );
      if (!g.live && g.flight!.to.y > 0) {
        // Project the impact ripple in court coordinates, behind the net.
        final t = ease(0, .42, g.elapsed);
        final radius = .075 + .16 * t;
        final ring = Path();
        for (int i = 0; i <= 32; i++) {
          final a = i * pi / 16;
          final v = project(g.flight!.to + P(cos(a), sin(a)) * radius);
          if (i == 0) {
            ring.moveTo(v.dx, v.dy);
          } else {
            ring.lineTo(v.dx, v.dy);
          }
        }
        c.drawPath(
          ring,
          ink(Color.fromARGB((220 - 100 * t).round(), 255, 255, 225))
            ..style = PaintingStyle.stroke
            ..strokeWidth = max(1.2, r * .019),
        );
      }
    }
    void half(Player primary) {
      final mate = g.doubles ? g._mate(primary) : null;
      final swap = mate != null && mate.pos.y > primary.pos.y;
      final first = swap ? mate : primary;
      final second = swap ? primary : mate;
      var pending =
          showShuttle && (_shuttlePosition.y > 0) == (primary.dir < 0);
      void draw(Player p) {
        if (pending &&
            _shuttlePosition.y > p.pos.y &&
            _shuttlePosition.z < 1.75 * athleteScale) {
          shuttle();
          pending = false;
        }
        athlete(p);
      }

      draw(first);
      if (second != null) draw(second);
      if (pending) shuttle();
    }

    half(g.cpu);
    net();
    half(g.me);
  }

  // The net stays between the two athletes in draw order. Reuse its geometry
  // across frames, rebuilding only when the camera viewport changes.
  Size? _netSize;
  late Path _mesh, _fabric, _tape, _binding;

  void _shapeNet(double scale) {
    const top = 1.55, bottom = .79, halfWidth = 3.05;
    Offset at(double x, double z) =>
        project(P(x, 0, z - .026 * (1 - x * x / (halfWidth * halfWidth))));

    // Interpolate the projected centre height, including the sag, on every row.
    Path row(double z) {
      final a = at(-halfWidth, z), b = at(halfWidth, z), mid = at(0, z);
      return Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(mid.dx, 2 * mid.dy - a.dy, b.dx, b.dy);
    }

    _binding = row(bottom);
    _tape = row(top);
    _fabric = Path.from(_tape)
      ..lineTo(at(halfWidth, bottom).dx, at(halfWidth, bottom).dy);
    final left = at(-halfWidth, bottom);
    _fabric
      ..quadraticBezierTo(
        w / 2,
        2 * at(0, bottom).dy - left.dy,
        left.dx,
        left.dy,
      )
      ..close();

    // Keep strands resolvable even on a small phone.
    final columns = min(120, (6.1 * scale / 2.6).floor()).clamp(8, 120);
    final rows = max(2, (columns * (top - bottom) / 6.1).round());
    _mesh = Path();
    for (int i = 1; i < columns; i++) {
      final x = halfWidth * (2 * i / columns - 1);
      final a = at(x, top), b = at(x, bottom);
      _mesh
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy);
    }
    for (int i = 1; i < rows; i++) {
      _mesh.addPath(row(bottom + (top - bottom) * i / rows), Offset.zero);
    }
    _netSize = Size(w, h);
  }

  void net() {
    if (g.phase == Phase.over) {
      _drawNet();
      return;
    }
    final unit = camera.scale(const P(0, 0, 1)) * .01;
    final area = Rect.fromPoints(
      project(const P(-3.05, 0, 1.55)),
      project(const P(3.05, 0)),
    ).inflate(unit * 14);
    final canvas = c;
    g._netting.draw(canvas, area, (w, h, _venue.event), (own) {
      c = own;
      _drawNet();
    });
    c = canvas;
  }

  void _drawNet() {
    final scale = camera.scale(const P(0, 0, 1));
    if (_netSize != Size(w, h)) _shapeNet(scale);
    final unit = scale * .01;
    c.drawPath(_fabric, ink(const Color(0x28051c2b)));
    final stroke = Paint()..style = PaintingStyle.stroke;
    void seam(Path path, Color color, double width) {
      c.drawPath(
        path,
        stroke
          ..color = color
          ..strokeWidth = width,
      );
    }

    seam(_mesh, const Color(0x99041b2c), max(.38, unit * .65));
    seam(_binding, const Color(0xe7092235), max(.8, unit * 1.65));
    final band = max(2.0, unit * 5.6);
    c.save();
    c.translate(0, band * .5);
    seam(_tape, const Color(0xaa10273b), band + unit * 1.4);
    seam(_tape, const Color(0xffc6d6df), band);
    c.translate(0, -band * .11);
    seam(_tape, white, band * .74);
    c.restore();

    for (final x in [-3.05, 3.05]) {
      final foot = project(P(x, 0, _socketHeight)),
          tip = project(P(x, 0, 1.55));

      // Local coordinates follow each upright's perspective tilt.
      c.save();
      c.translate(foot.dx, foot.dy);
      c.rotate(atan2(tip.dx - foot.dx, foot.dy - tip.dy));
      final length = (tip - foot).distance;
      final shaft = Rect.fromLTRB(
        -unit * 3.6,
        -length - unit * 2,
        unit * 3.6,
        0,
      );
      c.drawRect(shaft.inflate(unit * .65), ink(navy));
      c.drawRect(
        shaft,
        Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0xffbc7214),
              Color(0xffffe586),
              Color(0xffffbb20),
              Color(0xffb46409),
            ],
            stops: [0, .26, .62, 1],
          ).createShader(shaft),
      );
      void cuff(double y, double height) {
        final rect = Rect.fromLTWH(-unit * 4.7, y, unit * 9.4, height);
        c.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(unit * 1.5)),
          Paint()
            ..shader = const LinearGradient(
              colors: [navy, Color(0xff52667a), navy, Color(0xff16283a)],
            ).createShader(rect),
        );
      }

      cuff(-unit * 13, unit * 12);
      cuff(-length - unit * 3, unit * 8);
      oval(Offset(0, -length + unit), unit * 1.6, unit * 1.6, white);
      c.restore();
    }
  }

  // A short, tapered afterimage suggests the smash line. The real cork
  // and its trail always follow the original flight, above the afterimage.
  void _sliceFlash(Flight f, double side, double t) {
    final start = project(f.from);
    final unit = camera.scale(f.from);
    final fade = 1 - ease(.06, .255, t);
    final run = ease(0, .115, t);
    final ray = Offset(-side * .86, -.59) * unit;
    final end = start + ray * (1.2 + 1.25 * run);
    final arc = start + ray * .72 + Offset(0, -.25 * unit);
    final color = Color.fromARGB((180 * fade).round(), 255, 212, 91);
    final brush = Paint()
      ..shader = ui.Gradient.linear(
        start,
        end,
        [color, color.withAlpha((100 * fade).round()), const Color(0x00ffd45b)],
        const [0, .48, 1],
      );
    final edge = Offset(side * .038, -.055) * unit;
    c.drawPath(
      Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(arc.dx + edge.dx, arc.dy + edge.dy, end.dx, end.dy)
        ..quadraticBezierTo(
          arc.dx - edge.dx,
          arc.dy - edge.dy,
          start.dx,
          start.dy,
        )
        ..close(),
      brush,
    );
    if (t >= .145) return;
    final blink = 1 - ease(.025, .145, t);
    final radius = unit * (.22 + .21 * run);
    c.save();
    c.translate(start.dx, start.dy);
    c.rotate(side * .35);
    c.scale(radius);
    c.drawPath(
      Path()
        ..moveTo(-1, 0)
        ..lineTo(-.14, -.09)
        ..lineTo(0, -.65)
        ..lineTo(.14, -.09)
        ..lineTo(1, 0)
        ..lineTo(.14, .09)
        ..lineTo(0, .65)
        ..lineTo(-.14, .09)
        ..close(),
      ink(Color.fromARGB((240 * blink).round(), 255, 251, 199)),
    );
    c.restore();
  }

  void shuttle() {
    final f = g.flight!;
    final scale = camera.scale(_shuttlePosition);
    // One scale for the whole court. Retain perspective on small displays.
    final magnify =
        shuttleScale *
        (5.0 / (camera.scale(const P(0, 0)) * .097)).clamp(1.0, 1.28);
    final heading = g._headingAt(_flightTime);
    final center =
        _shuttlePosition +
        Body.up * max(0.0, .014 * magnify - _shuttlePosition.z);
    if (g.live) {
      final hitter = g._lastHitter;
      final trick = hitter != null && hitter.slice != 0;
      if (trick && _flightTime < .255) {
        _sliceFlash(f, hitter.slice * hitter.dir, _flightTime);
      }
      // Sample the actual flight, with a translucent tapered edge.
      final speed = f.velocity(_flightTime).length;
      final span = min(
        _flightTime,
        min(trick ? .19 : .157, (trick ? 2.6 : 2.21) / max(1.0, speed)) *
            g.trail,
      );
      final stroke = Paint()..strokeCap = StrokeCap.round;
      final (edge, core) = switch (g.quality) {
        ShotQuality.clean => (const Color(0xff52ff72), const Color(0xffa2ff68)),
        ShotQuality.normal => (
          const Color(0xff7ed8e2),
          const Color(0xffddf5f8),
        ),
        ShotQuality.poor => (const Color(0xffff943e), const Color(0xffffb16b)),
      };
      final width = max(1.72, scale * .0355) * (trick ? 1.35 : g.trail);
      var from = project(f.at(_flightTime - span));
      for (int i = 1; i <= 20; i++) {
        final t = i / 20;
        final to = project(f.at(_flightTime - span * (1 - t)));
        final thickness = width * (.22 + .78 * t);
        // Near the projected apex the round caps overlap. Fade by screen
        // distance so a slow turn does not flash as a bright stationary dot.
        final opacity = t * min(1.0, (to - from).distance / thickness);
        stroke
          ..strokeWidth = thickness * 1.8
          ..color = edge.withAlpha((22 * opacity).round());
        c.drawLine(from, to, stroke);
        stroke
          ..strokeWidth = thickness
          ..color = core.withAlpha((112 * opacity).round());
        c.drawLine(from, to, stroke);
        from = to;
      }
    }
    final bird = Body(false);
    final eye =
        (P(0, -camera.depth, camera.vertical) * camera.range - center).unit;
    bird.shuttlecock(
      const P(0, 0),
      heading * -1,
      size: magnify,
      spin: (g.live ? _flightTime : f.duration) * 20,
    );
    final cork = camera.project(center);
    // Keep pale feathers legible over the lettering on the end board.
    final matTop = camera.project(const P(0, CourtCamera.rearStand)).y;
    if (cork.y < matTop) {
      final contrast = 1 - ease(.85 * matTop, matTop, cork.y);
      shadow(
        project(center - heading * (.036 * magnify)),
        scale * magnify * .19,
        1,
        (214 * contrast).round(),
      );
    }
    drawBody(
      c,
      bird,
      null,
      eye,
      bright: true,
      camera: camera,
      toCourt: (p) => p + center,
    );
    bird.recycle();
  }

  @override
  bool shouldRepaint(Arena old) =>
      old.frames != frames ||
      old.g != g ||
      old.layout != layout ||
      old._doubles != _doubles ||
      old._venue != _venue;
  void athlete(Player p) {
    final near = p.dir == 1, d = p.dir;

    final preparing =
        p.loading &&
        g.requested != null &&
        g.receiver == p &&
        g.remaining < p.preparationDuration;
    final waiting = g.phase == Phase.ready && p == g.server;
    // Only the first flight releases the receiver from the service stance.
    final receive = g.phase == Phase.ready && p == g.serviceReceiver
        ? 1.0
        : g.live && g.hits == 1 && g.receiver == p
        ? 1 - ease(0, .18, g.elapsed)
        : 0.0;
    final afterPoint = g.phase == Phase.point || g.setFinished;
    final watch = p == g.receiver && g._leaveAt != null
        ? (afterPoint ? 1 - ease(.12, .43, g.elapsed) : 1.0)
        : 0.0;
    final celebrate = afterPoint && near == g.lastPointWon
        ? g._celebration
        : .0;
    final localContact = p.localOffset(
      waiting
          ? g.ball - p.pos
          : p.contact - (preparing ? p.pos : p.strikeOrigin),
    );
    // A reply goes on from where the last stroke, or a change of mind, has
    // brought the arm by now.
    final now = g.clock + _lead;
    final stroke = preparing
        ? (p.stroke, p.backhand, p.blockingSmash, p.slice, p.beat > 0, true)
        : (p.stroke, p.backhand, p.blockingSmash, p.slice, p.beat > 0, false);
    if (preparing && stroke != p.drawnStroke) {
      final from = p.drawn, left = g.swingIn - _lead;
      p.takeover = from == null
          ? null
          : (from: from, since: now, until: now + min(.17, .6 * left));
      // The second beat begins here, on the clock of the stroke.
      p.drawnBeat = p.beat > 0 ? -p.preparationClock(left) : 0;
    } else if (!preparing) {
      p.takeover = null;
    }
    p.drawnStroke = stroke;
    if (!preparing &&
        (p.swing < .1 || p.swing > .6) &&
        (p.beat == 0 || p.drawnBeat == 0)) {
      p.drawnBeat = p.beat;
    }
    final carried = switch (p.takeover) {
      (:final from, :final since, :final until) when now < until => (
        arm: from.arm,
        turn: from.turn,
        lean: from.lean,
        hips: from.hips,
        left: 1 - ease(since, until, now),
      ),
      _ => null,
    };
    final closing = g._closing[p];
    final yaw = closing?.yaw ?? g.turnOf(p);
    final motion = pose(
      // The closing camera comes close enough to need the full head.
      distant: g.phase != Phase.over,
      mood: g.phase != Phase.over
          ? Mood.calm
          : near == (g.setsWon == 2)
          ? Mood.joy
          : Mood.regret,
      farewell: closing?.gesture,
      blue: near,
      lookId: g.lookOf(p),
      outfit: g.outfitOf(p),
      woman: g.isWoman(p),
      alternate: p == g.partner || p == g.rival,
      receive: receive,
      defense: g.live && g.receiver == p && g._blockStance != null
          ? ease(0, .105, g.elapsed)
          : p.blockingSmash && !preparing
          ? 1 - ease(0, .16, p.swing)
          : 0,
      beat: waiting ? 0 : p.drawnBeat,
      jumpClear: preparing ? g.jumpClearQueued : p.jumpClear,
      wrongStep: g.live && g.receiver == p && g._biteUntil > 0
          ? g._misstep *
                d *
                ease(0, g._biteUntil, g.elapsed) *
                (1 - ease(g._biteUntil, g._biteUntil + .19, g.elapsed))
          : 0,
      watchYaw: watch * g._watchYaw,
      watchPitch: watch * g._watchPitch,
      celebration: celebrate,
      pointTime: g.elapsed,
      blockingSmash: p.blockingSmash,
      backhand: p.backhand,
      time: waiting
          ? g.serviceTime
          : preparing
          ? p.preparationClock(g.swingIn - _lead)
          : max(0, p.swing + _lead),
      contact: localContact,
      shot: waiting ? g.pendingServe ?? Shot.clear : p.stroke,
      jumpWeight: p.jumpWeight,
      reverseSlice: p == g.me && g._trick == _Trick.reverse,
      slice: waiting
          ? 0
          : p.leftHanded
          ? -p.slice
          : p.slice,
      impact: preparing || waiting ? 0 : p.impact,
      velocity: p.localOffset(p.velocity.yaw(-yaw)),
      step: p.step,
      splitTime: g.live && g.receiver == p && g.hits > 1 ? g.elapsed : null,
      clock: g.clock,
      serve: waiting || (!preparing && p.served),
      carried: carried,
    );
    p.drawn = motion.carried;
    if (motion.body.offeredHand != null) {
      _offer(
        motion.body,
        (v) => p.pos + p.worldOffset(v).yaw(yaw),
        athleteScale,
        motion.body.skin,
      );
    }
    // Use one rotation per athlete instead of four trig calls per vertex.
    final cosYaw = cos(yaw), sinYaw = sin(yaw);
    final lateral = p.lateral;
    P toCourt(P v) {
      final x = v.x * lateral * athleteScale;
      final y = v.y * d * athleteScale;
      return P(
        p.pos.x + (x * cosYaw - y * sinYaw),
        p.pos.y + (x * sinYaw + y * cosYaw),
        p.pos.z + v.z * athleteScale,
      );
    }

    Offset world(P v) => project(toCourt(v));

    for (final foot in motion.feet) {
      final center = foot.flat + const P(0, .055);
      final size = camera.scale(p.pos + p.worldOffset(center));
      final fade = (1 - (foot.z - .066) * 4).clamp(0.0, 1.0);
      shadow(
        world(center),
        size * .162 * athleteScale,
        .55,
        (169 * fade).round(),
      );
    }
    final eye = P(0, -camera.depth * d, camera.vertical).yaw(-yaw);
    drawBody(
      c,
      motion.body,
      null,
      p.leftHanded ? P(-eye.x, eye.y, eye.z) : eye,
      mirrored: p.leftHanded,
      camera: camera,
      toCourt: toCourt,
    );
    motion.body.recycle();
    if (g.phase == Phase.over) return;
    _rallyBar(p, world(motion.head));
    if (g.doubles && p == g.me) {
      final active = g.phase == Phase.ready
          ? (g.serving ? g.server : g.serviceReceiver) == p
          : g.live && g.receiver == p && !g.flight!.fault;
      final anchor = world(motion.head);
      final color = active ? lime : white;
      final y = anchor.dy - camera.scale(p.pos) * .25 - 6;
      final size = (camera.scale(p.pos) * .087).clamp(4.0, 9.0);
      final marker = Path()
        ..moveTo(anchor.dx, y)
        ..lineTo(anchor.dx - size, y - size)
        ..lineTo(anchor.dx + size, y - size)
        ..close();
      c.drawPath(
        marker,
        ink(navy)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      c.drawPath(marker, ink(color));
    }
  }

  void _rallyBar(Player p, Offset head) {
    final scale = camera.scale(p.pos);
    final width = (scale * .46).clamp(17.0, 38.0);
    final height = (width * .082).clamp(1.9, 3.1);
    final centre = Offset(head.dx, max(height, head.dy - scale * .25));
    // Fade locally as the shuttle passes the bar, including on a deep clear.
    final delta = project(_shuttlePosition) - centre;
    final opacity = g.live
        ? .15 +
              .85 *
                  ease(
                    0,
                    max(8.0, scale * .17),
                    max(delta.dx.abs() - width / 2, delta.dy.abs() - height),
                  )
        : 1.0;
    final bounds = Rect.fromCenter(
      center: centre,
      width: width,
      height: height,
    );
    final radius = Radius.circular(height);
    c.drawRRect(
      RRect.fromRectAndRadius(bounds, radius),
      ink(navy.withAlpha((158 * opacity).round())),
    );
    final track = bounds.deflate(height * .12);
    final fill = track.width * p.rallyEnergy / 100;
    if (fill > 0) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(track.left, track.top, fill, track.height),
          radius,
        ),
        ink(_energyColor(p.rallyEnergy).withAlpha((238 * opacity).round())),
      );
    }
  }
}
