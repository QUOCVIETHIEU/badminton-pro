import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:badminton_pro/model.dart';

void main() {
  Body.loadAthletes(
    File('assets/athletes.bin').readAsBytesSync().buffer.asByteData(),
  );
  const w = 1200, h = 820;
  final bmp = ByteData(54 + w * h * 3);
  void put(int i, int v) => bmp.setUint32(i, v, Endian.little);
  put(0, 0x4d42);
  put(2, bmp.lengthInBytes);
  put(10, 54);
  put(14, 40);
  put(18, w);
  put(22, h);
  put(26, 0x180001);
  final pixels = bmp.buffer.asUint8List();
  for (int i = 54; i < pixels.length; i += 3) {
    pixels[i] = 49;
    pixels[i + 1] = 32;
    pixels[i + 2] = 20;
  }
  for (int row = 0; row < 2; row++) {
    final body = portrait(row == 0);
    for (int col = 0; col < 4; col++) {
      final angle = [.31, 0.0, 1.19, pi][col];
      final scale = col == 0 ? 206.0 : 904.0;
      final light = const P(.5, 1, 1.5).unit;
      final points = body.points.map((p) {
        final v = p.yaw(angle);
        return P(
          150 + col * 300 - v.x * scale,
          615 - row * 410 + (v.z - (col == 0 ? .91 : 1.62) - .06 * v.y) * scale,
          v.y + .06 * v.z,
        );
      }).toList();
      final shades = body.normals
          .map((n) => .55 + .58 * max(0.0, n.yaw(angle).dot(light)) + .08 * n.z)
          .toList();
      final faces = body.faces.toList();
      double depth(Face f) => points[f.$1].z + points[f.$2].z + points[f.$3].z;
      faces.sort((a, b) => depth(a).compareTo(depth(b)));
      for (final (i, j, k) in faces) {
        final a = points[i], b = points[j], c = points[k], u = b - a, v = c - a;
        final area = u.x * v.y - u.y * v.x;
        if (area <= 0) continue;
        for (
          int y = max((1 - row) * 410, min(a.y, min(b.y, c.y)).floor());
          y < min((2 - row) * 410, max(a.y, max(b.y, c.y)));
          y++
        ) {
          for (
            int x = max(col * 300, min(a.x, min(b.x, c.x)).floor());
            x < min((col + 1) * 300, max(a.x, max(b.x, c.x)));
            x++
          ) {
            final s = ((x - a.x) * v.y - (y - a.y) * v.x) / area,
                t = ((y - a.y) * u.x - (x - a.x) * u.y) / area;
            if (s < 0 || t < 0 || s + t > 1) continue;
            for (int l = 0; l < 3; l++) {
              double color(int p) =>
                  ((body.colors[p] >> (8 * l)) & 255) * shades[p];
              pixels[54 +
                  (y * w + x) * 3 +
                  l] = ((1 - s - t) * color(i) + s * color(j) + t * color(k))
                  .round()
                  .clamp(0, 255);
            }
          }
        }
      }
    }
  }
  File('/tmp/rally-model.bmp').writeAsBytesSync(pixels);
}
