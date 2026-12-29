part of 'main.dart';

/// The name of an item set like the plate of a fine watch: the series in
/// polished capitals of its class metal, the model small and widely spaced
/// below it. [end] stands at the right of the model.
class _SeriesName extends StatelessWidget {
  const _SeriesName(this.name, this.tier, {required this.size, this.end});
  final String name;
  final int tier;
  final double size;
  final Widget? end;

  /// Letter spacing also falls before the first letter; taking that half
  /// back keeps both lines on the same left edge.
  static Widget _line(String text, TextStyle style) => _fit(
    Transform.translate(
      offset: Offset(-style.letterSpacing! / 2, 0),
      child: Text(text, maxLines: 1, style: style),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final metal = _classMetal(max(1, tier)), cut = name.indexOf(' ');
    final series = (cut < 0 ? name : name.substring(0, cut)).toUpperCase();
    final style = TextStyle(
      fontSize: size,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: size * .24,
      color: white,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            // The cut of the engraving, then the metal in it.
            Transform.translate(
              offset: const Offset(0, 1.2),
              child: _line(
                series,
                style.copyWith(
                  color: const Color(0xd9000000),
                  shadows: const [Shadow(blurRadius: 5)],
                ),
              ),
            ),
            ShaderMask(
              blendMode: BlendMode.srcIn,
              // Sky above a dark horizon, and the ground's light below it.
              shaderCallback: (r) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  metal[0],
                  metal[2],
                  Color.lerp(metal[1], metal[2], .25)!,
                  metal[4],
                  metal[0],
                ],
                stops: const [.2, .5, .54, .7, .86],
              ).createShader(r),
              child: _line(series, style),
            ),
          ],
        ),
        SizedBox(height: size * .06),
        Row(
          spacing: 6,
          children: [
            Expanded(
              child: _line(
                cut < 0 ? '' : name.substring(cut + 1).toUpperCase(),
                TextStyle(
                  fontSize: size * .46,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                  letterSpacing: size * .105,
                  color: Color.lerp(metal[2], const Color(0xffaab2c0), .55),
                ),
              ),
            ),
            ?end,
          ],
        ),
      ],
    );
  }
}
