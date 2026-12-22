part of 'main.dart';

class _Venue {
  final List<Color> mat;
  final Color border, apron, light;
  const _Venue(this.mat, this.border, this.apron, this.light);
}

const _venues = [
  _Venue(
    [Color(0xffec5140), Color(0xffd43631), Color(0xffac222b)],
    Color(0xff911e2a),
    Color(0xff143963),
    Color(0xff64dcff),
  ),
  _Venue(
    [Color(0xffeb4254), Color(0xffc6213c), Color(0xffad143a)],
    Color(0xff821634),
    Color(0xff352553),
    Color(0xffffbd61),
  ),
  _Venue(
    [Color(0xffef5837), Color(0xffd93824), Color(0xffb32824)],
    Color(0xff962020),
    Color(0xff10414a),
    Color(0xff56f3cf),
  ),
  _Venue(
    [Color(0xffdf4151), Color(0xffbd2332), Color(0xff98162c)],
    Color(0xff771428),
    Color(0xff242d41),
    Color(0xffe2ff79),
  ),
];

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
  final _brush = Paint()
    ..color = const Color(0xcaffffff)
    ..filterQuality = FilterQuality.low;
  void dispose() => _sheet?.dispose();

  void _seat(Size size, CourtCamera camera) {
    _size = size;
    _fans.clear();
    final r = Random(layout * 7919 + 17);
    final w = size.width, h = size.height;
    final density = .82 + .16 * r.nextDouble();
    final far = camera.project(const P(0, CourtCamera.matEnd));
    final top = camera.project(const P(4.32, 8.6));
    final base = camera.project(const P(4.32, -7.5));
    double edge(double y) =>
        top.x + (base.x - top.x) * (y - top.y) / (base.y - top.y);
    final back =
        far.y -
        min(
              far.y * .82,
              camera.scale(const P(0, CourtCamera.matEnd)) * 3.5 * .27,
            ) *
            1.22;
    for (double y = 0; y < h;) {
      final step = pitch(y, h);
      y += step;
      void row(double start, double end) {
        for (
          double x = start + step * (.5 + r.nextDouble() * .45);
          x < end;
          x += step * 1.03
        ) {
          if (r.nextDouble() > density) continue;
          _fans.add(
            _Fan(
              x,
              y - step * (.06 + .09 * r.nextDouble()),
              step * (.91 + .15 * r.nextDouble()) / 40,
              r.nextDouble() * 2 * pi,
              r.nextInt(100),
            ),
          );
        }
      }

      if (y < back) {
        row(0, w);
      } else {
        final boundary = edge(y) + step * .85;
        row(0, w - boundary);
        row(boundary, w);
      }
    }
    transforms = Float32List(4 * _fans.length);
    rects = Float32List(transforms.length);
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
    canvas.drawRawAtlas(_sheet!, transforms, rects, null, null, null, _brush);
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
