part of 'model.dart';

/// How strands lie, as a number that stays the same along each of them, in
/// metres across them.
typedef _Lay = double Function(P p);

/// A way to wear hair. The scalp is painted as far as [scalp] says, and
/// [grow] puts the hair itself on top.
class HairCut {
  const HairCut._(
    this.name, {
    this.men = 0,
    this.women = 0,
    this.coils = false,
    this.straight = true,
    this.cover = 1,
    this.sides = 1,
    this.stubble = .0015,
    this._grow,
  });

  final String name;

  /// How often men and women wear it.
  final int men, women;

  /// For tightly curled hair, and for hair that is not.
  final bool coils, straight;

  /// How much of the scalp shows as hair, on top and at the [sides].
  final double cover, sides;
  final double stubble;
  final void Function(_Comb)? _grow;

  int odds({required bool woman, required Kin kin}) =>
      (kin.coiled ? coils : straight) ? (woman ? women : men) : 0;

  double scalp(P unit) =>
      sides + (cover - sides) * _ramp(.28, .62, unit.z + .10 * unit.y);
  void _growOn(_Comb comb) => _grow?.call(comb);

  static final all = <HairCut>[
    HairCut._('Bald', men: 1, coils: true, cover: .05, sides: .07, stubble: 0),
    HairCut._(
      'Shaved',
      men: 3,
      coils: true,
      cover: .46,
      sides: .40,
      stubble: .0006,
    ),
    HairCut._('Buzz cut', men: 5, coils: true, cover: .90, sides: .72),
    HairCut._(
      'Crew cut',
      men: 8,
      coils: true,
      sides: .62,
      grow: (c) => c.cap(
        rim: c.fade(.050),
        lift: (p, a, s) => .004 + .008 * _ramp(.02, .09, p.z),
        lay: c.forward,
        rough: .9,
        taper: .034,
      ),
    ),
    HairCut._(
      'Flat top',
      men: 2,
      coils: true,
      sides: .55,
      grow: (c) => c.cap(
        rim: c.fade(.052),
        lift: (p, a, s) => .005,
        top: .142,
        lay: c.forward,
        rough: 1,
        blunt: true,
      ),
    ),
    HairCut._(
      'Crop',
      men: 7,
      sides: .66,
      grow: (c) => c.cap(
        rim: (a) => c.front(a, .7, 1.15, .050, c.fade(.040)(a)),
        lift: (p, a, s) => .007 + .008 * _ramp(.03, .1, p.z),
        lay: c.forward,
        rough: 1.6,
        shag: .006,
      ),
    ),
    HairCut._(
      'Side part',
      men: 9,
      sides: .85,
      grow: (c) => c.cap(
        rim: c.fade(.016),
        lift: (p, a, s) =>
            (.006 +
                .016 * _ramp(.05, .12, p.z) * _ramp(-.03, .05, p.y) +
                .006 * _ramp(.03, .1, p.z)) *
            c.groove(p, -.036),
        lay: c.from(-.036),
        rough: .7,
      ),
    ),
    HairCut._(
      'Side fringe',
      men: 7,
      women: 1,
      sides: .9,
      grow: (c) => c.cap(
        // Long over one brow, short by the other temple.
        rim: (a) => c.front(a, .95, 1.25, .030 - .022 * a, c.fade(.010)(a)),
        lift: (p, a, s) =>
            (.010 + .010 * _ramp(.02, .1, p.z)) * c.groove(p, .040),
        lay: c.from(.040),
        rough: .9,
        shag: .006,
      ),
    ),
    HairCut._(
      'Middle part',
      men: 7,
      women: 1,
      sides: .9,
      grow: (c) => c.cap(
        rim: c.curtain(.064, .006, .0),
        lift: (p, a, s) => (.010 + .008 * _ramp(.02, .1, p.z)) * c.groove(p, 0),
        lay: c.from(0),
        rough: .8,
        shag: .005,
      ),
    ),
    HairCut._(
      'Straight fringe',
      men: 4,
      grow: (c) => c.cap(
        rim: (a) => c.front(a, .9, 1.2, .024, c.soft(a) - .004),
        lift: (p, a, s) => .012 + .004 * s,
        lay: c.forward,
        rough: .7,
        shag: .003,
        blunt: true,
      ),
    ),
    HairCut._(
      'Two block',
      men: 7,
      sides: .75,
      grow: (c) => c.cap(
        rim: (a) =>
            c.front(a, 1.05, 1.3, .021 + .016 * a.abs(), c.fade(.030)(a)),
        lift: (p, a, s) => .012 + .008 * _ramp(.03, .11, p.z),
        lay: c.forward,
        rough: 1,
        shag: .008,
        blunt: true,
      ),
    ),
    HairCut._(
      'Quiff',
      men: 8,
      sides: .72,
      grow: (c) => c.cap(
        rim: c.fade(.034),
        lift: (p, a, s) =>
            .006 +
            .027 * _ramp(.0, .085, p.y) * _ramp(.04, .10, p.z) +
            .006 * _ramp(.04, .1, p.z),
        lay: c.back,
        rough: .9,
        blunt: true,
      ),
    ),
    HairCut._(
      'Slick back',
      men: 5,
      sides: .9,
      grow: (c) => c.cap(
        rim: c.fade(.008),
        lift: (p, a, s) => .006 + .007 * _ramp(.04, .1, p.z),
        lay: c.back,
        rough: .7,
      ),
    ),
    HairCut._(
      'Undercut',
      men: 5,
      sides: .42,
      grow: (c) => c.cap(
        rim: c.fade(.058),
        lift: (p, a, s) => .010 + .012 * _ramp(-.02, .08, p.y),
        lay: c.back,
        rough: .9,
        blunt: true,
      ),
    ),
    HairCut._(
      'Spiky',
      men: 5,
      sides: .8,
      grow: (c) => c.cap(
        rim: c.fade(.030),
        lift: (p, a, s) =>
            .006 +
            _ramp(.03, .09, p.z) *
                (.009 + .013 * pow(c.grain(p, 105).abs(), .8)),
        lay: c.back,
        rough: 1,
      ),
    ),
    HairCut._(
      'Faux hawk',
      men: 3,
      coils: true,
      sides: .55,
      grow: (c) => c.cap(
        rim: c.fade(.056),
        lift: (p, a, s) =>
            .004 +
            .024 *
                exp(-pow(p.x / .027, 2)) *
                _ramp(.03, .1, p.z) *
                _ramp(-.11, .02, p.y),
        lay: c.back,
        rough: 1.1,
      ),
    ),
    HairCut._(
      'Wavy',
      men: 5,
      women: 1,
      grow: (c) => c.cap(
        rim: (a) => c.front(a, .8, 1.2, .044 - .012 * a, c.soft(a) - .010),
        lift: (p, a, s) =>
            (.013 + .008 * _ramp(.02, .1, p.z)) * c.groove(p, .030) +
            .0045 * c.grain(p, 75),
        lay: (p) => c.from(.030)(p) + .006 * sin(p.x * 120 + p.z * 60),
        rough: 1.1,
        shag: .006,
      ),
    ),
    HairCut._(
      'Curly top',
      men: 5,
      coils: true,
      sides: .66,
      grow: (c) => c.cap(
        rim: c.fade(.042),
        lift: (p, a, s) => .012 + .009 * _ramp(.04, .11, p.z),
        lay: c.forward,
        curl: .0055,
        blunt: true,
      ),
    ),
    HairCut._(
      'Curly',
      men: 4,
      women: 3,
      coils: true,
      grow: (c) => c.cap(
        rim: (a) => c.front(a, .8, 1.2, .046, c.soft(a) - .012),
        lift: (p, a, s) => .005 + .015 * _ramp(-.005, .050, p.z),
        lay: c.forward,
        curl: .0065,
        taper: .020,
      ),
    ),
    HairCut._(
      'Mullet',
      men: 2,
      sides: .9,
      grow: (c) => c.cap(
        rim: (a) => c.front(a, .7, 1.15, .050, c.fade(.016)(a)),
        drop: (a) => .060 * _ramp(1.9, 2.5, a.abs()),
        lift: (p, a, s) => .010 + .006 * _ramp(.03, .1, p.z),
        lay: c.forward,
        rough: 1.1,
        shag: .008,
      ),
    ),
    HairCut._(
      'Man bun',
      men: 2,
      sides: .75,
      grow: (c) {
        c.pulled(const P(0, -.098, .098));
        c.bun(const P(0, -.116, .112), .026);
      },
    ),
    HairCut._(
      'Afro',
      men: 3,
      women: 2,
      coils: true,
      straight: false,
      grow: (c) => c.cap(
        rim: (a) => c.soft(a),
        lift: (p, a, s) => .005 + .031 * _ramp(-.005, .060, p.z),
        lay: c.forward,
        curl: .0045,
        taper: .020,
        fine: true,
      ),
    ),
    HairCut._(
      'Short afro',
      men: 6,
      women: 2,
      coils: true,
      straight: false,
      grow: (c) => c.cap(
        rim: (a) => c.soft(a) + .002,
        lift: (p, a, s) => .005 + .008 * _ramp(-.005, .040, p.z),
        lay: c.forward,
        curl: .003,
        fine: true,
        taper: .020,
      ),
    ),
    HairCut._(
      'High top',
      men: 3,
      coils: true,
      straight: false,
      sides: .5,
      grow: (c) => c.cap(
        rim: c.fade(.056),
        lift: (p, a, s) => .007,
        top: .168,
        lay: c.forward,
        curl: .002,
        fine: true,
        blunt: true,
      ),
    ),
    HairCut._(
      'Cornrows',
      men: 3,
      women: 3,
      coils: true,
      straight: false,
      cover: .62,
      sides: .62,
      grow: (c) => c.rows(),
    ),
    HairCut._(
      'Twists',
      men: 4,
      coils: true,
      straight: false,
      sides: .6,
      grow: (c) => c.twists(),
    ),
    HairCut._(
      'Ponytail',
      women: 14,
      grow: (c) {
        c.pulled(const P(0, -.112, .070));
        c.tail(const P(0, -.118, .074), .135, .029);
      },
    ),
    HairCut._(
      'High ponytail',
      women: 10,
      coils: true,
      grow: (c) {
        c.pulled(const P(0, -.085, .118));
        c.tail(const P(0, -.096, .130), .175, .031, out: .05);
      },
    ),
    HairCut._(
      'Low ponytail',
      women: 6,
      grow: (c) {
        c.cap(
          rim: c.natural,
          lift: (p, a, s) => .006 * c.groove(p, 0),
          lay: c.from(0),
          rough: .6,
        );
        c.tail(const P(0, -.112, -.008), .125, .024, out: .012);
      },
    ),
    HairCut._(
      'Ponytail, fringe',
      women: 10,
      grow: (c) {
        c.pulled(
          const P(0, -.110, .082),
          rim: (a) => c.front(a, .80, 1.05, .024, c.natural(a)),
        );
        c.tail(const P(0, -.118, .088), .145, .029);
        c.locks();
      },
    ),
    HairCut._(
      'Ponytail, curtain',
      women: 8,
      grow: (c) {
        c.pulled(const P(0, -.110, .078), rim: c.curtain(.062, .008, .0));
        c.tail(const P(0, -.118, .084), .145, .029);
        c.locks();
      },
    ),
    HairCut._(
      'Side ponytail',
      women: 2,
      grow: (c) {
        c.pulled(const P(-.080, -.066, .050));
        c.tail(const P(-.092, -.072, .052), .150, .027, out: .02);
      },
    ),
    HairCut._(
      'Bun',
      women: 9,
      coils: true,
      grow: (c) {
        c.pulled(const P(0, -.106, .082));
        c.bun(const P(0, -.128, .092), .034);
      },
    ),
    HairCut._(
      'Top knot',
      women: 5,
      coils: true,
      grow: (c) {
        c.pulled(const P(0, -.030, .140));
        c.bun(const P(0, -.036, .160), .032);
      },
    ),
    HairCut._(
      'Twin buns',
      women: 3,
      coils: true,
      grow: (c) {
        c.cap(
          rim: c.natural,
          lift: (p, a, s) => .006 * c.groove(p, 0),
          lay: c.from(0),
          rough: .6,
        );
        for (final s in [-1.0, 1.0]) {
          c.bun(P(.056 * s, -.048, .128), .026);
        }
      },
    ),
    HairCut._(
      'Braid',
      women: 7,
      grow: (c) {
        c.pulled(const P(0, -.110, .050));
        c.braid(const P(0, -.120, .050), .200, .019);
      },
    ),
    HairCut._(
      'Two braids',
      women: 4,
      coils: true,
      grow: (c) {
        c.cap(
          rim: c.natural,
          lift: (p, a, s) => .007 * c.groove(p, 0),
          lay: c.from(0),
          rough: .6,
        );
        for (final s in [-1.0, 1.0]) {
          c.braid(P(.074 * s, -.066, -.006), .135, .015);
        }
      },
    ),
    HairCut._(
      'Pixie',
      women: 6,
      grow: (c) => c.cap(
        rim: (a) => c.front(a, .95, 1.3, .032 - .018 * a, c.natural(a) - .006),
        lift: (p, a, s) => .010 + .007 * _ramp(.03, .1, p.z),
        lay: c.from(.036),
        rough: 1,
        shag: .006,
      ),
    ),
    HairCut._(
      'Bob',
      women: 8,
      grow: (c) => c.cap(
        rim: (a) => c.parted(a, 0),
        drop: (a) => c.behind(a, .070),
        lift: (p, a, s) => .011 * c.groove(p, 0),
        lay: c.from(0),
        rough: .6,
        tuck: .010,
      ),
    ),
    HairCut._(
      'Bob, fringe',
      women: 7,
      grow: (c) => c.cap(
        rim: (a) => c.front(a, .86, 1.02, .022, c.parted(a, 0)),
        drop: (a) => c.behind(a, .066),
        lift: (p, a, s) => .012,
        lay: c.forward,
        rough: .6,
        tuck: .012,
      ),
    ),
    HairCut._(
      'Side bob',
      women: 5,
      grow: (c) => c.cap(
        rim: (a) => c.parted(a, .038),
        drop: (a) => c.behind(a, .082),
        lift: (p, a, s) => .013 * c.groove(p, .038),
        lay: c.from(.038),
        rough: .8,
        tuck: .004,
      ),
    ),
    HairCut._(
      'Long',
      women: 5,
      grow: (c) => c.cap(
        rim: (a) => c.parted(a, 0),
        drop: (a) => c.behind(a, .150),
        lift: (p, a, s) => .010 * c.groove(p, 0),
        lay: c.from(0),
        rough: .7,
        tuck: .014,
      ),
    ),
    HairCut._(
      'Long wavy',
      women: 5,
      coils: true,
      grow: (c) => c.cap(
        rim: (a) => c.parted(a, .030),
        drop: (a) => c.behind(a, .145),
        lift: (p, a, s) =>
            .014 * c.groove(p, .030) +
            .007 * sin(p.z * 95 + 2 * a) * _ramp(.06, -.02, p.z),
        lay: c.from(.030),
        rough: 1.1,
        shag: .006,
      ),
    ),
    HairCut._(
      'Half up',
      women: 4,
      grow: (c) {
        c.cap(
          rim: (a) => c.parted(a, 0, temple: .030),
          drop: (a) => c.behind(a, .140),
          lift: (p, a, s) => .009,
          lay: c.back,
          rough: .7,
          tuck: .012,
        );
        c.bun(const P(0, -.100, .112), .024);
      },
    ),
    HairCut._(
      'Afro puff',
      women: 6,
      coils: true,
      straight: false,
      grow: (c) {
        c.pulled(const P(0, -.085, .112));
        c.puff(const P(0, -.108, .142), .058);
      },
    ),
    HairCut._(
      'Long braids',
      women: 6,
      men: 2,
      coils: true,
      straight: false,
      cover: .8,
      grow: (c) {
        c.rows();
        c.sheaf(const P(0, -.112, .060));
      },
    ),
  ];
}

