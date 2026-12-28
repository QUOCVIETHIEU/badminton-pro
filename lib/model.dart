import 'dart:typed_data';
import 'dart:math';

class P {
  final double x, y, z;
  const P(this.x, this.y, [this.z = 0]);
  P operator +(P b) => P(x + b.x, y + b.y, z + b.z);
  P operator -(P b) => P(x - b.x, y - b.y, z - b.z);
  P operator *(double s) => P(x * s, y * s, z * s);
  double get length => sqrt(x * x + y * y + z * z);
  P get flat => P(x, y);
  P mix(P b, double t) => this + (b - this) * t;
}

extension Spatial on P {
  P cross(P b) => P(y * b.z - z * b.y, z * b.x - x * b.z, x * b.y - y * b.x);
  P get unit => this * (1 / max(1e-9, length));
  double dot(P b) => x * b.x + y * b.y + z * b.z;
  P yaw(double angle) =>
      P(x * cos(angle) - y * sin(angle), x * sin(angle) + y * cos(angle), z);
}

typedef Ring = (double, double, double);
typedef Face = (int, int, int);

typedef Finish = ({int base, int trim, String shape, int detail});
typedef Outfit = Map<String, Finish>;

class Body {
  final Outfit? outfit;
  final int lookId;
  final bool blue, detail, woman, alternate;
  final List<P> points = [], normals = [];
  final List<int> colors = [];
  final List<Face> faces = [];
  Body(
    this.blue, {
    this.detail = false,
    this.woman = false,
    this.alternate = false,
    this.outfit,
    this.lookId = 0,
  });
  int get skin => blue ? 0xb97d62 : 0xcb9271;
  int get kit => outfit?['Kit']?.base ?? (blue ? 0x185393 : 0xffd459);
  int get accent => outfit?['Kit']?.trim ?? (blue ? 0x97dfed : 0xfff1be);
  int get hair => blue ? 0x201a21 : 0x382427;
  static const shorts = 0x18202b, snow = 0xf1f6ff;
  static const up = P(0, 0, 1);
  // The seam wraps around each cross section. Vertex normals are shared
  // between adjacent rings so a tapered bone shades as a continuous surface.
  void surface(
    int count,
    int rows,
    P Function(int, double) sample,
    int Function(int, double) pigment,
  ) {
    final offset = points.length;
    for (int j = 0; j < rows; j++) {
      for (int i = 0; i < count; i++) {
        final theta = i * 2 * pi / count;
        points.add(sample(j, theta));
        colors.add(pigment(j, theta));
      }
    }
    for (int j = 0; j < rows; j++) {
      for (int i = 0; i < count; i++) {
        final a = offset + count * j + i,
            b = offset + count * j + (i + 1) % count;
        final tangent =
            points[b] - points[offset + count * j + (i + count - 1) % count];
        final along =
            points[j == rows - 1 ? a : a + count] -
            points[j == 0 ? a : a - count];
        normals.add(tangent.cross(along).unit);
        if (j + 1 < rows) {
          faces.add((a, b, a + count));
          faces.add((b, b + count, a + count));
        }
      }
    }
  }

  void bone(
    P a,
    P b,
    List<Ring> rings,
    int color, {
    int? segments,
    int Function(int, double)? paint,
  }) {
    final axis = (b - a).unit;
    final x = (axis.x.abs() < .95 ? const P(1, 0) : const P(0, 1));
    final y = axis.cross(x).unit, u = y.cross(axis);
    surface(segments ?? (detail ? 18 : 12), rings.length, (j, t) {
      final (f, w, h) = rings[j];
      return a.mix(b, f) + u * (w * cos(t)) + y * (h * sin(t));
    }, paint ?? (j, t) => color);
  }

  void oval(
    P center,
    double w,
    double depth,
    double h,
    int color, {
    int? segments,
  }) {
    final n = segments ?? (detail ? 14 : 6);
    surface(n, n ~/ 2 + 1, (j, t) {
      final a = (j / (n ~/ 2) - .5) * 3.12;
      return center +
          P(w * cos(t) * cos(a), depth * sin(t) * cos(a), h * sin(a));
    }, (j, t) => color);
  }

