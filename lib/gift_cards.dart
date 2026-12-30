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
      const RepaintBoundary(
        child: CustomPaint(painter: _Baked(_ClipboardPainter())),
      ),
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
              child: CustomPaint(painter: _Baked(_ArcadePainter())),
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
              bottom: 13,
              height: 27,
              child: Center(
                child: SizedBox(width: 130, height: 27, child: button),
              ),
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
    painter: const _Baked(_CourtScreenPainter()),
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

/// The gift itself: a box tied with a ribbon that opens when pressed. Its lid
/// hops now and then while something waits inside; [onTap] null is the box
/// already opened, with [label] saying what became of it.
class _GiftBox extends StatefulWidget {
  const _GiftBox({required this.label, this.worth = '', this.onTap});
  final String label, worth;
  final VoidCallback? onTap;

  /// What it is drawn at; the page shows it smaller.
  static const size = Size(200, 100);

  @override
  State<_GiftBox> createState() => _GiftBoxState();
}

class _GiftBoxState extends State<_GiftBox>
    with SingleTickerProviderStateMixin {
  late final turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  bool down = false;

  void _run() {
    final still =
        widget.onTap == null || MediaQuery.disableAnimationsOf(context);
    if (still) {
      turn
        ..stop()
        ..value = 0;
    } else if (!turn.isAnimating) {
      turn.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(_GiftBox old) {
    super.didUpdateWidget(old);
    _run();
  }

  @override
  void dispose() {
    turn.dispose();
    super.dispose();
  }

  void _press(bool value) {
    if (widget.onTap != null) setState(() => down = value);
  }

  @override
  Widget build(BuildContext context) {
    final open = widget.onTap == null;
    return Semantics(
      button: !open,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _GiftBoxPainter(turn, open: open, down: down),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                _GiftBoxPainter.rim + (down ? 3 : 0),
                16,
                _GiftBoxPainter.base - (down ? 3 : 0),
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    spacing: 9,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 160),
                        child: Text(
                          widget.label,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          style: _sport(
                            open ? 13 : 16,
                            white,
                          ).copyWith(height: 1.15),
                        ),
                      ),
                      if (widget.worth.isNotEmpty)
                        Text(widget.worth, style: _sport(open ? 17 : 21, lime)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GiftBoxPainter extends CustomPainter {
  _GiftBoxPainter(this.turn, {required this.open, required this.down})
    : super(repaint: turn);
  final Animation<double> turn;
  final bool open, down;

  /// Where the lid ends, and how far the box stands off the page.
  static const rim = 32.0, base = 5.0;
  static const _lid = 16.0;
  static const _red = [Color(0xffff6a6f), Color(0xffe0243c), Color(0xffa80f2a)];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height - base, tie = w / 2;
    final t = turn.value;
    // The box seen from the front, a little narrower at its foot.
    Path front(double top, double bottom) => Path()
      ..addPolygon([
        Offset(5, top),
        Offset(w - 5, top),
        Offset(w - 9, bottom),
        Offset(9, bottom),
      ], true);
    final foot = front(rim, size.height);
    _castShadow(canvas, foot);
    canvas.drawPath(
      foot,
      Paint()..color = open ? const Color(0xff16230f) : const Color(0xff5d8a0c),
    );
    if (down) canvas.translate(0, 3);

    if (open) {
      // The lid leans behind, and the dark inside shows.
      canvas
        ..save()
        ..translate(w - 4, rim - 5)
        ..rotate(.035);
      _drawLid(canvas, Rect.fromLTRB(-w + 14, -12, 0, 2));
      canvas
        ..restore()
        ..drawPath(
          Path()..addPolygon([
            Offset(5, rim),
            Offset(13, rim - 7),
            Offset(w - 13, rim - 7),
            Offset(w - 5, rim),
          ], true),
          Paint()..color = const Color(0xff0a1208),
        );
    }

    final face = front(rim, h), r = Rect.fromLTRB(5, rim, w - 5, h);
    canvas
      ..drawPath(
        face,
        _down(
          r,
          open
              ? const [Color(0xff3f5c22), Color(0xff263a17)]
              : const [Color(0xffd9ff52), Color(0xffa9e01f)],
        ),
      )
      ..save()
      ..clipPath(face);
    if (!open) {
      _ribbon(canvas, Rect.fromLTRB(tie - 8, rim, tie + 8, h));
      // The shade of the lid on the box.
      canvas.drawRect(
        Rect.fromLTRB(0, rim, w, rim + 5),
        _down(Rect.fromLTRB(0, rim, w, rim + 5), const [
          Color(0x59324a00),
          Color(0x00324a00),
        ]),
      );
      final sweep = ((t - .22) / .3).clamp(0.0, 1.0);
      if (sweep > 0 && sweep < 1) {
        final x = -30 + (w + 60) * sweep;
        canvas.drawPath(
          Path()..addPolygon([
            Offset(x, rim),
            Offset(x + 20, rim),
            Offset(x + 6, h),
            Offset(x - 14, h),
          ], true),
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(x - 8, h),
              Offset(x + 14, h + 6),
              const [Color(0x00ffffff), Color(0x99ffffff), Color(0x00ffffff)],
              const [0, .5, 1],
            ),
        );
      }
    }
    canvas.restore();
    if (open) return;

    // The gift tag over the ribbon, for the words.
    final tag = RRect.fromRectAndRadius(
      Rect.fromLTRB(16, rim + 12, w - 16, h - 11),
      const Radius.circular(5),
    );
    canvas
      ..drawRRect(
        tag.shift(const Offset(0, 1.5)),
        Paint()..color = const Color(0x80324a00),
      )
      ..drawRRect(
        tag,
        _down(tag.outerRect, const [Color(0xff2c4212), Color(0xff131f0a)]),
      )
      ..drawRRect(
        tag.deflate(.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xffe9ff9a),
      );

    // Twice in a row the lid jumps, and light comes out from under it.
    final hop = t < .2 ? sin(t / .2 * 2 * pi).abs() * (t < .1 ? 1 : .55) : 0.0;
    if (hop > 0) {
      canvas.drawRect(
        Rect.fromLTRB(7, rim - 5 * hop, w - 7, rim),
        Paint()..color = const Color(0xfffff3b8),
      );
    }
    canvas
      ..save()
      ..translate(w / 2, rim - 5 * hop)
      ..rotate((t < .1 ? -.012 : .012) * hop)
      ..translate(-w / 2, -rim);
    final lid = Rect.fromLTRB(0, _lid, w, rim);
    _drawLid(canvas, lid);
    _ribbon(canvas, Rect.fromLTRB(tie - 8, _lid, tie + 8, rim));
    _bow(canvas, Offset(tie, _lid + 1));
    canvas.restore();
  }

  void _drawLid(Canvas canvas, Rect r) {
    final shape = RRect.fromRectAndRadius(r, const Radius.circular(3));
    canvas
      ..drawRRect(
        shape,
        _down(
          r,
          open
              ? const [Color(0xff55782f), Color(0xff34501c)]
              : const [Color(0xfff3ffb4), Color(0xffc6f53a), Color(0xffa3d81c)],
        ),
      )
      ..drawLine(
        r.topLeft.translate(3, .8),
        r.topRight.translate(-3, .8),
        Paint()
          ..strokeWidth = 1.4
          ..color = white.withAlpha(open ? 70 : 220),
      );
  }

  static void _ribbon(Canvas canvas, Rect r) => canvas
    ..drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(
          r.centerLeft,
          r.centerRight,
          const [Color(0xffb3132e), Color(0xffff5563), Color(0xffc91a35)],
          const [0, .42, 1],
        ),
    )
    ..drawLine(
      r.topLeft.translate(2.2, 0),
      r.bottomLeft.translate(2.2, 0),
      Paint()..color = const Color(0x99ffd0a8),
    )
    ..drawLine(
      r.topRight.translate(-2.2, 0),
      r.bottomRight.translate(-2.2, 0),
      Paint()..color = const Color(0x66ffd0a8),
    );

  static void _bow(Canvas canvas, Offset at) {
    for (final side in [-1.0, 1.0]) {
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(side, 1);
      const box = Rect.fromLTRB(0, -12, 24, 14);
      // The loose end over the lid, then the loop.
      canvas
        ..drawPath(
          Path()..addPolygon(const [
            Offset(1, 0),
            Offset(7, -1),
            Offset(20, 9),
            Offset(15, 10),
            Offset(14, 14),
          ], true),
          _down(box, const [Color(0xffd0203a), Color(0xff9c0d26)]),
        )
        ..drawPath(
          Path()
            ..moveTo(0, 0)
            ..cubicTo(4, -9, 14, -15, 21, -11)
            ..cubicTo(26, -7, 23, 2, 17, 3)
            ..cubicTo(11, 4, 5, 3, 0, 0)
            ..close(),
          _down(box, _red),
        )
        ..drawPath(
          Path()
            ..moveTo(6, -2)
            ..cubicTo(10, -7, 16, -9, 19, -7)
            ..cubicTo(20, -3, 17, 0, 14, 0)
            ..cubicTo(11, 0, 8, -1, 6, -2)
            ..close(),
          Paint()..color = const Color(0xff7d0a20),
        )
        ..restore();
    }
    final knot = Rect.fromCenter(center: at, width: 11, height: 10);
    canvas.drawRRect(
      RRect.fromRectAndRadius(knot, const Radius.circular(3.5)),
      _down(knot, const [Color(0xffff8a8a), Color(0xffc81a35)]),
    );
  }

  @override
  bool shouldRepaint(_GiftBoxPainter old) =>
      old.open != open || old.down != down;
}
