part of 'main.dart';

// The cards of the gifts page. Each is the thing it stands for: the coach's
// clipboard for the tasks, an arcade machine for the mini games and a screen
// beside the court for the ads.

const _steel = [
  Color(0xfff4f8fc),
  Color(0xffaab8c8),
  Color(0xffdfe7ef),
  Color(0xff8493a5),
];

Paint _down(Rect r, List<Color> colors) => Paint()
  ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, colors, [
    for (var i = 0; i < colors.length; i++) i / (colors.length - 1),
  ]);

void _castShadow(Canvas canvas, Path path) => canvas.drawPath(
  path.shift(const Offset(0, 4)),
  Paint()
    ..color = const Color(0x99000000)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
);

/// The coach's clipboard: the heading is stamped on its steel clip.
class _Clipboard extends StatelessWidget {
  const _Clipboard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const RepaintBoundary(child: CustomPaint(painter: _ClipboardPainter())),
      Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: _ClipboardPainter.clip - 30,
          height: 27,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _caps(context, title),
              style: _sport(13, const Color(0xff10233c)),
            ),
          ),
        ),
      ),
      Padding(padding: const EdgeInsets.fromLTRB(20, 34, 20, 10), child: child),
    ],
  );
}

class _ClipboardPainter extends CustomPainter {
  const _ClipboardPainter();

  /// How wide the clip is.
  static const clip = 176.0;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Rect.fromLTRB(0, 9, size.width, size.height);
    final board = RRect.fromRectAndRadius(outer, const Radius.circular(12));
    _castShadow(canvas, Path()..addRRect(board));
    canvas.drawRRect(
      board,
      _down(outer, const [
        Color(0xff8fc0f5),
        Color(0xff3a6fae),
        Color(0xff1f4475),
      ]),
    );
    final sheet = board.deflate(3.5);
    canvas.drawRRect(
      sheet,
      _down(sheet.outerRect, const [Color(0xff1f4a86), Color(0xff0d2141)]),
    );

    // The clip: a jaw over the edge of the board and the lever above it.
    final x = size.width / 2;
    final jaw = Path()
      ..addPolygon([
        Offset(x - clip / 2 + 8, 0),
        Offset(x + clip / 2 - 8, 0),
        Offset(x + clip / 2, 8),
        Offset(x + clip / 2, 22),
        Offset(x + clip / 2 - 5, 27),
        Offset(x - clip / 2 + 5, 27),
        Offset(x - clip / 2, 22),
        Offset(x - clip / 2, 8),
      ], true);
    final r = Rect.fromLTRB(x - clip / 2, 0, x + clip / 2, 27);
    _castShadow(canvas, jaw);
    canvas
      ..drawPath(jaw, _down(r, _steel))
      ..drawPath(
        jaw,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0xb3ffffff),
      );
    for (final side in [-1.0, 1.0]) {
      final at = Offset(x + side * (clip / 2 - 9), 14);
      canvas
        ..drawCircle(at, 3.4, Paint()..color = const Color(0xff55657a))
        ..drawCircle(
          at.translate(-.6, -.8),
          2.2,
          Paint()..color = const Color(0xffe9f0f7),
        );
    }
  }

  @override
  bool shouldRepaint(_ClipboardPainter old) => false;
}