/// Grows hair of one colour on one [skull].
class _Comb {
  _Comb(this.body, this.skull, this.tone, this.skin, this.near, this.sides);
  final Body body;
  final _Skull skull;
  final int tone, skin;
  final bool near;
  final double sides;

  // Where things are round the head: [a] is 0 in front and grows to the
  // athlete's left, up to pi at the back.
  static double _round(double a) => a + pi / 2;

  /// The height of the natural hairline at [a], in metres.
  double natural(double a) {
    final key = ((a + pi) * 200).round();
    return _lines[key] ??= () {
      var above = 1.0, last = .0;
      for (double d = .3; d < 2.6; d += .01) {
        final p = skull.on(_round(a), d);
        final over =
            p.z / HeadLibrary.scale -
            _hairline(p.y / HeadLibrary.scale, p.x.abs() / HeadLibrary.scale);
        if (over < 0) return p.z + (last - p.z) * over / (over - above);
        above = over;
        last = p.z;
      }
      return -.05;
    }();
  }

  final _lines = <int, double>{};

  /// The natural line without the hair before the ears, for thick curls.
  double soft(double a) =>
      max(natural(a), .022 - .050 * _ramp(1.75, 2.6, a.abs()));

  /// Hair that ends [high] up, over sides cut short.
  double Function(double) fade(double high) =>
      (a) => max(
        natural(a),
        high + .006 * cos(a) * cos(a) - .010 * _ramp(1.8, 3, a.abs()),
      );

