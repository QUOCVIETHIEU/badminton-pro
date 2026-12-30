part of 'main.dart';

// The cards of the mini games page. Each is a thing from its own game: a
// fairground wheel on its stand, a court with its net, a speed board, a mat
// with six lights and a box of cards.

Paint _rim(Color color, [double width = 1.5]) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..color = color;

/// A shuttle flying towards [way], cork first.
void _drawShuttle(Canvas canvas, Offset at, double way, double u) {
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

/// What a game still pays today, on the button that starts it.
class _PlayChip extends StatelessWidget {
  const _PlayChip(this.left, {this.shut = false});

  /// Null once all of today's prize is won: the game is then only for fun.
  final int? left;

  /// Played for today, and not open again before tomorrow.
  final bool shut;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _LeanPainter(
      left == null
          ? const [Color(0xff33425a), Color(0xff1c2739)]
          : const [Color(0xffe4ff7a), lime],
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 5, 16, 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(
            shut ? Icons.schedule_rounded : Icons.play_arrow_rounded,
            size: shut ? 16 : 19,
            color: left == null ? white : navy,
          ),
          left == null
              ? _T(shut ? 'Back tomorrow' : 'Play for fun', style: _sport(12))
              : Text('+${usd(left!)}', style: _sport(16, navy)),
        ],
      ),
    ),
  );
}

/// One game of skill as the thing it is played with.
class _MiniCard extends StatelessWidget {
  const _MiniCard({
    required this.game,
    required this.title,
    required this.about,
    required this.left,
    this.shut = false,
    required this.onTap,
  });
  final MiniGame game;
  final String title, about;
  final int? left;
  final bool shut;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget name([double size = 16]) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(_caps(context, title), style: _sport(size)),
    );
    final note = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: _T(about, maxLines: 1, style: _sport(11, _ice)),
    );
    final chip = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: _PlayChip(left, shut: shut),
    );
    final words = switch (game) {
      MiniGame.target => LayoutBuilder(
        builder: (_, box) => Stack(
          children: [
            Positioned.fromRect(
              rect: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 3,
              ).deflateRect(_CourtCard.banner(box.biggest)),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(_caps(context, title), style: _sport(16)),
              ),
            ),
            Positioned(
              left: 24,
              right: 20,
              bottom: 9,
              child: Row(
                spacing: 8,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // The longer words of a won game need the room.
                  if (left != null) Expanded(child: note),
                  chip,
                ],
              ),
            ),
          ],
        ),
      ),
      MiniGame.smash => Padding(
        padding: const EdgeInsets.fromLTRB(20, 25, 12, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FractionallySizedBox(widthFactor: .68, child: name()),
            FractionallySizedBox(widthFactor: .56, child: note),
            const Spacer(),
            chip,
          ],
        ),
      ),
      MiniGame.corners => Padding(
        padding: const EdgeInsets.fromLTRB(74, 30, 24, 39),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [name(), note, const Spacer(), chip],
        ),
      ),
      MiniGame.gear => Padding(
        padding: const EdgeInsets.fromLTRB(24, _BoxCard.lip + 9, 22, 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            name(),
            note,
            const Spacer(),
            Align(alignment: Alignment.centerRight, child: chip),
          ],
        ),
      ),
    };
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: switch (game) {
                  MiniGame.target => const _CourtCard(),
                  MiniGame.smash => const _SpeedCard(),
                  MiniGame.corners => const _MatCard(),
                  MiniGame.gear => const _BoxCard(),
                },
              ),
            ),
            words,
          ],
        ),
      ),
    );
  }
}

/// The court seen over its net, with the ring to hit; the name hangs on the
/// net like a sponsor's banner.
class _CourtCard extends CustomPainter {
  const _CourtCard();