/// An arcade machine from the front: the name on its lit sign, the wheel on
/// its screen, the way in on the control desk.
class _Arcade extends StatelessWidget {
  const _Arcade({
    required this.title,
    required this.note,
    required this.screen,
    required this.button,
    required this.onTap,
  });
  final String title;
  final Widget note, screen, button;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: LayoutBuilder(
      builder: (context, box) {
        final glass = _ArcadePainter.glass(box.biggest);
        return Stack(
          fit: StackFit.expand,
          children: [
            const RepaintBoundary(
              child: CustomPaint(painter: _ArcadePainter()),
            ),
            Positioned(
              left: 24,
              right: 24,
              top: 0,
              height: _ArcadePainter.sign,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _caps(context, title),
                  style: _sport(20).copyWith(
                    shadows: const [
                      Shadow(color: Color(0xff04351f), offset: Offset(0, 2)),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: glass,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Stack(
                  children: [
                    Positioned(
                      right: 4,
                      top: 5,
                      width: glass.width * .57,
                      height: glass.width * .57,
                      child: screen,
                    ),
                    Positioned(
                      left: 10,
                      top: 4,
                      bottom: 4,
                      width: glass.width * .335,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: note,
                      ),
                    ),
                    // Light across the glass.
                    const Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              stops: [0, .28, .29, 1],
                              colors: [
                                Color(0x24ffffff),
                                Color(0x0affffff),
                                Color(0x00ffffff),
                                Color(0x00ffffff),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 9,
              height: 36,
              child: Center(child: SizedBox(width: 122, child: button)),
            ),
          ],
        );
      },
    ),
  );
}

class _ArcadePainter extends CustomPainter {
  const _ArcadePainter();
  static const sign = 34.0, desk = 52.0;

  static Rect glass(Size size) =>
      Rect.fromLTRB(17, sign + 7, size.width - 17, size.height - desk - 6);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, d = h - desk;
    Paint edge(Color color, [double width = 1.4]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    // The cabinet behind it all.
    final body = Path()
      ..addPolygon([
        Offset(8, sign - 4),
        Offset(w - 8, sign - 4),
        Offset(w - 8, d),
        Offset(w - 3, h),
        Offset(3, h),
        Offset(8, d),
      ], true);
    _castShadow(canvas, body);
    canvas
      ..drawPath(
        body,
        _down(Rect.fromLTRB(0, sign, w, h), const [
          Color(0xff1c8a62),
          Color(0xff0c4a36),
        ]),
      )
      ..drawPath(body, edge(const Color(0xff6fe0b4)));

    // The screen, sunk into a black surround.
    final g = glass(size);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(g.inflate(4), const Radius.circular(8)),
        Paint()..color = const Color(0xff04100d),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(g, const Radius.circular(5)),
        _down(g, const [Color(0xff123a4c), Color(0xff071a26)]),
      );

    // The lit sign, wider than the cabinet.
    final top = Path()
      ..addPolygon([
        const Offset(8, 0),
        Offset(w - 8, 0),
        Offset(w, 7),
        Offset(w - 5, sign),
        const Offset(5, sign),
        const Offset(0, 7),
      ], true);
    _castShadow(canvas, top);
    canvas
      ..drawPath(
        top,
        _down(Rect.fromLTRB(0, 0, w, sign), const [
          Color(0xff35dc9c),
          Color(0xff0f8f60),
        ]),
      )
      ..drawPath(top, edge(const Color(0xffc9ffe8), 1.6));
    for (final x in [13.0, w - 13]) {
      for (final y in [11.0, 23.0]) {
        canvas
          ..drawCircle(
            Offset(x, y),
            4.2,
            Paint()..color = const Color(0x55fff3b0),
          )
          ..drawCircle(
            Offset(x, y),
            2.4,
            Paint()..color = const Color(0xfffff6c8),
          );
      }
    }

    // The control desk comes towards the player.
    final front = Path()
      ..addPolygon([
        Offset(8, d),
        Offset(w - 8, d),
        Offset(w, h - 8),
        Offset(w, h),
        Offset(0, h),
        Offset(0, h - 8),
      ], true);
    canvas
      ..drawPath(
        front,
        _down(Rect.fromLTRB(0, d, w, h), const [
          Color(0xff2b4550),
          Color(0xff13242c),
        ]),
      )
      ..drawRect(
        Rect.fromLTRB(0, h - 6, w, h),
        Paint()..color = const Color(0xff17a673),
      )
      ..drawPath(front, edge(const Color(0xff6fe0b4)));

    // The stick on the left, two buttons on the right.
    final y = d + 24, stick = Offset(27, y + 6);
    canvas
      ..drawOval(
        Rect.fromCenter(center: stick, width: 25, height: 12),
        Paint()..color = const Color(0xff071015),
      )
      ..drawLine(
        stick,
        stick.translate(-3, -17),
        Paint()
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xffc5d0da),
      );
    _knob(canvas, stick.translate(-3, -19), 8, const Color(0xffff4a4a));
    for (final (at, color) in [
      (Offset(w - 36, y + 6), const Color(0xffffb52e)),
      (Offset(w - 19, y - 5), const Color(0xff3fa2ff)),
    ]) {
      canvas.drawCircle(
        at.translate(0, 2),
        8,
        Paint()..color = const Color(0xff071015),
      );
      _knob(canvas, at, 6.6, color);
    }
  }

  static void _knob(Canvas canvas, Offset at, double r, Color color) =>
      canvas.drawCircle(
        at,
        r,
        Paint()
          ..shader = ui.Gradient.radial(
            at.translate(-r * .35, -r * .4),
            r * 1.5,
            [
              Color.lerp(color, white, .6)!,
              color,
              Color.lerp(color, navy, .55)!,
            ],
            const [0, .4, 1],
          ),
      );

  @override
  bool shouldRepaint(_ArcadePainter old) => false;
}

/// A screen beside the court, on its two feet.
class _CourtScreen extends StatelessWidget {
  const _CourtScreen({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _CourtScreenPainter(),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        16,
        6,
        12,
        6 + _CourtScreenPainter.feet,
      ),
      child: child,
    ),
  );
}

