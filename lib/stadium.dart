part of 'main.dart';

class _Stadium extends CustomPainter {
  const _Stadium();
  @override
  void paint(Canvas canvas, Size size) =>
      // Thousands of seats: drawn once, then one picture.
      _Stills.paint(canvas, size, 'stadium', 0, (c) => _build(c, size));

  void _build(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    final p = Paint();
    canvas.drawRect(
      rect,
      p
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff061323), Color(0xff0c2950), Color(0xff060c1d)],
        ).createShader(rect),
    );
    // Tiered seating, arena fascia and pools of light behind the athlete.
    final rng = Random(41);
    for (final (index, top) in [.30, .41, .52].indexed) {
      final y = top * h;
      final depth = h * .11;
      canvas.drawRect(
        Rect.fromLTWH(0, y, w, depth),
        p
          ..shader = null
          ..color = const Color(0xff06152b),
      );
      for (int row = 0; row < 5; row++) {
        final step = 5.0 + index;
        for (double x = 0; x < w; x += step) {
          if ((x ~/ step) % 20 < 2) continue;
          final v = rng.nextInt(10);
          canvas.drawCircle(
            Offset(x + row % 2 * 2, y + depth * (row + .6) / 6),
            step * .29,
            p
              ..color = v == 0
                  ? const Color(0x5a8ddef2)
                  : v == 1
                  ? const Color(0x487d7194)
                  : const Color(0x45254468),
          );
        }
      }
      final led = Rect.fromLTWH(0, y + .86 * depth, w, .12 * depth);
      canvas.drawRect(
        led,
        p
          ..shader = LinearGradient(
            colors: [
              const Color(0xff076dc0),
              _aqua.withAlpha(100),
              const Color(0xff0e3761),
              _aqua.withAlpha(100),
              const Color(0xff076dc0),
            ],
          ).createShader(led),
      );
    }
    canvas.drawRect(
      rect,
      p
        ..shader = const RadialGradient(
          center: Alignment(0, .1),
          radius: .63,
          colors: [Color(0x991887d2), Colors.transparent],
        ).createShader(rect),
    );
    for (final x in [w * .13, w * .86]) {
      canvas.drawRect(
        rect,
        p
          ..shader = RadialGradient(
            center: Alignment(2 * x / w - 1, -.85),
            colors: const [Color(0x66249aff), Colors.transparent],
            radius: .68,
          ).createShader(rect),
      );
      for (int i = -2; i <= 2; i++) {
        final start = x + i * 18;
        canvas.drawPath(
          Path()
            ..moveTo(start, 46)
            ..lineTo(start + 10, 46)
            ..lineTo(start + h * (i * .20 + .3), h)
            ..lineTo(start + h * (i * .20 - .3), h)
            ..close(),
          p
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x1555ddff), Colors.transparent],
            ).createShader(rect),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(start, 45, 13, 3),
            const Radius.circular(2),
          ),
          p
            ..shader = null
            ..color = const Color(0xff95ecff),
        );
      }
    }
    p
      ..shader = null
      ..color = const Color(0x2352c7fa)
      ..strokeWidth = 1;
    for (int i = -9; i < 10; i++) {
      canvas.drawLine(
        Offset(w * .5 + i * w * .045, h * .63),
        Offset(w * .5 + i * w * .15, h),
        p,
      );
    }
    for (int i = 0; i < 9; i++) {
      final y = h * (.63 + .005 * i * i);
      canvas.drawLine(Offset(0, y), Offset(w, y), p);
    }
    final floor = Rect.fromLTWH(0, h * .63, w, h * .37);
    canvas.drawRect(
      floor,
      p
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x382eaccf), Color(0xaa031327)],
        ).createShader(floor),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, 46),
      p
        ..shader = null
        ..color = navy,
    );
  }

  @override
  bool shouldRepaint(_Stadium old) => false;
}

const _cut = BeveledRectangleBorder(
  borderRadius: BorderRadius.only(
    topLeft: Radius.circular(12),
    bottomRight: Radius.circular(12),
  ),
);
Widget _athleteBanner(BuildContext ctx, Season s, RowData r) {
  final mine = r['id'] == 'SELF';
  final body = pose(
    blue: mine,
    woman: s.woman,
    lookId: mine ? s.lookId : r['face_seed'] ?? 0,
    time: 1,
    contact: const P(0, 0),
    shot: Shot.clear,
    detail: true,
    outfit: mine
        ? _outfit(s)
        : _plainKit(
            r.str('nation'),
            name: '${r['alias'] ?? r['name'] ?? ''}',
            against: _outfit(s)['Kit'],
          ),
  ).body;
  return Material(
    color: const Color(0xff0a1b30),
    shape: _cut,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => _profile(ctx, s, r),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            height: double.infinity,
            child: ClipRect(
              child: CustomPaint(
                painter: Studio(body, -.18, true, mirrored: r['hand'] == 'L'),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(_flag(r.str("nation"))),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _slot(
                  4,
                  _caption(mine ? 'YOUR PLAYER' : 'NEXT OPPONENT', _muted),
                ),
                _slot(
                  6,
                  Text(
                    r.str('alias'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      fontSize: 19,
                      color: white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: _aqua),
        ],
      ),
    ),
  );
}