  void strip(P a, P b, double radius, int color) {
    bone(
      a,
      b,
      [(0, radius, radius), (1, radius, radius)],
      color,
      segments: detail ? 8 : 5,
    );
  }

  static final _limbs = <(List<(P, P, double)>, List<Face>)>[];
  void limb(P a, P b, P c, bool arm, int side) {
    final (vertices, triangles) =
        _limbs[(blue ? 0 : 4) + (detail ? 0 : 2) + (arm ? 0 : 1)];
    final upper = b - a, lower = c - b;
    final axis = upper.cross(lower);
    final x = axis.length > .0001 ? axis.unit : const P(1, 0);
    final y = upper.unit.cross(x), z = lower.unit.cross(x);
    final start = points.length;
    for (final (u, l, w) in vertices) {
      final size = arm ? 1.0 : .62 + .38 * ((u.z - .53) / .17).clamp(0.0, 1.0);
      final p = a + upper * u.z + (y * u.y - x * (u.x * side)) * size;
      final q = b + lower * l.z - x * (l.x * side) + z * l.y;
      points.add(p.mix(q, w));
      colors.add(skin);
      normals.add(const P(0, 0));
    }
    for (final (i, j, k) in triangles) {
      final i0 = start + i,
          i1 = start + (side < 0 ? j : k),
          i2 = start + (side < 0 ? k : j);
      final n = (points[i1] - points[i0]).cross(points[i2] - points[i0]);
      normals[i0] = normals[i0] + n;
      normals[i1] = normals[i1] + n;
      normals[i2] = normals[i2] + n;
      faces.add((i0, i1, i2));
    }
    for (int i = start; i < points.length; i++) {
      normals[i] = normals[i].unit;
    }
  }

  void leg(
    P hip,
    P knee,
    P foot,
    int side,
    int d, {
    double heading = 0,
    double pitch = 0,
  }) {
    limb(hip, knee, foot, false, side);
    bone(
      hip,
      knee,
      const [
        (-.067, .059, .078),
        (0, .084, .094),
        (.26, .094, .103),
        (.4, .095, .106),
        (.46, .095, .106),
        (.49, .096, .105),
        (.503, .097, .104),
        (.52, .097, .104),
        (.52, .07, .073),
      ],
      shorts,
      paint: (j, t) => j == 6
          ? kit
          : cos(t) * side * d > .93
          ? 0x334266
          : shorts,
    );

    bone(
      knee,
      foot,
      const [
        (.64, .042, .047),
        (.67, .042, .046),
        (.692, .041, .045),
        (.72, .04, .044),
        (.94, .036, .04),
        (1, .038, .041),
      ],
      snow,
      paint: (j, t) => j == 1 ? kit : snow,
    );
    shoeMesh(foot, side, d, heading, pitch);
  }

  void shoeMesh(P foot, int side, int d, double heading, double pitch) {
    final flat = P(side * d * .29, d.toDouble()).unit.yaw(heading);
    final forward = flat * cos(pitch) - up * sin(pitch);
    final normal = up * cos(pitch) + flat * sin(pitch);
    final heel = foot - forward * .076;
    final toe = foot + forward * .199;
    final shoe = outfit?['Shoes'];
    for (final sole in [true, false]) {
      final z = normal * (sole ? -.042 : -.004);
      bone(
        heel + z,
        toe + z,
        sole
            ? const [
                (0, .03, .008),
                (.08, .054, .022),
                (.5, .055, .019),
                (.8, .063, .021),
                (1, .026, .016),
              ]
            : const [
                (0, .026, .032),
                (.12, .05, .057),
                (.33, .052, .064),
                (.54, .054, .046),
                (.65, .056, .038),
                (.84, .06, .033),
                (1, .025, .023),
              ],
        sole ? accent : snow,
        paint: (j, t) => sole
            ? (j == 0 || j == 3 ? 0x465163 : shoe?.trim ?? snow)
            : j == 1 || j == 3
            ? shoe?.base ?? kit
            : j == 2
            ? shoe?.trim ?? 0xb7c4d1
            : snow,
      );
    }
    if (shoe != null) {
      // Bonded overlays follow the outside wall of each shoe as it pitches.
      final outer = forward.cross(normal) * side.toDouble();
      P panel(double u, double z) =>
          heel.mix(toe, u) + outer * (.054 + .005 * u) + normal * z;
      final strokes = switch (shoe.shape) {
        'Dash' => const [(.18, -.015, .72, .014), (.44, -.02, .79, -.004)],
        'Flex' => const [(.36, .026, .45, -.014), (.53, .018, .61, -.015)],
        'Pivot' => const [(.25, -.012, .44, .024), (.44, .024, .64, -.014)],
        _ => const [(.20, .012, .46, -.014), (.46, -.014, .74, .009)],
      };
      for (final (a, b, c, e) in strokes) {
        strip(panel(a, b), panel(c, e), .004 + shoe.detail * .0003, shoe.trim);
      }
    }
    if (detail) {
      final across = forward.cross(normal);
      for (int i = 0; i < 4; i++) {
        final at = heel.mix(toe, .36 + i * .066) + normal * (.062 - i * .004);
        strip(at - across * .029, at + across * .029, .003, shorts);
      }
    }
  }