class _CourtScreenPainter extends CustomPainter {
  const _CourtScreenPainter();
  static const feet = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height - feet;
    for (final x in [w * .2, w * .8]) {
      final foot = Path()
        ..addPolygon([
          Offset(x - 5, h - 2),
          Offset(x + 5, h - 2),
          Offset(x + 7, h + 5),
          Offset(x + 19, h + feet),
          Offset(x - 19, h + feet),
          Offset(x - 7, h + 5),
        ], true);
      canvas.drawPath(
        foot,
        _down(Rect.fromLTRB(x, h - 2, x + 1, h + feet), const [
          Color(0xff5d6b80),
          Color(0xffb4c0d0),
        ]),
      );
    }
    final outer = Rect.fromLTRB(0, 0, w, h);
    final frame = RRect.fromRectAndRadius(outer, const Radius.circular(8));
    _castShadow(canvas, Path()..addRRect(frame));
    canvas
      ..drawRRect(
        frame,
        _down(outer, const [Color(0xff9aa7bb), Color(0xff3b4558)]),
      )
      ..drawRRect(frame.deflate(1.5), Paint()..color = const Color(0xff0a0c14));
    final lit = RRect.fromRectAndRadius(
      outer.deflate(6),
      const Radius.circular(3),
    );
    canvas
      ..save()
      ..clipRRect(lit)
      ..drawRect(
        lit.outerRect,
        Paint()
          ..shader = ui.Gradient.linear(
            outer.topLeft,
            outer.bottomRight,
            const [Color(0xff4a2a96), Color(0xff1c1140)],
          ),
      );
    // The lamps the picture is made of.
    final dots = [
      for (var y = 9.0; y < h - 6; y += 5)
        for (var x = 9.0; x < w - 6; x += 5) Offset(x, y),
    ];
    canvas
      ..drawPoints(
        ui.PointMode.points,
        dots,
        Paint()
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round
          ..color = const Color(0x1fd5c2ff),
      )
      ..drawPath(
        Path()..addPolygon([
          Offset(w * .60, 0),
          Offset(w * .82, 0),
          Offset(w * .58, h),
          Offset(w * .36, h),
        ], true),
        Paint()..color = const Color(0x12ffffff),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_CourtScreenPainter old) => false;
}