  static Rect banner(Size size) => Rect.fromLTRB(
    size.width * .075,
    size.height * .43,
    size.width * .925,
    size.height * .64,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // [u] across from -1 to 1, [v] from the far end to the near one.
    Offset at(double u, double v) =>
        Offset(w / 2 + u * w * (.31 + .185 * v), 3 + (h - 7) * v);
    Path quad(double u1, double v1, double u2, double v2) =>
        Path()
          ..addPolygon([at(u1, v1), at(u2, v1), at(u2, v2), at(u1, v2)], true);

    final floor = quad(-1, 0, 1, 1);
    _castShadow(canvas, floor);
    // The mat has a thickness.
    canvas
      ..drawPath(
        floor.shift(const Offset(0, 4)),
        Paint()..color = const Color(0xff06382a),
      )
      ..drawPath(
        floor,
        _down(Offset.zero & size, const [Color(0xff0f7a5a), Color(0xff17a477)]),
      )
      ..drawPath(floor, _rim(const Color(0xff7af0c4)));
    final line = Paint()..color = const Color(0xe6f5fcff);
    canvas
      ..drawPath(quad(-.86, .07, .86, .085), line)
      ..drawPath(quad(-.86, .15, .86, .162), line)
      ..drawPath(
        quad(.02, .162, .72, .42),
        Paint()..color = const Color(0x40d4ff49),
      );
    for (final u in [-.86, -.73, .72, .85]) {
      canvas.drawPath(quad(u, .07, u + .013, .42), line);
    }
    canvas.drawPath(quad(-.007, .07, .007, .42), line);

    // The ring, and the shuttle on its way there.
    final ring = at(.38, .275);
    for (final (r, color) in const [
      (1.0, Color(0xfff2603a)),
      (.66, Color(0xfff5fcff)),
      (.34, lime),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(center: ring, width: 48 * r, height: 21 * r),
        Paint()..color = color,
      );
    }
    final from = at(-.62, .34), to = ring.translate(-15, -12);
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(w * .44, -h * .10, to.dx, to.dy);
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length - 16; d += 8) {
        canvas.drawPath(
          m.extractPath(d, d + 4),
          _rim(lime.withAlpha(60 + (150 * d / m.length).round()), 2)
            ..strokeCap = StrokeCap.round,
        );
      }
      final end = m.getTangentForOffset(m.length)!;
      _drawShuttle(canvas, end.position, -end.angle, 8);
    }

    // The net from post to post, and the banner on it.
    final sign = banner(size);
    final net = Rect.fromLTRB(7, h * .39, w - 7, h * .69);
    canvas.drawRect(net, Paint()..color = const Color(0x59052a20));
    final mesh = Paint()
      ..color = const Color(0x47e6fff5)
      ..strokeWidth = .7;
    for (var x = net.left + 6; x < net.right; x += 6) {
      canvas.drawLine(Offset(x, net.top), Offset(x, net.bottom), mesh);
    }
    for (var y = net.top + 6; y < net.bottom; y += 6) {
      canvas.drawLine(Offset(net.left, y), Offset(net.right, y), mesh);
    }
    canvas.drawRect(
      Rect.fromLTWH(net.left, net.top, net.width, 4),
      Paint()..color = white,
    );
    for (final x in [net.left, net.right]) {
      final post = RRect.fromRectAndRadius(
        Rect.fromLTRB(x - 3.5, net.top - 5, x + 3.5, net.bottom + 9),
        const Radius.circular(2.5),
      );
      _castShadow(canvas, Path()..addRRect(post));
      canvas.drawRRect(post, _down(post.outerRect, _steel));
    }
    final board = RRect.fromRectAndRadius(sign, const Radius.circular(3));
    canvas
      ..drawRRect(
        board,
        _down(sign, const [Color(0xff0c4a38), Color(0xff062a20)]),
      )
      ..drawRRect(board, _rim(const Color(0xff7af0c4), 1.2));
  }

  @override
  bool shouldRepaint(_CourtCard old) => false;
}

