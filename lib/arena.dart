part of 'main.dart';

const white = Color(0xfff5fcff),
    lime = Color(0xffd4ff49),
    navy = Color(0xff091827);

class Arena extends CustomPainter {
  final Match g;
  final Listenable? frames;
  final int layout;
  final _Venue _venue;
  Arena(this.g, [this.frames])
    : layout = g.crowd.layout,
      _venue = g.crowd.venue,
      super(repaint: frames);
  late Canvas c;
  late double w, h, k;
  late CourtCamera camera;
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
    camera = CourtCamera(w, h);
    k = camera.focal * 24.8 / CourtCamera.distance;
    if (frames != null) {
      g.crowd.paint(
        c,
        size,
        camera,
        g.clock,
        g.clock - g.pointAt,
        g.lastPointWon,
      );
      players();
      return;
    }
    _stands();
    _court();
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
    for (double y = -7; y < CourtCamera.matEnd; y += .24) {
      quad(-3.48, y, 3.48, y + .009, const Color(0x0effffff));
    }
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
  }

  // Stadium fascia, behind the seating and all moving objects.
  void _endBoard() {
    final edge = project(const P(3.5, CourtCamera.matEnd));
    final span = edge.dx - w / 2;
    final height = min(edge.dy * .82, span * .27);
    if (height < 1) return;
    final bottom = edge.dy - height * .22;
    c.save();
    c.translate(w / 2, bottom - height);
    final board = Rect.fromLTWH(-span * 1.3, 0, span * 2.6, height);
    c.drawRect(
      board.shift(Offset(0, height * .09)),
      ink(const Color(0xff061321)),
    );
    c.drawRect(
      board,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xff09586b),
            Color(0xff0c2946),
            Color(0xff071a32),
            Color(0xff0c2946),
            Color(0xff09586b),
          ],
        ).createShader(board),
    );
    for (final side in [-1.0, 1.0]) {
      c.save();
      c.scale(side, 1);
      void stripe(double start, double width, Color color) {
        final x = start * span, end = x + width * span, skew = height * .59;
        path([
          Offset(x + skew, 0),
          Offset(end + skew, 0),
          Offset(end, height),
          Offset(x, height),
        ], ink(color));
      }

      stripe(.51, .31, const Color(0x55237aa0));
      stripe(.54, .025, _venue.light);
      stripe(.58, .012, const Color(0xff2a818e));
      stripe(.82, .33, _venue.light.withAlpha(94));
      for (int i = 0; i < 8; i++) {
        stripe(.85 + i * .04, .014, const Color(0x44113053));
      }
      line(
        Offset(span * .46, height),
        Offset(span * 1.24, height),
        _venue.light,
        height * .025,
      );
      c.restore();
    }
    final title = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        style: TextStyle(
          fontSize: height * .46,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          letterSpacing: height * .025,
          color: const Color(0xffa1bacd),
        ),
        children: [
          const TextSpan(text: 'RALLY '),
          TextSpan(
            text: 'COURT',
            style: TextStyle(color: _venue.light),
          ),
        ],
      ),
    )..layout();
    title.paint(c, Offset(-title.width / 2, (height - title.height) / 2));
    title.dispose();
    c.restore();
  }

  // Side seating is painted once with the static court.
  void _stands() {
    final bounds = Rect.fromLTWH(0, 0, w, h);
    c.drawRect(
      bounds,
      Paint()
        ..shader = RadialGradient(
          radius: .78,
          colors: [_venue.apron, _venue.apron, const Color(0xff061328)],
        ).createShader(bounds),
    );
    void seats(double outer, double Function(double) edge, double limit) {
      c.drawColor(const Color(0xff07152a), BlendMode.src);
      for (double y = 0; y < limit;) {
        final step = _Crowd.pitch(y, h);
        line(
          Offset(outer, y),
          Offset(edge(y), y),
          const Color(0xff172f48),
          step * .28,
        );
        y += step;
      }
    }

    // Inlaid graphics sit outside the playing surface.
    final design = _venues.indexOf(_venue);
    for (final d in [-1.0, 1.0]) {
      final color = _venue.light.withAlpha(58);
      quad(3.56 * d, -7.25, 3.59 * d, CourtCamera.matEnd, color);
      for (int i = -6; i <= 6; i++) {
        final y = i.toDouble();
        final lean = switch (design) {
          0 => .44,
          1 => i.isEven ? .37 : -.37,
          2 => -.48,
          _ => .0,
        };
        final width = design == 3 ? .12 : .26;
        path([
          project(P(3.71 * d, y)),
          project(P(4.12 * d, y + lean)),
          project(P(4.12 * d, y + lean + width)),
          project(P(3.71 * d, y + width)),
        ], ink(color.withAlpha(28)));
      }
    }
    // Continue the stands behind the banner in the extra camera headroom.
    final far = project(const P(0, CourtCamera.matEnd)).dy;
    c.save();
    c.clipRect(Rect.fromLTWH(0, 0, w, far * .86));
    seats(w, (_) => 0, far);
    c.restore();
    _endBoard();
    for (final side in [-1, 1]) {
      final top = project(P(4.32 * side, 8.6));
      final base = project(P(4.32 * side, -7.5));
      double edge(double y) =>
          top.dx + (base.dx - top.dx) * (y - top.dy) / (base.dy - top.dy);
      final outer = side < 0 ? 0.0 : w;
      c.save();
      c.clipPath(
        Path()
          ..moveTo(outer, 0)
          ..lineTo(edge(0), 0)
          ..lineTo(edge(h), h)
          ..lineTo(outer, h)
          ..close(),
      );
      seats(outer, edge, h * 1.05);
      c.restore();
      line(
        Offset(edge(0), 0),
        Offset(edge(h), h),
        const Color(0xff0a1d35),
        h * .027,
      );
      line(
        Offset(edge(0), 0),
        Offset(edge(h), h),
        _venue.light.withAlpha(145),
        h * .003,
      );
    }
  }

  void shadow(Offset center, double radius, double ratio, int opacity) {
    c.save();
    c.translate(center.dx, center.dy);
    c.scale(1, ratio);
    final bounds = Rect.fromCircle(center: Offset.zero, radius: radius);
    c.drawOval(
      bounds,
      Paint()
        ..shader = RadialGradient(
          colors: [Color.fromARGB(opacity, 0, 18, 28), const Color(0x0000121c)],
        ).createShader(bounds),
    );
    c.restore();
  }

  void players() {
    for (final p in [g.cpu, g.me]) {
      final o = project(p.pos), r = camera.scale(p.pos);
      shadow(o, r * .62 * athleteScale, .26, 93);
    }
    final showShuttle = g.phase != Phase.ready;
    if (showShuttle) {
      final floor = g.ball.flat;
      final r = camera.scale(floor);
      final proximity = 1 - (g.ball.z / 3).clamp(0.0, 1.0);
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
    void half(Player p) {
      final here = showShuttle && (g.ball.y > 0) == (p == g.cpu);
      // A high clear can cross the silhouette of a raised racket. Keep the
      // feathers visible until contact even when the player is underneath.
      final behind = g.ball.y > p.pos.y && g.ball.z < 1.75 * athleteScale;
      if (here && behind) shuttle();
      athlete(p);
      if (here && !behind) shuttle();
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
      final foot = project(P(x, 0)), tip = project(P(x, 0, 1.55));
      shadow(foot, unit * 25, .38, 148);
      oval(foot, unit * 14, unit * 7, navy);
      oval(
        foot - Offset(0, unit * 2),
        unit * 13,
        unit * 6,
        const Color(0xff354e62),
      );
      oval(
        foot - Offset(0, unit * 2),
        unit * 10,
        unit * 4.7,
        const Color(0xff14283c),
      );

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
    final scale = camera.scale(g.ball);
    // One scale for the whole court. Retain perspective on small displays.
    final magnify =
        shuttleScale *
        (5.0 / (camera.scale(const P(0, 0)) * .097)).clamp(1.0, 1.28);
    final heading = g.heading;
    final center = g.ball + Body.up * max(0.0, .014 * magnify - g.ball.z);
    if (g.live) {
      final trick = g.receiver == g.cpu && g.me.slice != 0;
      if (trick && g.elapsed < .255) {
        _sliceFlash(f, g.me.slice, g.elapsed);
      }
      // Sample the actual flight, with a translucent tapered edge.
      final speed = f.velocity(g.elapsed).length;
      final span = min(
        g.elapsed,
        min(trick ? .19 : .157, (trick ? 2.6 : 2.21) / max(1.0, speed)),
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
      final width = max(1.72, scale * .0355) * (trick ? 1.35 : 1);
      var from = project(f.at(g.elapsed - span));
      for (int i = 1; i <= 20; i++) {
        final t = i / 20;
        final to = project(f.at(g.elapsed - span * (1 - t)));
        final thickness = width * (.22 + .78 * t);
        stroke
          ..strokeWidth = thickness * 1.8
          ..color = edge.withAlpha((22 * t).round());
        c.drawLine(from, to, stroke);
        stroke
          ..strokeWidth = thickness
          ..color = core.withAlpha((112 * t).round());
        c.drawLine(from, to, stroke);
        from = to;
      }
    }
    final bird = Body(false);
    final eye =
        (P(0, -camera.depth, camera.vertical) * CourtCamera.distance - center)
            .unit;
    bird.shuttlecock(
      const P(0, 0),
      heading * -1,
      size: magnify,
      spin: (g.live ? g.elapsed : f.duration) * 20,
    );
    final cork = camera.project(center);
    // Keep pale feathers legible over the lettering on the end board.
    final matTop = camera.project(const P(0, CourtCamera.matEnd)).y;
    if (cork.y < matTop) {
      final contrast = 1 - ease(.85 * matTop, matTop, cork.y);
      shadow(
        project(center - heading * (.036 * magnify)),
        scale * magnify * .145,
        1,
        (165 * contrast).round(),
      );
    }
    drawBody(c, bird, (p) => project(p + center), eye, bright: true);
  }

  @override
  bool shouldRepaint(Arena old) =>
      old.frames != frames ||
      old.g != g ||
      old.layout != layout ||
      old._venue != _venue;
  void athlete(Player p) {
    final near = p == g.me, d = p.dir;

    final preparing =
        g.requested != null && g.receiver == p && g.remaining < preparationTime;
    final waiting = g.phase == Phase.ready && near == g.serving;
    final afterPoint = g.phase == Phase.point || g.setFinished;
    final watch = !near && g._leaveAt != null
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
    final motion = pose(
      blue: near,
      beat: waiting ? 0 : p.beat,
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
      backhand: p.backhand,
      time: waiting
          ? g.serviceTime
          : preparing
          ? -g.remaining
          : p.swing,
      contact: localContact,
      shot: waiting ? g.pendingServe ?? Shot.clear : p.stroke,
      jumpWeight: p.jumpWeight,
      slice: waiting ? 0 : p.slice,
      impact: preparing || waiting ? 0 : p.impact,
      velocity: p.localOffset(p.velocity),
      step: p.step,
      clock: g.clock,
      serve: waiting || (!preparing && p.served),
    );
    Offset world(P v) => project(p.pos + p.worldOffset(v));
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
    drawBody(c, motion.body, world, P(0, -camera.depth * d, camera.vertical));
  }
}