  // The arena depth-sorts the two offered hands together during contact.
  ({P wrist, P axis, double curl})? offeredHand;

  static P gripOffset(P axis, double side) =>
      axis.cross(up).unit * (.022 * side) - axis * .068;

  // The wrist is the end of the forearm. Build the hand beyond it, with
  // the thumb uppermost when offered and the fingers closing into the palm.
  void openHand(P wrist, P forward, double side, int tone, double curl) {
    final axis = forward.unit;
    final lateral = axis.flat.length < .02
        ? const P(1, 0)
        : axis.cross(up).unit;
    final thumb = lateral.cross(axis);
    final inside = lateral * -side;
    const rings = [
      (-.025, .010, .010),
      (-.015, .022, .022),
      (-.005, .024, .024),
      (.014, .030, .027),
      (.042, .037, .024),
      (.068, .042, .021),
      (.083, .040, .017),
      (.091, .035, .013),
      (.094, .026, .004),
    ];
    surface(12, rings.length, (i, angle) {
      final (length, width, thickness) = rings[i];
      return wrist +
          axis * length +
          thumb * (width * cos(angle)) +
          lateral * (thickness * sin(angle));
    }, (_, _) => tone);

    // A continuous tapered surface avoids gaps at the bent knuckles.
    void digit(P root, P joint, P tip, double radius) {
      final first = (joint - root).unit, last = (tip - joint).unit;
      final middle = (first + last).unit;
      final normal = first.cross(last);
      final across = normal.length > .001 ? normal.unit : thumb;
      final centres = [
        root,
        joint - first * .005,
        joint,
        joint + last * .005,
        tip - last * radius * .65,
        tip,
      ];
      final axes = [first, first, middle, last, last, last];
      const profile = [1.0, .97, 1.0, .94, .80, .21];
      surface(7, centres.length, (i, angle) {
        final tangent = axes[i].cross(across);
        return centres[i] +
            (across * cos(angle) + tangent * sin(angle)) *
                (radius * profile[i]);
      }, (_, _) => tone);
    }

    const lengths = [.074, .082, .076, .060];
    for (int i = 0; i < 4; i++) {
      final offset = .030 - i * .020;
      final root = wrist + axis * (i == 3 ? .074 : .081) + thumb * offset;
      final bend = .10 + (.58 + .04 * i) * curl;
      final joint =
          root +
          (axis * cos(bend) + inside * sin(bend)) * (lengths[i] * .53) +
          thumb * (offset * .19 * (1 - curl));
      final hook = 2.90 * bend;
      final tip =
          joint + (axis * cos(hook) + inside * sin(hook)) * (lengths[i] * .47);
      digit(root, joint, tip, i == 3 ? .0086 : .0096);
    }
    final base = wrist + axis * .026 + thumb * .022 + inside * .007;
    final joint = base + axis * .025 + thumb * .025 + inside * .013;
    digit(
      base,
      joint,
      joint + axis * .023 + inside * .028 - thumb * (.010 * curl),
      .014,
    );
  }