/// The speed board: bars of light climb out of it as the smash gets faster,
/// and a shuttle shoots off their end.
class _SpeedCard extends CustomPainter {
  const _SpeedCard();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height - 4;
    const top = 14.0;
    final body = Path()
      ..addPolygon([
        const Offset(4, top + 8),
        const Offset(12, top),
        Offset(w * .60, top),
        Offset(w * .66, top + 7),
        Offset(w - 4, top + 7),
        Offset(w - 4, h - 16),
        Offset(w - 12, h - 8),
        Offset(12, h - 8),
        Offset(4, h - 16),
      ], true);
    // Two feet and a handle: it is carried to the court.
    for (final x in [w * .18, w * .82]) {
      canvas.drawPath(
        Path()..addPolygon([
          Offset(x - 13, h - 9),
          Offset(x + 13, h - 9),
          Offset(x + 19, h),
          Offset(x - 19, h),
        ], true),
        _down(Rect.fromLTRB(x, h - 9, x + 1, h), const [
          Color(0xff69707c),
          Color(0xff30353f),
        ]),
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(w * .17, top + 2)
        ..lineTo(w * .20, 5)
        ..lineTo(w * .40, 5)
        ..lineTo(w * .43, top + 2),
      _rim(const Color(0xff8a93a3), 5),
    );
    _castShadow(canvas, body);
    final all = Offset.zero & size;
    canvas
      ..drawPath(body, _down(all, const [Color(0xff4a1519), Color(0xff1b080c)]))
      ..drawPath(body, _rim(const Color(0xffff7a5c), 2));

    // The bars climb past the words and out over the top edge.
    final glass = Rect.fromLTRB(w * .50, top, w - 12, h - 11);
    const bars = 8;
    final step = (glass.width - 14) / bars;
    for (var i = 0; i < bars; i++) {
      final k = i / (bars - 1);
      final color = k < .5
          ? Color.lerp(lime, const Color(0xffffc22e), k * 2)!
          : Color.lerp(
              const Color(0xffffc22e),
              const Color(0xffff3b30),
              k * 2 - 1,
            )!;
      final x = glass.left + 5 + step * i, foot = glass.bottom - 6;
      final head = foot - 9 - (foot - 17) * pow(k, 1.7);
      final bar = Path()
        ..addPolygon([
          Offset(x + 3, head),
          Offset(x + step + .5, head),
          Offset(x + step - 2.5, foot),
          Offset(x, foot),
        ], true);
      canvas
        ..drawPath(
          bar,
          Paint()
            ..color = color.withAlpha(90)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        )
        ..drawPath(
          bar,
          _down(Rect.fromLTRB(x, head, x + step, foot), [
            Color.lerp(color, white, .45)!,
            color,
            Color.lerp(color, const Color(0xff20060a), .45)!,
          ]),
        );
    }

    // The shuttle and the fire behind it.
    final tip = Offset(w * .76, 9);
    const way = .10;
    canvas
      ..save()
      ..translate(tip.dx, tip.dy)
      ..rotate(-way * 2.2);
    canvas
      ..drawPath(
        Path()..addPolygon(const [
          Offset(-10, -5),
          Offset(-64, 5),
          Offset(-10, 6),
        ], true),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(-64, 0),
            Offset.zero,
            const [Color(0x00ff7a2e), Color(0xffffb347)],
          ),
      )
      ..restore();
    _drawShuttle(canvas, tip, -way * 2.2, 8);
  }

  @override
  bool shouldRepaint(_SpeedCard old) => false;
}

/// The mat for footwork, with a light at each of its six corners; one is on.
class _MatCard extends CustomPainter {
  const _MatCard();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final mat = RRect.fromRectAndRadius(
      Rect.fromLTRB(9, 13, w - 9, h - 16),
      const Radius.circular(13),
    );
    _castShadow(canvas, Path()..addRRect(mat));
    canvas
      ..drawRRect(
        mat.shift(const Offset(0, 4)),
        Paint()..color = const Color(0xff0a2a5c),
      )
      ..drawRRect(
        mat,
        _down(mat.outerRect, const [Color(0xff2f7fe8), Color(0xff174a9c)]),
      )
      ..drawRRect(mat, _rim(const Color(0xffa9d0ff)))
      ..drawRRect(mat.deflate(7), _rim(const Color(0x8cffffff), 1.3));
    _CornersPainter.drawShoes(canvas, Offset(45, h / 2 - 1));