  /// [brow] over the forehead as far as [from], [rest] from [to] on.
  double front(double a, double from, double to, double brow, double rest) {
    final t = _ramp(from, to, a.abs());
    return min(brow, natural(a)) * (1 - t) + rest * t;
  }

  /// Two wings from a parting at [middle], [high] there and down to [low]
  /// by the temples.
  double Function(double) curtain(double high, double low, double middle) =>
      (a) {
        final u = (a - middle).abs();
        final wing = high - (high - low) * pow(_share(u / .92), 1.25);
        final t = _ramp(1.02, 1.3, a.abs());
        return min(wing, natural(a)) * (1 - t) + natural(a) * t;
      };

  /// Long hair parted at [x], drawn aside from the face.
  double parted(double a, double x, {double temple = .012}) {
    final t = _ramp(.42, 1.0, a.abs());
    return natural(a) * (1 - t) + temple * t;
  }

  /// Falls by [far] everywhere behind the face.
  double behind(double a, double far) => far * _ramp(.92, 1.26, a.abs());

  /// A parting along the head at [x].
  double groove(P p, double x) =>
      1 -
      .72 *
          exp(-pow((p.x - x) / .0065, 2)) *
          _ramp(-.05, .0, p.y) *
          _ramp(.045, .075, p.z);

