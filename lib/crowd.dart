part of 'main.dart';

enum _Event {
  ignite('IGNITE', 18.5, .70, 4, [.31, .69]),
  crown('CROWN', 26, .723, 6, [.49]),
  pacific('PACIFIC', 24, .71, 7, [.49]),
  aurora('AURORA', 30, .694, 5, [.39, .79]);

  const _Event(this.title, this.distance, this.pitch, this.tiers, this.aisles);
  final String title;
  final double distance, pitch;
  final int tiers;
  final List<double> aisles;

  bool gallery(int tier) => this != pacific && tier % (tiers + 1) == tiers;
}

class _Venue {
  final _Event event;
  final Color accent;
  final List<Color> mat;
  final Color border, apron, light;
  const _Venue(
    this.event,
    this.accent,
    this.mat,
    this.border,
    this.apron,
    this.light,
  );
}

const _venues = [
  _Venue(
    _Event.ignite,
    Color(0xffef3929),
    [Color(0xffec5140), Color(0xffd43631), Color(0xffac222b)],
    Color(0xff911e2a),
    Color(0xff381222),
    Color(0xffffae51),
  ),
  _Venue(
    _Event.crown,
    Color(0xff03845e),
    [Color(0xff17ae95), Color(0xff09977f), Color(0xff087665)],
    Color(0xff095f56),
    Color(0xff0d3344),
    Color(0xffffbd61),
  ),
  _Venue(
    _Event.pacific,
    Color(0xff234662),
    [Color(0xff378ecb), Color(0xff2176b7), Color(0xff14538e)],
    Color(0xff174572),
    Color(0xff102943),
    Color(0xff82d6de),
  ),
  _Venue(
    _Event.aurora,
    Color(0xff9144d3),
    [Color(0xff9365bd), Color(0xff794ca7), Color(0xff5e3889)],
    Color(0xff492a6b),
    Color(0xff26144e),
    Color(0xffff8fdc),
  ),
];

double _crowdAge(Match g) {
  if (g.phase == Phase.over) {
    final salute = g.elapsed - _Farewell.victoryAt(g.doubles) - .76;
    if (salute >= 0) return salute;
  }
  return g.clock - g.pointAt;
}

class _Fan {
  final double x, y, scale, phase;
  final int look;
  _Fan(this.x, this.y, this.scale, this.phase, this.look);
}

// Each five-row band of the atlas holds one pose for the same 100 supporters.
// Keep seating and animation independent of the gameplay random stream.
class _Crowd {
  final _random = Random();
  late int layout = _random.nextInt(100);
  late int _theme = _random.nextInt(_venues.length);
  // Share of seats in use. Career sets it from the tournament tier.
  double fill = 1;
  _Venue get venue => _venues[_theme];
  void nextVenue() {
    layout = (layout + 1 + _random.nextInt(99)) % 100;
    _theme =
        (_theme + 1 + _random.nextInt(_venues.length - 1)) % _venues.length;
    _size = null;
  }

  static double pitch(double y, double h) => h * .028 + .019 * y;
  final _fans = <_Fan>[];
  Size? _size;
  ui.Image? _sheet;
  late Float32List transforms, rects;
  late int _split;
  late Float32List _left, _right, _leftRects, _rightRects;
  final _brush = Paint()
    ..color = const Color(0x78ffffff)
    ..filterQuality = FilterQuality.low;
  void dispose() => _sheet?.dispose();

  void _seat(Size size, CourtCamera camera) {
    _size = size;
    _fans.clear();
    final r = Random(layout * 7919 + 17);
    final w = size.width, h = size.height;
    final density = (.82 + .16 * r.nextDouble()) * fill;
    final far = camera.project(const P(0, CourtCamera.rearStand));
    final top = camera.project(const P(CourtCamera.sideStand, 8.6));
    final base = camera.project(const P(CourtCamera.sideStand, -7.5));
    double edge(double y) =>
        top.x + (base.x - top.x) * (y - top.y) / (base.y - top.y);
    final back =
        far.y -
        min(
              far.y * .82,
              camera.scale(const P(0, CourtCamera.rearStand)) * 3.5 * .27,
            ) *
            1.22;
    final centre = camera.project(const P(0, 0));
    // Atlas slots 0..89 are three views of the side stands. The last ten
    // face down the length of the court from behind the end board.
    void place(double x, double y, double step, int look) {
      if (r.nextDouble() > density) return;
      _fans.add(
        _Fan(
          x,
          y - step * (.06 + .09 * r.nextDouble()),
          step * (.91 + .15 * r.nextDouble()) / 40,
          r.nextDouble() * 2 * pi,
          look,
        ),
      );
    }

    for (double y = pitch(0, h); y < back; y += pitch(y, h)) {
      final step = pitch(y, h);
      for (var x = w - edge(y) + step; x < edge(y) - step; x += step) {
        place(x, y, step, 90 + r.nextInt(10));
      }
    }
    // Lay both banks out from the rail outwards in left-bank coordinates.
    // Reflect the entire right bank at draw time, including its gestures.
    for (var bank = 0; bank < 2; bank++) {
      for (double y = 0; y < h;) {
        final step = pitch(y, h);
        y += step;
        final event = venue.event;
        if (event.aisles.any(
          (a) => (y - step * .50 - a * h).abs() < .026 * h,
        )) {
          continue;
        }
        for (var tier = 0; ; tier++) {
          final x = w - edge(y) - step * (.82 + tier * 1.10);
          if (x < -step * .5) break;
          if (event.gallery(tier)) continue;
          final yaw = atan2(centre.y - y, centre.x - x);
          final view = yaw > .29
              ? 0
              : yaw < -.29
              ? 2
              : 1;
          place(x, y, step, view * 30 + r.nextInt(30));
        }
      }
      if (bank == 0) _split = 4 * _fans.length;
    }
    transforms = Float32List(4 * _fans.length);
    rects = Float32List(transforms.length);
    _left = Float32List.sublistView(transforms, 0, _split);
    _right = Float32List.sublistView(transforms, _split);
    _leftRects = Float32List.sublistView(rects, 0, _split);
    _rightRects = Float32List.sublistView(rects, _split);
  }

