import 'dart:math';
import 'model.dart';

const serveDuration = .21;
const servePoint = P(-.135, .535, 1.115);
const gripToCenter = .415;
const athleteScale = .95;
const shuttleScale = 1.29;
const heldScale = shuttleScale / athleteScale;
const featherHeight = .084;

// Pinch the feather rim until the final forward stroke. The cork
// points back toward the strings, then drops freely before contact.
const serveRelease = .07;
final serveTail = const P(0, .48, .88).unit;
P serviceCork(double time) {
  final elapsed = (time + serveRelease).clamp(0.0, serveRelease);
  return servePoint +
      Body.up * (4.905 * (serveRelease * serveRelease - elapsed * elapsed));
}

final holdingHand =
    serviceCork(-serveDuration) +
    serveTail * (featherHeight * heldScale) +
    const P(-.084, 0, .017);

extension Equipment on Body {
  void heldShuttle(P cork) => shuttlecock(cork, serveTail, size: heldScale);

  /// A rounded cork, dark binding, exposed stems and overlapping vanes.
  /// The tail points away from the direction of travel.
  void shuttlecock(P cork, P tail, {double spin = 0, double size = 1}) {
    final n = tail.unit;
    final right = n.cross(n.z.abs() < .94 ? Body.up : const P(1, 0)).unit;
    final forward = n.cross(right);
    final end = cork + n * (featherHeight * size);
    bone(
      cork,
      end,
      [
        (-.157, .001 * size, .001 * size),
        (-.12, .009 * size, .009 * size),
        (-.04, .0135 * size, .0135 * size),
        (.1, .014 * size, .014 * size),
        (.125, .014 * size, .014 * size),
        (.195, .014 * size, .014 * size),
        (.215, .014 * size, .014 * size),
        (.216, .001 * size, .001 * size),
      ],
      Body.snow,
      segments: 12,
      paint: (j, t) => j == 4 || j == 5 ? 0x163130 : 0xfff9e6,
    );
    P at(double a, double z, double r) =>
        cork + (n * z + right * (cos(a) * r) + forward * (sin(a) * r)) * size;
    for (int i = 0; i < 16; i++) {
      final a = spin + i * pi / 8;
      strip(
        at(a, .016, .011),
        at(a + .06, .047, .021),
        .00125 * size,
        0xeee9d8,
      );
    }
    bone(
      cork,
      end,
      [(.35, .017 * size, .017 * size), (.388, .018 * size, .018 * size)],
      0xe2decd,
      segments: 16,
    );
    final offset = faces.length;
    surface(detail ? 128 : 64, 4, (j, t) {
      final ridge = cos(16 * t);
      final z = [.038, .047, .077, .082 + .0016 * ridge][j];
      final radius = [.019, .022, .032, .033][j] + .0008 * ridge;
      return at(spin + t + .14 * j / 3, z, radius);
    }, (j, t) => cos(16 * t) < -.8 ? 0xbacbd2 : 0xfffef5);
    // The shuttle is hollow and the feather interiors are visible during flips.
    final count = faces.length;
    for (int i = offset; i < count; i++) {
      final (a, b, c) = faces[i];
      faces.add((a, c, b));
    }
  }

  void racket(P grip, P center, P faceNormal) {
    final axis = (center - grip).unit;
    final cross = axis.cross(faceNormal);
    final lateral = cross.length > .01 ? cross.unit : axis.cross(Body.up).unit;
    final frame = outfit?['Racket'];
    const length = .128;
    final width = switch (frame?.shape) {
      'Aero' => .095,
      'Box' => .106,
      _ => .101,
    };
    final curve = switch (frame?.shape) {
      'Box' => .26,
      'Isometric' => .19,
      'Oval' => .02,
      _ => .10,
    };
    final throat = center - axis * length;
    bone(
      grip,
      grip + axis,
      const [
        (-.056, .018, .018),
        (-.046, .018, .018),
        (-.04, .015, .015),
        (.073, .014, .014),
        (.081, .015, .015),
        (.103, .008, .008),
      ],
      Body.shorts,
      paint: (j, t) => j == 0 || j == 4 ? 0xe9edf3 : 0x141c25,
    );
    strip(grip + axis * .103, throat, detail ? .005 : .007, 0xd6e2ea);
    strip(throat - axis * .044, throat, .008, 0x293548);
    P rim(double a) {
      final x = cos(a), y = sin(a);
      return center +
          axis * (length * x * (1 + curve - curve * x * x)) +
          lateral * (width * y * (1 + .065 * x));
    }

    // The string bed follows the head in 3D, including foreshortening.
    final strings = detail ? 11 : 5;
    final wire = detail ? .00058 : .003;
    for (int i = 1 - strings; i < strings; i++) {
      final a = acos(i / strings);
      strip(rim(a), rim(-a), wire, 0x96b5bc);
      strip(rim(pi / 2 - a), rim(pi / 2 + a), wire, 0x96b5bc);
    }
    const count = 32;
    for (int i = 0; i < count; i++) {
      final a = rim(2 * pi * i / count), b = rim(2 * pi * (i + 1) / count);
      final inset = (b - a) * .075;
      final patch = i % 16;
      strip(
        a - inset,
        b + inset,
        detail ? .005 : .009,
        patch < (frame?.detail ?? 3)
            ? frame?.trim ?? 0xe9f0f6
            : patch >= 6 && patch < 11
            ? frame?.base ?? accent
            : 0x17222f,
      );
    }
  }
}