    for (var i = 0; i < 6; i++) {
      final at = Offset([22.0, w / 2, w - 22][i % 3], i < 3 ? 17 : h - 21);
      final on = i == 2, r = on ? 15.0 : 12.5;
      if (on) {
        canvas.drawCircle(
          at,
          r + 7,
          Paint()
            ..color = lime.withAlpha(150)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        );
      }
      canvas
        ..drawCircle(
          at.translate(0, 3),
          r,
          Paint()
            ..color = const Color(0xa6000a1c)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
        )
        // A dark rubber foot, a metal ring and the dome of the light.
        ..drawCircle(
          at,
          r,
          _down(Rect.fromCircle(center: at, radius: r), _steel),
        )
        ..drawCircle(at, r - 2.2, Paint()..color = const Color(0xff0b1a30))
        ..drawCircle(
          at,
          r - 4,
          Paint()
            ..shader = ui.Gradient.radial(
              at.translate(-2, -3),
              r,
              on
                  ? const [Color(0xfffbffe0), lime, Color(0xff7da80c)]
                  : const [
                      Color(0xff8fb6ea),
                      Color(0xff3d69a8),
                      Color(0xff1b3560),
                    ],
              const [0, .5, 1],
            ),
        );
    }
  }

  @override
  bool shouldRepaint(_MatCard old) => false;
}

/// A box of cards with a hand of them standing out of it.
class _BoxCard extends CustomPainter {
  const _BoxCard();

  /// Where the front of the box begins.
  static const lip = 44.0;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height - 3;
    final box = Rect.fromLTRB(9, lip, w - 9, h);
    // The inside of the box, behind the cards.
    canvas.drawPath(
      Path()..addPolygon([
        box.topLeft,
        box.topLeft + const Offset(9, -8),
        box.topRight + const Offset(-9, -8),
        box.topRight,
      ], true),
      Paint()..color = const Color(0xff1c0b40),
    );
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(-20, -20, w + 20, lip + 8));
    for (var i = 0; i < 5; i++) {
      final k = i - 2;
      canvas
        ..save()
        ..translate(w / 2 + k * w * .155, 43 + k.abs() * 4.5)
        ..rotate(k * .13);
      _CardBack.draw(
        canvas,
        Rect.fromCenter(center: Offset.zero, width: 52, height: 76),
      );
      canvas.restore();
    }
    canvas.restore();

    // The front, with the notch a thumb takes the cards by.
    const notch = 15.0;
    final front = Path()
      ..moveTo(box.left, lip)
      ..lineTo(w / 2 - notch, lip)
      ..arcToPoint(
        Offset(w / 2 + notch, lip),
        radius: const Radius.elliptical(notch, 9),
        clockwise: false,
      )
      ..lineTo(box.right, lip)
      ..lineTo(box.right - 3, h)
      ..lineTo(box.left + 3, h)
      ..close();
    _castShadow(canvas, front);
    canvas
      ..drawPath(
        front,
        _down(box, const [Color(0xff7b3fe0), Color(0xff34147c)]),
      )
      ..save()
      ..clipPath(front)
      // The light on its left fold.
      ..drawRect(
        Rect.fromLTRB(box.left, lip, box.left + 8, h),
        Paint()..color = const Color(0x2effffff),
      )
      ..restore()
      ..drawPath(front, _rim(const Color(0xffcfb2ff)));
  }

  @override
  bool shouldRepaint(_BoxCard old) => false;
}