  void arm(
    P shoulder,
    P elbow,
    P wrist,
    int d, {
    int side = 1,
    P? gripAxis,
    P? handAxis,
    double curl = 0,
    bool showGrip = false,
    bool joinHands = false,
    P? thumbFace,
    double pinch = 0,
  }) {
    limb(shoulder, elbow, wrist, true, side);
    final sleeveStart = points.length;
    bone(
      shoulder,
      elbow,
      const [
        (-.157, .014, .014),
        (-.115, .047, .048),
        (-.055, .067, .069),
        (.034, .073, .076),
        (.19, .071, .075),
        (.35, .067, .07),
        (.4, .065, .067),
        (.425, .064, .066),
        (.425, .043, .043),
      ],
      kit,
      paint: (j, t) => j == 6
          ? accent
          : j < 4
          ? (blue ? 0x10325a : 0x49304a)
          : kit,
    );
    // Bring the inner sleeve into the shoulder seam as the arm lifts.
    for (int i = sleeveStart; i < points.length; i++) {
      final local = points[i] - shoulder;
      final factor = (1 - local.dot((elbow - shoulder).unit) / .105).clamp(
        0.0,
        1.0,
      );
      points[i] = points[i] + P(-.038 * side, 0, -.013) * factor;
    }
    bone(elbow, wrist, const [
      (.71, .031, .032),
      (.91, .028, .03),
      (1, .026, .026),
    ], skin);
    wristwear(elbow, wrist, side, closing: handAxis != null || showGrip);
    if (handAxis != null) {
      oval(wrist, .027, .027, .027, skin, segments: 10);
      if (joinHands) {
        offeredHand = (wrist: wrist, axis: handAxis, curl: curl);
      } else {
        openHand(wrist, handAxis, side.toDouble(), skin, curl);
      }
      return;
    }
    if (gripAxis != null) {
      // The grip passes through the palm. Wrap the fingers about the shaft
      // in the plane of the forearm, including during wrist rotation.
      bone(wrist, wrist + gripAxis, const [
        (-.041, .022, .022),
        (-.026, .037, .037),
        (.025, .036, .036),
        (.043, .022, .022),
      ], skin);
      if (thumbFace != null) {
        // Seat the thumb along the bevel behind the strings. Keep the
        // index finger toward the cone and the little finger at the butt.
        final bevel = gripAxis.cross(thumbFace);
        if (bevel.length > .01) {
          final edge = bevel.unit;
          final pad = gripAxis.cross(edge);
          final base = wrist + pad * .024 + edge * .018;
          final end = wrist + pad * .020 + gripAxis * .063;
          strip(base, end, .014, skin);
          if (detail) {
            oval(end, .013, .013, .013, skin);
            for (int i = 0; i < 4; i++) {
              final finger = wrist + gripAxis * (.031 - i * .02) - pad * .029;
              strip(finger - edge * .022, finger + edge * .022, .01, skin);
            }
          }
          return;
        }
      }
      if (detail || showGrip) {
        final forearm = (wrist - elbow).unit;
        final across = gripAxis.cross(forearm);
        final side = across.length > .01
            ? across.unit
            : gripAxis
                  .cross(gripAxis.x.abs() < .95 ? const P(1, 0) : const P(0, 1))
                  .unit;
        final front = side.cross(gripAxis);
        for (int i = 0; i < 4; i++) {
          final knuckle = wrist + gripAxis * (.032 - i * .02) + front * .029;
          strip(knuckle - side * .021, knuckle + side * .021, .01, skin);
        }
        strip(
          wrist - side * .033,
          wrist + gripAxis * .041 + front * .018,
          .014,
          skin,
        );
      }
      return;
    }
    oval(wrist, .036, .04, .047 - .009 * pinch, skin, segments: 10);
    if (pinch > 0) {
      // The index and thumb straddle one edge of the feather skirt.
      for (final sign in [-1, 1]) {
        final root = wrist + P(.018, .023 * sign, -.003);
        final tip =
            wrist + P(.021 + .031 * pinch, sign * (.024 - .014 * pinch), -.017);
        strip(root, tip, .011, skin);
        oval(tip, .011, .011, .011, skin);
      }
      return;
    }
    if (detail) {
      for (int i = 0; i < 4; i++) {
        final start = wrist + P(.026 * d, .021 * d, .031 - i * .019);
        strip(start, start + P(-.042 * d, .012 * d, -.004), .01, skin);
      }
      oval(wrist + P(.027 * d, .017 * d, .021), .016, .02, .032, skin);
    }
  }

