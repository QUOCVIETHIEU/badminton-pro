part of 'main.dart';

// Scratch space is reused sequentially. Vertices.raw copies its inputs
// before the next player is projected.
final _courtBuffers = _MeshBuffers();
final _studioBuffers = _MeshBuffers();

class _MeshBuffers {
  static const slots = 8192;
  final counts = Int32List(slots);
  // The faces that show: where each starts among all, and how far it is.
  var shown = Int32List(0);
  var bins = Int32List(0);
  var order = Uint16List(0);
  var xy = Float32List(0);
  var shades = Int32List(0);
  var distances = Float32List(0);
  // Marks the points of the faces that show. All zero between bodies.
  var seen = Uint8List(0);
  // Where each point lies on the print of a kit, in pixels.
  var cloth = Float32List(0);
  // The new numbers of the points of a body too large to be drawn whole.
  var renamed = Int32List(0);
  void reserve(int n, int f) {
    if (distances.length < n) {
      xy = Float32List(n * 2);
      shades = Int32List(n);
      distances = Float32List(n);
      seen = Uint8List(n);
    }
    if (bins.length < f) {
      shown = Int32List(f);
      bins = Int32List(f);
      order = Uint16List(3 * f);
    }
  }
}

/// Draws [body] as [project] puts it on screen. A body that is only moved,
/// turned and scaled onto the court gives [toCourt] and its [camera]
/// instead, which places every point without a call for each. A printed
/// kit comes from its [sheet] of so many pixels, and with [shine] its metal
/// thread answers the light. An accessory by itself is a [prop], with a
/// print of its own all over. An [even] view has no perspective, so a few
/// points tell where all of them go.
void drawBody(
  Canvas canvas,
  Body body,
  Offset Function(P)? project,
  P eye, {
  bool bright = false,
  bool mirrored = false,
  bool shine = false,
  int? sheet,
  Finish? prop,
  CourtCamera? camera,
  P Function(P)? toCourt,
  bool even = false,
}) {
  final n = body.points.length;
  final buffers = body.detail ? _studioBuffers : _courtBuffers;
  buffers.reserve(n, body.faces.length);
  final positions = buffers.xy, colors = buffers.shades;
  final depth = buffers.distances, seen = buffers.seen;
  // Fade the side light into a soft frontal fill in profile.
  final studio = even && body.detail && body.hide.isNotEmpty;
  final soft = studio && body.mood == Mood.friendly;
  final side = (mirrored ? .63 : -.63) * (soft ? .64 : 1.0);
  final light = studio
      ? (eye + P(side * eye.y, .36 * eye.x.abs(), soft ? .62 : .78)).unit
      : (eye + P(side, 0, 1.08)).unit;
  final points = body.points.raw, normals = body.normals.raw;
  final tints = body.colors.raw, faces = body.faces.raw;
  final bare = body.cloth.isEmpty;
  final kit = bare ? null : body.outfit?['Kit'];
  final shoes = bare ? null : body.outfit?['Shoes'];
  sheet ??= body.detail ? _KitPrint.close : _KitPrint.court;
  final skin = kit != null && body.hide.isNotEmpty && _SkinArt.ready
      ? body.look.ground
      : null;
  final print = bare
      ? null
      : prop != null
      ? _PropPrint.of(prop, sheet)
      : _KitPrint.of(kit, sheet, shoes: shoes, skin: skin);
  final laid = print == null
      ? null
      : prop != null
      ? _wrap(body, buffers, sheet)
      : _wear(body, sheet, mirrored);
  final ex = eye.x, ey = eye.y, ez = eye.z;
  if (camera != null && toCourt != null) {
    final o = toCourt(const P(0, 0));
    final u = toCourt(const P(1, 0)) - o,
        v = toCourt(const P(0, 1)) - o,
        w = toCourt(const P(0, 0, 1)) - o;
    final CourtCamera(:focal, :range, :vertical, depth: ahead) = camera;
    final left = camera.width * .5, top = camera.height * camera.centre;
    for (int i = 0, k = 0; i < 2 * n; i += 2, k += 3) {
      final a = points[k], b = points[k + 1], c = points[k + 2];
      final x = o.x + u.x * a + v.x * b + w.x * c,
          y = o.y + u.y * a + v.y * b + w.y * c,
          z = o.z + u.z * a + v.z * b + w.z * c;
      final f = focal / (range + ahead * y - vertical * z);
      positions[i] = left + x * f;
      positions[i + 1] = top - (vertical * y + ahead * z) * f;
      depth[i >> 1] = a * ex + b * ey + c * ez;
    }
  } else {
    if (even) {
      final o = project!(const P(0, 0)),
          u = project(const P(1, 0)) - o,
          v = project(const P(0, 1)) - o,
          w = project(const P(0, 0, 1)) - o;
      final ox = o.dx, ux = u.dx, vx = v.dx, wx = w.dx;
      final oy = o.dy, uy = u.dy, vy = v.dy, wy = w.dy;
      for (int i = 0, k = 0; i < 2 * n; i += 2, k += 3) {
        final a = points[k], b = points[k + 1], c = points[k + 2];
        positions[i] = ox + ux * a + vx * b + wx * c;
        positions[i + 1] = oy + uy * a + vy * b + wy * c;
      }
    }
    for (int i = 0; !even && i < n; i++) {
      final xy = project!(body.points[i]);
      positions[2 * i] = xy.dx;
      positions[2 * i + 1] = xy.dy;
    }
    for (int i = 0, k = 0; i < n; i++, k += 3) {
      depth[i] = points[k] * ex + points[k + 1] * ey + points[k + 2] * ez;
    }
  }
  // A sleeve lies over the shirt it is sewn to.
  for (final (:start, :end, :by) in body.lifts) {
    for (int i = start; i < end; i++) {
      depth[i] += by;
    }
  }
  // Stable back-to-front counting sort with half-millimetre depth bins.
  final counts = buffers.counts, bins = buffers.bins, shown = buffers.shown;
  int first = counts.length, last = -1, showing = 0;
  final corners = 3 * body.faces.length;
  for (int k = 0; k < corners; k += 3) {
    final a = faces[k], b = faces[k + 1], c = faces[k + 2];
    final x = positions[2 * a], y = positions[2 * a + 1];
    // Reflection reverses projected triangle winding, including the strings.
    final area =
        (positions[2 * b] - x) * (positions[2 * c + 1] - y) -
        (positions[2 * b + 1] - y) * (positions[2 * c] - x);
    if (mirrored ? area <= 0 : area >= 0) continue;
    final place = 3200.5 + (depth[a] + depth[b] + depth[c]) * (2000 / 3);
    final bin = place <= 0
        ? 0
        : place >= _MeshBuffers.slots
        ? _MeshBuffers.slots - 1
        : place.toInt();
    shown[showing] = k;
    bins[showing++] = bin;
    seen[a] = seen[b] = seen[c] = 1;
    counts[bin] += 3;
    if (bin < first) first = bin;
    if (bin > last) last = bin;
  }
  // A triangle can name 65,536 points at most. Close up, a player with long
  // hair has more: then only those that show are handed on, moved together.
  final large = n > 0x10000;
  if (large && buffers.renamed.length < n) buffers.renamed = Int32List(n);
  final renamed = buffers.renamed;
  final placed = large && laid != null ? Float32List(2 * n) : laid;
  int kept = large ? 0 : n;
  // Only what shows needs its shade.
  final lx = light.x, ly = light.y, lz = light.z;
  final fill = soft ? .65 : .56, key = soft ? .47 : .55;
  for (int i = 0, k = 0; i < n; i++, k += 3) {
    if (seen[i] == 0) {
      if (large) renamed[i] = -1;
      continue;
    }
    seen[i] = 0;
    var to = i;
    if (large) {
      to = renamed[i] = kept++;
      positions[2 * to] = positions[2 * i];
      positions[2 * to + 1] = positions[2 * i + 1];
      if (laid != null) {
        placed![2 * to] = laid[2 * i];
        placed[2 * to + 1] = laid[2 * i + 1];
      }
    }
    final x = normals[k], y = normals[k + 1], z = normals[k + 2];
    var diffuse = x * lx + y * ly + z * lz;
    if (diffuse < 0) diffuse = 0;
    final facing = x * ex + y * ey + z * ez;
    var grazing = facing < 0 ? 1 + facing : 1 - facing;
    if (grazing < 0) grazing = 0;
    final edge = z > -.2 ? grazing * grazing * (z + .2) * 38 : 0.0;
    final shade = bright ? .84 + .21 * diffuse : fill + key * diffuse + .07 * z;
    // Never below zero, so adding a half and cutting off rounds them.
    final rgb = tints[i];
    final r = (((rgb >> 16) & 255) * shade + edge * .68 + .5).toInt();
    final g = (((rgb >> 8) & 255) * shade + edge * .83 + .5).toInt();
    final b = ((rgb & 255) * shade + edge + 3.5).toInt();
    colors[to] =
        0xff000000 |
        (r > 255 ? 255 : r) << 16 |
        (g > 255 ? 255 : g) << 8 |
        (b > 255 ? 255 : b);
  }
  int size = 0;
  for (int i = first; i <= last; i++) {
    final length = counts[i];
    counts[i] = size;
    size += length;
  }
  final indices = buffers.order;
  for (int i = 0; i < showing; i++) {
    final bin = bins[i], k = shown[i];
    final base = counts[bin];
    if (large) {
      indices[base] = renamed[faces[k]];
      indices[base + 1] = renamed[faces[k + 1]];
      indices[base + 2] = renamed[faces[k + 2]];
    } else {
      indices[base] = faces[k];
      indices[base + 1] = faces[k + 1];
      indices[base + 2] = faces[k + 2];
    }
    counts[bin] = base + 3;
  }
  // Clean for the next body, which finds only zeros.
  for (int i = first; i <= last; i++) {
    counts[i] = 0;
  }
  final mesh = ui.Vertices.raw(
    ui.VertexMode.triangles,
    Float32List.sublistView(positions, 0, 2 * kept),
    colors: Int32List.sublistView(colors, 0, kept),
    textureCoordinates: placed == null
        ? null
        : Float32List.sublistView(placed, 0, 2 * kept),
    indices: Uint16List.sublistView(indices, 0, size),
  );
  // Colours shade the print; all that is not cloth lies on its white spot.
  canvas.drawVertices(
    mesh,
    print == null ? BlendMode.src : BlendMode.modulate,
    print == null ? (Paint()..color = white) : (Paint()..shader = print),
  );
  mesh.dispose();
  if (!shine || print == null) return;
  // What answers the light on top: metal thread, and the sheen of satin.
  final foil = prop != null
      ? _PropPrint.of(prop, sheet, foil: true)
      : _KitPrint.of(kit, sheet, shoes: shoes, foil: true)!;
  final lamps = [
    (eye + P(mirrored ? .75 : -.75, 0, .62)).unit,
    (eye + P(mirrored ? -.95 : .95, 0, .10)).unit,
  ];
  for (int i = 0; i < kept; i++) {
    colors[i] = 0xff000000;
  }
  for (final (:start, :at, shoe: _) in body.cloth) {
    for (
      int i = start, k = 3 * start;
      i < start + at.length ~/ 2;
      i++, k += 3
    ) {
      final to = large ? renamed[i] : i;
      if (to < 0) continue;
      final x = normals[k], y = normals[k + 1], z = normals[k + 2];
      final rim = 1 - (x * ex + y * ey + z * ez).abs();
      var glow = .16 + .9 * rim * rim;
      for (final l in lamps) {
        final d = x * l.x + y * l.y + z * l.z;
        if (d > 0) {
          final d2 = d * d, d4 = d2 * d2;
          glow += .95 * d4 * d4 * d4 * d2;
        }
      }
      final v = min(255, (glow * 255).toInt());
      colors[to] = 0xff000000 | v << 16 | v << 8 | v;
    }
  }
  final gleam = ui.Vertices.raw(
    ui.VertexMode.triangles,
    Float32List.sublistView(positions, 0, 2 * kept),
    colors: Int32List.sublistView(colors, 0, kept),
    textureCoordinates: Float32List.sublistView(placed!, 0, 2 * kept),
    indices: Uint16List.sublistView(indices, 0, size),
  );
  // On a layer of its own, so an arm in front still hides it.
  canvas
    ..saveLayer(null, Paint()..blendMode = BlendMode.plus)
    ..drawVertices(gleam, BlendMode.modulate, Paint()..shader = foil)
    ..restore();
  gleam.dispose();
}

