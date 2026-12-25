part of 'main.dart';

// Trophies. Every event has its own cup, built the way a real one is
// turned on a lathe: a body profile spun around the vertical axis, plus
// handles, an optional lid, a finial and a plinth. The 2D painter below
// draws that description; a later 3D victory scene can revolve the same
// profile, so the cup lifted on the podium is the one shown in the menus.
//
// The event's tier picks the family (shape, metal, plinth); a hash of the
// event id varies proportions, handles, enamel band and finial, so no two
// events share a cup and the same event always gets the same one.

enum TrophyHandle { none, loop, ear, wing }

enum TrophyFinial { none, ball, shuttle, star, globe, flame }

/// One point of a body profile: radius and height, both in units of the
/// body's height. A sharp point is a corner; the rest are smoothed.
typedef TrophyPoint = (double r, double y, bool sharp);

class Trophy {
  /// Body outline from the foot (y = 0) to the rim (y = 1).
  final List<TrophyPoint> profile;
  final TrophyHandle handle;
  final TrophyFinial finial;
  final bool lid;

  /// Heights of decorative rings on the body, in profile units.
  final List<double> bands;
  final Color enamel;

  /// Metal, light to dark.
  final List<Color> metal;

  /// Plinth, top to bottom, and its height in body units.
  final List<Color> plinth;
  final double plinthHeight;

  const Trophy({
    required this.profile,
    required this.metal,
    required this.plinth,
    this.handle = TrophyHandle.none,
    this.finial = TrophyFinial.none,
    this.lid = false,
    this.bands = const [],
    this.enamel = const Color(0xffc0263a),
    this.plinthHeight = .2,
  });

  /// Rim radius, where the bowl opens.
  double get rim => profile.last.$1;

  /// Body radius at height [y], read off the profile.
  double radiusAt(double y) {
    for (int i = 1; i < profile.length; i++) {
      final a = profile[i - 1], b = profile[i];
      if (y <= b.$2 && b.$2 > a.$2) {
        return a.$1 + (b.$1 - a.$1) * ((y - a.$2) / (b.$2 - a.$2));
      }
    }
    return rim;
  }

  static const bronze = [
    Color(0xffffd2a6),
    Color(0xffc27a45),
    Color(0xff5e3016),
  ];
  static const silver = [
    Color(0xffffffff),
    Color(0xffb4c1cd),
    Color(0xff4f5b66),
  ];
  static const gold = [Color(0xfffff1b8), Color(0xffe3ad2b), Color(0xff6e4806)];
  static const platinum = [
    Color(0xfff4fffd),
    Color(0xff9fd8d2),
    Color(0xff2f5e5a),
  ];

  static const _wood = [Color(0xff7a4a2a), Color(0xff4a2a16)];
  static const _marble = [Color(0xff2b3440), Color(0xff11161d)];
  static const _onyx = [Color(0xff1c1f2a), Color(0xff07080c)];
  static const _enamels = [
    Color(0xffc0263a), // Ruby
    Color(0xff1f5fd1), // Sapphire
    Color(0xff139a6b), // Emerald
    Color(0xff7b3fe0), // Amethyst
  ];