  void wristwear(P elbow, P wrist, int side, {bool closing = false}) {
    final accessory = outfit?['Accessory'];
    if (accessory == null || side == 1) {
      final rings = switch (accessory?.shape) {
        'Sleeve' => const <Ring>[
          (.08, .048, .047),
          (.13, .049, .049),
          (.32, .046, .046),
          (.62, .04, .041),
          (.84, .035, .036),
          (.89, .034, .035),
        ],
        'Tape' => const <Ring>[
          (.70, .037, .039),
          (.74, .037, .039),
          (.79, .036, .037),
          (.84, .036, .036),
          (.89, .034, .035),
          (.94, .033, .034),
        ],
        'Band' => const <Ring>[
          (.76, .037, .038),
          (.78, .038, .039),
          (.86, .036, .037),
          (.88, .034, .035),
        ],
        _ => const <Ring>[
          (.68, .037, .039),
          (.72, .038, .04),
          (.88, .034, .035),
          (.91, .033, .034),
        ],
      };
      bone(
        elbow,
        wrist,
        closing
            ? [
                (rings.first.$1 - .006, .029, .029),
                for (final (t, w, h) in rings) (t, w + .005, h + .005),
                (rings.last.$1 + .006, .025, .025),
              ]
            : rings,
        snow,
        segments: closing ? 18 : null,
        paint: (j, t) {
          if (closing) j = (j - 1).clamp(0, rings.length - 1);
          if (accessory == null) return j == 1 ? kit : snow;
          final trim = accessory.shape == 'Tape'
              ? (j + sin(t) * .65).round().isEven
              : j == 0 || j == rings.length - 1 || (j == 2 && cos(t * 2) > .82);
          return trim ? accessory.trim : accessory.base;
        },
      );
    }
  }

