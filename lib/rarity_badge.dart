part of 'main.dart';

/// The rank of a badge's word and its light, middle and deep colour.
(int, Color, Color, Color) _rarityLook(Object? rarity) => switch (rarity) {
  'Rare' => (
    1,
    const Color(0xffb8f3ff),
    const Color(0xff1f9be8),
    const Color(0xff07356f),
  ),
  'Epic' => (
    2,
    const Color(0xffecd0ff),
    const Color(0xff9a45f5),
    const Color(0xff35106f),
  ),
  'Elite' => (
    3,
    const Color(0xffffe3a6),
    const Color(0xfff57a14),
    const Color(0xff6e2203),
  ),
  'Legendary' => (
    4,
    const Color(0xfffff0b8),
    const Color(0xffe3a21a),
    const Color(0xff6b3d02),
  ),
  'Mythic' => (
    5,
    const Color(0xffffd2b8),
    const Color(0xfff0263f),
    const Color(0xff62041f),
  ),
  'Immortal' => (
    6,
    const Color(0xffffe9b4),
    const Color(0xff2a241b),
    const Color(0xff000000),
  ),
  _ => _useLook(rarity),
};

/// The same for what an accessory is for, which has no rank: two blades each.
/// Anything else is plain.
(int, Color, Color, Color) _useLook(Object? word) {
  for (final use in _GearUse.values) {
    if (use.label == word) {
      final (light, middle, deep) = use.colors;
      return (3, light, middle, deep);
    }
  }
  return const (0, Color(0xffe3ebf5), Color(0xff6b7f9a), Color(0xff263448));
}

/// The rarity of an item as a slanted plate of lacquered metal. It grows out
/// of the edge it stands on and ends in blades, more of them the rarer the
/// item is; the highest ranks also glow, and the last
/// one is black with the light behind it.
class _RarityBadge extends StatelessWidget {
  const _RarityBadge(this.rarity, {this.size = 11, this.inset = 14});
  final String rarity;
  final double size;

  /// Room left of the word, so the plate can start at the edge of a card
  /// while the word lines up with the text below it.
  final double inset;

  @override
  Widget build(BuildContext context) {
    final (rank, light, _, _) = _rarityLook(rarity);
    final style = TextStyle(
      fontSize: size,
      height: 1.25,
      fontWeight: FontWeight.w900,
      fontStyle: FontStyle.italic,
      letterSpacing: size * .06,
      color: white,
    );
    final word = _tr(rarity).toUpperCase();
    return CustomPaint(
      painter: _BadgePainter(rarity),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          inset,
          size * .5,
          size * (1.25 + .55 * _BadgePainter.blades(rank)),
          size * .54,
        ),
        child: Stack(
          children: [
            // A dark cut below the letters, then the letters in metal.
            Transform.translate(
              offset: const Offset(.6, 1.1),
              child: Text(
                word,
                maxLines: 1,
                style: style.copyWith(color: const Color(0xb3000000)),
              ),
            ),
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (r) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [white, white, light],
                stops: const [0, .5, .52],
              ).createShader(r),
              child: Text(word, maxLines: 1, style: style),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgePainter extends CustomPainter {
  const _BadgePainter(this.rarity);
  final String rarity;

  static int blades(int rank) => const [0, 1, 1, 2, 2, 3, 3][rank];

  @override
  void paint(Canvas canvas, Size size) {
    final (rank, light, middle, deep) = _rarityLook(rarity);
    final h = size.height, lean = h * .42;
    final count = blades(rank), step = h * .24;
    final end = size.width - count * step;
    Path slab(double from, double to, {bool square = false}) =>
        Path()..addPolygon([
          Offset(square ? from : from + lean, 0),
          Offset(to, 0),
          Offset(to - lean, h),
          Offset(from, h),
        ], true);
    final plate = slab(0, end, square: true);
    canvas.drawPath(
      plate.shift(const Offset(0, 2)),
      Paint()
        ..color = const Color(0x99000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    if (rank >= 4) {
      canvas.drawPath(
        plate,
        Paint()
          ..color = rank == 6
              ? light.withAlpha(150)
              : middle.withAlpha(rank == 5 ? 190 : 140)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, rank >= 5 ? 8 : 6),
      );
    }
    canvas
      ..drawPath(
        plate,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(end, h),
            [deep, middle, Color.lerp(middle, light, .35)!],
            const [0, .72, 1],
          ),
      )
      ..save()
      ..clipPath(plate)
      // Lacquer: the upper half catches the light, one streak crosses it.
      ..drawRect(
        Rect.fromLTWH(0, 0, end, h * .5),
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h * .5), const [
            Color(0x52ffffff),
            Color(0x12ffffff),
          ]),
      )
      ..drawPath(
        slab(end - h * 1.25, end - h * .7),
        Paint()..color = const Color(0x2effffff),
      )
      ..restore();
    // Bright upper edge and end, dark foot.
    canvas
      ..drawPath(
        Path()..addPolygon([
          const Offset(0, .5),
          Offset(end - .4, .5),
          Offset(end - lean, h),
        ], false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = ui.Gradient.linear(Offset.zero, Offset(end, 0), [
            light.withAlpha(rank == 6 ? 190 : 60),
            light,
          ]),
      )
      ..drawLine(
        Offset(0, h - .4),
        Offset(end - lean, h - .4),
        Paint()
          ..strokeWidth = .8
          ..color = rank == 6 ? light : deep,
      );
    for (var k = 0; k < count; k++) {
      final from = end - lean + step * (k + .38);
      final blade = slab(from, from + lean + step * (.52 - .1 * k));
      final fade = 1 - .24 * k;
      canvas.drawPath(
        blade,
        Paint()
          ..shader = ui.Gradient.linear(Offset(0, 0), Offset(0, h), [
            light.withValues(alpha: fade),
            (rank == 6 ? _gold : middle).withValues(alpha: fade),
          ]),
      );
    }
  }

  @override
  bool shouldRepaint(_BadgePainter old) => old.rarity != rarity;
}