  void paint(
    Canvas canvas,
    Size size,
    CourtCamera camera,
    double time,
    double age,
    bool win,
  ) {
    if (size.isEmpty) return;
    if (size != _size) _seat(size, camera);
    if (_fans.isEmpty) return;
    _sheet ??= _atlas();
    for (int i = 0; i < _fans.length; i++) {
      final f = _fans[i], j = i * 4;
      final t = age - .09 - .04 * f.phase;
      final active = t > 0 && t < (win ? 1.42 : .88) && f.look % 7 != 0;
      final response = active
          ? min(1.0, min(t * 6, ((win ? 1.42 : .88) - t) * 4))
          : 0.0;
      final sway = sin(time * (1.2 + .14 * (f.look % 5)) + f.phase);
      final pose = !active
          ? 0
          : !win
          ? 4
          : f.look % 5 == 0
          ? 3
          : 1 + ((t * (5.5 + f.look % 3)).floor() % 2);
      final s = f.scale;
      transforms[j] = s;
      transforms[j + 2] = f.x + s * (sway * 1.25 - 20);
      transforms[j + 3] =
          f.y + s * (.65 * sway - 45 + response * (win ? -5 : 3));
      rects[j] = (f.look % 20) * 40.0;
      rects[j + 1] = (pose * 5 + f.look ~/ 20) * 48.0;
      rects[j + 2] = rects[j] + 40;
      rects[j + 3] = rects[j + 1] + 48;
    }
    if (_left.isNotEmpty) {
      canvas.drawRawAtlas(_sheet!, _left, _leftRects, null, null, null, _brush);
    }
    if (_right.isNotEmpty) {
      canvas.save();
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
      canvas.drawRawAtlas(
        _sheet!,
        _right,
        _rightRects,
        null,
        null,
        null,
        _brush,
      );
      canvas.restore();
    }
  }

  ui.Image _atlas() {
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder);
    for (int pose = 0; pose < 5; pose++) {
      for (int i = 0; i < 100; i++) {
        c.save();
        c.translate((i % 20) * 40.0 + 20, (pose * 5 + i ~/ 20) * 48.0 + 44);
        _fan(c, i, pose);
        c.restore();
      }
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(800, 1200);
    picture.dispose();
    return image;
  }

