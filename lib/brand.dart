part of 'main.dart';

/// The QH mark: six blades spin into a ring round an H, and the lime one
/// strikes outward as the tail of the Q. Points are (right, up), about one
/// unit either way. Every facet is convex, so the same shapes fill a flat
/// logo and tile an inlay on 3D gear. The earlier R mark is kept in
/// design/archive.
const _markFacets = <({int color, List<(double, double)> shape})>[
  (
    color: 0xb4c5d4,
    shape: [(0.255, -0.936), (-0.448, -0.792), (-0.428, -0.383)],
  ),
  (
    color: 0x8ea3b6,
    shape: [(0.255, -0.936), (-0.428, -0.383), (0.033, -0.615)],
  ),
  (
    color: 0xd9e4ec,
    shape: [(-0.696, -0.681), (-0.923, -0.001), (-0.559, 0.186)],
  ),
  (
    color: 0xa2b4c4,
    shape: [(-0.696, -0.681), (-0.559, 0.186), (-0.529, -0.328)],
  ),
  (color: 0xf4fbfe, shape: [(-0.951, 0.27), (-0.475, 0.807), (-0.132, 0.585)]),
  (color: 0xb1c1cd, shape: [(-0.951, 0.27), (-0.132, 0.585), (-0.562, 0.302)]),
  (color: 0xeaf3f8, shape: [(-0.255, 0.966), (0.448, 0.823), (0.428, 0.414)]),
  (color: 0xabbdca, shape: [(-0.255, 0.966), (0.428, 0.414), (-0.033, 0.645)]),
  (color: 0xc5d4e0, shape: [(0.696, 0.712), (0.923, 0.031), (0.559, -0.156)]),
  (color: 0x97acbd, shape: [(0.696, 0.712), (0.559, -0.156), (0.529, 0.359)]),
  (
    color: 0xd4ff49,
    shape: [(0.951, -0.239), (0.85, -0.998), (0.477, -0.767), (0.562, -0.271)],
  ),
  (color: 0xa3d41f, shape: [(0.562, -0.271), (0.477, -0.767), (0.132, -0.554)]),
  (
    color: 0xf5fcff,
    shape: [
      (-0.338, 0.385),
      (-0.138, 0.385),
      (-0.138, -0.354),
      (-0.338, -0.354),
    ],
  ),
  (
    color: 0xf5fcff,
    shape: [(0.138, 0.385), (0.338, 0.385), (0.338, -0.354), (0.138, -0.354)],
  ),
  (
    color: 0xd6e3ee,
    shape: [(-0.138, 0.108), (0.138, 0.108), (0.138, -0.077), (-0.138, -0.077)],
  ),
];

/// The facets that make the H; the others are the blades of the Q.
const _markLetter = 3;

/// The part of the mark at a point of its own space: true on the H, false
/// on a blade, null outside.
bool? _markAt(double x, double y) {
  for (final (n, facet) in _markFacets.indexed) {
    final shape = facet.shape;
    var left = false, right = false;
    for (var i = 0; i < shape.length; i++) {
      final (ax, ay) = shape[i];
      final (bx, by) = shape[(i + 1) % shape.length];
      final turn = (bx - ax) * (y - ay) - (by - ay) * (x - ax);
      turn > 0 ? left = true : right = true;
    }
    if (left != right) return n >= _markFacets.length - _markLetter;
  }
  return null;
}

/// The mark in the app's colours.
class _BrandMark extends StatelessWidget {
  const _BrandMark(this.size);
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: const CustomPaint(painter: _BrandPainter()),
  );
}

class _BrandPainter extends CustomPainter {
  const _BrandPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final unit = size.shortestSide / 2 * .96;
    for (final (:color, :shape) in _markFacets) {
      final paint = Paint()..color = Color(0xff000000 | color);
      final path = Path()
        ..addPolygon([for (final (x, y) in shape) Offset(x, -y) * unit], true);
      canvas.drawPath(path, paint);
      // A hairline of its own colour closes the seams between facets.
      canvas.drawPath(
        path,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * .012,
      );
    }
  }

  @override
  bool shouldRepaint(_BrandPainter old) => false;
}

/// The full logo: the mark beside the name, BADMINTON in white, CAREER in lime.
class _BrandLogo extends StatelessWidget {
  const _BrandLogo(this.size);

  /// Height of the letters.
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _BrandMark(size * 1.35),
      SizedBox(width: size * .32),
      Text.rich(
        const TextSpan(
          children: [
            TextSpan(text: 'BADMINTON '),
            TextSpan(
              text: 'CAREER',
              style: TextStyle(color: lime),
            ),
          ],
        ),
        style: TextStyle(
          color: white,
          fontSize: size,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w900,
          height: 1.12,
          letterSpacing: -.02 * size,
        ),
      ),
    ],
  );
}
