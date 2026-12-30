part of 'main.dart';

/// The colours one dialog is made in: the metal of its frame, its light, and
/// the top, foot and ink of its plates and main button. The colour tells
/// what the dialog is about; the shape is the same for all.
class _Tone {
  const _Tone(this.metal, this.light, this.fill);

  /// The colours of a class of gear.
  _Tone.tier(int tier)
    : this(_classMetal(tier), _classLight(tier), _classFill(tier));

  /// Steel tinted with [color], and plates in the colour itself.
  factory _Tone.of(Color color) {
    final steel = _classMetal(4);
    Color mix(int i, Color to, double by) =>
        Color.lerp(steel[i], Color.lerp(color, to, by), .6)!;
    final (top, foot) = (
      Color.lerp(color, white, .18)!,
      Color.lerp(color, const Color(0xff04101c), .30)!,
    );
    return _Tone(
      [
        mix(0, white, .75),
        mix(1, Colors.black, .30),
        mix(2, white, .50),
        mix(3, Colors.black, .50),
        mix(4, white, .25),
      ],
      Color.lerp(color, white, .35)!,
      (top, foot, color.computeLuminance() > .32 ? navy : white),
    );
  }

  static final info = _Tone.of(const Color(0xff2f8fe0));
  static final go = _Tone.of(lime);

  final List<Color> metal;
  final Color light;
  final (Color, Color, Color) fill;

  @override
  bool operator ==(Object other) =>
      other is _Tone && other.light == light && other.fill == fill;
  @override
  int get hashCode => Object.hash(light, fill);
}

/// A dialog in the game's one style: a dark room behind a metal frame, with
/// the close button riding on the frame. As tall as its [child] unless
/// [height] is given. Without [onClose] it closes the route it is on.
class _GameCase extends StatelessWidget {
  const _GameCase({
    required this.tone,
    required this.width,
    this.height,
    this.closable = true,
    this.onClose,
    required this.child,
  });
  final _Tone tone;
  final double width;
  final double? height;
  final bool closable;
  final VoidCallback? onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              // All blur: a third of the pixels is more than it needs.
              painter: _Baked(
                _CaseFrame(tone),
                key: tone,
                spill: 60,
                fine: .34,
                hollow: 32,
              ),
            ),
          ),
        ),
        ClipPath(
          clipper: const _CaseClip(),
          child: CustomPaint(
            painter: _Baked(_CaseRoom(tone), key: tone, spill: 0, most: 4),
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: _CaseFrame(tone, front: true)),
            ),
          ),
        ),
        if (closable)
          Positioned(right: 4, top: 0, child: _CaseClose(tone, onTap: onClose)),
      ],
    ),
  );
}

/// Opens a [_GameCase] over the page: it fits one screen and never scrolls.
Future<T?> _showCase<T>(BuildContext context, WidgetBuilder builder) =>
    showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: _tr('Close'),
      barrierColor: const Color(0xd9020811),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => _sameLanguage(context, _casePage(builder)),
      // The page fades itself in.
      transitionBuilder: (_, _, _, child) => child,
    );

/// The page of a dialog, as large as the screen.
Widget _casePage(WidgetBuilder builder) => _Still(
  fades: true,
  child: SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Builder(builder: builder),
        ),
      ),
    ),
  ),
);

/// A large dialog, [tall] high, for [_showCase]: laid out once at the size of
/// a phone and scaled to the screen.
Widget _fitCase(BuildContext context, double tall, Widget child) {
  final screen = MediaQuery.sizeOf(context);
  final edge = MediaQuery.paddingOf(context);
  final w = screen.width - edge.horizontal - 20;
  final h = screen.height - edge.vertical - 20;
  final wide = (tall * w / h).clamp(720.0, 812.0);
  final scale = min(1.6, min(w / wide, h / tall));
  return SizedBox(
    width: wide * scale,
    height: tall * scale,
    child: FittedBox(
      child: SizedBox(width: wide, height: tall, child: child),
    ),
  );
}

/// [text] in capitals, translated unless the page is English only.
String _caps(BuildContext context, String text) =>
    (_English.of(context) ? text : _tr(text)).toUpperCase();