/// Lays the print of an accessory on it, [sheet] pixels a side.
Float32List _wrap(Body body, _MeshBuffers buffers, int sheet) {
  if (buffers.cloth.length < 2 * body.points.length) {
    buffers.cloth = Float32List(buffers.xy.length);
  }
  for (final (:start, :at, shoe: _) in body.cloth) {
    for (var k = 0; k < at.length; k++) {
      buffers.cloth[2 * start + k] = at[k] * sheet;
    }
  }
  return buffers.cloth;
}

/// Where the points of a body lie on the print of its kit. That goes by how
/// the body is put together, not by its pose, so it holds from one frame to
/// the next: of these the last few are kept.
typedef _Laid = ({
  List<Cloth> cloth,
  List<Hide> hide,
  int points,
  int sheet,
  bool alone,
  bool mirrored,
  Float32List at,
});
final _laid = <_Laid>[];

bool _same(List<Hide> a, List<Hide> b) {
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i].start != b[i].start || !identical(a[i].at, b[i].at)) return false;
  }
  return true;
}

bool _alike(List<Cloth> a, List<Cloth> b) {
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i].start != b[i].start || !identical(a[i].at, b[i].at)) return false;
  }
  return true;
}

/// Lays the print of [body]'s kit on its cloth, [sheet] pixels a side, and
/// leaves the cloth itself white under it.
Float32List _wear(Body body, int sheet, bool mirrored) {
  final n = body.points.length, tints = body.colors.raw;
  for (final (:start, :at, shoe: _) in body.cloth) {
    tints.fillRange(start, start + at.length ~/ 2, 0xffffff);
  }
  final alone = body.outfit?['Kit'] == null;
  for (final l in _laid) {
    if (l.points == n &&
        l.sheet == sheet &&
        l.alone == alone &&
        l.mirrored == mirrored &&
        _alike(l.cloth, body.cloth) &&
        _same(l.hide, body.hide)) {
      return l.at;
    }
  }
  final on = Float32List(2 * n);
  if (_laid.length > 11) _laid.removeAt(0);
  _laid.add((
    cloth: [...body.cloth],
    hide: [...body.hide],
    points: n,
    sheet: sheet,
    alone: alone,
    mirrored: mirrored,
    at: on,
  ));
  // Shoes by themselves have the whole sheet.
  final shoeScale = alone ? 1 / ShoeSheet.side : ShoeSheet.onKit.scale;
  final shoeX = alone ? 0.0 : ShoeSheet.onKit.x;
  final shoeY = alone ? 0.0 : ShoeSheet.onKit.y;
  final blankX =
      (alone ? ShoeSheet.blank.x * shoeScale : KitSheet.blank.x) * sheet;
  final blankY =
      (alone ? ShoeSheet.blank.y * shoeScale : KitSheet.blank.y) * sheet;
  for (int i = 0; i < 2 * n; i += 2) {
    on[i] = blankX;
    on[i + 1] = blankY;
  }
  for (final (:start, :at) in body.hide) {
    for (int k = 0, i = 2 * start; k < at.length; k++, i++) {
      on[i] = at[k] * sheet;
    }
  }
  for (final (:start, :at, :shoe) in body.cloth) {
    if (shoe) {
      for (int k = 0, i = 2 * start; k < at.length; k += 2, i += 2) {
        var x = at[k], y = at[k + 1];
        if (mirrored) (x, y) = ShoeLast.flipped(x, y);
        on[i] = (shoeX + x * shoeScale) * sheet;
        on[i + 1] = (shoeY + y * shoeScale) * sheet;
      }
      continue;
    }
    for (int k = 0, i = 2 * start; k < at.length; k += 2, i += 2) {
      var x = at[k];
      final y = at[k + 1];
      // A left-hander is drawn as in a mirror. The print is turned over
      // once more, so its flag and letters still read.
      if (mirrored) {
        if (y < KitSheet.sleeve.y) {
          x = .5 - x;
        } else if (x < KitSheet.leg.apart * 2) {
          final apart = y < KitSheet.leg.y
              ? KitSheet.sleeve.apart
              : KitSheet.leg.apart;
          x += x < apart ? apart : -apart;
        }
      }
      on[i] = x * sheet;
      on[i + 1] = y * sheet;
    }
  }
  return on;
}

