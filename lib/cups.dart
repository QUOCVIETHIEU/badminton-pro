import 'dart:math';
import 'forge.dart';
import 'model.dart';

/// The cups and medals of the game, as they come out of the forge. The tier
/// of an event picks the design; its id picks the enamel, the number of
/// flutes, the way they turn and small differences in build.

const _enamels = [
  Stuff.ruby,
  Stuff.sapphire,
  Stuff.emerald,
  Stuff.amethyst,
  Stuff.turquoise,
];

/// Stable across runs, unlike String.hashCode.
int cupHash(String id) {
  var h = 17;
  for (final c in id.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  // Stirred, so that ids which differ in one digit give unlike cups.
  for (var k = 0; k < 3; k++) {
    h = ((h ^ (h >> 13)) * 0x6a6d + 0x3c6f) & 0x7fffffff;
  }
  return h ^ (h >> 11);
}

Stuff cupEnamel(String id) => _enamels[(cupHash(id) >> 3) % _enamels.length];

P _polar(double a, double r, double z) => P(cos(a) * r, sin(a) * r, z);

/// The cup of event [id] of [tier].
Cast castCup(String id, String tier) {
  final h = cupHash(id);
  double vary(int salt, double spread) =>
      1 + spread * (((h >> salt) & 0xff) / 255 * 2 - 1);
  final c = _Cup(
    gem: cupEnamel(id),
    pick: h % 4,
    turn: (h >> 7).isEven ? 1 : -1,
    w: vary(5, .08),
    s: vary(11, .07),
  );
  switch (tier) {
    case 'Club':
      c.club();
    case 'District':
      c.district();
    case 'Province':
      c.province();
    case 'ClubNationals':
      c.amphora();
    case 'JuniorU17':
      c.ribbons(star: true);
    case 'JuniorU19':
      c.ribbons(star: false);
    case 'National':
      c.urn();
    case 'NationalGames':
      c.torch();
    case 'Future':
      c.blades();
    case 'Series':
      c.halo();
    case 'Challenge':
      c.talon();
    case 'Lift100':
      c.bowl();
    case 'Lift300':
      c.gadroon();
    case 'Lift500':
      c.twist();
    case 'Lift750':
      c.nightfall();
    case 'Crown':
      c.crowned();
    case 'Finals':
      c.obelisk();
    case 'Continental':
      c.eagle();
    case 'Intercontinental':
      c.orbits();
    case 'World':
      c.world();
    case 'Games':
      c.flame();
    default:
      c.club();
  }
  return c.f.cast();
}

class _Cup {
  _Cup({
    required this.gem,
    required this.pick,
    required this.turn,
    required this.w,
    required this.s,
  });
  final Forge f = Forge();
  final Stuff gem;
  final int pick;
  final double turn, w, s;

  // --- Parts shared by the designs. ---

  /// A plinth of [n] sides from [low] to [high], with a metal edge above and
  /// below and a plate on the front. [n] 0 is round.
  void plinth(
    double low,
    double high,
    double r,
    Stuff body,
    Stuff trim, {
    int n = 8,
    bool plate = true,
  }) {
    final shape = n == 0 ? null : block(n);
    final round = n == 0 ? 72 : n * (n < 6 ? 16 : 10);
    final t = (high - low) * .13;
    f.lathe(
      [
        (r * 1.10, low, true),
        (r * 1.10, low + t, true),
        (r * 1.04, low + 1.7 * t, true),
        (r, low + 1.9 * t, true),
      ],
      trim,
      round: round,
      shape: shape,
    );
    f.lathe(
      [(r, low + 1.9 * t, true), (r * .95, high - 1.5 * t, true)],
      body,
      round: round,
      shape: shape,
      deep: .4,
    );
    f.lathe(
      [
        (r * .95, high - 1.5 * t, true),
        (r * 1.01, high - 1.2 * t, true),
        (r * 1.01, high - .5 * t, true),
        (r * .94, high, true),
        (0, high, true),
      ],
      trim,
      round: round,
      shape: shape,
      deep: .3,
    );
    if (!plate) return;
    final z = (low + high) / 2, tall = (high - low) * .25;
    final on = n == 0 ? r * .975 : r * .975;
    if (n == 0) return;
    final wide = min(r * tan(pi / n) * .80, r * .62);
    f.on(
      .05,
      () => f.moved((p) => p + P(0, on, z), () {
        f.facets(_plate(wide, tall, .014), trim, const P(0, -.2));
        f.raised += .02;
        f.facets(
          _plate(wide * .88, tall * .72, .017),
          trim.satin,
          const P(0, -.2),
        );
        f.raised -= .02;
      }),
    );
  }

  /// A plate with cut corners, standing out by [deep].
  static List<(P, P, P)> _plate(double w, double h, double deep) {
    final k = h * .5;
    final rim = [
      P(-w + k, 0, h), P(w - k, 0, h), P(w, 0, h - k), P(w, 0, -h + k), //
      P(w - k, 0, -h), P(-w + k, 0, -h), P(-w, 0, -h + k), P(-w, 0, h - k),
    ];
    P top(P p) => P(p.x - p.x.sign * .008, deep, p.z - p.z.sign * .008);
    return [
      for (var i = 0; i < 8; i++) ...[
        (rim[i], rim[(i + 1) % 8], top(rim[i])),
        (rim[(i + 1) % 8], top(rim[i]), top(rim[(i + 1) % 8])),
        (top(rim[i]), top(rim[(i + 1) % 8]), P(0, deep)),
      ],
    ];
  }

  /// A handle through [way] on both sides, [wide] from front to back.
  void handles(
    List<P> way,
    double Function(double t) wide,
    double Function(double t) thick,
    Stuff stuff, {
    double edge = 1,
    int long = 36,
  }) => f.twice(
    () => f.drawn(
      (t) => smooth(way, t),
      (_) => const P(0, 1),
      wide,
      thick,
      stuff,
      long: long,
      round: 12,
      edge: edge,
    ),
  );

  /// A band of enamel between two rings on a side of radius [r] at [z].
  void band(double r, double z, double high, Stuff rings, Stuff enamel) {
    f.lathe(
      [
        (r + .004, z - high / 2, true),
        (r + .010, z, false),
        (r + .004, z + high / 2, true),
      ],
      enamel,
      deep: .2,
    );
    f.hoop(z - high / 2, r + .008, .011, rings);
    f.hoop(z + high / 2, r + .008, .011, rings);
  }

  /// Stones all round.
  void stones(double r, double z, int n, double size, Stuff a, [Stuff? b]) {
    for (var k = 0; k < n; k++) {
      final t = pi / 2 + k * 2 * pi / n;
      f.on(
        .03,
        () => f.gem(
          _polar(t, r, z),
          _polar(t, 1, 0),
          size,
          b == null || k.isEven ? a : b,
        ),
      );
    }
  }

  /// A round shield on the front at [at] with a shuttlecock in relief.
  void shield(P at, double r, Stuff rim, Stuff field, {double lean = 0}) {
    f.on(
      .06,
      () => f.facing(at, lean: lean, () {
        f.moved((p) => P(p.x, p.z, -p.y), () {
          f.lathe(
            [
              (r * .96, -r * .5, true),
              (r, 0, false),
              (r * 1.0, r * .10, false),
              (r * .93, r * .17, false),
              (r * .84, r * .10, true),
            ],
            rim,
            round: 48,
          );
          f.lathe(
            [
              (r * .84, r * .10, true),
              (r * .5, r * .13, false),
              (0, r * .14, true),
            ],
            field,
            round: 48,
            deep: 0,
          );
        });
        for (var k = 0; k < 24; k++) {
          final a = k * pi / 12;
          f.ball(
            P(cos(a) * r * .925, r * .16, sin(a) * r * .925),
            r * .045,
            rim,
            round: 8,
          );
        }
        f.on(.05, () => relief(P(0, r * .13, 0), r * 1.12, rim));
      }),
    );
  }

  /// A leaning shuttlecock in low relief on a face toward y.
  void relief(P at, double high, Stuff stuff) => f.moved((p) {
    const a = -.62;
    return P(
          p.x * cos(a) - p.z * sin(a),
          p.y * .34,
          p.x * sin(a) + p.z * cos(a),
        ) +
        at;
  }, () => f.shuttle(P(0, 0, -high / 2), high, stuff, stuff));

  /// A crown [r] wide standing on [z].
  void crown(double z, double r, Stuff metal, Stuff big, Stuff small) {
    final high = r * .46;
    f.lathe(
      [
        (r * .93, z, true),
        (r, z, true),
        (r * 1.02, z + high, true),
        (r * .95, z + high, true),
        (r * .93, z, true),
      ],
      metal.satin,
      deep: .3,
    );
    f.hoop(z, r, r * .055, metal);
    f.hoop(z + high, r * 1.02, r * .055, metal);
    const points = 8;
    for (var k = 0; k < points; k++) {
      final a = pi / 2 + k * 2 * pi / points;
      final out = _polar(a, 1, 0), side = _polar(a + pi / 2, 1, 0);
      final tall = k.isEven ? 1.05 : .72;
      P way(double t) =>
          out * (r * (1.0 + .20 * t * t)) + P(0, 0, z + high + r * tall * t);
      f.drawn(
        way,
        (_) => side,
        (t) => r * (.36 * pow(1 - t, 1.5) + .035),
        (t) => r * .045,
        metal,
        long: 12,
        round: 10,
      );
      f.ball(way(1.04), r * (k.isEven ? .105 : .08), metal, round: 16);
      f.gem(
        way(.20) + out * (r * .04),
        out,
        r * (k.isEven ? .145 : .10),
        k.isEven ? big : small,
        tall: 1.25,
      );
      f.gem(
        out * (r * 1.02) + P(0, 0, z + high * .5),
        out,
        r * .13,
        k.isEven ? small : big,
      );
    }
  }

  /// A pair of wings with their roots at [root], the longest feather [size].
  void wings(
    P root,
    double size,
    Stuff stuff, {
    Stuff? under,
    double lift = 0,
  }) {
    f.twice(() {
      void row(int n, double from, double to, double long, double y, Stuff m) {
        for (var k = 0; k < n; k++) {
          final q = k / (n - 1);
          final a = from + (to - from) * q + lift;
          final l = size * long * (1 - .52 * pow(q, 1.25));
          // The shoulder of the wing, from which the feathers hang out.
          final at =
              root +
              P(
                size * (.16 * sin(q * pi) + .05),
                y - .010 * k,
                size * (.24 * (1 - q)),
              );
          final dir = P(cos(a), 0, sin(a)), up = P(-sin(a), 0, cos(a));
          f.drawn(
            (t) =>
                at +
                dir * (l * t) +
                up * (l * .26 * t * t) +
                P(0, -size * .12 * t * t),
            (_) => up,
            (t) =>
                size *
                (.036 + .058 * sin(pi * pow(t, .9) * .72)) *
                pow(max(0.0, 1 - pow(t, 9)), .5),
            (t) => size * .016 * (1 - .4 * t),
            m,
            long: 14,
            round: 10,
            edge: 1.5,
          );
        }
      }

      row(10, 1.22, -.30, 1, -size * .05, stuff);
      f.on(.02, () => row(8, 1.16, -.16, .64, size * .0, under ?? stuff));
      f.on(.04, () => row(6, 1.08, .0, .36, size * .05, stuff));
      // The leading edge.
      f.drawn(
        (t) => smooth([
          root + P(-size * .04, size * .05, -size * .14),
          root + P(size * .06, size * .06, size * .08),
          root + P(size * .10, size * .03, size * .30),
          root + P(size * .20, -size * .02, size * .52),
        ], t),
        (_) => const P(0, 1),
        (t) => size * .055 * (1 - .75 * t) + .002,
        (t) => size * .050 * (1 - .75 * t) + .002,
        stuff,
        long: 16,
        round: 10,
      );
    });
  }

  /// A globe of rings round a ball.
  void globe(P at, double r, Stuff rings, Stuff ball, {Stuff? land}) {
    f.ball(at, r * .80, ball, round: 36);
    f.moved((p) => p + at, () {
      for (var k = 0; k < 4; k++) {
        final a = k * pi / 4, x = _polar(a, 1, 0);
        f.wheel(
          (t) => x * (cos(t) * r) + P(0, 0, sin(t) * r),
          r * .030,
          rings,
          round: 56,
          sides: 8,
        );
      }
      for (final z in [-.5, .0, .5]) {
        f.hoop(
          r * z,
          r * sqrt(1 - z * z),
          r * (z == 0 ? .050 : .028),
          rings,
          round: 56,
        );
      }
      // The path of the sun, leaning.
      f.wheel(
        (t) => P(cos(t) * r * 1.10, sin(t) * r * 1.0, cos(t) * r * .46),
        r * .045,
        land ?? rings,
        round: 64,
        flat: 1.6,
      );
    });
  }

  /// Tongues of fire [high] tall from a hearth [r] wide at [z].
  void fire(double z, double r, double high, Stuff stuff, Stuff heart) {
    void tongue(
      double a,
      double from,
      double tall,
      double wide,
      Stuff m,
      double bend,
    ) {
      final out = _polar(a, 1, 0), side = _polar(a + pi / 2, 1, 0);
      f.drawn(
        (t) =>
            out * (from * (1 - .30 * t) + r * .20 * sin(pi * t)) +
            side * (turn * bend * r * sin(2.0 * pi * t) * .5 * (.3 + t)) +
            P(0, 0, z + tall * t),
        (t) => side * cos(t * 1.5) + out * (turn * sin(t * 1.5)),
        (t) => wide * pow(sin(pi * (.14 + .86 * pow(t, .55))), 1.25) + .001,
        (t) => wide * .36 * sin(pi * (.12 + .88 * pow(t, .7))) + .001,
        m,
        long: 22,
        round: 12,
        edge: 1.35,
      );
    }

    tongue(pi / 2, 0, high, r * .40, heart, 1.1);
    for (var k = 0; k < 5; k++) {
      tongue(
        pi / 2 + .6 + k * 2 * pi / 5,
        r * .50,
        high * (const [.90, .66, .80, .70, .84][k]),
        r * .31,
        stuff,
        1.5,
      );
    }
    for (var k = 0; k < 7; k++) {
      tongue(
        pi / 2 + k * 2 * pi / 7,
        r * .84,
        high * (const [.40, .56, .36, .50, .42, .54, .46][k]),
        r * .22,
        k.isEven ? stuff : heart,
        1.2,
      );
    }
  }

  /// [n] flutes that turn by [twist] over the height, sunk [deep], and run
  /// out toward [low] and [high].
  Flutes flutes(
    int n,
    double deep,
    double low,
    double high, [
    double twist = 0,
  ]) => Flutes(n + 2 * (pick - 1), deep, low, high, twist * turn);

  // --- The designs. ---

  /// A small bronze goblet on wood.
  void club() {
    plinth(0, .20, .25, Stuff.wood, Stuff.bronze, n: 8);
    f.lathe([
      (.19, .20, true),
      (.19, .225, true),
      (.13, .26, false),
      (.055, .33, false),
      (.042, .40 * s, true),
    ], Stuff.bronze);
    f.ball(P(0, 0, .435 * s), .062, Stuff.bronze);
    f.hoop(.435 * s, .060, .012, Stuff.gold);
    final b = .47 * s;
    f.lathe(
      [
        (.04, b, false),
        (.12 * w, b + .05, false),
        (.20 * w, b + .15, false),
        (.225 * w, b + .29, false),
        (.265 * w, b + .46, true),
        (.275 * w, b + .475, false),
        (.262 * w, b + .485, true),
      ],
      Stuff.bronze,
      flutes: flutes(12, .035, b, b + .22),
    );
    bore(.262 * w, b + .485, .215 * w, .36, Stuff.goldSatin);
    f.hoop(b + .255, .224 * w, .010, Stuff.gold);
    shield(P(0, .225 * w, b + .33), .095, Stuff.gold, gem, lean: .10);
    handles(
      [
        P(.17 * w, 0, b + .12),
        P(.27 * w, 0, b + .08),
        P(.36 * w, 0, b + .15),
        P(.395 * w, 0, b + .28),
        P(.36 * w, 0, b + .41),
        P(.29 * w, 0, b + .44),
        P(.235 * w, 0, b + .38),
      ],
      (t) => .026 + .010 * sin(pi * t),
      (t) => .016 + .014 * sin(pi * t),
      Stuff.bronze,
    );
  }

  /// The inside of a bowl, from its rim down.
  void bore(double r, double z, double belly, double deep, Stuff stuff) =>
      f.lathe(
        [
          (r, z, true),
          (r * .96, z - .012, false),
          (belly, z - deep * .5, false),
          (belly * .55, z - deep * .9, false),
          (0, z - deep, true),
        ],
        stuff,
        inside: false,
        step: .06,
        deep: 1.1,
      );

  /// Cut in hard faces, with angular arms.
  void district() {
    plinth(0, .18, .27, Stuff.wood, Stuff.bronze, n: 6);
    final six = block(6, 60);
    f.lathe(
      [
        (.20, .18, true),
        (.16, .24, true),
        (.050, .30, true),
        (.040, .41, true),
        (.085, .46, true),
        (.045, .51, true),
      ],
      Stuff.bronze,
      round: 60,
      shape: six,
    );
    f.lathe(
      [
        (.045, .51, true),
        (.185 * w, .64, true),
        (.235 * w, .82, true),
        (.215 * w, .87, true),
        (.285 * w, 1.06, true),
        (.262 * w, 1.06, true),
        (.19 * w, .88, true),
        (0, .70, true),
      ],
      Stuff.bronze,
      round: 60,
      shape: six,
    );
    f.hoop(.845, .222 * w, .016, Stuff.gold, round: 60, shape: six);
    f.on(
      .02,
      () => f.hoop(1.064, .274 * w, .015, Stuff.gold, round: 60, shape: six),
    );
    // Arms with hard corners.
    f.twice(() {
      final way = [
        P(.18 * w, 0, .665),
        P(.37 * w, 0, .700),
        P(.435 * w, 0, .88),
        P(.38 * w, 0, 1.005),
        P(.255 * w, 0, 1.00),
      ];
      const thick = [.024, .030, .036, .030, .022];
      for (var i = 0; i < 4; i++) {
        f.drawn(
          (t) => way[i].mix(way[i + 1], t),
          (_) => const P(0, 1),
          (t) => (thick[i] + (thick[i + 1] - thick[i]) * t) * 1.15,
          (t) => thick[i] + (thick[i + 1] - thick[i]) * t,
          Stuff.bronze,
          long: 4,
          round: 8,
        );
      }
      for (var i = 1; i < 4; i++) {
        f.on(
          .02,
          () => f.ball(way[i], thick[i] * 1.16, Stuff.bronze, round: 20),
        );
      }
    });
    f.on(.08, () {
      f.facing(P(0, .208 * w, .735), lean: -.27, () {
        f.star(const P(0, 0), .105, .040, Stuff.gold);
        f.gem(const P(0, .034), const P(0, 1), .034, gem);
      });
    });
  }

  /// A lidded bronze and gold cup with a shuttlecock on top.
  void province() {
    plinth(0, .17, .255, Stuff.wood, Stuff.gold, n: 8);
    f.lathe([
      (.19, .17, true),
      (.19, .19, true),
      (.11, .23, false),
      (.045, .30, false),
      (.040, .36, true),
    ], Stuff.bronze);
    f.lathe([
      (.04, .36, true),
      (.075, .385, false),
      (.04, .41, true),
    ], Stuff.gold);
    f.lathe(
      [
        (.04, .41, false),
        (.15 * w, .46, false),
        (.245 * w, .58, false),
        (.255 * w, .70, false),
        (.215 * w, .82, false),
        (.245 * w, .90, true),
      ],
      Stuff.bronze,
      flutes: flutes(16, .03, .40, .64, .4),
    );
    band(.235 * w, .775, .055, Stuff.gold, gem);
    f.hoop(.90, .245 * w, .017, Stuff.gold);
    f.lathe(
      [
        (.235 * w, .90, true),
        (.215 * w, .945, false),
        (.12, .99, false),
        (.05, 1.02, false),
        (.045, 1.05, true),
        (0, 1.055, true),
      ],
      Stuff.bronze,
      flutes: flutes(16, .02, .90, 1.03),
    );
    f.shuttle(const P(0, 0, 1.04), .30, Stuff.gold, Stuff.goldSatin, band: gem);
    scroll(.225 * w, .56, .86, .16, Stuff.gold);
    shield(P(0, .245 * w, .615), .085, Stuff.gold, Stuff.goldSatin, lean: -.05);
  }

  /// Handles that curl at both ends, from [low] to [high] on a side [r] out.
  void scroll(double r, double low, double high, double out, Stuff stuff) {
    final mid = (low + high) / 2, tall = high - low;
    handles(
      [
        P(r + out * .36, 0, low + tall * .20),
        P(r + out * .20, 0, low + tall * .10),
        P(r + out * .30, 0, low - tall * .04),
        P(r + out * .75, 0, low + tall * .06),
        P(r + out, 0, mid),
        P(r + out * .95, 0, high),
        P(r + out * .50, 0, high + tall * .16),
        P(r + out * .08, 0, high + tall * .02),
        P(r + out * .22, 0, high - tall * .16),
        P(r + out * .46, 0, high - tall * .06),
      ],
      (t) => .016 + .022 * sin(pi * t),
      (t) => .013 + .017 * sin(pi * t),
      stuff,
      long: 48,
    );
    f.twice(() {
      f.ball(P(r + out * .36, 0, low + tall * .20), .022, stuff, round: 14);
      f.ball(P(r + out * .46, 0, high - tall * .06), .022, stuff, round: 14);
      // Where it meets the cup.
      f.ball(P(r + out * .06, 0, high + tall * .02), .020, stuff, round: 14);
      f.ball(P(r + out * .12, 0, low), .020, stuff, round: 14);
    });
  }

  /// A tall silver vase whose flutes turn round it.
  void amphora() {
    plinth(0, .17, .235, Stuff.onyx, Stuff.silver, n: 8);
    f.lathe([
      (.175, .17, true),
      (.17, .20, false),
      (.07, .255, false),
      (.055, .30, true),
    ], Stuff.silver);
    f.hoop(.305, .058, .018, Stuff.gold);
    f.lathe(
      [
        (.055, .31, true),
        (.12 * w, .42, false),
        (.215 * w, .62, false),
        (.225 * w, .76, false),
        (.155 * w, .91, false),
        (.105 * w, .99, false),
        (.115 * w, 1.06, false),
        (.175 * w, 1.14, true),
      ],
      Stuff.silver,
      flutes: flutes(9, .045, .31, .97, 1.5),
    );
    bore(.175 * w, 1.14, .10 * w, .22, Stuff.goldSatin);
    f.hoop(1.14, .172 * w, .012, Stuff.gold);
    f.hoop(.99, .108 * w, .014, Stuff.gold);
    handles(
      [
        P(.205 * w, 0, .72),
        P(.285 * w, 0, .80),
        P(.315 * w, 0, .93),
        P(.285 * w, 0, 1.06),
        P(.205 * w, 0, 1.12),
        P(.125 * w, 0, 1.075),
      ],
      (t) => .018 + .016 * sin(pi * t),
      (t) => .014 + .013 * sin(pi * t),
      Stuff.gold,
    );
    shield(P(0, .218 * w, .69), .088, Stuff.gold, gem);
  }

  /// Ribbons of metal that rise round each other and carry a star or a
  /// shuttlecock.
  void ribbons({required bool star}) {
    plinth(0, .17, .25, Stuff.onyx, star ? Stuff.silver : Stuff.ice, n: 6);
    f.lathe([
      (.19, .17, true),
      (.18, .20, false),
      (.10, .225, false),
      (0, .24, true),
    ], star ? Stuff.silver : Stuff.ice);
    final m = star
        ? [Stuff.silver, gem, Stuff.silver]
        : [Stuff.ice, Stuff.gold, gem];
    for (var k = 0; k < 3; k++) {
      final a = k * 2 * pi / 3 + .5;
      P way(double t) => _polar(
        a + turn * 3.4 * t,
        .155 - .105 * sin(pi * min(1, t * 1.08)) + .125 * t * t,
        .20 + .72 * t,
      );
      f.drawn(
        way,
        (t) => _polar(a + turn * (3.4 * t + 1.45), .75, .9),
        (t) => .078 * sin(pi * (.16 + .84 * t)) + .002,
        (t) => .013,
        m[k],
        long: 40,
        edge: .8,
      );
    }
    if (star) {
      f.lathe(
        [
          (0, .70, true),
          (.050, .76, false),
          (.022, .84, false),
          (.016, .99, true),
        ],
        Stuff.gold,
        round: 32,
      );
      f.star(const P(0, 0, 1.07), .235, .075, Stuff.gold);
      f.gem(const P(0, .060, 1.07), const P(0, 1), .045, gem);
      f.gem(const P(0, -.060, 1.07), const P(0, -1), .045, gem);
    } else {
      f.shuttle(const P(0, 0, .76), .46, Stuff.ice, Stuff.gold, band: gem);
    }
  }

  /// A lidded golden urn in laurel.
  void urn() {
    plinth(0, .17, .275, Stuff.onyx, Stuff.gold, n: 8);
    f.lathe([
      (.20, .17, true),
      (.20, .195, true),
      (.12, .235, false),
      (.05, .29, false),
      (.045, .33, true),
    ], Stuff.gold);
    f.lathe([(.045, .33, true), (.085, .36, false), (.045, .39, true)], gem);
    f.lathe(
      [
        (.05, .39, false),
        (.17 * w, .43, false),
        (.265 * w, .55, false),
        (.285 * w, .68, false),
        (.245 * w, .82, false),
        (.20 * w, .89, false),
        (.225 * w, .95, true),
      ],
      Stuff.gold,
      flutes: flutes(18, .028, .385, .60),
    );
    band(.212 * w, .88, .045, Stuff.gold, gem);
    f.hoop(.95, .225 * w, .018, Stuff.gold);
    f.lathe(
      [
        (.215 * w, .955, true),
        (.20 * w, 1.0, false),
        (.12 * w, 1.055, false),
        (.05, 1.09, true),
        (.075, 1.11, false),
        (.035, 1.135, true),
        (0, 1.14, true),
      ],
      Stuff.gold,
      flutes: flutes(18, .022, .955, 1.085),
    );
    f.shuttle(const P(0, 0, 1.12), .26, Stuff.gold, Stuff.goldSatin, band: gem);
    scroll(.24 * w, .58, .90, .19, Stuff.gold);
    wreath(.285 * w, .66, .155, Stuff.gold);
    shield(P(0, .287 * w, .665), .080, Stuff.gold, gem);
  }

  /// Two branches of laurel up the front of a belly of radius [r].
  void wreath(double r, double z, double size, Stuff stuff) {
    f.twice(
      () => f.laurel(
        (t) {
          final a = -pi / 2 + .12 + 2.5 * t;
          final x = cos(a) * size, y = sin(a) * size;
          return P(x, sqrt(max(.01, r * r - x * x)) + .012, z + y);
        },
        (t) => const P(.15, 1),
        7,
        size * .46,
        stuff,
      ),
    );
  }

  /// A torch of gold.
  void torch() {
    plinth(0, .15, .25, Stuff.onyx, Stuff.gold, n: 6);
    f.lathe([
      (.19, .15, true),
      (.18, .18, false),
      (.075, .22, false),
      (.050, .27, true),
    ], Stuff.gold);
    f.lathe(
      [
        (.050, .27, true),
        (.070, .45, false),
        (.120 * w, .70, false),
        (.165 * w, .80, true),
      ],
      Stuff.goldSatin,
      flutes: flutes(12, .07, .27, .80, .5),
    );
    for (final (z, r) in [(.28, .056), (.47, .080)]) {
      f.hoop(z, r, .015, Stuff.gold);
    }
    band(.097 * w, .585, .05, Stuff.gold, gem);
    f.lathe(
      [
        (.165 * w, .80, true),
        (.215 * w, .83, false),
        (.245 * w, .90, true),
        (.225 * w, .90, true),
        (.10, .85, true),
        (0, .85, true),
      ],
      Stuff.gold,
      flutes: flutes(12, .03, .79, .91),
    );
    fire(.84, .20, .56, Stuff.gold, gem);
    handles(
      [
        P(.065, 0, .36),
        P(.15, 0, .38),
        P(.215, 0, .50),
        P(.215, 0, .66),
        P(.135, 0, .735),
      ],
      (t) => .018 + .022 * sin(pi * t),
      (t) => .013 + .016 * sin(pi * t),
      Stuff.gold,
    );
  }

  /// A column of platinum blades.
  void blades() {
    plinth(0, .15, .245, Stuff.steel, Stuff.ice, n: 6);
    f.lathe([(.20, .15, true), (.19, .175, false), (0, .20, true)], Stuff.ice);
    final n = 4 + pick % 2;
    for (var k = 0; k < n; k++) {
      final a = k * 2 * pi / n;
      P out(double t) => _polar(a + turn * 2.1 * t, 1, 0);
      double r(double t) =>
          .135 - .075 * sin(pi * pow(t, .8)) + .09 * pow(t, 3);
      f.drawn(
        (t) => out(t) * r(t) + P(0, 0, .17 + .74 * t),
        out,
        (t) => (.085 - .040 * sin(pi * t)) * (1 - .86 * pow(t, 7)) * w,
        (t) => .019 * (1 - .6 * t),
        Stuff.ice,
        long: 36,
        edge: 1.3,
      );
    }
    f.on(
      -.06,
      () => f.drawn(
        (t) => P(0, 0, .18 + .62 * t),
        (_) => const P(1, 0),
        (t) => .040 - .016 * sin(pi * t),
        (t) => .040 - .016 * sin(pi * t),
        gem,
        long: 24,
        round: 20,
      ),
    );
    f.shuttle(const P(0, 0, .74), .42, Stuff.ice, gem, band: Stuff.gold);
  }

  /// A shuttlecock in a great ring.
  void halo() {
    plinth(0, .15, .25, Stuff.steel, Stuff.ice, n: 8);
    f.lathe([
      (.19, .15, true),
      (.18, .175, false),
      (.08, .21, false),
      (.05, .225, true),
      (0, .23, true),
    ], Stuff.ice);
    const at = P(0, 0, .66);
    final r = .375 * w;
    // Thick below and thin above, an edge all round.
    f.sheet(
      12,
      96,
      (u, v) {
        final a = v * 2 * pi - pi / 2, b = u * 2 * pi;
        final k = .5 - .5 * sin(a), t = .024 + .034 * k;
        final out = P(cos(a), 0, sin(a));
        final c = cos(b), q = sin(b);
        return at +
            out * (r + c.sign * pow(c.abs(), 1.5) * t) +
            P(0, q * (.030 + .045 * k));
      },
      Stuff.ice,
      core: (v) {
        final a = v * 2 * pi - pi / 2;
        return at + P(cos(a) * r, 0, sin(a) * r);
      },
    );
    f.wheel(
      (a) => at + P(cos(a) * r * .86, 0, sin(a) * r * .86),
      .011,
      Stuff.gold,
      round: 96,
    );
    f.moved(
      (p) =>
          P(
            p.x * cos(.42 * turn) + p.z * sin(.42 * turn),
            p.y,
            -p.x * sin(.42 * turn) + p.z * cos(.42 * turn),
          ) +
          at,
      () =>
          f.shuttle(const P(0, 0, -.26), .50, Stuff.ice, Stuff.gold, band: gem),
    );
    // Arms that hold it.
    f.twice(
      () => f.drawn(
        (t) => smooth([
          const P(.02, 0, .24),
          const P(.05, .0, .34),
          const P(.10, 0, .42),
          const P(.13, 0, .50),
        ], t),
        (_) => const P(0, 1),
        (t) => .030 * (1 - .8 * t),
        (t) => .016 * (1 - .7 * t),
        Stuff.gold,
      ),
    );
    for (var k = 0; k < 5; k++) {
      final a = pi / 2 + (k - 2) * .34;
      f.gem(
        at + P(cos(a) * r, .034, sin(a) * r),
        const P(0, 1),
        k == 2 ? .034 : .024,
        gem,
      );
    }
  }

  /// A black cup in the grip of platinum wings.
  void talon() {
    plinth(0, .16, .25, Stuff.onyx, Stuff.ice, n: 6);
    f.lathe([
      (.18, .16, true),
      (.17, .19, false),
      (.065, .25, false),
      (.048, .33, true),
    ], Stuff.ice);
    f.ball(const P(0, 0, .37), .060, gem);
    f.hoop(.37, .060, .012, Stuff.ice);
    f.lathe(
      [
        (.045, .41, true),
        (.14 * w, .47, false),
        (.205 * w, .62, false),
        (.215 * w, .78, false),
        (.25 * w, .96, true),
      ],
      Stuff.steel,
      flutes: flutes(8, .04, .41, .80, .7),
    );
    bore(.25 * w, .96, .20 * w, .36, Stuff.iceSatin);
    f.hoop(.96, .248 * w, .015, Stuff.ice);
    // Claws up the sides.
    for (var k = 0; k < 6; k++) {
      final a = pi / 6 + k * pi / 3;
      f.drawn(
        (t) => smooth([
          _polar(a, .05, .41),
          _polar(a, .165 * w, .47),
          _polar(a, .225 * w, .62),
          _polar(a, .222 * w, .80),
        ], t),
        (_) => _polar(a + pi / 2, 1, 0),
        (t) => .030 * (1 - t) + .002,
        (t) => .017 * (1 - t) + .002,
        Stuff.ice,
        long: 16,
        round: 8,
      );
    }
    wings(P(.215 * w, 0, .66), .40, Stuff.ice, under: Stuff.silver);
    shield(P(0, .218 * w, .71), .088, Stuff.ice, gem);
  }

  /// A wide silver bowl.
  void bowl() {
    plinth(0, .15, .25, Stuff.onyx, Stuff.silver, n: 8);
    f.lathe([
      (.20, .15, true),
      (.19, .18, false),
      (.08, .23, false),
      (.055, .30, false),
      (.075, .36, true),
    ], Stuff.silver);
    f.hoop(.30, .060, .016, Stuff.gold);
    f.lathe(
      [
        (.07, .36, false),
        (.22 * w, .41, false),
        (.335 * w, .53, false),
        (.365 * w, .66, false),
        (.395 * w, .74, true),
        (.405 * w, .755, false),
        (.39 * w, .765, true),
      ],
      Stuff.silver,
      flutes: flutes(20, .030, .36, .61),
    );
    bore(.39 * w, .765, .31 * w, .32, Stuff.goldSatin);
    band(.358 * w, .635, .040, Stuff.gold, gem);
    f.hoop(.76, .40 * w, .010, Stuff.gold);
    handles(
      [
        P(.33 * w, 0, .545),
        P(.42 * w, 0, .535),
        P(.495 * w, 0, .62),
        P(.505 * w, 0, .74),
        P(.455 * w, 0, .82),
        P(.375 * w, 0, .74),
      ],
      (t) => .022 + .022 * sin(pi * t),
      (t) => .016 + .016 * sin(pi * t),
      Stuff.silver,
    );
    f.shuttle(const P(0, 0, .50), .46, Stuff.silver, Stuff.gold, band: gem);
  }

  /// Silver with lobes and golden trim.
  void gadroon() {
    plinth(0, .16, .255, Stuff.onyx, Stuff.gold, n: 8);
    f.lathe(
      [
        (.20, .16, true),
        (.19, .19, false),
        (.075, .245, false),
        (.045, .32, true),
      ],
      Stuff.silver,
      flutes: flutes(12, .04, .165, .30),
    );
    f.lathe([
      (.045, .32, true),
      (.080, .355, false),
      (.045, .39, true),
    ], Stuff.gold);
    f.lathe(
      [
        (.05, .39, false),
        (.19 * w, .44, false),
        (.265 * w, .55, false),
        (.25 * w, .645, true),
      ],
      Stuff.gold,
      flutes: flutes(14, .05, .36, .68, .35),
    );
    f.hoop(.65, .250 * w, .016, Stuff.silver);
    f.lathe([
      (.245 * w, .65, false),
      (.218 * w, .78, false),
      (.225 * w, .90, false),
      (.285 * w, 1.03, true),
    ], Stuff.silver);
    bore(.285 * w, 1.03, .20 * w, .36, Stuff.goldSatin);
    f.hoop(1.03, .283 * w, .014, Stuff.gold);
    scroll(.245 * w, .60, .93, .18, Stuff.gold);
    shield(P(0, .216 * w, .815), .100, Stuff.gold, gem);
  }

  /// Gold that turns like a flame round itself.
  void twist() {
    plinth(0, .16, .25, Stuff.onyx, Stuff.gold, n: 8);
    f.lathe(
      [
        (.19, .16, true),
        (.185, .185, false),
        (.08, .24, false),
        (.046, .31, false),
        (.060, .38, true),
      ],
      Stuff.gold,
      flutes: flutes(10, .05, .17, .37, .6),
    );
    f.hoop(.38, .060, .018, gem);
    f.lathe(
      [
        (.06, .39, false),
        (.15 * w, .47, false),
        (.225 * w, .62, false),
        (.235 * w, .76, false),
        (.20 * w, .90, false),
        (.225 * w, .97, true),
      ],
      Stuff.gold,
      flutes: flutes(10, .050, .39, .95, 1.3),
    );
    f.hoop(.97, .225 * w, .018, Stuff.gold);
    stones(.243 * w, .97, 12, .020, gem);
    f.lathe(
      [
        (.215 * w, .975, true),
        (.19 * w, 1.02, false),
        (.08, 1.07, false),
        (.05, 1.10, true),
        (0, 1.105, true),
      ],
      Stuff.gold,
      flutes: flutes(10, .05, .975, 1.09, .5),
    );
    f.shuttle(const P(0, 0, 1.08), .33, Stuff.gold, gem, band: Stuff.gold);
    handles(
      [
        P(.16 * w, 0, .49),
        P(.29 * w, 0, .46),
        P(.385 * w, 0, .56),
        P(.40 * w, 0, .72),
        P(.335 * w, 0, .84),
        P(.325 * w, 0, .95),
        P(.37 * w, 0, 1.02),
        P(.325 * w, 0, 1.06),
        P(.255 * w, 0, 1.01),
        P(.215 * w, 0, .93),
      ],
      (t) => .018 + .024 * sin(pi * t),
      (t) => .014 + .018 * sin(pi * t),
      Stuff.gold,
      long: 52,
    );
  }

  /// Black steel in swooping golden blades.
  void nightfall() {
    plinth(0, .16, .26, Stuff.onyx, Stuff.gold, n: 6);
    f.lathe([
      (.19, .16, true),
      (.18, .19, false),
      (.07, .25, false),
      (.045, .36, true),
    ], Stuff.gold);
    f.lathe([
      (.045, .36, false),
      (.15 * w, .45, false),
      (.21 * w, .62, false),
      (.205 * w, .80, false),
      (.255 * w, 1.02, true),
    ], Stuff.steel);
    bore(.255 * w, 1.02, .19 * w, .40, Stuff.goldSatin);
    f.hoop(1.02, .253 * w, .016, Stuff.gold);
    for (var k = 0; k < 6; k++) {
      final a = k * pi / 3 + pi / 6;
      f.drawn(
        (t) => smooth([
          _polar(a, .05, .27),
          _polar(a + turn * .35, .125 * w, .40),
          _polar(a + turn * .95, .235 * w, .60),
          _polar(a + turn * 1.45, .232 * w, .82),
          _polar(a + turn * 1.75, .30 * w, 1.12),
        ], t),
        (t) => _polar(a + turn * 1.75 * t + pi / 2, 1, turn * -.5),
        (t) => .050 * sin(pi * (.12 + .86 * t)) + .002,
        (t) => .020 * sin(pi * (.15 + .83 * t)) + .002,
        Stuff.gold,
        long: 32,
        round: 10,
        edge: 1.35,
      );
    }
    stones(.262 * w, .965, 6, .026, gem);
    f.ball(const P(0, 0, .345), .055, gem);
    for (final (far, high, wide) in [(1.0, 1.0, 1.0), (.66, .72, .72)]) {
      f.raised = wide < 1 ? .05 : 0;
      handles(
        [
          P(.15 * w, 0, .46),
          P(.15 * w + .17 * far, 0, .47),
          P(.17 * w + .25 * far, 0, .50 + .22 * high),
          P(.20 * w + .22 * far, 0, .50 + .48 * high),
          P(.22 * w + .33 * far, 0, .50 + .76 * high),
        ],
        (t) => .016 * wide * sin(pi * (.2 + .78 * t)) + .002,
        (t) => .050 * wide * sin(pi * (.14 + .84 * pow(t, .8))) + .002,
        Stuff.gold,
        long: 40,
        edge: .7,
      );
      f.raised = 0;
    }
  }

  /// A great golden cup that wears a crown.
  void crowned() {
    plinth(0, .09, .32, Stuff.onyx, Stuff.gold, n: 8, plate: false);
    plinth(.09, .22, .265, Stuff.onyx, Stuff.gold, n: 8);
    f.lathe(
      [
        (.20, .22, true),
        (.19, .245, false),
        (.075, .295, false),
        (.05, .35, true),
      ],
      Stuff.gold,
      flutes: flutes(12, .05, .225, .34),
    );
    f.ball(const P(0, 0, .385), .062, gem);
    f.hoop(.385, .062, .013, Stuff.gold);
    f.lathe(
      [
        (.05, .42, false),
        (.18 * w, .46, false),
        (.265 * w, .58, false),
        (.265 * w, .70, false),
        (.225 * w, .82, false),
        (.25 * w, .91, true),
      ],
      Stuff.gold,
      flutes: flutes(16, .045, .40, .67, .5 * (pick - 1)),
    );
    band(.233 * w, .81, .060, Stuff.gold, gem);
    f.hoop(.91, .25 * w, .018, Stuff.gold);
    // A cushion of silk under the crown.
    f.lathe([
      (.235 * w, .91, true),
      (.190 * w, .945, false),
      (.10, .985, false),
      (0, .995, true),
    ], gem);
    f.on(.03, () => crown(.945, .212 * w, Stuff.gold, gem, Stuff.crystal));
    f.shuttle(const P(0, 0, 1.0), .33, Stuff.ice, Stuff.gold, band: gem);
    scroll(.235 * w, .56, .87, .20, Stuff.gold);
    wreath(.266 * w, .63, .125, Stuff.gold);
    f.gem(P(0, .268 * w, .63), const P(0, 1), .055, Stuff.crystal);
  }

  /// A tower of platinum ribbons for the last event of the year.
  void obelisk() {
    plinth(0, .08, .26, Stuff.onyx, Stuff.gold, n: 4, plate: false);
    plinth(.08, .20, .205, Stuff.onyx, Stuff.gold, n: 4);
    for (var k = 0; k < 4; k++) {
      final a = pi / 4 + k * pi / 2;
      f.drawn(
        (t) => _polar(
          a + turn * 1.7 * t,
          .135 - .085 * pow(t, .8) + .045 * sin(pi * t),
          .19 + .86 * t,
        ),
        (t) => _polar(a + turn * 1.7 * t + pi / 2, 1, 0),
        (t) => .092 * (1 - .62 * t),
        (t) => .016,
        k.isEven ? Stuff.ice : Stuff.gold,
        long: 40,
        edge: .8,
      );
    }
    f.drawn(
      (t) => P(0, 0, .19 + .80 * t),
      (_) => const P(1, 0),
      (t) => .085 - .050 * t,
      (t) => .085 - .050 * t,
      gem,
      long: 8,
      round: 24,
    );
    f.hoop(1.05, .066, .020, Stuff.gold);
    f.ball(const P(0, 0, 1.05), .055, Stuff.gold);
    f.shuttle(const P(0, 0, 1.06), .42, Stuff.gold, Stuff.ice, band: gem);
    f.twice(
      () => f.laurel(
        (t) => P(.12 + .17 * sin(t * 1.9), .02, .24 + .46 * t),
        (_) => const P(.1, 1),
        8,
        .10,
        Stuff.gold,
      ),
    );
  }

  /// A golden cup borne up on great wings.
  void eagle() {
    plinth(0, .08, .30, Stuff.onyx, Stuff.gold, n: 8, plate: false);
    plinth(.08, .20, .25, Stuff.onyx, Stuff.gold, n: 8);
    f.lathe([
      (.18, .20, true),
      (.17, .225, false),
      (.065, .28, false),
      (.05, .37, true),
    ], Stuff.gold);
    f.hoop(.335, .056, .016, gem);
    f.lathe(
      [
        (.05, .37, false),
        (.14 * w, .43, false),
        (.20 * w, .57, false),
        (.19 * w, .73, false),
        (.215 * w, .86, true),
      ],
      Stuff.gold,
      flutes: flutes(12, .035, .37, .62),
    );
    f.hoop(.86, .214 * w, .016, Stuff.gold);
    stones(.228 * w, .815, 10, .019, gem);
    f.lathe([
      (.205 * w, .865, true),
      (.18 * w, .91, false),
      (.07, .955, false),
      (0, .965, true),
    ], Stuff.gold);
    wings(
      P(.17 * w, 0, .60),
      .56,
      Stuff.gold,
      under: Stuff.goldSatin,
      lift: .06,
    );
    globe(const P(0, 0, 1.085), .135, Stuff.gold, gem);
    shield(P(0, .202 * w, .625), .100, Stuff.gold, gem);
  }

  /// Rings that cross round a globe.
  void orbits() {
    plinth(0, .15, .25, Stuff.steel, Stuff.gold, n: 8);
    f.lathe([
      (.18, .15, true),
      (.17, .175, false),
      (.06, .23, false),
      (.036, .36, false),
      (.050, .47, false),
      (.105, .545, true),
      (.09, .56, true),
    ], Stuff.gold);
    const at = P(0, 0, .74);
    globe(at, .215, Stuff.gold, Stuff.sapphire, land: Stuff.ice);
    for (final (a, m) in [(.50, Stuff.ice), (-.50, Stuff.gold)]) {
      P way(double t) {
        final x = cos(t) * .38, y = sin(t) * .34;
        // Leaning to the side and toward the eye.
        final z = x * sin(a) - y * .55;
        return at + P(x * cos(a), y * .84, z);
      }

      f.wheel(way, .019, m, round: 96, flat: 1.9);
      f.moved(
        (p) => p + way(.9 * turn + .6),
        () => f.ball(const P(0, 0), .045, gem),
      );
    }
    f.shuttle(const P(0, 0, .96), .30, Stuff.gold, Stuff.ice, band: gem);
  }

  /// Golden feathers open like a shuttlecock to carry the world.
  void world() {
    plinth(0, .08, .30, Stuff.onyx, Stuff.gold, n: 8, plate: false);
    plinth(.08, .21, .245, Stuff.emerald, Stuff.gold, n: 8);
    f.lathe([
      (.17, .21, true),
      (.175, .24, false),
      (.145, .30, false),
      (.10, .33, true),
      (0, .335, true),
    ], Stuff.goldSatin);
    f.hoop(.325, .105, .018, Stuff.ice);
    const n = 14;
    for (var k = 0; k < n; k++) {
      final a = (k + .5) * 2 * pi / n;
      final out = _polar(a, 1, 0), side = _polar(a + pi / 2, 1, 0);
      P way(double t) =>
          out * (.080 + .10 * t + .175 * t * t * t) + P(0, 0, .30 + .62 * t);
      f.drawn(
        way,
        (_) => side + out * .25,
        (t) => (.016 + .060 * _wide(t)) * pow(max(0.0, 1 - pow(t, 8)), .55),
        (t) => .011 * (1 - .4 * t),
        k.isEven ? Stuff.gold : Stuff.goldSatin,
        long: 20,
        round: 10,
        edge: 1.4,
      );
      f.raised = .02;
      f.drawn(
        (t) => way(t * .96) + out * .010,
        (_) => side,
        (t) => .010 * (1 - .7 * t),
        (t) => .012 * (1 - .7 * t),
        Stuff.gold,
        long: 12,
        round: 6,
      );
      f.raised = 0;
    }
    f.hoop(.49, .125, .013, Stuff.ice);
    f.hoop(.57, .145, .013, Stuff.ice);
    globe(
      const P(0, 0, 1.03),
      .225,
      Stuff.gold,
      Stuff.sapphire,
      land: Stuff.ice,
    );
  }

  static double _wide(double t) {
    final x = ((t - .15) / .5).clamp(0.0, 1.0);
    return x * x * (3 - 2 * x);
  }

  /// A flame in a golden bowl, in laurel.
  void flame() {
    plinth(0, .08, .30, Stuff.onyx, Stuff.gold, n: 0, plate: false);
    plinth(.08, .19, .245, Stuff.ruby, Stuff.gold, n: 0, plate: false);
    stones(.240, .137, 12, .024, Stuff.crystal);
    f.lathe(
      [
        (.18, .19, true),
        (.17, .215, false),
        (.07, .27, false),
        (.048, .36, false),
        (.08, .43, true),
      ],
      Stuff.gold,
      flutes: flutes(12, .05, .20, .42, .4),
    );
    f.hoop(.345, .055, .018, Stuff.ruby);
    f.lathe(
      [
        (.08, .43, false),
        (.20, .47, false),
        (.29, .58, false),
        (.305, .68, true),
        (.285, .68, true),
        (.15, .60, true),
        (0, .60, true),
      ],
      Stuff.gold,
      flutes: flutes(20, .030, .43, .62),
    );
    f.hoop(.68, .297, .016, Stuff.gold);
    band(.303, .635, .042, Stuff.gold, Stuff.ruby);
    fire(.60, .25, .74, Stuff.gold, Stuff.ruby);
    f.twice(
      () => f.laurel(
        (t) => P(.10 + .36 * sin(t * 1.75), .0, .36 + .66 * t),
        (_) => const P(.12, 1),
        10,
        .125,
        Stuff.gold,
      ),
    );
    shield(const P(0, .292, .55), .080, Stuff.gold, Stuff.ruby, lean: -.25);
  }
}

/// The medal for [place] 1, 2 or 3, hanging on its ribbon.
Cast castMedal(int place) {
  final metal = [Stuff.gold, Stuff.silver, Stuff.bronze][place - 1];
  final silk = [0xffc8102e, 0xff1f56c4, 0xff15824f][place - 1];
  final c = _Cup(gem: Stuff.ruby, pick: 0, turn: 1, w: 1, s: 1), f = c.f;
  const r = .30;
  // Two bands of silk that come down to the clasp, woven in stripes.
  const white = 0xffffffff;
  for (final side in [1.0, -1.0]) {
    for (final (a, b, color) in [
      (-1.0, -.76, silk),
      (-.76, -.56, white),
      (-.56, .56, silk),
      (.56, .76, white),
      (.76, 1.0, silk),
    ]) {
      for (final back in [false, true]) {
        f.on(
          side < 0 ? .03 : 0,
          () => f.sheet(
            2,
            12,
            (u, v) {
              final x = (a + (b - a) * u) * .112;
              return P(
                side * (.012 + .215 * v) + x,
                (side < 0 ? .010 : -.010) + .016 * sin(v * 5 + x * 7),
                .625 + .40 * v,
              );
            },
            Stuff.silk,
            core: (_) => P(0, back ? 9 : -9, .8),
            tint: (_, _) => color,
          ),
        );
      }
    }
  }
  f.raised = .05;
  // The clasp and its ring.
  f.wheel(
    (a) => P(cos(a) * .050, 0, .585 + sin(a) * .050),
    .013,
    metal,
    round: 40,
  );
  f.drawn(
    (t) => P(-.135 + .27 * t, 0, .628),
    (_) => const P(0, 1),
    (_) => .030,
    (_) => .017,
    metal,
    long: 6,
  );
  f.twice(() => f.ball(const P(.135, 0, .628), .030, metal, round: 20));
  f.raised = 0;
  final mid = P(0, 0, .245);
  f.moved((p) => p + mid, () {
    for (final s in [1.0, -1.0]) {
      // Back and front are alike: turned half round.
      f.moved((p) => s > 0 ? p : P(-p.x, -p.y, p.z), () {
        f.moved((p) => P(p.x, p.z, -p.y), () {
          f.lathe(
            [
              (r, 0, false),
              (r * 1.005, .018, false),
              (r * .975, .040, false),
              (r * .925, .044, false),
              (r * .885, .030, true),
              (r * .87, .024, true),
            ],
            metal,
            round: 120,
          );
          f.lathe(
            [(r * .87, .024, true), (r * .72, .026, true)],
            metal.satin,
            round: 96,
            deep: 0,
          );
          f.lathe(
            [
              (r * .72, .026, true),
              (r * .715, .034, true),
              (r * .69, .034, true),
              (r * .68, .026, true),
              (r * .3, .034, false),
              (0, .036, true),
            ],
            metal,
            round: 96,
            deep: .4,
            light: .62,
          );
        });
        for (var k = 0; k < 48; k++) {
          final a = k * pi / 24;
          f.ball(
            P(cos(a) * r * .80, .027, sin(a) * r * .80),
            .0085,
            metal,
            round: 8,
          );
        }
        f.on(.008, () => c.relief(P(0, .036, .015), r * 1.02, metal));
        f.twice(
          () => f.laurel(
            (t) {
              final a = -pi / 2 + .10 + 2.25 * t;
              return P(cos(a) * r * .555, .036, sin(a) * r * .555);
            },
            (_) => const P(0, 1),
            8,
            r * .20,
            metal,
          ),
        );
      });
    }
  });
  return f.cast();
}
