part of 'main.dart';

enum _Event {
  ignite('IGNITE', 18.5, .70, [.31, .69]),
  crown('BADMINTON CAREER', 26, .723, [.49]),
  pacific('PACIFIC', 24, .71, [.49]),
  aurora('AURORA', 30, .694, [.39, .79]);

  const _Event(this.title, this.distance, this.pitch, this.aisles);
  final String title;
  final double distance, pitch;
  final List<double> aisles;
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
  }

  static double pitch(double y, double h) => h * .028 + .019 * y;

  static const rows = 6, spacing = 1.1, first = 1.15;
  static const outer = first + (rows - .5) * spacing;

  // Batch the entire courtside block in one draw per side. Only seated
  // figures are needed, with three viewing angles and no animation frames.
  ui.Image? _sheet;
  void dispose() => _sheet?.dispose();

  ui.Image _seatedFans() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (var i = 0; i < 90; i++) {
      canvas.save();
      canvas.translate(i % 15 * 40.0 + 20, i ~/ 15 * 48.0 + 44);
      _fan(canvas, i);
      canvas.restore();
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(600, 288);
    picture.dispose();
    return image;
  }

  void paint(Canvas canvas, Size size, CourtCamera camera) {
    if (size.isEmpty || fill <= 0) return;
    final r = Random(layout * 7919 + 17);
    final w = size.width, h = size.height;
    final density = (.82 + .16 * r.nextDouble()) * fill;
    final top = camera.project(const P(-CourtCamera.sideStand, 8.6));
    final base = camera.project(const P(-CourtCamera.sideStand, -7.5));
    final centre = camera.project(const P(0, 0));
    for (final mirror in [false, true]) {
      final transforms = <ui.RSTransform>[];
      final sources = <Rect>[];
      canvas.save();
      if (mirror) {
        canvas.translate(w, 0);
        canvas.scale(-1, 1);
      }
      for (double y = 0; y < h;) {
        final step = pitch(y, h);
        y += step;
        if (venue.event.aisles.any(
          (a) => (y - step * .50 - a * h).abs() < .026 * h,
        )) {
          continue;
        }
        final edge = top.x + (base.x - top.x) * (y - top.y) / (base.y - top.y);
        for (var row = 0; row < rows; row++) {
          final x = edge - step * (first + row * spacing);
          if (x < -step * .5) break;
          if (r.nextDouble() > density) continue;
          final yaw = atan2(centre.y - y, centre.x - x);
          final view = yaw > .29
              ? 0
              : yaw < -.29
              ? 2
              : 1;
          final look = view * 30 + r.nextInt(30);
          final scale = step * (.91 + .15 * r.nextDouble()) / 40;
          transforms.add(
            ui.RSTransform(
              scale,
              0,
              x - 20 * scale,
              y - step * (.06 + .09 * r.nextDouble()) - 44 * scale,
            ),
          );
          sources.add(
            Rect.fromLTWH(look % 15 * 40.0, look ~/ 15 * 48.0, 40, 48),
          );
        }
      }
      if (sources.isNotEmpty) {
        canvas.drawAtlas(
          _sheet ??= _seatedFans(),
          transforms,
          sources,
          null,
          null,
          null,
          Paint()..filterQuality = FilterQuality.low,
        );
      }
      canvas.restore();
    }
  }

  void _fan(Canvas c, int index) {
    final r = Random(index * 193 + 3);
    Color pick(List<int> colors) => Color.lerp(
      const Color(0xff051329),
      Color(colors[r.nextInt(colors.length)]),
      .33,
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
    final trim = Color.lerp(shirt, white, .15)!;
    final width = 9 + 4 * r.nextDouble();
    final head = 5.4 + 1.6 * r.nextDouble();
    final style = r.nextInt(6);
    final lean = r.nextDouble() * 4 - 2;
    final neck = -18 - 5 * r.nextDouble();
    final face = neck - 5;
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

    // Positive depth shows the far spectator's chest, negative their back.
    final depth = 1.0 - index ~/ 30;
    final hx = 3.5 + lean * .55;
    final hy = face + 1.5 * depth;
    const seat = Color(0xff19334c), jeans = Color(0xff111f35);
    oval(0, -4, 15, 5, const Color(0xff061021));
    line(-12, -15, -11, -6, 5, seat);
    line(-11, -5, 7, -4, 5, seat);
    void arm(double side) {
      final near = side > 0;
      final sx = -1 - depth * side * width * .58;
      final sy = neck + 5 + side * 2;
      final ex = sx + 2;
      final ey = -9 + side * 2;
      final hand = Offset(12 - side * depth * 2, -8 + side * 2);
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
  }
}
