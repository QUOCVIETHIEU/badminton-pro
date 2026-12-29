part of 'main.dart';

/// The outline of the racket viewer, [inset] from its edge. Two corners are
/// cut, and the edge steps in where the close button rides on it and again
/// at the opposite corner.
Path _caseEdge(Size size, [double inset = 0]) {
  const cut = 20.0, step = 8.0, run = 128.0;
  // Short at the foot, to stay clear of the controls on narrow phones.
  const foot = 46.0;
  final w = size.width, h = size.height, i = inset, c = cut + inset * .41;
  return Path()..addPolygon([
    Offset(i, c),
    Offset(c, i),
    Offset(w - run, i),
    Offset(w - run + step, step + i),
    Offset(w - i, step + i),
    Offset(w - i, h - c),
    Offset(w - c, h - i),
    Offset(foot, h - i),
    Offset(foot - step, h - step - i),
    Offset(i, h - step - i),
  ], true);
}

class _CaseClip extends CustomClipper<Path> {
  const _CaseClip();
  @override
  Path getClip(Size size) => _caseEdge(size);
  @override
  bool shouldReclip(_CaseClip old) => false;
}

/// The frame of the racket viewer in the metal of the racket's class: a thin
/// edge all round, and at the two cut corners a heavy brace that runs out in
/// blades, like the ones on the rarity badge.
class _CaseFrame extends CustomPainter {
  const _CaseFrame(this.tier, {this.front = false});
  final int tier;

  /// The metal in front of the racket's room, or the shadow behind it.
  final bool front;

  @override
  void paint(Canvas canvas, Size size) {
    final metal = _classMetal(tier), edge = _caseEdge(size);
    if (!front) {
      canvas
        ..drawPath(
          edge.shift(const Offset(0, 12)),
          Paint()
            ..color = const Color(0xb3000000)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
        )
        ..drawPath(
          edge,
          Paint()
            ..color = _classLight(tier).withAlpha(56)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        );
      return;
    }
    final line = Paint()..style = PaintingStyle.stroke;
    canvas
      ..drawPath(
        _caseEdge(size, .8),
        line
          ..strokeWidth = 1.6
          ..color = Color.lerp(metal[1], const Color(0xff0a101b), .3)!,
      )
      ..drawPath(
        _caseEdge(size, 4.5),
        line
          ..strokeWidth = .7
          ..color = metal[1].withAlpha(60),
      );
    void brace() {
      const thick = 4.5, cut = 20.0, inner = cut + thick * .41;
      const down = 84.0, along = 138.0;
      final shade = Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(along, down),
          [metal[0], metal[1], metal[2], metal[1]],
          const [0, .34, .5, 1],
        );
      canvas.drawPath(
        Path()..addPolygon(const [
          Offset(0, down),
          Offset(0, cut),
          Offset(cut, 0),
          Offset(along, 0),
          Offset(along - thick, thick),
          Offset(inner, thick),
          Offset(thick, inner),
          Offset(thick, down - thick),
        ], true),
        shade,
      );
      for (var k = 0; k < 3; k++) {
        final x = along + 4 + 8.0 * k;
        canvas.drawPath(
          Path()..addPolygon([
            Offset(x, 0),
            Offset(x + 4, 0),
            Offset(x + 4 - thick, thick),
            Offset(x - thick, thick),
          ], true),
          Paint()..color = metal[2].withAlpha(const [220, 140, 70][k]),
        );
      }
    }

    brace();
    canvas
      ..save()
      ..translate(size.width, size.height)
      ..rotate(pi);
    brace();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CaseFrame old) => old.tier != tier || old.front != front;
}

/// Closes the viewer: a slanted plate of the class's metal that rides on the
/// frame. It takes touches a little beyond its edges.
class _CaseClose extends StatefulWidget {
  const _CaseClose(this.tier);
  final int tier;

  @override
  State<_CaseClose> createState() => _CaseCloseState();
}

class _CaseCloseState extends State<_CaseClose> {
  bool down = false, near = false;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: MaterialLocalizations.of(context).closeButtonTooltip,
    child: Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => Navigator.pop(context),
          onHighlightChanged: (v) => setState(() => down = v),
          onHover: (v) => setState(() => near = v),
          onFocusChange: (v) => setState(() => near = v),
          splashFactory: NoSplash.splashFactory,
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          child: SizedBox(
            width: 86,
            height: 48,
            child: CustomPaint(
              painter: _ClosePainter(widget.tier, down: down, near: near),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ClosePainter extends CustomPainter {
  const _ClosePainter(this.tier, {required this.down, required this.near});
  final int tier;
  final bool down, near;

  @override
  void paint(Canvas canvas, Size size) {
    final (top, foot, ink) = _classFill(tier);
    const h = 32.0, lean = h * .42;
    final right = size.width - 8;
    Path slab(double from, double to) => Path()
      ..addPolygon([
        Offset(from + lean, 0),
        Offset(to, 0),
        Offset(to - lean, h),
        Offset(from, h),
      ], true);
    final plate = slab(right - 58, right);
    // Pressed, it sinks onto the frame.
    if (!down) {
      canvas.drawPath(
        plate.shift(const Offset(0, 3)),
        Paint()
          ..color = const Color(0xb3000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
    canvas
      ..save()
      ..translate(0, down ? 1.5 : 0)
      ..drawPath(
        plate,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            const Offset(0, h),
            down ? [foot, top] : [top, near ? top : foot],
          ),
      )
      ..drawPath(
        plate,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = white.withAlpha(120),
      );
    for (var k = 0; k < 2; k++) {
      final from = right - 58 - 7.0 * (k + 1);
      canvas.drawPath(
        slab(from, from + lean + 3.4),
        Paint()..color = top.withAlpha(const [210, 110][k]),
      );
    }
    // A heavy cross that leans like the game's type.
    final mid = Offset(right - 29, h / 2);
    final cross = Paint()
      ..color = ink
      ..strokeWidth = 3.4;
    canvas
      ..drawLine(
        mid + const Offset(-3.2, -7),
        mid + const Offset(3.2, 7),
        cross,
      )
      ..drawLine(
        mid + const Offset(7.4, -7),
        mid + const Offset(-7.4, 7),
        cross,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ClosePainter old) =>
      old.tier != tier || old.down != down || old.near != near;
}

/// A slanted plate, or with [blade] a slanted line that thick, that leans
/// like the rarity badge and is poured in [colors] from top to foot.
class _LeanPainter extends CustomPainter {
  const _LeanPainter(this.colors, {this.blade});
  final List<Color> colors;
  final double? blade;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height, lean = h * .42, to = size.width;
    final from = blade == null ? .0 : to - lean - blade!;
    final slab = Path()
      ..addPolygon([
        Offset(from + lean, 0),
        Offset(to, 0),
        Offset(to - lean, h),
        Offset(from, h),
      ], true);
    canvas.drawPath(
      slab,
      Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), colors),
    );
    if (blade != null) return;
    canvas.drawPath(
      slab,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = white.withAlpha(110),
    );
  }

  @override
  bool shouldRepaint(_LeanPainter old) =>
      old.blade != blade ||
      old.colors.first != colors.first ||
      old.colors.last != colors.last;
}
