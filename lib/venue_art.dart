part of 'main.dart';

// All stadium scenery belongs to the retained background layer. Moving
// spectators leave the same aisle and balcony openings as the architecture.
extension _VenueArt on Arena {
  _Event get _event => _venue.event;
  Color get _accent => _venue.accent;
  Color get _light => _venue.light;
  Color get _dark => Color.lerp(const Color(0xff030919), _venue.apron, .32)!;

  void _stands() {
    c.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = RadialGradient(
          radius: .68,
          colors: [_venue.apron, _dark],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    final far = project(const P(0, CourtCamera.rearStand)).dy;
    final end = project(const P(3.5, CourtCamera.rearStand)).dx - w / 2;
    final height = min(far * .82, end * .27);
    final board = Rect.fromLTRB(
      w / 2 - end * 1.3,
      far - height * 1.22,
      w / 2 + end * 1.3,
      far - height * .22,
    );
    c.drawRect(board.shift(Offset(0, height * .12)), ink(_dark));
    _banner(board);
    for (final side in [-1.0, 1.0]) {
      _surround(side);
      _bank(side);
    }
  }

  void _bank(double side) {
    final top = project(P(CourtCamera.sideStand * side, 8.6));
    final base = project(P(CourtCamera.sideStand * side, -7.5));
    double edge(double y) =>
        top.dx + (base.dx - top.dx) * (y - top.dy) / (base.dy - top.dy);
    Offset at(double tier, double y) =>
        Offset(edge(y) + side * tier * _Crowd.pitch(y, h), y);
    void ribbon(double x, double width, Color color) => path([
      at(x, 0),
      at(x + width, 0),
      at(x + width, h),
      at(x, h),
    ], ink(color));
    final pacific = _event == _Event.pacific;
    final outer = side < 0 ? .0 : w;
    c.save();
    c.clipPath(
      Path()..addPolygon([
        at(0, 0),
        Offset(outer, 0),
        Offset(outer, h),
        at(0, h),
      ], true),
    );
    c.drawColor(_dark, BlendMode.src);
    for (int tier = 0; tier * _Crowd.pitch(0, h) < w / 2; tier++) {
      final x = .27 + tier * 1.10;
      if (!_event.gallery(tier)) {
        ribbon(x, .12, _venue.apron.withAlpha(185));
        continue;
      }
      ribbon(x, 1.10, const Color(0xff040912));
      ribbon(x + .14, .65, _accent.withAlpha(114));
      ribbon(x + .09, .055, _light.withAlpha(164));
      for (int i = 0; i < 35; i++) {
        final y = i * h / 34;
        line(
          at(x + .20, y),
          at(x + .68, y + h * .012),
          _light.withAlpha(90),
          h * .0026,
        );
      }
    }
    // Recessed stairways, illuminated step edges and a dark entry tunnel.
    for (final a in _event.aisles) {
      final y = h * a, step = _Crowd.pitch(y, h);
      c.drawRect(
        Rect.fromLTRB(0, y - h * .018, w, y + h * .018),
        ink(const Color(0xff030816)),
      );
      for (double i = .7; i * step < w / 2; i += .59) {
        final x = at(i, y).dx;
        c.drawRect(
          Rect.fromCenter(
            center: Offset(x, y),
            width: step * .49,
            height: h * .029,
          ),
          ink(_venue.apron.withAlpha(153)),
        );
        if (pacific) continue;
        for (final sign in [-1, 1]) {
          final light = Offset(x, y + sign * h * .012);
          oval(light, h * .006, h * .005, _light.withAlpha(40));
          line(
            light,
            light + Offset(step * .19, 0),
            _light.withAlpha(201),
            h * .0024,
          );
        }
      }
    }
    c.restore();
    // Courtside fascia follows the perspective of the rail. Use local
    // screen-space lettering to keep both sides readable at small sizes.
    final rail = at(0, h) - at(0, 0);
    c.save();
    c.translate(edge(h / 2), h / 2);
    c.rotate(rail.direction + (side < 0 ? pi : 0));
    final band = Rect.fromCenter(
      center: Offset.zero,
      width: rail.distance + 2,
      height: h * (pacific ? .026 : .044),
    );
    c.drawRect(band.inflate(h * .004), ink(_dark));
    _banner(band, side: true);
    c.restore();
  }

  void _title(String title, Offset centre, double size, Color color) {
    final label = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: title,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w900,
          fontStyle: _event == _Event.ignite
              ? FontStyle.italic
              : FontStyle.normal,
          fontFamily: _event == _Event.crown ? 'serif' : null,
          letterSpacing: size * (_event == _Event.crown ? .19 : .09),
          color: color,
        ),
      ),
    )..layout();
    label.paint(c, centre - Offset(label.width / 2, label.height / 2));
    label.dispose();
  }

  void _banner(Rect rect, {bool side = false}) {
    if (rect.isEmpty) return;
    final width = rect.width, height = rect.height;
    c.save();
    c.clipRect(rect);
    c.translate(rect.center.dx, rect.center.dy);
    c.drawRect(
      Rect.fromCenter(center: Offset.zero, width: width, height: height),
      Paint()
        ..shader = LinearGradient(
          colors: [_accent, _dark, _dark, _accent],
          stops: const [0, .29, .71, 1],
        ).createShader(Rect.fromLTWH(-width / 2, 0, width, height)),
    );
    for (final d in [-1.0, 1.0]) {
      c.save();
      c.scale(d, 1);
      final x = width * .5;
      switch (_event) {
        case _Event.ignite:
          for (int i = 0; i < 6; i++) {
            final a = x - i * height * .44;
            path([
              Offset(a, -height / 2),
              Offset(a - height * .65, height / 2),
              Offset(a - height * .94, height / 2),
              Offset(a - height * .29, -height / 2),
            ], ink(i == 3 ? _light : _dark.withAlpha(145)));
          }
        case _Event.crown:
          for (int i = 0; i < 5; i++) {
            final y = height * (.42 - i * .05);
            line(
              Offset(0, y),
              Offset(x, y - height * .85),
              _light.withAlpha(85),
              height * .025,
            );
          }
          line(
            Offset(0, height * .42),
            Offset(x, height * .42),
            _light,
            height * .045,
          );
        case _Event.pacific:
          // A single horizon line leaves room for high clears and the HUD.
          if (!side) {
            line(
              Offset(0, height * .43),
              Offset(x, height * .43),
              _light.withAlpha(120),
              height * .035,
            );
          }
        case _Event.aurora:
          for (int i = 0; i < 9; i++) {
            final a = x * (.42 + .074 * i);
            path(
              [
                Offset(a, -height * .5),
                Offset(a - x * .19, height * .5),
                Offset(a + x * .07, height * .5),
              ],
              ink(
                (i.isEven ? _light : const Color(0xff51dffa)).withAlpha(
                  30 + i * 6,
                ),
              ),
            );
          }
      }
      c.restore();
    }
    if (side && _event == _Event.pacific) {
      _title(_event.title, Offset.zero, height * .54, _light);
    } else if (side) {
      for (final d in [-1.0, 1.0]) {
        final at = Offset(width * .262 * d, 0);
        _title(_event.title, at, height * .46, white);
        _crest(at - Offset(height * 2.04, 0), height * .35);
      }
    } else {
      // The central portion sits directly behind the set score and high clears.
      for (final d in [-1.0, 1.0]) {
        _crest(Offset(width * .373 * d, 0), min(height * .34, width * .039));
      }
    }
    c.restore();
  }

  void _crest(Offset centre, double radius) {
    c.save();
    c.translate(centre.dx, centre.dy);
    c.scale(radius);
    switch (_event) {
      case _Event.ignite:
        path(const [
          Offset(.12, -1),
          Offset(-.87, .19),
          Offset(-.14, .19),
          Offset(-.39, 1),
          Offset(.93, -.24),
          Offset(.18, -.24),
          Offset(.64, -1),
        ], ink(_light));
      case _Event.crown:
        path(const [
          Offset(-1, -.51),
          Offset(-.43, -.08),
          Offset(0, -.9),
          Offset(.43, -.08),
          Offset(1, -.51),
          Offset(.7, .48),
          Offset(-.7, .48),
        ], ink(_light));
        line(const Offset(-.65, .74), const Offset(.65, .74), _light, .16);
      case _Event.pacific:
        c.drawArc(
          const Rect.fromLTWH(-.76, -.76, 1.52, 1.52),
          pi,
          pi,
          true,
          ink(const Color(0xffffbd79)),
        );
        line(const Offset(-1, .21), const Offset(1, .21), _light, .14);
        line(const Offset(-.55, .52), const Offset(.55, .52), _light, .12);
      case _Event.aurora:
        for (int i = 0; i < 4; i++) {
          path(const [
            Offset(0, -1),
            Offset(.37, -.24),
            Offset(.0, -.07),
            Offset(-.2, -.35),
          ], ink(i.isEven ? _light : white));
          c.rotate(pi / 2);
        }
    }
    c.restore();
  }

  void _surround(double side) {
    Offset floor(double x, double y) => project(P(x * side, y));
    c.save();
    c.clipPath(
      Path()..addPolygon([
        floor(3.51, -8),
        floor(4.32, -8),
        floor(4.32, 7.88),
        floor(3.51, 7.88),
      ], true),
    );
    switch (_event) {
      case _Event.ignite:
        for (int i = -7; i <= 7; i++) {
          final y = i * 1.13, d = i < 0 ? -1.0 : 1.0;
          for (int j = 0; j < 3; j++) {
            final a = y + j * .19 * d;
            path([
              floor(3.52, a),
              floor(4.34, a + .63 * d),
              floor(4.34, a + .75 * d),
              floor(3.52, a + .12 * d),
            ], ink((j == 0 ? _light : _accent).withAlpha(j == 0 ? 108 : 188)));
          }
        }
      case _Event.crown:
        for (final x in [3.57, 3.63, 4.12]) {
          line(floor(x, -8), floor(x, 8), _light.withAlpha(175), h * .0017);
        }
        for (int i = -7; i <= 7; i++) {
          final y = i * 1.15;
          final p = Path()
            ..addPolygon([
              floor(3.68, y),
              floor(3.88, y + .43),
              floor(4.08, y),
              floor(3.88, y - .43),
            ], true);
          c.drawPath(
            p,
            ink(_light.withAlpha(100))
              ..style = PaintingStyle.stroke
              ..strokeWidth = h * .002,
          );
          oval(floor(3.88, y), h * .003, h * .004, _light);
        }
      case _Event.pacific:
        line(floor(4.06, -8), floor(4.06, 8), _light.withAlpha(58), h * .0015);
      case _Event.aurora:
        for (int i = -9; i <= 9; i++) {
          final y = i * .93;
          path([
            floor(3.51, y),
            floor(4.32, y + .72),
            floor(3.51, y + 1.65),
          ], ink(_accent.withAlpha(i.isEven ? 135 : 72)));
          path([
            floor(4.32, y),
            floor(3.8, y + .64),
            floor(4.32, y + 1.33),
          ], ink((i.isEven ? _light : const Color(0xff5ddcfe)).withAlpha(102)));
        }
    }
    c.restore();
  }

  void _matDetail(List<Offset> corners) {
    final bounds = Rect.fromPoints(
      corners.last,
      corners[1],
    ).expandToInclude(Rect.fromPoints(corners.first, corners[2]));
    c.save();
    c.clipPath(Path()..addPolygon(corners, true));
    // Soft pools of overhead light leave the line contrast intact.
    c.drawRect(
      bounds,
      Paint()
        ..shader = RadialGradient(
          center: switch (_event) {
            _Event.ignite => const Alignment(0, -.2),
            _Event.crown => Alignment.center,
            _Event.pacific => const Alignment(-.25, -.34),
            _Event.aurora => const Alignment(.25, .12),
          },
          radius: .84,
          colors: const [
            Color(0x16ffffff),
            Color(0x00ffffff),
            Color(0x2804142a),
          ],
          stops: const [0, .57, 1],
        ).createShader(bounds),
    );
    c.restore();
    if (_event == _Event.pacific) return;
    for (final d in [-1.0, 1.0]) {
      quad(3.37 * d, -7.22, 3.39 * d, 7.09, _light.withAlpha(130));
      for (final end in [-1.0, 1.0]) {
        final a = project(P(d * 3.22, end * 6.84));
        _crest(a, camera.scale(P(d * 3.22, end * 6.84)) * .115);
      }
    }
  }
}