/// The head of a dialog: what it is about on a plate that grows out of the
/// frame, like a rarity badge, then its title.
class _CaseHead extends StatelessWidget {
  const _CaseHead({
    required this.tone,
    required this.tag,
    required this.title,
    this.icon,
    this.subtitle,
    this.lines = 1,
    this.ink = white,
  });
  final _Tone tone;
  final String tag, title;

  /// The colour of the title.
  final Color ink;
  final IconData? icon;
  final String? subtitle;
  final int lines;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _CaseTag(tone, tag, icon: icon),
        const SizedBox(height: 7),
        Padding(
          padding: const EdgeInsets.only(left: 22),
          child: lines == 1
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _caps(context, title),
                    maxLines: 1,
                    style: _sport(25, ink),
                  ),
                )
              : Text(
                  _caps(context, title),
                  maxLines: lines,
                  overflow: TextOverflow.ellipsis,
                  style: _sport(25, ink),
                ),
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(left: 22, top: 3),
            child: _T(
              subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _sport(
                12,
                tone.light,
              ).copyWith(fontWeight: FontWeight.w800),
            ),
          ),
      ],
    );
  }
}

/// What a dialog is about, on a plate that grows out of its left edge.
class _CaseTag extends StatelessWidget {
  const _CaseTag(this.tone, this.text, {this.icon});
  final _Tone tone;
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (_, _, ink) = tone.fill;
    return CustomPaint(
      painter: _TagPainter(tone),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 10, 33, 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            if (icon != null) Icon(icon, size: 13, color: ink),
            Text(
              _caps(context, text),
              maxLines: 1,
              style: _sport(11, ink).copyWith(letterSpacing: .5),
            ),
          ],
        ),
      ),
    );
  }
}

/// The plate behind a dialog's tag, square where it leaves the frame, and
/// the two blades it ends in.
class _TagPainter extends CustomPainter {
  const _TagPainter(this.tone);
  final _Tone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final (top, foot, _) = tone.fill;
    final h = size.height, lean = h * .42, end = size.width - 13;
    canvas.drawPath(
      Path()..addPolygon([
        Offset.zero,
        Offset(end, 0),
        Offset(end - lean, h),
        Offset(0, h),
      ], true),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), [top, foot]),
    );
    for (var k = 0; k < 2; k++) {
      final x = end + 3 + 6.0 * k;
      canvas.drawPath(
        Path()..addPolygon([
          Offset(x, 0),
          Offset(x + 3, 0),
          Offset(x + 3 - lean, h),
          Offset(x - lean, h),
        ], true),
        Paint()..color = top.withAlpha(const [210, 110][k]),
      );
    }
  }

  @override
  bool shouldRepaint(_TagPainter old) => old.tone != tone;
}

/// The room inside a dialog: near black, lit from the top left in the
/// dialog's colour, with two broad slanted beams on the right.
class _CaseRoom extends CustomPainter {
  const _CaseRoom(this.tone);
  final _Tone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final (w, h) = (size.width, size.height);
    final rect = Offset.zero & size;
    final base = tone.fill.$2;
    Color deep(double by) => Color.lerp(const Color(0xff0a111e), base, by)!;
    canvas
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(w, h), [
            deep(.09),
            deep(.03),
          ]),
      )
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.radial(Offset.zero, w * .7, [
            base.withAlpha(46),
            base.withAlpha(0),
          ]),
      );
    for (final from in [.66, .84]) {
      canvas.drawPath(
        Path()..addPolygon([
          Offset(w * from, 0),
          Offset(w, 0),
          Offset(w, h),
          Offset(w * from - h * .45, h),
        ], true),
        Paint()..color = base.withAlpha(20),
      );
    }
  }

  @override
  bool shouldRepaint(_CaseRoom old) => old.tone != tone;
}

/// The slanted outline of the buttons and rows in a dialog.
class _Lean extends OutlinedBorder {
  const _Lean({super.side, this.slope = .36});

  /// How far the top leans over the foot, for each unit of height.
  final double slope;