  void torso(
    P pelvis,
    P chest,
    P head,
    int d,
    double turn, {
    double hipYaw = 0,
    double roll = 0,
    double look = 0,
    double headYaw = 0,
    bool shirtOnly = false,
  }) {
    if (!shirtOnly) {
      oval(pelvis - const P(0, 0, .023), .172, .112, .1, shorts);
    }
    final scale = (blue ? 1.0 : 1.045) * (woman ? .93 : 1.0);
    const shape = [
      (0.0, .196, .143),
      (.035, .19, .139),
      (.08, .182, .134),
      (.14, .169, .121),
      (.23, .16, .118),
      (.34, .155, .112),
      (.49, .168, .117),
      (.61, .177, .127),
      (.71, .191, .129),
      (.82, .2, .132),
      (.94, .225, .116),
      (1.02, .23, .104),
      (1.077, .188, .093),
      (1.12, .107, .076),
      (1.134, .079, .072),
      (1.145, .068, .067),
    ];
    final divisions = detail ? 5 : 2;
    surface(
      detail ? 72 : 30,
      (shape.length - 1) * divisions + 1,
      (j, t) {
        final i = min(j ~/ divisions, shape.length - 2);
        final a = shape[i], b = shape[i + 1], u = j / divisions - i;
        final f = a.$1 + (b.$1 - a.$1) * u;
        final fit = (1 - f).clamp(0.0, 1.0);
        final wrinkle =
            .005 * fit * sin(13 * t + 6 * f) +
            .0051 * fit * cos(29 * f + 5 * sin(t * 3));
        final w = (a.$2 + (b.$2 - a.$2) * u + wrinkle) * scale;
        final h = a.$3 + (b.$3 - a.$3) * u + wrinkle;
        final fold = .004 * sin(t * 5 + f * 7) * fit;
        final collar = max(0.0, f - 1.02);
        final front = max(0.0, sin(t));
        return pelvis.mix(chest, f) +
            P(
                  w * cos(t) * cos(roll * f),
                  h * sin(t) + .012 * front * exp(-pow((f - .76) / .14, 2)),
                  w * cos(t) * sin(roll * f) +
                      fold -
                      .32 * collar * pow(front, 5),
                ).yaw(hipYaw * (1 - f) - turn * f * 3) *
                d.toDouble();
      },
      (j, t) {
        final row = j / divisions;
        final side = cos(t).abs();
        if (row >= 14) return row >= 15 ? shorts : accent;
        if (row < 1 || side > .956) return shorts;
        if (row > 11.6 || side > .88) return blue ? 0x10325a : 0x49304a;
        final fabric = outfit?['Kit'];
        if (fabric != null) {
          if (fabric.shape == 'National') {
            final v = row - 3.6 * side;
            if ((v - 6.4).abs() < .33 || side > .82) return accent;
            return v < 6.4 ? 0x861628 : kit;
          }
          final stripe = switch (fabric.shape) {
            'Chevron' => row + side * 3,
            'Panel' => side * 12,
            'Fade' => row + cos(t) * 3,
            _ => row - side * 4,
          };
          return (stripe - 7).abs() < .32 + fabric.detail * .055 ? accent : kit;
        }
        if (alternate && row > 6.9 && row < 8.3) {
          return blue ? 0x4ac4de : 0xf68c43;
        }
        final seam = side + .055 * (row - 8);
        if (seam > .934) return blue ? 0x162c49 : 0x463154;
        if (seam > .853) return blue ? 0x5492b8 : 0xfff4cb;
        if (row < 3.5) return blue ? 0x133965 : 0xbf7624;
        if (row < 6) return blue ? 0x16467d : 0xe6a536;
        if (row > 9.4) return blue ? 0x2469a1 : 0xffe38b;
        return kit;
      },
    );
    if (shirtOnly) return;
    // Small heat-transfer name and country lettering follows the fabric.
    final back =
        points.length -
        (detail ? 72 : 30) * ((shape.length - 1) * divisions + 1);
    final columns = detail ? 72 : 30;
    P cloth(double x, double row) {
      final u = columns * (.75 + x / (2 * pi * .193)), v = row * divisions;
      final i = back + u.floor() + v.floor() * columns;
      P sample(int i) => points[i] + normals[i] * .0028;
      return sample(i)
          .mix(sample(i + 1), u % 1)
          .mix(sample(i + columns).mix(sample(i + columns + 1), u % 1), v % 1);
    }

    void letter(List<int> glyph, double x, double y, double size) {
      for (int h = 0; h < 5; h++) {
        for (int w = 0; w < 3; w++) {
          if ((glyph[h] & (4 >> w)) == 0) continue;
          final l = x + w * size, r = l + size;
          final top = y - h * size * 16, bottom = top - size * 16;
          final i = points.length;
          points.addAll([
            cloth(l, top),
            cloth(r, top),
            cloth(l, bottom),
            cloth(r, bottom),
          ]);
          for (int k = 0; k < 4; k++) {
            normals.add(const P(0, -1));
            colors.add(snow);
          }
          faces.add((i, i + 2, i + 1));
          faces.add((i + 1, i + 2, i + 3));
        }
      }
    }

    if (outfit == null) {
      letter(const [5, 5, 5, 5, 2], -.064, 10.1, .0115);
      letter(const [7, 2, 2, 2, 7], -.018, 10.1, .0115);
      letter(const [7, 4, 6, 4, 7], .028, 10.1, .0115);
    }
    final start = points.length;
    face(head, d);
    {
      final cy = cos(headYaw), sy = sin(headYaw);
      P tilt(P v) => P(
        v.x,
        v.y * cos(look) - v.z * sin(look),
        v.z * cos(look) + v.y * sin(look),
      );
      P orient(P v) {
        final p = tilt(v);
        return headYaw == 0
            ? p
            : P(p.x * cy - p.y * sy, p.x * sy + p.y * cy, p.z);
      }

      for (int i = start; i < points.length; i++) {
        var local = points[i] - head;
        if (lookId != 0) {
          final jaw = ((lookId % 11) - 5) * .022;
          final crown = (((lookId * 5) % 9) - 4) * .014;
          final cheek = ((lookId * 3 % 7) - 3) * .011;
          final mid = (1 - (local.z + .03).abs() / .055).clamp(.0, 1.0);
          final lower = (-local.z / .09).clamp(.0, 1.0);
          local = P(
            local.x * (1 + jaw * lower + cheek * mid),
            local.y,
            local.z * (1 + crown),
          );
        }
        final anchor = ((-local.z - .123) / .079).clamp(0.0, 1.0);
        points[i] = (head + orient(local)).mix(
          chest + P(local.x, local.y + .03, .017),
          anchor,
        );
        normals[i] = orient(normals[i]);
      }
    }
  }

