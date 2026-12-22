import 'dart:math';
import 'dart:io';
import 'dart:typed_data';
import 'package:badminton_pro/model.dart';
import 'package:badminton_pro/motion.dart';
import 'package:badminton_pro/equipment.dart';
import 'package:badminton_pro/camera.dart';
import 'package:badminton_pro/flight.dart';

void main(List<String> args) {
  Body.loadAthletes(
    File('assets/athletes.bin').readAsBytesSync().buffer.asByteData(),
  );
  // Strike on an exact sample. Use court metres for the flight and
  // convert back to the athlete's local frame for each camera.
  const smashPoint = P(.31, .36, 2.91);
  const incoming = P(0, -3, -5);
  const originAtStrike = P(0, -4.5);
  final launch = originAtStrike + smashPoint * athleteScale;
  const landing = P(.3, 4.65);
  final smashFlight = Flight(
    launch,
    landing,
    (.245 + (landing - launch.flat).length * .024) * .925,
    .202,
    1.63,
  );
  final flip = smashFlight.turnoverDuration(incoming * athleteScale);
  final full = args.contains('full');
  final service = args.contains('serve') || full;
  final power = !service && args.contains('power');
  final reverse = !service && args.contains('backhand');
  final video = args.contains('video');
  final celebrate = video && !service && args.contains('celebrate');
  const w = 1200, h = 800;
  final pixels = Uint8List(w * h * 3);
  final depth = Float64List(w * h);
  for (int frame = 0; frame < (video ? 120 : 1); frame++) {
    depth.fillRange(0, depth.length, -100);
    for (int i = 0; i < w * h; i++) {
      final bg = (i ~/ w) % 400 > 364 ? 32 : 15;
      pixels[3 * i] = bg;
      pixels[3 * i + 1] = bg + 15;
      pixels[3 * i + 2] = bg + 29;
    }
    final wide = CourtCamera(w.toDouble(), h.toDouble());
    if (full) {
      // Ground plane sampled by inverting the same camera as the match.
      for (int y = 0; y < h; y++) {
        final n = (y - h * wide.centre) / wide.focal;
        final meters =
            -n * CourtCamera.distance / (wide.vertical + n * wide.depth);
        final f = wide.scale(P(0, meters));
        for (int x = 0; x < w; x++) {
          final dx = (x - w * .5).abs() / f, dy = meters.abs();
          int rgb = 0x133e77;
          if (dx < 3.5 && meters > -7.24 && meters < CourtCamera.matEnd) {
            rgb = 0x09947d;
          }
          if (dx < 3.07 &&
              dy < 6.72 &&
              ((dx - 3.05).abs() < .021 ||
                  (dx - 2.59).abs() < .021 ||
                  (dx < .021 && dy > 1.98) ||
                  (dy - 1.98).abs() < .023 ||
                  (dy - 5.94).abs() < .023 ||
                  (dy - 6.7).abs() < .023)) {
            rgb = 0xf4fffc;
          }
          final top = wide.project(const P(0, 0, 1.55)).y;
          if ((x - w * .5).abs() < 3.05 * wide.scale(const P(0, 0, 1.55)) &&
              y >= top &&
              y < wide.project(const P(0, 0, .79)).y) {
            if (y < top + 3) {
              rgb = 0xffffff;
            } else if (x % 4 == 0 || y % 4 == 0) {
              rgb = 0x075658;
            }
          }
          for (int l = 0; l < 3; l++) {
            pixels[(y * w + x) * 3 + l] = (rgb >> (16 - 8 * l)) & 255;
          }
        }
      }
    }
    for (int row = 0; row < 2; row++) {
      final high = row == 0;
      final columns = full
          ? 1
          : video
          ? 3
          : 4;
      final width = w ~/ columns;
      for (int col = 0; col < columns; col++) {
        final time = service
            ? (video
                  ? max(-serveDuration, frame / 120 - .42)
                  : [-serveDuration, -.093, 0.0, .17][col])
            : video
            ? (frame - 50) / 120
            : [-.19, 0.0, .145, .38][col];
        final angle = service
            ? (high ? pi : 0.0)
            : video
            ? [.42, 1.22, pi + .14][col]
            : 1.13;
        final backhand = reverse || (power && !high);
        final shot = reverse
            ? (high ? Shot.clear : Shot.drop)
            : high
            ? Shot.smash
            : backhand
            ? Shot.clear
            : Shot.drop;
        final point = switch (shot) {
          Shot.smash => smashPoint,
          Shot.clear => const P(-.54, .36, 2.34),
          _ => P(backhand ? -.39 : .31, 1.15, .92),
        };
        final motion = pose(
          backhand: backhand,
          blue: high,
          serve: service && (!full || high),
          time: celebrate || (full && !high) ? 1 : time,
          pointTime: frame / 120,
          celebration: celebrate ? (high ? 1 : .72) : 0,
          contact: service ? servePoint : point,
          shot: shot,
          detail: !args.contains('court'),
        );
        final body = motion.body;
        if (service && time >= 0) {
          final cork =
              servePoint + P(0, 4 * time, 3.7 * time - 4.9 * time * time);
          final velocity = P(0, 4, 3.7 - 9.8 * time);
          body.shuttlecock(cork, velocity.unit * -1);
        }
        if (!service && video && !celebrate) {
          if (shot == Shot.smash && time >= 0) {
            final cork =
                (smashFlight.at(time) - originAtStrike) * (1 / athleteScale);
            final heading = smashFlight.launchHeading(
              time,
              incoming.unit,
              flip,
            );
            body.shuttlecock(cork, heading * -1);
          } else {
            final v = time < 0
                ? (high ? incoming : const P(0, -3, -2))
                : (shot == Shot.clear
                      ? const P(0, 8, 3)
                      : const P(0, 3.8, 3.9));
            final shuttle = point + v * time - Body.up * (4.9 * time * time);
            body.shuttlecock(shuttle, v.unit * -1);
          }
        }
        final camera = CourtCamera(1600, 1200);
        final origin = P(.88, high ? -2.48 : 2.48);
        final foot = camera.project(origin);
        final scale = power
            ? 114.0
            : high
            ? 128.0
            : 146.0;
        final points = body.points.map((p) {
          final v = p.yaw(angle);
          if (full) {
            final pt = wide.project(
              P(high ? .88 : -.88, high ? -2.48 : 3.36) + P(-v.x, -v.y, v.z),
            );
            return P(pt.x, pt.y, wide.depth * v.y + wide.vertical * v.z);
          }
          if (service) {
            final point = camera.project(origin + P(-v.x, -v.y, v.z)) - foot;
            return P(
              (col + .5) * width + point.x + (high ? -32 : 32),
              row * 400 + 310 + point.y,
              camera.depth * v.y + camera.vertical * v.z,
            );
          }
          return P(
            (col + .5) * width -
                (high || power || reverse ? 0 : 58) -
                v.x * scale,
            row * 400 + 365 - (v.z - .1 * v.y) * scale,
            v.y + .1 * v.z,
          );
        }).toList();
        final light = const P(.5, 1, 1.5).unit;
        final shades = body.normals
            .map(
              (n) => .55 + .58 * max(0.0, n.yaw(angle).dot(light)) + .08 * n.z,
            )
            .toList();
        for (final (i, j, k) in body.faces) {
          final a = points[i],
              b = points[j],
              c = points[k],
              u = b - a,
              v = c - a;
          final area = u.x * v.y - u.y * v.x;
          if (area >= 0) continue;
          for (
            int y = max(full ? 0 : row * 400, min(a.y, min(b.y, c.y)).floor());
            y < min(full ? h : (row + 1) * 400, max(a.y, max(b.y, c.y)));
            y++
          ) {
            for (
              int x = max(col * width, min(a.x, min(b.x, c.x)).floor());
              x < min((col + 1) * width, max(a.x, max(b.x, c.x)));
              x++
            ) {
              final s = ((x - a.x) * v.y - (y - a.y) * v.x) / area,
                  t = ((y - a.y) * u.x - (x - a.x) * u.y) / area;
              if (s < 0 || t < 0 || s + t > 1) continue;
              final z = a.z + u.z * s + v.z * t;
              if (depth[y * w + x] > z) continue;
              depth[y * w + x] = z;
              for (int l = 0; l < 3; l++) {
                double color(int p) =>
                    ((body.colors[p] >> (16 - 8 * l)) & 255) * shades[p];
                pixels[3 * (y * w + x) +
                    l] = ((1 - s - t) * color(i) + s * color(j) + t * color(k))
                    .round()
                    .clamp(0, 255);
              }
            }
          }
        }
      }
    }
    stdout.add(Uint8List.fromList(pixels));
  }
}