  Path _path(Rect r) {
    final lean = r.height * slope;
    return Path()..addPolygon([
      Offset(r.left + lean, r.top),
      r.topRight,
      Offset(r.right - lean, r.bottom),
      r.bottomLeft,
    ], true);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);
  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.strokeInset));
  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(_path(rect.deflate(side.width / 2)), side.toPaint());
  }

  @override
  _Lean copyWith({BorderSide? side}) =>
      _Lean(side: side ?? this.side, slope: slope);
  @override
  ShapeBorder scale(double t) => _Lean(side: side.scale(t), slope: slope);
  @override
  bool operator ==(Object other) =>
      other is _Lean && other.side == side && other.slope == slope;
  @override
  int get hashCode => Object.hash(side, slope);
}

/// A row to press in a dialog: a broad plate that leans, lit in its colour
/// while [on].
class _CaseRow extends StatelessWidget {
  const _CaseRow({
    required this.tone,
    required this.child,
    this.on = false,
    this.onTap,
    this.height,
  });
  final _Tone tone;
  final bool on;
  final VoidCallback? onTap;
  final double? height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const shape = _Lean(slope: .24);
    final (top, foot, _) = tone.fill;
    return Material(
      type: MaterialType.transparency,
      child: Ink(
        height: height,
        decoration: ShapeDecoration(
          gradient: LinearGradient(
            colors: on
                ? [top.withAlpha(120), foot.withAlpha(50)]
                : [white.withAlpha(20), white.withAlpha(9)],
          ),
          shape: shape.copyWith(
            side: BorderSide(
              color: on ? tone.light.withAlpha(210) : white.withAlpha(36),
              width: on ? 1.2 : .8,
            ),
          ),
        ),
        child: InkWell(customBorder: shape, onTap: onTap, child: child),
      ),
    );
  }
}

/// The outline of a dialog, [inset] from its edge. Two corners are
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

/// The frame of a dialog in the metal of its tone: a thin
/// edge all round, and at the two cut corners a heavy brace that runs out in
/// blades, like the ones on the rarity badge.
class _CaseFrame extends CustomPainter {
  const _CaseFrame(this.tone, {this.front = false});
  final _Tone tone;

  /// The metal in front of the dialog's room, or the shadow behind it.
  final bool front;

  @override
  void paint(Canvas canvas, Size size) {
    final metal = tone.metal, edge = _caseEdge(size);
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
            ..color = tone.light.withAlpha(56)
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
      // Shorter on small dialogs.
      final down = min(84.0, size.height * .25);
      final along = min(138.0, size.width * .22);
      final shade = Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(along, down),
          [metal[0], metal[1], metal[2], metal[1]],
          const [0, .34, .5, 1],
        );
      canvas.drawPath(
        Path()..addPolygon([
          Offset(0, down),
          const Offset(0, cut),
          const Offset(cut, 0),
          Offset(along, 0),
          Offset(along - thick, thick),
          const Offset(inner, thick),
          const Offset(thick, inner),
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
  bool shouldRepaint(_CaseFrame old) => old.tone != tone || old.front != front;
}

/// Closes a dialog: a slanted plate in the colours of its tone that rides on the
/// frame. It takes touches a little beyond its edges.
class _CaseClose extends StatefulWidget {
  const _CaseClose(this.tone, {this.onTap});
  final _Tone tone;
  final VoidCallback? onTap;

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
          onTap: widget.onTap ?? () => Navigator.pop(context),
          onHighlightChanged: (v) => setState(() => down = v),
          onHover: (v) => setState(() => near = v),
          onFocusChange: (v) => setState(() => near = v),
          splashFactory: NoSplash.splashFactory,
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          child: SizedBox(
            width: 86,
            height: 48,
            child: CustomPaint(
              painter: _ClosePainter(widget.tone, down: down, near: near),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ClosePainter extends CustomPainter {
  const _ClosePainter(this.tone, {required this.down, required this.near});
  final _Tone tone;
  final bool down, near;

  @override
  void paint(Canvas canvas, Size size) {
    final (top, foot, ink) = tone.fill;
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
      old.tone != tone || old.down != down || old.near != near;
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