  /// The cup awarded at event [id] of [tier].
  factory Trophy.of(String id, String tier) {
    // Stable across runs, unlike String.hashCode.
    var h = 17;
    for (final c in id.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    double vary(int salt, double spread) =>
        1 + spread * (((h >> salt) & 0xff) / 255 * 2 - 1);
    final pick = h % 4;
    final enamel = _enamels[(h >> 3) % _enamels.length];
    final w = vary(5, .08); // Bowl width.
    final s = vary(11, .1); // Stem height.

    switch (tier) {
      case 'Club' || 'District' || 'Province':
        return Trophy(
          profile: _goblet(w, s),
          metal: bronze,
          plinth: _wood,
          handle: pick.isEven ? TrophyHandle.none : TrophyHandle.ear,
          bands: [.36 * s],
          enamel: enamel,
        );
      case 'ClubNationals' || 'JuniorU17' || 'JuniorU19':
        return Trophy(
          profile: _lovingCup(w, s),
          metal: silver,
          plinth: _wood,
          handle: TrophyHandle.loop,
          bands: [.62],
          enamel: enamel,
        );
      case 'National' || 'NationalGames':
        return Trophy(
          profile: _urn(w, s),
          metal: gold,
          plinth: _marble,
          handle: TrophyHandle.ear,
          lid: true,
          finial: tier == 'NationalGames'
              ? TrophyFinial.flame
              : TrophyFinial.ball,
          bands: [.58],
          enamel: enamel,
        );
      case 'Future' || 'Series' || 'Challenge':
        return Trophy(
          profile: _vase(w, s),
          metal: platinum,
          plinth: _marble,
          handle: pick < 2 ? TrophyHandle.none : TrophyHandle.loop,
          bands: [.3 * s, .7],
          enamel: enamel,
        );
      case 'Lift100' || 'Lift300':
        return Trophy(
          profile: _bowl(w, s),
          metal: silver,
          plinth: _marble,
          handle: TrophyHandle.loop,
          bands: [.84],
          enamel: enamel,
        );
      case 'Lift500' || 'Lift750':
        return Trophy(
          profile: _grand(w, s),
          metal: gold,
          plinth: _onyx,
          handle: TrophyHandle.loop,
          lid: true,
          finial: TrophyFinial.shuttle,
          bands: [.62],
          enamel: enamel,
        );
      case 'Crown':
        return Trophy(
          profile: _grand(w * 1.04, s),
          metal: gold,
          plinth: _onyx,
          handle: TrophyHandle.wing,
          lid: true,
          finial: pick.isEven ? TrophyFinial.star : TrophyFinial.shuttle,
          bands: [.5, .66],
          enamel: enamel,
          plinthHeight: .24,
        );
      case 'Finals':
        return Trophy(
          profile: _pillar(w, s),
          metal: platinum,
          plinth: _onyx,
          finial: TrophyFinial.star,
          bands: [.25, .5, .75],
          enamel: const Color(0xff7b3fe0),
          plinthHeight: .24,
        );
      case 'Continental':
        return Trophy(
          profile: _urn(w * 1.06, s),
          metal: gold,
          plinth: _onyx,
          handle: TrophyHandle.ear,
          lid: true,
          finial: TrophyFinial.ball,
          bands: [.45, .6],
          enamel: enamel,
          plinthHeight: .24,
        );
      case 'Intercontinental':
        return Trophy(
          profile: _bowl(w * 1.05, s),
          metal: gold,
          plinth: _onyx,
          handle: TrophyHandle.wing,
          finial: TrophyFinial.none,
          bands: [.3, .84],
          enamel: const Color(0xff1f5fd1),
          plinthHeight: .24,
        );
      case 'World':
        return Trophy(
          profile: _grand(w * 1.08, s),
          metal: gold,
          plinth: _onyx,
          handle: TrophyHandle.wing,
          lid: true,
          finial: TrophyFinial.globe,
          bands: [.5, .66],
          enamel: const Color(0xff1f5fd1),
          plinthHeight: .26,
        );
      case 'Games':
        return Trophy(
          profile: _goblet(w * 1.05, s * 1.15),
          metal: gold,
          plinth: _onyx,
          handle: TrophyHandle.loop,
          finial: TrophyFinial.flame,
          bands: [.36 * s * 1.15],
          enamel: const Color(0xffc0263a),
          plinthHeight: .26,
        );
    }
    return Trophy(profile: _goblet(w, s), metal: bronze, plinth: _wood);
  }

  // Body families. w scales the bowl's width, s the stem's height.

  static List<TrophyPoint> _goblet(double w, double s) {
    final k = .32 * s; // Where the bowl starts.
    return [
      (.30, 0, true),
      (.30, .035, true),
      (.11, .09, false),
      (.055, .16, false),
      (.05, k - .05, false),
      (.085, k - .02, true),
      (.085, k, true),
      (.06, k + .03, false),
      (.2 * w, k + .12, false),
      (.32 * w, k + .3, false),
      (.37 * w, .92, false),
      (.38 * w, 1, true),
    ];
  }

  static List<TrophyPoint> _lovingCup(double w, double s) => [
    (.27, 0, true),
    (.27, .035, true),
    (.1, .08, false),
    (.06, .13 * s, false),
    (.08, .18 * s, true),
    (.12, .25 * s, false),
    (.26 * w, .42, false),
    (.31 * w, .62, false),
    (.3 * w, .86, false),
    (.34 * w, 1, true),
  ];

  static List<TrophyPoint> _urn(double w, double s) => [
    (.28, 0, true),
    (.28, .04, true),
    (.12, .08, false),
    (.07, .14 * s, false),
    (.1, .2 * s, true),
    (.1, .23 * s, true),
    (.15, .3 * s, false),
    (.34 * w, .48, false),
    (.36 * w, .6, false),
    (.29 * w, .86, false),
    (.31 * w, 1, true),
  ];

  static List<TrophyPoint> _vase(double w, double s) => [
    (.24, 0, true),
    (.24, .035, true),
    (.09, .08, false),
    (.08, .2 * s, false),
    (.16 * w, .45, false),
    (.2 * w, .62, false),
    (.15 * w, .82, false),
    (.26 * w, 1, true),
  ];

  static List<TrophyPoint> _bowl(double w, double s) => [
    (.3, 0, true),
    (.3, .035, true),
    (.1, .08, false),
    (.045, .16, false),
    (.045, .42 * s, false),
    (.085, .48 * s, true),
    (.085, .51 * s, true),
    (.1, .55 * s, false),
    (.34 * w, .72, false),
    (.44 * w, .9, false),
    (.46 * w, 1, true),
  ];

  static List<TrophyPoint> _grand(double w, double s) => [
    (.32, 0, true),
    (.32, .04, true),
    (.14, .08, false),
    (.07, .14 * s, false),
    (.07, .22 * s, false),
    (.11, .26 * s, true),
    (.11, .29 * s, true),
    (.09, .32 * s, false),
    (.16, .38, false),
    (.34 * w, .55, false),
    (.39 * w, .76, false),
    (.4 * w, .94, false),
    (.42 * w, 1, true),
  ];

  static List<TrophyPoint> _pillar(double w, double s) => [
    (.24, 0, true),
    (.24, .04, true),
    (.13, .07, false),
    (.1 * w, .14, false),
    (.08 * w, .5, false),
    (.12 * w, .86, false),
    (.18 * w, .96, false),
    (.2 * w, 1, true),
  ];
}

/// Draws [t] standing on the bottom of [box], scaled to fit. A dim cup is
/// greyed and faded, for events not yet reached.
void paintTrophy(
  Canvas canvas,
  Rect box,
  Trophy t, {
  bool dim = false,
  double opacity = 1,
}) {
  final finialH = switch (t.finial) {
    TrophyFinial.none => 0.0,
    TrophyFinial.ball => .1,
    TrophyFinial.globe => .2,
    TrophyFinial.shuttle => .22,
    TrophyFinial.star => .16,
    TrophyFinial.flame => .2,
  };
  final lidH = t.lid ? .12 : 0.0;
  final maxR = t.profile.fold(0.0, (m, p) => max(m, p.$1));
  final reach = switch (t.handle) {
    TrophyHandle.none => 0.0,
    TrophyHandle.loop => .2,
    TrophyHandle.ear => .12,
    TrophyHandle.wing => .26,
  };
  final unitsW = 2 * max(maxR + reach, .34);
  final unitsH = t.plinthHeight + 1 + lidH + finialH;
  final u = min(box.width / unitsW, box.height / unitsH);
  final cx = box.center.dx;
  final floor = box.bottom;
  final foot = floor - t.plinthHeight * u; // Top of the plinth.
  Offset at(double r, double y) => Offset(cx + r * u, foot - y * u);

  Color tone(Color c) => dim
      ? Color.lerp(c, const Color(0xff2a3a4c), .62)!.withValues(alpha: opacity)
      : c.withValues(alpha: opacity);
  final m = [for (final c in t.metal) tone(c)];

  // Metal lit from the upper left, as a cylinder.
  Shader cylinder(
    double left,
    double right, [
    double top = 0,
    double bottom = 1,
  ]) => LinearGradient(
    colors: [m[2], m[1], m[0], tone(Colors.white), m[1], m[2]],
    stops: const [0, .22, .36, .42, .68, 1],
  ).createShader(Rect.fromLTRB(left, top, right, max(bottom, top + 1)));

  // --- Plinth: two stepped blocks with a plaque.
  final pw = max(maxR * 2 + .14, .62) * u;
  final ph = t.plinthHeight * u;
  final lower = Rect.fromLTRB(
    cx - pw / 2,
    floor - ph * .45,
    cx + pw / 2,
    floor,
  );
  final upper = Rect.fromLTRB(
    cx - pw * .4,
    foot,
    cx + pw * .4,
    floor - ph * .45,
  );
  for (final r in [lower, upper]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(u * .015)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tone(t.plinth[0]), tone(t.plinth[1])],
        ).createShader(r),
    );
    canvas.drawLine(
      r.topLeft,
      r.topRight,
      Paint()
        ..color = tone(Colors.white).withValues(alpha: .25 * opacity)
        ..strokeWidth = max(.6, u * .006),
    );
  }
  final plaque = Rect.fromCenter(
    center: upper.center,
    width: upper.width * .52,
    height: upper.height * .5,
  );
  canvas.drawRect(
    plaque,
    Paint()..shader = cylinder(plaque.left, plaque.right),
  );

  // --- Handles, behind the body.
  final handlePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = max(1.2, u * .045)
    ..shader = cylinder(cx - (maxR + reach) * u, cx + (maxR + reach) * u);
  for (final side in [-1.0, 1.0]) {
    switch (t.handle) {
      case TrophyHandle.none:
        break;
      case TrophyHandle.loop:
        final a = at(side * t.radiusAt(.9) * .96, .9);
        final b = at(side * t.radiusAt(.5) * .96, .5);
        canvas.drawPath(
          Path()
            ..moveTo(a.dx, a.dy)
            ..cubicTo(
              a.dx + side * reach * u * 1.3,
              a.dy - u * .04,
              b.dx + side * reach * u * 1.3,
              b.dy + u * .02,
              b.dx,
              b.dy,
            ),
          handlePaint,
        );
      case TrophyHandle.ear:
        final a = at(side * t.radiusAt(.82) * .95, .82);
        final b = at(side * t.radiusAt(.6) * .95, .6);
        canvas.drawPath(
          Path()
            ..moveTo(a.dx, a.dy)
            ..quadraticBezierTo(
              a.dx + side * reach * u * 1.6,
              (a.dy + b.dy) / 2 - u * .08,
              b.dx,
              b.dy,
            ),
          handlePaint,
        );
      case TrophyHandle.wing:
        // A swept wing: filled blade rising from the bowl's shoulder.
        final root = at(side * t.radiusAt(.62) * .9, .62);
        final top = at(side * t.radiusAt(.95) * .95, .95);
        final tip = at(side * (t.radiusAt(.8) + reach), 1.04);
        final wing = Path()
          ..moveTo(root.dx, root.dy)
          ..quadraticBezierTo(
            root.dx + side * reach * u * .9,
            root.dy - u * .05,
            tip.dx,
            tip.dy,
          )
          ..quadraticBezierTo(
            tip.dx - side * reach * u * .25,
            tip.dy + u * .12,
            top.dx,
            top.dy,
          )
          ..close();
        canvas.drawPath(
          wing,
          Paint()
            ..shader = cylinder(
              cx - (maxR + reach) * u,
              cx + (maxR + reach) * u,
            ),
        );
        canvas.drawPath(
          wing,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = max(.6, u * .008)
            ..color = m[2],
        );
    }
  }

  // --- Body, from the profile mirrored around the axis.
  final pts = t.profile;
  final body = Path();
  void side(double sign, bool upward) {
    final order = upward ? pts : pts.reversed.toList();
    for (int i = 0; i < order.length; i++) {
      final p = order[i];
      final o = at(sign * p.$1, p.$2);
      if (i == 0) {
        upward ? body.moveTo(o.dx, o.dy) : body.lineTo(o.dx, o.dy);
        continue;
      }
      final prev = order[i - 1];
      final before = i > 1 ? order[i - 2] : prev;
      final after = i + 1 < order.length ? order[i + 1] : p;
      Offset pt(TrophyPoint q) => at(sign * q.$1, q.$2);
      // Catmull-Rom, with sharp points keeping a zero tangent.
      final t1 = prev.$3 ? Offset.zero : (pt(p) - pt(before)) / 6;
      final t2 = p.$3 ? Offset.zero : (pt(after) - pt(prev)) / 6;
      final c1 = pt(prev) + t1, c2 = o - t2;
      body.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, o.dx, o.dy);
    }
  }

  side(1, true);
  side(-1, false);
  body.close();
  canvas.drawPath(
    body,
    Paint()..shader = cylinder(cx - maxR * u, cx + maxR * u),
  );
  canvas.drawPath(
    body,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(.5, u * .007)
      ..color = m[2].withValues(alpha: .8 * opacity),
  );

  // Enamel rings with a thin metal edge.
  for (final y in t.bands) {
    final r = t.radiusAt(y) * u;
    final c = at(0, y);
    final ring = Rect.fromCenter(
      center: c,
      width: r * 2,
      height: max(1.5, u * .035),
    );
    canvas.drawRect(ring, Paint()..color = tone(t.enamel));
    canvas.drawRect(
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(.4, u * .005)
        ..color = m[0],
    );
  }

  // Rim: the open mouth seen from slightly above.
  final rimC = at(0, 1);
  final mouth = Rect.fromCenter(
    center: rimC,
    width: t.rim * 2 * u,
    height: t.rim * u * .32,
  );
  if (!t.lid) {
    canvas.drawOval(
      mouth,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [m[2], m[1]],
        ).createShader(mouth),
    );
  }
  canvas.drawOval(
    mouth,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(.7, u * .012)
      ..color = m[0],
  );

  // --- Lid: a low dome over the rim.
  var top = 1.0;
  if (t.lid) {
    final dome = Rect.fromLTRB(
      rimC.dx - t.rim * u * .92,
      rimC.dy - lidH * u * 2,
      rimC.dx + t.rim * u * .92,
      rimC.dy,
    );
    canvas.drawPath(
      Path()..addArc(dome, pi, pi),
      Paint()..shader = cylinder(dome.left, dome.right),
    );
    canvas.drawArc(
      dome,
      pi,
      pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(.5, u * .007)
        ..color = m[2],
    );
    top = 1 + lidH;
  }

  // --- Finial on top.
  final base = at(0, top);
  final fu = u;
  switch (t.finial) {
    case TrophyFinial.none:
      break;
    case TrophyFinial.ball:
      final c = base - Offset(0, .05 * fu);
      canvas.drawCircle(
        c,
        .05 * fu,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.4, -.4),
            colors: [tone(Colors.white), m[1], m[2]],
          ).createShader(Rect.fromCircle(center: c, radius: .05 * fu)),
      );
    case TrophyFinial.globe:
      final c = base - Offset(0, .1 * fu);
      final r = .09 * fu;
      final g = Rect.fromCircle(center: c, radius: r);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.4, -.4),
            colors: [tone(Colors.white), m[1], m[2]],
          ).createShader(g),
      );
      final grid = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(.4, fu * .005)
        ..color = m[2];
      canvas.drawOval(
        Rect.fromCenter(center: c, width: r * 2, height: r * .7),
        grid,
      );
      canvas.drawOval(
        Rect.fromCenter(center: c, width: r * .9, height: r * 2),
        grid,
      );
      canvas.drawLine(c - Offset(0, r), c + Offset(0, r), grid);
    case TrophyFinial.shuttle:
      // A metal shuttlecock: cork below, feather skirt flaring upward.
      final cork = base - Offset(0, .035 * fu);
      final skirt = Path()
        ..moveTo(cork.dx - .035 * fu, cork.dy - .01 * fu)
        ..lineTo(cork.dx - .075 * fu, cork.dy - .19 * fu)
        ..lineTo(cork.dx + .075 * fu, cork.dy - .19 * fu)
        ..lineTo(cork.dx + .035 * fu, cork.dy - .01 * fu)
        ..close();
      final sr = Rect.fromLTRB(
        cork.dx - .075 * fu,
        cork.dy - .19 * fu,
        cork.dx + .075 * fu,
        cork.dy,
      );
      canvas.drawPath(skirt, Paint()..shader = cylinder(sr.left, sr.right));
      final vane = Paint()
        ..strokeWidth = max(.4, fu * .005)
        ..color = m[2];
      for (final f in [-.5, 0.0, .5]) {
        canvas.drawLine(
          Offset(cork.dx + f * .035 * fu, cork.dy - .01 * fu),
          Offset(cork.dx + f * .075 * fu, cork.dy - .19 * fu),
          vane,
        );
      }
      canvas.drawLine(
        Offset(sr.left, sr.top),
        Offset(sr.right, sr.top),
        Paint()
          ..strokeWidth = max(.6, fu * .01)
          ..color = m[0],
      );
      canvas.drawCircle(
        cork,
        .04 * fu,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.4, -.4),
            colors: [tone(Colors.white), m[1], m[2]],
          ).createShader(Rect.fromCircle(center: cork, radius: .04 * fu)),
      );
    case TrophyFinial.star:
      final c = base - Offset(0, .08 * fu);
      final star = Path();
      for (int i = 0; i < 10; i++) {
        final r = (i.isEven ? .08 : .034) * fu;
        final a = -pi / 2 + i * pi / 5;
        final p = c + Offset(cos(a), sin(a)) * r;
        i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
      }
      star.close();
      canvas.drawPath(
        star,
        Paint()..shader = cylinder(c.dx - .08 * fu, c.dx + .08 * fu),
      );
      canvas.drawPath(
        star,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(.4, fu * .005)
          ..color = m[2],
      );
    case TrophyFinial.flame:
      final b = base - Offset(0, .01 * fu);
      final flame = Path()
        ..moveTo(b.dx, b.dy)
        ..cubicTo(
          b.dx - .09 * fu,
          b.dy - .06 * fu,
          b.dx - .02 * fu,
          b.dy - .14 * fu,
          b.dx,
          b.dy - .2 * fu,
        )
        ..cubicTo(
          b.dx + .02 * fu,
          b.dy - .14 * fu,
          b.dx + .09 * fu,
          b.dy - .06 * fu,
          b.dx,
          b.dy,
        )
        ..close();
      canvas.drawPath(
        flame,
        Paint()..shader = cylinder(b.dx - .09 * fu, b.dx + .09 * fu),
      );
      canvas.drawPath(
        flame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(.4, fu * .005)
          ..color = m[2],
      );
  }
}

/// A trophy as a widget.
class TrophyView extends StatelessWidget {
  final Trophy trophy;
  final bool dim;
  const TrophyView(this.trophy, {super.key, this.dim = false});

  @override
  Widget build(BuildContext context) =>
      // Fills the box it is given; give it a bounded size.
      CustomPaint(
        painter: _TrophyPainter(trophy, dim),
        child: const SizedBox.expand(),
      );
}

class _TrophyPainter extends CustomPainter {
  final Trophy trophy;
  final bool dim;
  const _TrophyPainter(this.trophy, this.dim);

  @override
  void paint(Canvas canvas, Size size) =>
      paintTrophy(canvas, Offset.zero & size, trophy, dim: dim);

  @override
  bool shouldRepaint(_TrophyPainter old) =>
      old.trophy != trophy || old.dim != dim;
}
