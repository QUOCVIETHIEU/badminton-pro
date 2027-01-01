part of 'main.dart';

/// A round on the court that is fast and hits hard: what the picture needs to
/// show its force.
mixin _Force on _CourtRound {
  /// Whether a smash is in the air.
  bool get rushing;

  /// Whether time hangs and the hall goes dark.
  bool get hangs;

  /// When and where the shuttle burst last, on [clock], and how much.
  double get burstAt;
  P get burstSpot;
  bool get burstBig;

  /// More over the court, above the players.
  void paintAir(Canvas canvas, Offset Function(P) at, double u) {}
}

/// The force of it all, over the court: the flash where a smash is struck and
/// the burst where it ends. Nothing shakes or flickers: it hurts the eyes.
class _StormPainter extends CustomPainter {
  _StormPainter(this.g, Listenable frames) : super(repaint: frames);
  final _Force g;
  static const fire = Color(0xffff7a2e);

  @override
  void paint(Canvas canvas, Size size) {
    final view = g.crowd.venue.event;
    final camera = CourtCamera(
      size.width,
      size.height,
      distance: view.distance,
      pitch: view.pitch,
    );
    Offset at(P p) {
      final q = camera.project(p);
      return Offset(q.x, q.y);
    }

    void star(Offset o, double r, int points, double turn, Color color) {
      final path = Path();
      for (var i = 0; i < points * 2; i++) {
        final p =
            o +
            Offset.fromDirection(
              turn + i * pi / points,
              i.isEven ? r * (i % 4 == 0 ? 1 : .72) : r * .26,
            );
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path..close(), Paint()..color = color);
    }

    final u = camera.scale(const P(0, 0));
    if (g.rushing) {
      final f = g.elapsed / .2;
      if (f < 1) {
        final fade = (200 * (1 - f)).round();
        final o = at(g.flight!.from), r = u * (.45 + .25 * f);
        star(o, r, 9, .3, fire.withAlpha(fade));
        star(o, r * .55, 9, .3, const Color(0xfffff0b8).withAlpha(fade));
      }
    }
    final since = (g.clock - g.burstAt) / .34;
    if (since >= 0 && since < 1) {
      final o = at(g.burstSpot), fade = (210 * (1 - since)).round();
      final color = g.burstBig ? lime : _gold;
      final r = u * (g.burstBig ? .7 : .45) * (.6 + .5 * since);
      if (g.burstBig) {
        canvas.drawCircle(o, r * 1.35, _rim(white.withAlpha(fade), u * .05));
      }
      star(o, r, 11, .1, color.withAlpha(fade));
      star(o, r * .5, 11, .1, white.withAlpha(fade));
    }
    g.paintAir(canvas, at, u);
  }

  @override
  bool shouldRepaint(_StormPainter old) => old.g != g;
}

/// The dark and the bursts of such a round.
mixin _ForceState<W extends _MiniPage, G extends _CourtRound>
    on _CourtRoundState<W, G> {
  _Force get _force => g as _Force;

  /// The hall goes dark while time hangs.
  @override
  Widget get veil => IgnorePointer(
    child: Stack(
      fit: StackFit.expand,
      children: [
        AnimatedOpacity(
          opacity: _force.hangs ? 1 : 0,
          duration: const Duration(milliseconds: 320),
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -.25),
                radius: .95,
                colors: [
                  Color(0x00020811),
                  Color(0x33020811),
                  Color(0xd9020811),
                ],
                stops: [0, .42, 1],
              ),
            ),
          ),
        ),
        RepaintBoundary(
          child: CustomPaint(painter: _StormPainter(_force, frames)),
        ),
      ],
    ),
  );
}

/// Try [i] of a quick round: missed, good or perfect.
Widget _forceSlot(List<int> marks, int i) {
  final played = i < marks.length, now = i == marks.length;
  return Container(
    height: 15,
    decoration: ShapeDecoration(
      shape: _Lean(
        slope: .3,
        side: BorderSide(
          color: now ? lime : const Color(0x669fb6d8),
          width: now ? 1.8 : 1,
        ),
      ),
      color: played
          ? _MiniRound._markColor(const [0.0, .7, 1.0][marks[i]])
          : const Color(0x66060d18),
    ),
  );
}
