part of 'main.dart';

/// The one button a page is there for: buying. A leaning bar of the class's
/// metal that stands out of the page and goes down under the finger. Every
/// few seconds light runs over it and on through the arrows at its end.
class _PrimeButton extends StatefulWidget {
  const _PrimeButton(this.label, this.tier, this.onPressed);
  final String label;
  final int tier;
  final VoidCallback onPressed;

  /// How far it stands out, and how far it goes down.
  static const depth = 5.0, travel = 3.5;

  /// The plate with the arrows, for each unit of the height of its face.
  static const end = 1.02;

  @override
  State<_PrimeButton> createState() => _PrimeButtonState();
}

class _PrimeButtonState extends State<_PrimeButton>
    with TickerProviderStateMixin {
  // It only runs while the light does; between two runs the page can rest.
  late final sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  late final push = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 60),
    reverseDuration: const Duration(milliseconds: 170),
  );
  final states = WidgetStatesController();
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    states.addListener(() {
      states.value.contains(WidgetState.pressed)
          ? push.forward()
          : push.reverse();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final off =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled;
    if (off) {
      _wait?.cancel();
      _wait = null;
      sweep.value = 0;
    } else if (_wait == null) {
      sweep.forward(from: 0);
      _wait = Timer.periodic(
        const Duration(milliseconds: 3600),
        (_) => sweep.forward(from: 0),
      );
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    sweep.dispose();
    push.dispose();
    states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = _classFill(widget.tier).$3, dark = ink != white;
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (_, c) {
          final face = c.maxHeight - _PrimeButton.depth;
          return FilledButton(
            statesController: states,
            style:
                FilledButton.styleFrom(
                  shape: const _Lean(),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  minimumSize: Size.zero,
                  backgroundColor: Colors.transparent,
                  foregroundColor: ink,
                  overlayColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: EdgeInsets.fromLTRB(
                    face * .52,
                    0,
                    face * (_PrimeButton.end + .42),
                    _PrimeButton.depth,
                  ),
                  textStyle: _sport(16).copyWith(
                    letterSpacing: .3,
                    // Pressed into the metal, or standing on the colour.
                    shadows: [
                      dark
                          ? const Shadow(
                              color: Color(0x99ffffff),
                              offset: Offset(0, 1.1),
                            )
                          : const Shadow(
                              color: Color(0x80000000),
                              offset: Offset(0, 1.3),
                              blurRadius: 1.5,
                            ),
                    ],
                  ),
                ).copyWith(
                  backgroundBuilder: (_, _, child) => CustomPaint(
                    painter: _PrimePainter(widget.tier, sweep, push),
                    child: child,
                  ),
                ),
            onPressed: () {
              HapticFeedback.lightImpact();
              widget.onPressed();
            },
            child: AnimatedBuilder(
              animation: push,
              builder: (_, child) => Transform.translate(
                offset: Offset(0, _PrimeButton.travel * push.value),
                child: child,
              ),
              child: _fit(_T(widget.label)),
            ),
          );
        },
      ),
    );
  }
}

class _PrimePainter extends CustomPainter {
  _PrimePainter(this.tier, this.sweep, this.push)
    : super(repaint: Listenable.merge([sweep, push]));
  final int tier;
  final Animation<double> sweep, push;