/// The lucky wheel on its stand: the sign above, the wheel on two legs, the
/// button on the foot.
class _WheelStand extends StatelessWidget {
  const _WheelStand({
    required this.title,
    required this.note,
    required this.wheel,
    required this.button,
    required this.onTap,
  });
  final String title;
  final Widget note, wheel, button;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest, round = _StandPainter.wheel(size);
        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(painter: const _StandPainter(), size: size),
            ),
            Positioned(
              left: 30,
              right: 30,
              top: 0,
              height: _StandPainter.sign,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _caps(context, title),
                    style: _sport(18, const Color(0xffffe9b0)),
                  ),
                ),
              ),
            ),
            Positioned.fromRect(rect: round, child: wheel),
            Positioned(
              left: 34,
              right: 34,
              bottom: 52,
              height: 14,
              child: Center(child: FittedBox(child: note)),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 11,
              height: 34,
              child: Center(
                child: SizedBox(width: 136, height: 34, child: button),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _StandPainter extends CustomPainter {
  const _StandPainter();
  static const sign = 34.0, foot = 73.0;

  static Rect wheel(Size size) {
    final d = min(size.width - 34, size.height - sign - foot - 12);
    return Rect.fromCenter(
      center: Offset(size.width / 2, sign + 9 + d / 2),
      width: d,
      height: d,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, round = wheel(size);
    const gold = [Color(0xffffe7a6), Color(0xffd6921a), Color(0xff8a5206)];
    // The two legs meet behind the hub; two posts carry the sign.
    for (final side in [-1.0, 1.0]) {
      final leg = Path()
        ..addPolygon([
          round.center.translate(side * 2, 0),
          round.center.translate(side * 16, 0),
          Offset(w / 2 + side * (w / 2 - 14), h - foot + 4),
          Offset(w / 2 + side * (w / 2 - 34), h - foot + 4),
        ], true);
      _castShadow(canvas, leg);
      canvas
        ..drawPath(leg, _down(Rect.fromLTRB(0, round.center.dy, w, h), gold))
        ..drawRect(
          Rect.fromCenter(
            center: Offset(w / 2 + side * (w / 2 - 17), (sign + h - foot) / 2),
            width: 6,
            height: h - foot - sign + 8,
          ),
          _down(Rect.fromLTRB(0, sign, w, h - foot), gold),
        );
    }

    // The foot, two steps of dark lacquer with gold edges.
    final base = Path()
      ..addPolygon([
        Offset(14, h - foot),
        Offset(w - 14, h - foot),
        Offset(w - 2, h - 10),
        Offset(w - 2, h),
        Offset(2, h),
        Offset(2, h - 10),
      ], true);
    _castShadow(canvas, base);
    canvas
      ..drawPath(
        base,
        _down(Rect.fromLTRB(0, h - foot, w, h), const [
          Color(0xff6b4410),
          Color(0xff2a1a06),
        ]),
      )
      ..drawPath(base, _rim(const Color(0xffffd98a), 1.6));

    // The sign with its row of lamps.
    final top = Path()
      ..addPolygon([
        const Offset(16, 0),
        Offset(w - 16, 0),
        Offset(w - 2, sign / 2),
        Offset(w - 16, sign),
        const Offset(16, sign),
        const Offset(2, sign / 2),
      ], true);
    _castShadow(canvas, top);
    canvas
      ..drawPath(
        top,
        _down(Rect.fromLTRB(0, 0, w, sign), const [
          Color(0xff8c5a12),
          Color(0xff3a2406),
        ]),
      )
      ..drawPath(top, _rim(const Color(0xffffd98a), 2));
    for (final x in [16.0, w - 16]) {
      canvas
        ..drawCircle(
          Offset(x, sign / 2),
          5.5,
          Paint()..color = const Color(0x59fff0a8),
        )
        ..drawCircle(
          Offset(x, sign / 2),
          3,
          Paint()..color = const Color(0xfffff6c8),
        );
    }
  }

  @override
  bool shouldRepaint(_StandPainter old) => false;
}