/// The room a [Studio] player stands in, for a page where they turn and it
/// lies still.
class _StudioRoom extends CustomPainter {
  const _StudioRoom();

  static void draw(Canvas c, Size size, int strength) {
    final w = size.width, h = size.height;
    c.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xff355271), navy],
          radius: .7,
        ).createShader(Offset.zero & size),
    );
    c.save();
    c.clipRect(Offset.zero & size);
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
        Paint()..color = color.withAlpha(strength),
      );
    }
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size, 110);
  @override
  bool shouldRepaint(_StudioRoom old) => false;
}

class Studio extends CustomPainter {
  final Body body;
  final double angle;
  final bool close;
  final bool mirrored;
  final bool stage;

  /// Whether the player stands on a lit disc.
  final bool podium;

  /// Whether metal thread and satin answer the light.
  final bool shine;

  /// How near the camera is: 0 shows the whole player, 1 is [close].
  final double near;

  /// How many pixels the print of the kit has, when not the finest.
  final int? sheet;

  /// How high up the player the middle of a close view is.
  final double aim;

  /// Looks at any part of the player instead, clear of a [margin] at the
  /// sides.
  final Framing? camera;
  final double margin;
  Studio(
    this.body,
    this.angle,
    this.close, {
    this.mirrored = false,
    this.stage = false,
    this.podium = true,
    this.shine = true,
    double? near,
    this.sheet,
    this.aim = 1.60,
    this.camera,
    this.margin = 0,
  }) : near = near ?? (close ? 1 : 0),
       super(repaint: _FlagArt.arrivals);