  void _fan(Canvas c, int index, int pose) {
    final r = Random(index * 193 + 3);
    Color pick(List<int> colors) => Color.lerp(
      const Color(0xff051329),
      Color(colors[r.nextInt(colors.length)]),
      .43,
    )!;
    final shirt = pick(const [
      0xff82b9e8,
      0xfff7b060,
      0xff388394,
      0xffee6878,
      0xffe9e7dc,
      0xff354d84,
      0xff8576d3,
      0xff3eb5aa,
      0xff225497,
      0xffb42841,
      0xff607287,
      0xff222e4f,
    ]);
    final skin = pick(const [
      0xffecc4a3,
      0xffb77959,
      0xffd49471,
      0xff8d5237,
      0xfff3bfa0,
    ]);
    final hair = pick(const [
      0xff151621,
      0xff392521,
      0xff191c28,
      0xff6b4531,
      0xffbc9259,
    ]);
    final trim = Color.lerp(shirt, white, .26)!;
    final width = 9 + 4 * r.nextDouble();
    final head = 5.4 + 1.6 * r.nextDouble();
    final style = r.nextInt(6);
    final lean = r.nextDouble() * 4 - 2;
    final neck = -18 - 5 * r.nextDouble();
    final face = neck - 5 + (pose == 4 ? 4 : 0);
    final paint = Paint()..strokeCap = StrokeCap.round;
    void oval(double x, double y, double a, double b, Color color) =>
        c.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: a * 2, height: b * 2),
          paint..color = color,
        );
    void line(double x, double y, double a, double b, double d, Color color) =>
        c.drawLine(
          Offset(x, y),
          Offset(a, b),
          paint
            ..color = color
            ..strokeWidth = d,
        );
    if (index < 90) {
      // Positive depth shows the far spectator's chest, negative their back.
      final depth = 1.0 - index ~/ 30;
      final hx = 3.5 + lean * .55 + (pose == 4 ? 2 : 0);
      final hy = face + 1.5 * depth;
      const seat = Color(0xff19334c), jeans = Color(0xff111f35);
      oval(0, -4, 15, 5, const Color(0xff061021));
      line(-12, -15, -11, -6, 5, seat);
      line(-11, -5, 7, -4, 5, seat);
      void arm(double side) {
        final near = side > 0;
        final sx = -1 - depth * side * width * .58;
        final sy = neck + 5 + side * 2;
        final ex = sx + (pose == 3 ? 6 : 2);
        final ey = pose == 3 ? -24 + side * 2 : -9 + side * 2;
        final hand = switch (pose) {
          1 => Offset(12 - side * 4, -20 + side * 3),
          2 => Offset(14, -20 + side),
          3 => Offset(11 - side * 5, -36 + side * 4),
          4 => Offset(hx + 4, hy + 4 + side * 2),
          _ => Offset(12 - side * depth * 2, -8 + side * 2),
        };
        final sleeve = near ? shirt : Color.lerp(shirt, navy, .28)!;
        line(sx, sy, ex, ey, 5, sleeve);
        line(ex, ey, hand.dx, hand.dy, 3.6, index % 3 == 1 ? sleeve : skin);
        oval(hand.dx, hand.dy, 2.1, 2.1, skin);
      }

      arm(-1);
      for (final side in [-1.0, 1.0]) {
        final knee = 11 - side * depth * 3;
        line(-4, -6, knee, -6 + side * 2, 6, jeans);
        line(knee, -6 + side * 2, knee - 1, .5, 4, jeans);
      }
      final torso = width * (.69 + .17 * depth.abs());
      line(-4, -9, 0, neck + 7, torso * 1.65, shirt);
      if (index.isEven) line(-8, -12, 4, -12 + depth * 3, 2, trim);
      line(0, neck + 4, hx, hy + 3, 5, skin);
      oval(hx, hy, head, head + 1, skin);
      oval(hx + head - .45, hy + 1 + depth, 1.8, 1.5, skin);
      oval(hx + head * .66, hy - 1 + depth, .9, .85, navy);
      oval(hx - 2, hy - 1, head * (.73 - depth * .22), head + .6, hair);
      oval(hx, hy - 4, head, style == 2 ? 2 : 3.6, hair);
      if (style == 1) oval(hx - 5, hy + 4, 4, 8, hair);
      if (style == 3) oval(hx - 6, hy - 6, 3.6, 3.6, hair);
      if (style == 4 || style == 5) {
        if (style == 5) oval(hx, hy - 4, head + .7, 4, shirt);
        line(hx - 5, hy - 4, hx + head + 2, hy - 3 + depth, 2.2, trim);
      }
      arm(1);
      return;
    }
    oval(0, -5, 15, 6, const Color(0xff09162c));
    if (style == 1) oval(lean, face + 4, head + 2, 11, hair);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(-width, neck + 2, width, -2),
        const Radius.circular(6),
      ),
      paint..color = shirt,
    );
    if (index % 4 == 0) {
      line(-width + 2, neck + 10, width - 2, neck + 10, 3, trim);
    }
    if (index % 4 == 1) line(-width + 3, neck + 6, width - 3, -6, 3, trim);
    oval(lean, neck + 2, 4, 3, skin);
    oval(lean, face, head, head + 1, skin);
    oval(lean, face - 3, head + .6, style == 2 ? 2 : 4, hair);
    if (style == 3) oval(lean, face - 8, 3.5, 3.5, hair);
    if (style == 4) {
      line(lean - head, face - 3, lean + head + 1, face - 3, 3, trim);
    }
    if (style == 5) oval(lean, face - 4, head + 1, 5, shirt);
    for (final d in [-1.0, 1.0]) {
      final elbow = pose == 3
          ? -24.0
          : pose == 0
          ? -6.0
          : -10.0;
      line(d * (width - 3), neck + 6, d * 13, elbow, 6, shirt);
      final hand = switch (pose) {
        1 => Offset(d * 9, -20),
        2 => Offset(d * 1.8, -21),
        3 => Offset(d * 16, -36),
        4 => Offset(d * 6, face + 4),
        _ => Offset(d * (index % 3 == 0 ? 2 : 7), index % 3 == 0 ? -12 : -5),
      };
      line(d * 13, elbow, hand.dx, hand.dy, 4, index % 3 == 1 ? shirt : skin);
      oval(hand.dx, hand.dy, 2.6, 2.7, skin);
    }
  }
}
