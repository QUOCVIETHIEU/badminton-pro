part of 'main.dart';

/// A close look at a cup or medal, to turn and zoom. [status] says when it
/// was won or what it takes.
Future<void> _showCup(
  BuildContext context,
  Trophy trophy,
  String name,
  String status, {
  bool won = true,
}) async {
  await loadMetal();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierColor: const Color(0xd9020811),
    builder: (_) => _sameLanguage(
      context,
      _CupViewer(trophy, name: name, status: status, won: won),
    ),
  );
}

class _CupViewer extends StatefulWidget {
  const _CupViewer(
    this.trophy, {
    required this.name,
    required this.status,
    required this.won,
  });
  final Trophy trophy;
  final String name, status;
  final bool won;

  @override
  State<_CupViewer> createState() => _CupViewerState();
}

class _CupViewerState extends State<_CupViewer>
    with SingleTickerProviderStateMixin, _Orbit {
  late final Cast cast = widget.trophy.cast();

  @override
  late final views = [
    (label: 'All of it', turn: -.35, tilt: .12, zoom: 1.0),
    (label: 'Front', turn: 0.0, tilt: .05, zoom: 1.1),
    (label: 'Side', turn: pi / 2, tilt: .08, zoom: 1.1),
    (label: 'From above', turn: -.35, tilt: .85, zoom: 1.0),
    (label: 'Detail', turn: -.18, tilt: .12, zoom: 2.3),
  ];

  @override
  CustomPainter scene() => _CupStage(cast, widget.trophy, shot);

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final metal = widget.trophy.metal;
    final tone = _Tone.of(metal[1]);
    final plate = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _T(
          widget.status.toUpperCase(),
          style: _sport(13, widget.won ? metal[1] : _muted),
        ),
        const SizedBox(height: 4),
        _T(
          widget.name.toUpperCase(),
          maxLines: 3,
          style: _sport(27).copyWith(height: 1.1),
        ),
        const SizedBox(height: 10),
        _T(widget.trophy.made, style: _sport(13, metal[0])),
      ],
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.zero,
      child: SizedBox(
        width: min(920, screen.width * .8),
        height: min(540, screen.height * .84),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _CaseFrame(tone)),
            ClipPath(
              clipper: const _CaseClip(),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  LayoutBuilder(builder: (_, box) => orbitStage(box.biggest)),
                  Positioned(
                    left: 26,
                    top: 24,
                    width: 270 * min(1, screen.width / 874),
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        // Close in, the cup fills the room.
                        opacity: shot.zoom > 1.25 ? 0 : 1,
                        duration: const Duration(milliseconds: 180),
                        child: plate,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 15,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: controls(4),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: CustomPaint(painter: _CaseFrame(tone, front: true)),
                  ),
                ],
              ),
            ),
            Positioned(right: 4, top: 0, child: _CaseClose(tone)),
          ],
        ),
      ),
    );
  }
}

class _CupStage extends CustomPainter {
  _CupStage(this.cast, this.trophy, this.shot);
  final Cast cast;
  final Trophy trophy;
  final _OrbitShot shot;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size, metal = trophy.metal;
    final tall = size.height - _Orbit.bar - 12;
    canvas
      ..save()
      ..clipRect(rect)
      ..drawRect(rect, Paint()..color = const Color(0xff060b14));
    final middle = Offset(size.width * (.5 + .165 * shot.aside), 12 + tall / 2);
    void lamp(Offset at, double reach, Color color) => canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(
          at,
          reach,
          [color, color.withAlpha(color.a * 255 ~/ 3), color.withAlpha(0)],
          const [0, .45, 1],
        ),
    );
    lamp(middle, size.width * .55, const Color(0xff2b4058));
    lamp(
      middle - Offset(0, size.height * .12),
      size.width * .30,
      metal[1].withAlpha(46),
    );
    final scale =
        min(tall * .88, size.width * .5 / (2 * cast.wide)) * shot.zoom;
    final k = cos(shot.tilt), s = sin(shot.tilt);
    // Turned about its middle.
    final foot = middle + Offset(0, k * scale / 2);
    // What a cup stands on, as long as it is seen from above.
    final floor = trophy.place > 0 ? 0.0 : (shot.tilt / .06).clamp(0.0, 1.0);
    if (floor > 0) {
      Rect pool(double r) => Rect.fromCenter(
        center: foot,
        width: 2 * r * scale,
        height: 2 * r * scale * max(.05, s),
      );
      canvas
        ..drawOval(
          pool(.62),
          Paint()
            ..color = metal[1].withValues(alpha: .13 * floor)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, .06 * scale),
        )
        ..drawOval(
          pool(.33),
          Paint()
            ..color = Colors.black.withValues(alpha: .75 * floor)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, .018 * scale),
        );
    }
    cast.draw(canvas, foot, scale, turn: shot.turn, tilt: shot.tilt);
    _Orbit.sink(canvas, size);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CupStage old) => old.shot != shot;
}