  double _scale(Size size) => camera == null
      ? min(
          size.width / (1.25 - .51 * near),
          size.height / (2.13 - 1.49 * near),
        )
      : min(
          (size.width - 2 * margin) / camera!.wide,
          size.height / camera!.high,
        );

  /// Where a point of the player comes on a picture of this [size], and where
  /// the eye is.
  ({Offset Function(P) place, P eye}) view(Size size) {
    final center = size.center(Offset.zero), scale = _scale(size);
    final turn = mirrored ? -angle : angle;
    final at =
        camera?.at.yaw(turn) ??
        P(0, 0, .94 + (aim * body.tall - .94) * min(near, 1));
    return (
      eye: const P(0, 1, .06).yaw(-turn).unit,
      place: (p) {
        final v = p.yaw(turn);
        return center +
            Offset(
                  mirrored ? v.x - at.x : at.x - v.x,
                  at.z - v.z + (v.y - at.y) * .06,
                ) *
                scale;
      },
    );
  }

  @override
  void paint(Canvas c, Size size) {
    final scale = _scale(size);
    final (:place, :eye) = view(size);
    if (!stage) _StudioRoom.draw(c, size, 145 - (70 * near).round());
    // Backlit podium behind the player, kept out of the on-court renderer.
    c.save();
    c.clipRect(Offset.zero & size);
    final foil = Paint();
    if (near < 1 && podium) {
      final base = place(const P(0, 0));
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
    drawBody(
      c,
      body,
      place,
      eye,
      mirrored: mirrored,
      shine: shine,
      sheet: sheet,
      even: true,
    );
  }

  @override
  bool shouldRepaint(Studio old) =>
      old.stage != stage ||
      old.podium != podium ||
      old.mirrored != mirrored ||
      old.angle != angle ||
      old.body != body ||
      old.camera != camera ||
      old.margin != margin ||
      old.near != near;
}