  double forward(P p) => (atan2(p.x, p.y + .03)) * .085;
  double back(P p) => atan2(p.x, p.z - .01) * .09;

  /// Aside and a little back from a parting at [x], then straight down.
  _Lay from(double x) => (p) {
    final top = 1 - _ramp(.03, .09, p.x.abs());
    return .68 * (p.y + (.45 * (p.x - x).abs() - .5 * p.z) * top);
  };
  _Lay to(P tie) {
    final axis = (tie - _Skull.heart).unit;
    final u = axis.cross(const P(1, .01)).unit, v = axis.cross(u);
    return (p) {
      final q = p - _Skull.heart;
      return atan2(q.dot(u), q.dot(v)) * .095;
    };
  }

  double grain(P p, double f) =>
      sin(p.x * f + 1.7 * sin(p.y * f * .61)) *
      sin(p.y * f * 1.07 + 1.3 * sin(p.z * f * .73) + .8) *
      cos(p.z * f * .93 + .9 * sin(p.x * f * .57));

  static int blend(int a, int b, double t) {
    int part(int shift) =>
        ((a >> shift & 255) * (1 - t) + (b >> shift & 255) * t).round();
    return part(16) << 16 | part(8) << 8 | part(0);
  }

  int shade(double by, [double gleam = 0]) {
    int part(int shift, double add) =>
        ((tone >> shift & 255) * by + add * gleam).round().clamp(0, 255);
    return part(16, 46) << 16 | part(8, 44) << 8 | part(0, 50);
  }

