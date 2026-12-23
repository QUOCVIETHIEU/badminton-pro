part of 'main.dart';

// Scratch space is reused sequentially. Vertices.raw copies its inputs
// before the next player is projected.
final _courtBuffers = _MeshBuffers();
final _studioBuffers = _MeshBuffers();

class _MeshBuffers {
  static const slots = 8192;
  final counts = Uint32List(slots);
  var bins = Int32List(0);
  var order = Uint16List(0);
  var xy = Float32List(0);
  var shades = Int32List(0);
  var distances = Float32List(0);
  void reserve(int n, int f) {
    if (distances.length < n) {
      xy = Float32List(n * 2);
      shades = Int32List(n);
      distances = Float32List(n);
    }
    if (bins.length < f) {
      bins = Int32List(f);
      order = Uint16List(3 * f);
    }
    counts.fillRange(0, slots, 0);
  }
}

void drawBody(
  Canvas canvas,
  Body body,
  Offset Function(P) project,
  P eye, {
  bool bright = false,
  bool mirrored = false,
}) {
  final n = body.points.length;
  final buffers = body.detail ? _studioBuffers : _courtBuffers;
  buffers.reserve(n, body.faces.length);
  final positions = Float32List.sublistView(buffers.xy, 0, 2 * n);
  final colors = Int32List.sublistView(buffers.shades, 0, n);
  final depth = buffers.distances;
  final light = (eye + P(mirrored ? .63 : -.63, 0, 1.08)).unit;
  for (int i = 0; i < n; i++) {
    final p = body.points[i], normal = body.normals[i];
    final xy = project(p);
    positions[2 * i] = xy.dx;
    positions[2 * i + 1] = xy.dy;
    depth[i] = p.dot(eye);
    final diffuse = max(0.0, normal.dot(light));
    final grazing = 1 - normal.dot(eye).abs().clamp(0.0, 1.0);
    final edge = grazing * grazing * max(0.0, normal.z + .2) * 38;
    final shade = bright
        ? .84 + .21 * diffuse
        : .49 + .61 * diffuse + .085 * normal.z;
    final rgb = body.colors[i];
    final r = (((rgb >> 16) & 255) * shade + edge * .68).round().clamp(0, 255);
    final g = (((rgb >> 8) & 255) * shade + edge * .83).round().clamp(0, 255);
    final b = ((rgb & 255) * shade + edge + 3).round().clamp(0, 255);
    colors[i] = 0xff000000 | (r << 16) | (g << 8) | b;
  }
  // Stable back-to-front counting sort with half-millimetre depth bins.
  final counts = buffers.counts, bins = buffers.bins;
  int first = counts.length, last = -1;
  for (int i = 0; i < body.faces.length; i++) {
    final (a, b, c) = body.faces[i];
    final x = positions[2 * a], y = positions[2 * a + 1];
    // Reflection reverses projected triangle winding, including the strings.
    final area =
        (positions[2 * b] - x) * (positions[2 * c + 1] - y) -
        (positions[2 * b + 1] - y) * (positions[2 * c] - x);
    if (mirrored ? area <= 0 : area >= 0) {
      bins[i] = -1;
      continue;
    }
    final bin = (3200 + (depth[a] + depth[b] + depth[c]) * (2000 / 3))
        .round()
        .clamp(0, counts.length - 1);
    bins[i] = bin;
    counts[bin] += 3;
    first = min(first, bin);
    last = max(last, bin);
  }
  int size = 0;
  for (int i = first; i <= last; i++) {
    final length = counts[i];
    counts[i] = size;
    size += length;
  }
  final indices = Uint16List.sublistView(buffers.order, 0, size);
  for (int i = 0; i < body.faces.length; i++) {
    final bin = bins[i];
    if (bin < 0) continue;
    final base = counts[bin];
    final (a, b, c) = body.faces[i];
    indices[base] = a;
    indices[base + 1] = b;
    indices[base + 2] = c;
    counts[bin] = base + 3;
  }
  final mesh = ui.Vertices.raw(
    ui.VertexMode.triangles,
    positions,
    colors: colors,
    indices: indices,
  );
  canvas.drawVertices(mesh, BlendMode.src, Paint()..color = white);
  mesh.dispose();
}

class Studio extends CustomPainter {
  final Body body;
  final double angle;
  final bool close;
  final bool mirrored;
  final bool stage;
  Studio(
    this.body,
    this.angle,
    this.close, {
    this.mirrored = false,
    this.stage = false,
  });
  @override
  void paint(Canvas c, Size size) {
    final center = size.center(Offset.zero);
    final scale = min(
      size.width / (close ? .74 : 1.25),
      size.height / (close ? .64 : 2.13),
    );
    if (!stage) {
      c.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xff355271), navy],
            radius: .7,
          ).createShader(Offset.zero & size),
      );
    }
    // Backlit podium behind the player, kept out of the on-court renderer.
    final w = size.width, h = size.height;
    c.save();
    c.clipRect(Offset.zero & size);
    final foil = Paint();
    if (!stage) {
      for (final (i, color) in [
        const Color(0xff0b4274),
        const Color(0xff1668ac),
        _aqua,
        lime,
      ].indexed) {
        final start = w * [.40, .67, .80, .87][i];
        final width = w * [.26, .12, .025, .014][i];
        c.drawPath(
          Path()
            ..moveTo(start, 0)
            ..relativeLineTo(width, 0)
            ..relativeLineTo(-h * .53, h)
            ..relativeLineTo(-width, 0)
            ..close(),
          foil..color = color.withAlpha(close ? 75 : 145),
        );
      }
    }
    if (!close) {
      final base = center + Offset(0, .94 * scale);
      c.drawOval(
        Rect.fromCenter(center: base, width: scale * 1.55, height: scale * .22),
        foil..color = const Color(0xff091b34),
      );
      c.drawOval(
        Rect.fromCenter(center: base, width: scale * 1.48, height: scale * .19),
        foil
          ..color = _aqua.withAlpha(145)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      c.drawOval(
        Rect.fromCenter(center: base, width: scale * .81, height: scale * .09),
        foil
          ..color = Colors.black54
          ..style = PaintingStyle.fill
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    c.restore();
    final turn = mirrored ? -angle : angle;
    final eye = const P(0, 1, .06).yaw(-turn).unit;
    drawBody(
      c,
      body,
      (p) {
        final v = p.yaw(turn);
        return center +
            Offset(
                  mirrored ? v.x : -v.x,
                  (close ? 1.565 : .94) - v.z + v.y * .06,
                ) *
                scale;
      },
      eye,
      mirrored: mirrored,
    );
  }

  @override
  bool shouldRepaint(Studio old) =>
      old.stage != stage ||
      old.mirrored != mirrored ||
      old.angle != angle ||
      old.body != body ||
      old.close != close;
}