  static final _heads = <Body>[];
  static void loadAthletes(ByteData data) {
    _heads.clear();
    int offset = 0;
    int integer() {
      final v = data.getUint32(offset, Endian.little);
      offset += 4;
      return v;
    }

    double scalar() {
      final v = data.getFloat32(offset, Endian.little);
      offset += 4;
      return v;
    }

    P vector() => P(scalar(), scalar(), scalar());
    int index() {
      final v = data.getUint16(offset, Endian.little);
      offset += 2;
      return v;
    }

    for (int k = 0; k < 4; k++) {
      final head = Body(k < 2, detail: k.isEven);
      final vertices = integer(), triangles = integer();
      for (int i = 0; i < vertices; i++) {
        head.points.add(vector());
        head.normals.add(vector());
      }
      for (int i = 0; i < vertices; i++) {
        head.colors.add(
          data.getUint8(offset++) << 16 |
              data.getUint8(offset++) << 8 |
              data.getUint8(offset++),
        );
      }
      for (int i = 0; i < triangles; i++) {
        head.faces.add((index(), index(), index()));
      }
      _heads.add(head);
    }
    _limbs.clear();
    for (int k = 0; k < 8; k++) {
      final n = integer(), m = integer();
      final v = List.generate(n, (_) => (vector(), vector(), scalar()));
      final t = List.generate(m, (_) => (index(), index(), index()));
      _limbs.add((v, t));
    }
  }

  void face(P origin, int d) {
    final head = _heads[(blue ? 0 : 2) + (detail ? 0 : 1)];
    final offset = points.length;
    points.addAll(head.points.map((p) => origin + p));
    normals.addAll(head.normals);
    colors.addAll(head.colors);
    for (final (a, b, c) in head.faces) {
      faces.add((a + offset, b + offset, c + offset));
    }
    if (woman) {
      // Tie the hair above the nape, following the same yaw as the face.
      oval(origin + const P(0, -.064, .057), .092, .099, .093, hair);
      oval(origin + const P(0, -.147, .11), .053, .045, .054, accent);
      oval(origin + const P(0, -.17, .126), .064, .066, .065, hair);
      if (alternate) {
        bone(
          origin + const P(0, -.185, .11),
          origin + const P(0, -.235, -.113),
          const [(0, .034, .035), (.4, .051, .048), (1, .021, .024)],
          hair,
        );
      }
    }
    if ((lookId == 0 ? blue : lookId.isOdd) && !alternate) {
      surface(detail ? 72 : 16, 5, (j, t) {
        final r = [.997, 1.01, 1.012, 1.01, .997][j];
        return origin +
            P(
              .083 * r * cos(t),
              -.008 + .124 * r * sin(t),
              .027 + j * .0034 + .003 * sin(t),
            );
      }, (j, t) => j == 0 ? 0xa6b1c1 : snow);
    }
    for (int s in [-1, 1]) {
      final center = origin + P(.0306 * s, .0812, -.0017);
      oval(center, .0165, .0165, .0165, 0xbcb2a4, segments: detail ? 28 : 8);
      oval(
        center + const P(0, .01555, 0),
        .0062,
        .0016,
        .0062,
        0x36241f,
        segments: detail ? 20 : 6,
      );
      if (detail) {
        oval(center + const P(0, .01685, 0), .003, .00042, .003, 0x100f13);
        oval(
          center + const P(.0016, .0172, .0015),
          .0011,
          .0005,
          .0011,
          snow,
          segments: 8,
        );
      }
    }
  }
}

Body portrait(bool blue, {bool woman = false, Outfit? outfit, int lookId = 0}) {
  final body = Body(
    blue,
    detail: true,
    woman: woman,
    outfit: outfit,
    lookId: lookId,
  );
  const chest = P(0, 0, 1.42);
  body.torso(const P(0, 0, .9), chest, const P(0, .036, 1.642), 1, 0);
  for (int s in [-1, 1]) {
    body.leg(
      P(s * .102, 0, .91),
      P(s * .172, .079, .488),
      P(s * .22, -.012, .064),
      s,
      1,
    );
    body.arm(
      P(s * .201, 0, 1.42),
      P(s * .292, -.025, 1.106),
      P(s * .322, .084, .858),
      1,
      side: s,
    );
  }
  return body;
}