  @override
  void paint(Canvas canvas, Size size) {
    const depth = _PrimeButton.depth;
    final (top, foot, ink) = _classFill(tier);
    final metal = ink != white, light = _classLight(tier);
    final h = size.height - depth, w = size.width, lean = h * .36;
    final down = _PrimeButton.travel * push.value, t = sweep.value;
    Path bar(double inset, {double from = 0, double? to}) {
      // Leaning ends stay parallel, however far in they are.
      final i = inset * 1.06, l = lean * (h - 2 * inset) / h;
      final a = from + i + lean * inset / h, b = (to ?? w) - i;
      return Path()..addPolygon([
        Offset(a + l, inset), Offset(b - lean * inset / h, inset), //
        Offset(b - lean * inset / h - l, h - inset), Offset(a, h - inset),
      ], true);
    }

    final face = bar(0);
    // Its own light on the page, which swells as the gleam runs.
    final swell = sin(pi * t) * (1 - push.value);
    canvas
      ..drawPath(
        face.shift(const Offset(0, depth + 1)),
        Paint()
          ..color = light.withValues(alpha: .20 + .22 * swell)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      )
      ..drawPath(
        face.shift(const Offset(0, depth + 1.5)),
        Paint()
          ..color = const Color(0xa6000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      // The thick side of the bar: what of it is not pushed in yet.
      ..drawPath(
        Path()..addPolygon([
          Offset(0, h + down), Offset(w - lean, h + down), //
          Offset(w, down), Offset(w, depth),
          Offset(w - lean, h + depth), Offset(0, h + depth),
        ], true),
        Paint()
          ..shader = ui.Gradient.linear(Offset(0, h), Offset(0, h + depth), [
            Color.lerp(foot, Colors.black, .30)!,
            Color.lerp(foot, Colors.black, .62)!,
          ]),
      )
      ..save()
      ..translate(0, down)
      ..drawPath(
        face,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, h),
            [
              Color.lerp(top, white, metal ? .55 : .28)!,
              top,
              Color.lerp(top, foot, metal ? .55 : .45)!,
              Color.lerp(foot, Colors.black, metal ? .04 : .10)!,
              Color.lerp(foot, top, metal ? .60 : .35)!,
            ],
            const [0, .30, .52, .56, 1],
          ),
      )
      ..clipPath(face);

    // The end plate: dark, set in the metal, with two arrows on it.
    final from = w - h * _PrimeButton.end - lean;
    final plate = bar(3, from: from);
    canvas
      ..drawPath(
        plate,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), [
            Color.lerp(foot, const Color(0xff05070c), .90)!,
            Color.lerp(foot, const Color(0xff05070c), .72)!,
          ]),
      )
      ..drawPath(
        plate.shift(const Offset(0, .8)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8
          ..color = white.withValues(alpha: metal ? .55 : .25),
      );
    final middle = Offset((from + w) / 2, h / 2), arm = h * .15;
    // The light reaches the arrows last, one after the other.
    for (final (k, late) in [(0, .55), (1, .68)]) {
      final hit = sin(pi * ((t - late) / .30).clamp(0.0, 1.0));
      final at =
          middle + Offset((k - .5) * h * .23 + h * .07 * hit - arm * .45, 0);
      canvas.drawPath(
        Path()..addPolygon([
          at + Offset(0, -arm), at + Offset(arm * .95, 0), //
          at + Offset(0, arm),
        ], false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = h * .075
          ..strokeJoin = StrokeJoin.miter
          ..color = Color.lerp(
            light.withValues(alpha: k == 0 ? .60 : 1),
            white,
            hit,
          )!,
      );
    }
    // A fine line cut round the words.
    final cut = bar(3, to: from + lean + 1.5);
    canvas
      ..drawPath(
        cut.shift(const Offset(0, .8)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8
          ..color = white.withValues(alpha: metal ? .60 : .16),
      )
      ..drawPath(
        cut,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8
          ..color = (metal ? ink : white).withValues(alpha: metal ? .38 : .34),
      );
    if (t > 0 && t < 1) {
      final wide = h * 1.5, run = Curves.easeInOut.transform(min(1, t / .8));
      final x = -wide + (w + 2 * wide) * run;
      canvas.drawPath(
        face,
        Paint()
          ..blendMode = metal ? BlendMode.srcOver : BlendMode.plus
          ..shader = ui.Gradient.linear(
            Offset(x - wide * .5, 0),
            Offset(x + wide * .5, wide * .36),
            [
              white.withValues(alpha: 0),
              white.withValues(alpha: metal ? .30 : .14),
              white.withValues(alpha: metal ? .85 : .42),
              white.withValues(alpha: metal ? .30 : .14),
              white.withValues(alpha: 0),
            ],
            const [0, .34, .5, .66, 1],
          ),
      );
    }
    // The edge that catches the lamp.
    canvas
      ..drawPath(
        Path()..addPolygon([
          Offset(.7, h - .7), Offset(lean + .4, .7), Offset(w - .8, .7), //
        ], false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = white.withValues(alpha: metal ? .95 : .60),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_PrimePainter old) => old.tier != tier;
}