  /// One mass of hair from the top of the head down to [rim], and on from
  /// there by [drop]. It is [lift] off the skull, tapers to nothing at the
  /// edge unless it is cut [blunt], and its strands follow [lay].
  void cap({
    required double Function(double a) rim,
    required double Function(P p, double a, double s) lift,
    required _Lay lay,
    double Function(double a)? drop,
    double rough = .5,
    double shag = .0005,
    double curl = 0,
    bool fine = false,
    bool blunt = false,
    double tuck = 0,
    double? top,
    double taper = .024,
  }) {
    final count = near ? 168 : 28;
    final rows = near ? (drop == null ? 40 : 52) : (drop == null ? 9 : 13);
    final ends = Float64List(count), falls = Float64List(count);
    for (int i = 0; i < count; i++) {
      final t = i * 2 * pi / count;
      var a = t - pi / 2;
      if (a > pi) a -= 2 * pi;
      final ragged = near
          ? shag * (sin(a * 23 + 1) + .7 * sin(a * 41) + .5 * sin(a * 67 + 2))
          : 0;
      falls[i] = drop == null ? 0 : max(0, drop(a));
      var z = rim(a) + ragged * (falls[i] > 0 ? 0 : 1);
      if (falls[i] > 0) {
        z += (min(z, .004) - z) * _share(falls[i] / .02);
        falls[i] += ragged;
      }
      var d = .25;
      var above = skull.on(t, d).z;
      while (d < 2.7 && above > z) {
        final next = skull.on(t, d + .01).z;
        if (next <= z) {
          d += .01 * (above - z) / (above - next);
          break;
        }
        above = next;
        d += .01;
      }
      ends[i] = d;
    }
    final from = body.points.length;
    (P, double) found(int j, double t) {
      final i = (t * count / (2 * pi)).round() % count;
      var a = t - pi / 2;
      if (a > pi) a -= 2 * pi;
      final arc = ends[i] * .105, whole = arc + falls[i];
      final far = (1 - j / (rows - 1)) * whole;
      final s = far / whole;
      final d = min(ends[i], far / .105);
      final root = skull.on(t, d);
      var out = lift(root, a, s);
      if (!blunt || falls[i] > 0) {
        final edge = (whole - far) / taper;
        final u = _share(edge);
        out = .0009 + (out - .0009) * (taper > .02 ? u : sqrt(u));
      } else {
        out *= sqrt(_share(.34 + (whole - far) / .010));
      }
      if (falls[i] > 0) {
        // Over the ears, not through them.
        out +=
            .012 *
            exp(-pow((a.abs() - 1.60) / .42, 2)) *
            _ramp(.055, .025, root.z) *
            _share(falls[i] / .04);
      }
      var p = skull.on(t, d, out);
      if (top != null) {
        // Cut level, over sides that stand up straight.
        final low = skull.on(t, ends[i]).z;
        final u = _share((p.z - low) / (skull.on(0, 0).z - low) * 1.9);
        p = P(p.x, p.y, low + (top - low) * (1 - pow(1 - u, 2.2)) + .05 * p.y);
      }
      final fallen = max(.0, far - arc);
      if (fallen > 0) {
        // Falls straight, a little in towards the neck.
        final u = fallen / falls[i];
        final side = P(cos(t), sin(t));
        p =
            p -
            const P(0, 0, 1) * fallen -
            side * (tuck * u * u + (fallen > .05 ? .05 * (fallen - .05) : 0));
      }
      return (p, s);
    }

    // Shape and colour ask for the same places one after the other.
    final known = List<(P, double)?>.filled(count * rows, null);
    (P, double) place(int j, double t) =>
        known[j * count + (t * count / (2 * pi)).round() % count] ??= found(
          j,
          t,
        );

    P strand(int j, double t) {
      final (p, s) = place(j, t);
      if (!near) return p;
      final n = (p - _Skull.heart).unit;
      var out = .0;
      if (curl > 0) {
        out = fine
            ? curl * (grain(p, 260) + .5 * grain(p, 410))
            : curl * (1.2 * grain(p, 150) + .5 * grain(p, 270));
      } else {
        final c = lay(p);
        out = .0011 * rough * (sin(c * 430) + .7 * sin(c * 270 + 1));
      }
      return p + n * (out * _share(s * 5));
    }

    int coat(int j, double t) {
      final (p, s) = place(j, t);
      final high = exp(-pow((p.z - .088) / .020, 2)).toDouble();
      if (!near) return shade(1 + .15 * (1 - s), high * .35);
      if (curl > 0) {
        final g = fine ? grain(p, 260) : grain(p, 150);
        return shade(1 + .42 * g, .22 * max(0, g) + .12 * high);
      }
      final c = lay(p);
      final v = sin(c * 430) * .6 + sin(c * 270 + 1) * .4;
      return shade(
        1 + .20 * rough * v - .12 * s,
        high * (.45 + .30 * v) + .05 * max(0, v),
      );
    }

    int pigment(int j, double t) {
      final full = coat(j, t);
      // Roots thin out into the skin along the edge.
      if (!near || blunt || drop != null || j > 1) return full;
      var a = t - pi / 2;
      if (a > pi) a -= 2 * pi;
      final under = blend(skin, tone, _ramp(.9, 1.25, a.abs()) * sides);
      return blend(full, under, j == 0 ? .55 : .22);
    }

    body.surface(count, rows, strand, pigment);
    // What falls beside the face lies over the cheek.
    body.lifts.add((
      start: from,
      end: body.points.length,
      by: drop == null ? .004 : .014,
    ));
    if (drop == null) return;
    // The inside of what hangs, seen past the neck.
    final behind = body.points.length, half = rows * 2 ~/ 3;
    body.surface(count, half, (j, t) {
      final (p, _) = place(j, -t % (2 * pi));
      final q = p - _Skull.heart, flat = P(q.x, q.y).unit;
      return p - flat * .0045;
    }, (_, _) => shade(.55));
    body.lifts.add((start: behind, end: body.points.length, by: -.004));
  }

  /// Hair drawn back tight to a [tie].
  void pulled(P tie, {double Function(double a)? rim}) => cap(
    rim: rim ?? natural,
    lift: (p, a, s) => .0055 + (rim == null ? 0 : .005 * _ramp(.0, .07, p.y)),
    lay: rim == null ? to(tie) : (p) => p.y > .03 ? forward(p) : to(tie)(p),
    rough: .8,
  );

  /// A tube of hair along [path], [size] thick at each point, with strands
  /// running down it.
  void lock(
    List<P> path,
    List<(double, double)> size, {
    bool plait = false,
    int? colour,
    bool small = false,
  }) {
    // A smooth way through the points.
    (P, double, double) along(double u) {
      final n = path.length - 1, x = (u * n).clamp(.0, n - .0001);
      final i = x.floor(), t = x - i;
      P at(int k) => path[k.clamp(0, n)];
      double blend(double a, double b, double c, double d) =>
          b +
          .5 *
              t *
              (c -
                  a +
                  t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a)));
      final a = at(i - 1), b = at(i), c = at(i + 1), d = at(i + 2);
      final (w0, d0) = size[i];
      final (w1, d1) = size[i + 1];
      return (
        P(
          blend(a.x, b.x, c.x, d.x),
          blend(a.y, b.y, c.y, d.y),
          blend(a.z, b.z, c.z, d.z),
        ),
        w0 + (w1 - w0) * t,
        d0 + (d1 - d0) * t,
      );
    }

    final count = small
        ? (near ? 9 : 4)
        : near
        ? 30
        : 7;
    final rows = small
        ? (near ? 6 : 3)
        : near
        ? (plait ? 60 : 26)
        : 8;
    body.surface(
      count,
      rows,
      (j, t) {
        final u = j / (rows - 1);
        final (p, w, d) = along(u);
        final q = along(u + .02).$1, o = along(u - .02).$1;
        final way = (q - o).unit;
        final side = way.x.abs() < .9 ? const P(1, 0) : const P(0, 1);
        final x = (side - way * way.dot(side)).unit, y = way.cross(x);
        var swell = 1.0;
        if (near && plait) {
          swell = .80 + .26 * sin(u * rows * .62 + (cos(t) > 0 ? pi : 0)).abs();
        } else if (near) {
          swell = 1 + .045 * sin(t * 9) + .03 * sin(t * 15 + 1);
        }
        return p + x * (cos(t) * w * swell) + y * (sin(t) * d * swell);
      },
      (j, t) {
        if (colour != null) return colour;
        if (!near) return shade(1);
        final u = j / (rows - 1);
        if (plait) {
          final v = sin(u * rows * .62 + (cos(t) > 0 ? pi : 0)).abs();
          return shade(.66 + .5 * v, .28 * v);
        }
        final v = sin(t * 9) * .6 + sin(t * 15 + 1) * .4;
        return shade(
          1 + .2 * v - .1 * u,
          (.30 + .25 * v) * exp(-pow((u - .32) / .16, 2)),
        );
      },
    );
  }

  /// A band of cloth that holds hair at [at], drawn off towards [way].
  void band(P at, P way, double size) {
    lock(
      [at - way.unit * .006, at, at + way.unit * .006],
      [(size * .92, size * .92), (size, size), (size * .92, size * .92)],
      colour: 0x20242e,
    );
  }

  /// A ponytail from [tie], [long] and [wide], that springs [out] first.
  void tail(P tie, double long, double wide, {double out = .034}) {
    tie = over(tie, .016);
    final back = P(tie.x * .5, tie.y).unit;
    final top = tie + back * out * .6 + P(0, 0, out * .35);
    final bend = tie + back * (out + .016) - P(0, 0, long * .22);
    lock(
      [
        tie - back * .012,
        tie + back * .010,
        top,
        bend,
        bend + back * .006 - P(0, 0, long * .42),
        bend - back * .006 - P(0, 0, long * .80),
      ],
      [
        (.010, .010),
        (.014, .014),
        (wide * .86, wide * .72),
        (wide, wide * .80),
        (wide * .74, wide * .60),
        (.003, .003),
      ],
    );
    band(tie + back * .006, back + const P(0, 0, .2), .0165);
  }

  /// The point [out] over the scalp on the way to [p].
  P over(P p, double out) {
    final q = p - _Skull.heart;
    final d = acos((q.z / q.length).clamp(-1.0, 1.0));
    return skull.on(atan2(q.y, q.x), d, out);
  }

  void bun(P at, double size) {
    at = over(at, size * .95);
    final count = near ? 36 : 8, rows = near ? 20 : 6;
    final way = (at - _Skull.heart).unit;
    final x = way.cross(const P(1, .02)).unit, y = way.cross(x);
    body.surface(
      count,
      rows,
      (j, t) {
        final u = (j / (rows - 1) - .5) * 3.1, w = cos(u);
        final swirl = near ? 1 + .05 * sin(3 * t + 9 * u) : 1.0;
        return at +
            (y * cos(t) + x * sin(t)) * (-size * w * swirl) +
            way * (size * .78 * sin(u));
      },
      (j, t) {
        if (!near) return shade(1.05);
        final u = (j / (rows - 1) - .5) * 3.1;
        final v = sin(3 * t + 9 * u);
        return shade(1 + .25 * v, .25 + .22 * v);
      },
    );
    _outward(count, rows, at);
  }

  void puff(P at, double size) {
    at = over(at, size * .80);
    final count = near ? 72 : 10, rows = near ? 36 : 7;
    body.surface(
      count,
      rows,
      (j, t) {
        final u = (j / (rows - 1) - .5) * 3.12, w = cos(u);
        final n = P(w * cos(t), w * sin(t), sin(u));
        final p = at + P(n.x * size * 1.12, n.y * size * .92, n.z * size);
        return near ? p + n * (.004 * (grain(p, 260) + .5 * grain(p, 410))) : p;
      },
      (j, t) {
        if (!near) return shade(1.05);
        final u = (j / (rows - 1) - .5) * 3.12, w = cos(u);
        final p = at + P(w * cos(t), w * sin(t), sin(u)) * size;
        final g = grain(p, 260);
        return shade(1 + .4 * g, .2 * max(0, g) + .08);
      },
    );
    band(at - (at - _Skull.heart).unit * (size * .86), at - _Skull.heart, .022);
  }

  /// Turns the last surface right side out if it was made inside out.
  void _outward(int count, int rows, P heart) {
    final start = body.points.length - count * rows;
    final probe = start + (rows ~/ 2) * count;
    if (body.normals[probe].dot(body.points[probe] - heart) > 0) return;
    for (int i = start; i < body.points.length; i++) {
      body.normals[i] = body.normals[i] * -1;
    }
    final f = body.faces.raw, last = body.faces.length;
    for (int i = last - 2 * count * (rows - 1); i < last; i++) {
      final b = f[3 * i + 1];
      f[3 * i + 1] = f[3 * i + 2];
      f[3 * i + 2] = b;
    }
  }

  void braid(P tie, double long, double wide) {
    tie = over(tie, .010);
    final back = P(tie.x * .25, tie.y).unit;
    lock(
      [
        tie - back * .014 + const P(0, 0, .010),
        tie + back * .010,
        tie + back * .014 - P(0, 0, long * .35),
        tie + back * .010 - P(0, 0, long * .70),
        tie + back * .006 - P(0, 0, long),
      ],
      [
        (wide * .8, wide * .7),
        (wide, wide * .85),
        (wide * .95, wide * .8),
        (wide * .8, wide * .7),
        (wide * .5, wide * .45),
      ],
      plait: true,
    );
    final end = tie + back * .006 - P(0, 0, long);
    band(end, const P(0, 0, -1), wide * .55);
    lock(
      [end, end - const P(0, 0, .012), end - const P(0, 0, .034)],
      [(wide * .4, wide * .4), (wide * .55, wide * .5), (.002, .002)],
    );
  }

  /// A loose lock before each ear.
  void locks() {
    for (final s in [-1.0, 1.0]) {
      final root = skull.on(s > 0 ? .50 : pi - .50, 1.34, .004);
      lock(
        [
          root,
          root + P(.003 * s, .001, -.022),
          root + P(.004 * s, -.001, -.045),
          root + P(-.001 * s, -.002, -.072),
        ],
        const [(.003, .008), (.0045, .0085), (.004, .006), (.001, .001)],
      );
    }
  }

  /// Plaits flat on the scalp, from the forehead to the nape.
  void rows() {
    final count = near ? 168 : 28, rows = near ? 44 : 9;
    final from = body.points.length;
    double ridge(P p) => atan2(p.x, p.z + .055) * 14;
    body.surface(
      count,
      rows,
      (j, t) {
        var a = t - pi / 2;
        if (a > pi) a -= 2 * pi;
        final low = natural(a) + .003;
        var d = .25;
        while (d < 2.6 && skull.on(t, d).z > low) {
          d += .01;
        }
        final s = 1 - j / (rows - 1);
        final p = skull.on(t, d * s);
        final v = near ? pow(cos(ridge(p)).abs(), .7) : .6;
        final knot = near ? .75 + .25 * sin(p.y * 420) : 1.0;
        return skull.on(
          t,
          d * s,
          .0012 + .0058 * v * knot * _share((1 - s) * 14),
        );
      },
      (j, t) {
        if (!near) return shade(1);
        final p = body.points.length > from + j * count
            ? body.points[from +
                  j * count +
                  (t * count / (2 * pi)).round() % count]
            : _Skull.heart;
        final v = cos(ridge(p)).abs(), knot = .5 + .5 * sin(p.y * 420);
        return shade(.55 + .65 * v, .3 * v * knot);
      },
    );
    body.lifts.add((start: from, end: body.points.length, by: .004));
  }

  /// Short twists standing all over the top.
  void twists() {
    cap(
      rim: fade(.046),
      lift: (p, a, s) => .006,
      lay: forward,
      curl: .002,
      fine: true,
    );
    final dice = Random(5), rings = near ? 6 : 3;
    for (int r = 0; r < rings; r++) {
      final d = .12 + r * (near ? .19 : .36);
      final n = max(1, ((near ? 26 : 10) * sin(d)).round());
      for (int i = 0; i < n; i++) {
        final t = (i + .5 * (r % 2)) * 2 * pi / n + dice.nextDouble() * .12;
        final root = skull.on(t, d, .002);
        if (root.z < .052) continue;
        final way = _Skull.way(t, d + .15);
        final lean = P(way.x, way.y, way.z + .2).unit;
        final long = .020 + .008 * dice.nextDouble();
        lock(
          [
            root,
            root + lean * long * .6,
            root + lean * long + P(way.x, way.y, -.2) * .006,
          ],
          const [(.0062, .0062), (.0064, .0064), (.003, .003)],
          small: true,
        );
      }
    }
  }

  /// Many thin braids tied together behind.
  void sheaf(P tie) {
    tie = over(tie, .008);
    for (int i = 0; i < (near ? 7 : 3); i++) {
      final s = near ? (i - 3) / 3 : (i - 1) * 1.0;
      final a = P(.014 * s, -.006 * (1 - s * s), 0);
      lock(
        [
          tie + a * .6 + const P(0, .010, .004),
          tie + a + const P(0, -.014, 0),
          tie + a * 1.6 + const P(0, -.022, -.060),
          tie + a * 1.8 + P(0, -.016, -.120),
          tie + a * 1.7 + P(0, -.008, -.175 + .012 * s * s),
        ],
        const [
          (.006, .006),
          (.007, .007),
          (.007, .007),
          (.0065, .0065),
          (.004, .004),
        ],
        plait: near,
      );
    }
    band(tie + const P(0, -.010, 0), const P(0, -1, 0), .021);
  }
}
