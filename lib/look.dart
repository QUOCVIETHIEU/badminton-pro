part of 'model.dart';

/// One part of an athlete to choose from: its name, and how far it moves
/// the targets of the head library (see tool/anatomy.py).
class LookPart {
  const LookPart(this.name, [this.moves = const {}]);
  final String name;
  final Map<String, double> moves;
}

/// How an athlete looks, put together from the parts below. It packs into
/// one number, [id], which is what a career keeps and every picture of the
/// athlete is made from.
class Look {
  const Look({
    this.sex = 0,
    this.build = 1,
    this.height = 178,
    this.skin = 4,
    this.face = 3,
    this.shape = 0,
    this.eyes = 0,
    this.nose = 0,
    this.mouth = 0,
    this.ears = 0,
    this.brows = 0,
    this.beard = 0,
    this.hair = 0,
    this.tone = 0,
    this.iris = 0,
  });

  final int sex, build, height, skin, face, shape, eyes, nose, mouth, ears;
  final int brows, beard, hair, tone, iris;

  static const male = 0, female = 1, unisex = 2;
  static const lowest = 150, highest = 205;

  // How many choices each part has room for, in the order they are packed.
  static const _room = [3, 8, 64, 16, 32, 16, 16, 16, 16, 8, 8, 8, 64, 16, 8];

  /// Marks a packed look, so it is told from the small numbers of before.
  static const _mark = 1 << 50;

  List<int> get parts => [
    sex,
    build,
    height - lowest,
    skin,
    face,
    shape,
    eyes,
    nose,
    mouth,
    ears,
    brows,
    beard,
    hair,
    tone,
    iris,
  ];

  factory Look.from(List<int> p) => Look(
    sex: p[0],
    build: p[1],
    height: p[2] + lowest,
    skin: p[3],
    face: p[4],
    shape: p[5],
    eyes: p[6],
    nose: p[7],
    mouth: p[8],
    ears: p[9],
    brows: p[10],
    beard: p[11],
    hair: p[12],
    tone: p[13],
    iris: p[14],
  );

  int get id {
    var n = 0;
    final p = parts;
    for (int i = p.length - 1; i >= 0; i--) {
      n = n * _room[i] + p[i].clamp(0, _room[i] - 1);
    }
    return n + _mark;
  }

  static bool packed(int id) => id >= _mark;

  /// The look [id] stands for. A small number, from before there were parts,
  /// gives the same made-up look every time.
  factory Look.of(int id, {bool woman = false, bool first = true}) {
    if (!packed(id)) return _before(id, woman, first);
    var n = id - _mark;
    final p = <int>[];
    for (final room in _room) {
      p.add(n % room);
      n ~/= room;
    }
    int within(int i, int count) => p[i] = p[i].clamp(0, count - 1);
    within(1, builds.length);
    within(2, highest - lowest + 1);
    within(3, skins.length);
    within(4, faces.length);
    within(5, shapes.length);
    within(6, eyeKinds.length);
    within(7, noses.length);
    within(8, mouths.length);
    within(9, earKinds.length);
    within(10, browKinds.length);
    within(11, beards.length);
    within(12, hairs.length);
    within(13, tones.length);
    within(14, irises.length);
    return Look.from(p);
  }

  static Look _before(int id, bool woman, bool first) {
    if (id == 0) {
      // The four of a quick match.
      if (woman) {
        return first
            ? Look(
                sex: 1,
                height: 170,
                skin: 3,
                face: 3,
                hair: hairNamed('Ponytail'),
              )
            : Look(
                sex: 1,
                height: 172,
                skin: 2,
                face: 1,
                shape: 1,
                eyes: 1,
                hair: hairNamed('Bun'),
                tone: 2,
              );
      }
      return first
          ? Look(skin: 4, face: 3, hair: hairNamed('Quiff'))
          : Look(
              height: 183,
              skin: 2,
              face: 1,
              shape: 2,
              nose: 1,
              hair: hairNamed('Two block'),
              tone: 2,
            );
    }
    return Look.random(Random(id * 7919 + 17), 'VN', woman: woman);
  }

  Look copyWith({
    int? sex,
    int? build,
    int? height,
    int? skin,
    int? face,
    int? shape,
    int? eyes,
    int? nose,
    int? mouth,
    int? ears,
    int? brows,
    int? beard,
    int? hair,
    int? tone,
    int? iris,
  }) => Look(
    sex: sex ?? this.sex,
    build: build ?? this.build,
    height: height ?? this.height,
    skin: skin ?? this.skin,
    face: face ?? this.face,
    shape: shape ?? this.shape,
    eyes: eyes ?? this.eyes,
    nose: nose ?? this.nose,
    mouth: mouth ?? this.mouth,
    ears: ears ?? this.ears,
    brows: brows ?? this.brows,
    beard: beard ?? this.beard,
    hair: hair ?? this.hair,
    tone: tone ?? this.tone,
    iris: iris ?? this.iris,
  );

  /// How tall against the athlete every stroke was made for.
  double get size => (height / 178).clamp(.90, 1.11);

  /// 0 for a man's face, 1 for a woman's, and between the two.
  double get feminine => sex == female
      ? 1
      : sex == unisex
      ? .5
      : 0;

  static const builds = [
    LookPart('Slim'),
    LookPart('Athletic'),
    LookPart('Strong'),
    LookPart('Broad'),
    LookPart('Stocky'),
    LookPart('Heavy'),
  ];

  /// How wide each build is about the waist, the chest, the arms and legs.
  static const frames = [
    (waist: .91, chest: .93, limb: .90, belly: .0),
    (waist: 1.0, chest: 1.0, limb: 1.0, belly: .0),
    (waist: 1.0, chest: 1.06, limb: 1.07, belly: .0),
    (waist: 1.04, chest: 1.10, limb: 1.07, belly: .0),
    (waist: 1.09, chest: 1.08, limb: 1.12, belly: .005),
    (waist: 1.15, chest: 1.12, limb: 1.16, belly: .014),
  ];

  /// From the lightest to the darkest.
  static const skins = [
    0xf0c8ac,
    0xe6b795,
    0xdba683,
    0xcf9670,
    0xbd8260,
    0xa86f4e,
    0x8f5a3e,
    0x754631,
    0x5c3627,
    0x47291f,
  ];

  static const tones = [
    0x18151a,
    0x2a1c19,
    0x432a1e,
    0x6a4226,
    0x8d5f33,
    0xc39a57,
    0xe2c88d,
    0x8c3a1f,
    0x74747a,
    0xb9bcc4,
  ];

  /// Which picture of real skin a player wears: of the three ground types,
  /// for a man and then a woman.
  int get ground {
    final moves = faces[face].moves;
    double share(String name) => (moves[name] ?? 0).toDouble();
    final type = skin > 6
        ? 2
        : share('asian') >= share('caucasian')
        ? 0
        : 1;
    return 2 * type + (feminine > .5 ? 1 : 0);
  }

  /// The colour under that picture. The picture is darker than white, with
  /// room for what is lighter than the skin as a whole.
  int get hide {
    final base = skins[skin];
    final r = (base >> 16) * 1.04, g = (base >> 8 & 255) * 1.01;
    final b = (base & 255) * 1.0;
    // Below the brightest there is, so that light keeps its colour.
    final gain = min(1 / (ground > 3 ? .62 : .93), 238 / max(r, max(g, b)));
    return (r * gain).round() << 16 |
        (g * gain).round() << 8 |
        (b * gain).round();
  }

  static const irises = [0x2c1b15, 0x4f3120, 0x6e5a2c, 0x4e6b46, 0x4a7390];

  /// Individual portraits. Keep the order stable for saved looks. Each base
  /// has its own silhouette and features before the player's edits are added.
  static const faces = [
    LookPart('Chinese', {
      'asian': 1,
      'head-square': .62,
      'chin-width-incr': .38,
      'chin-bones-incr': .28,
      'cheek-bones-incr': .32,
      'eyebrows-trans-down': .24,
      'eye-corner2-up': .32,
      'nose-scale-horiz-incr': .42,
      'mouth-scale-horiz-incr': .36,
      'mouth-upperlip-height-decr': .25,
    }),
    LookPart('Korean', {
      'asian': .96,
      'caucasian': .04,
      'head-invertedtriangular': .48,
      'head-scale-horiz-decr': .25,
      'chin-width-decr': .38,
      'cheek-volume-decr': .28,
      'eye-eyefold-down': .48,
      'eye-height2-decr': .22,
      'eye-trans-out': .25,
      'eyebrows-trans-up': .26,
      'eyebrows-angle-down': .25,
      'nose-width1-decr': .55,
      'nose-greek-incr': .52,
      'mouth-scale-horiz-decr': .10,
      'mouth-cupidsbow-incr': .44,
    }),
    LookPart('Japanese', {
      'asian': .88,
      'caucasian': .12,
      'head-rectangular': .6,
      'head-scale-vert-incr': .46,
      'chin-prominent-incr': .35,
      'eyebrows-trans-forward': .5,
      'eyebrows-angle-up': .45,
      'eyebrows-trans-down': .19,
      'eye-eyefold-concave': .5,
      'eye-height2-incr': .5,
      'nose-scale-vert-incr': .68,
      'nose-scale-depth-incr': .45,
      'mouth-lowerlip-height-decr': .32,
    }),
    LookPart('Vietnamese', {
      'asian': .84,
      'caucasian': .08,
      'african': .08,
      'head-round': .56,
      'cheek-volume-incr': .36,
      'chin-height-decr': .25,
      'eye-scale-incr': .4,
      'eyebrows-trans-up': .22,
      'eye-corner2-up': .32,
      'nose-width2-incr': .56,
      'nose-point-up': .25,
      'mouth-upperlip-volume-incr': .32,
      'mouth-lowerlip-volume-incr': .38,
      'mouth-angles-up': .15,
    }),
    LookPart('Thai', {
      'asian': .66,
      'caucasian': .16,
      'african': .18,
      'nose-width2-incr': .3,
      'mouth-lowerlip-volume-incr': .4,
      'mouth-upperlip-volume-incr': .25,
      'eye-height2-incr': .2,
    }),
    LookPart('Malay', {
      'asian': .58,
      'african': .24,
      'caucasian': .18,
      'nose-width2-incr': .35,
      'mouth-upperlip-volume-incr': .35,
      'eye-height2-incr': .25,
    }),
    LookPart('Indian', {
      'caucasian': .80,
      'african': .22,
      'nose-hump-incr': .35,
      'nose-scale-vert-incr': .3,
      'nose-volume-incr': .25,
      'eye-scale-incr': .5,
      'eye-eyefold-down': .25,
      'eye-bag-incr': .3,
      'mouth-lowerlip-volume-incr': .25,
    }),
    LookPart('Arab', {
      'caucasian': .92,
      'african': .1,
      'nose-hump-incr': .6,
      'nose-scale-vert-incr': .4,
      'eye-scale-incr': .35,
      'eyebrows-trans-down': .3,
    }),
    LookPart('Nordic', {
      'caucasian': 1,
      'nose-point-up': .3,
      'chin-prominent-incr': .25,
      'mouth-upperlip-volume-decr': .3,
    }),
    LookPart('European', {'caucasian': 1}),
    LookPart('Mediterranean', {
      'caucasian': .95,
      'african': .05,
      'nose-scale-vert-incr': .35,
      'nose-hump-incr': .3,
      'mouth-lowerlip-volume-incr': .2,
    }),
    LookPart('Latin', {
      'caucasian': .66,
      'asian': .2,
      'african': .14,
      'mouth-upperlip-volume-incr': .2,
    }),
    LookPart('West African', {
      'african': 1,
      'nose-width2-incr': .25,
      'mouth-lowerlip-volume-incr': .2,
    }),
    LookPart('East African', {
      'african': .74,
      'caucasian': .26,
      'nose-width1-decr': .3,
      'nose-scale-vert-incr': .3,
      'head-scale-vert-incr': .25,
    }),
    LookPart('Mixed', {'african': .42, 'caucasian': .42, 'asian': .16}),
  ];

  static const shapes = [
    LookPart('Oval', {'head-oval': .7}),
    LookPart('Round', {'head-round': .9, 'chin-width-incr': .2}),
    LookPart('Soft square', {'head-square': .45, 'chin-width-incr': .25}),
    LookPart('Square', {
      'head-square': .95,
      'chin-width-incr': .5,
      'chin-bones-incr': .5,
    }),
    LookPart('Long', {'head-rectangular': .8, 'head-scale-vert-incr': .5}),
    LookPart('Heart', {
      'head-invertedtriangular': .9,
      'chin-width-decr': .5,
      'cheek-bones-incr': .3,
    }),
    LookPart('Diamond', {'head-diamond': .9, 'cheek-bones-incr': .7}),
    LookPart('Full', {
      'head-round': .5,
      'head-fat-incr': .7,
      'cheek-volume-incr': .7,
      'neck-double-incr': .3,
    }),
    LookPart('Lean', {
      'head-oval': .4,
      'head-fat-decr': .8,
      'cheek-volume-decr': .8,
      'cheek-bones-incr': .5,
    }),
  ];

  static const eyeKinds = [
    LookPart('Almond'),
    LookPart('Round', {'eye-height2-incr': .8, 'eye-scale-incr': .4}),
    LookPart('Narrow', {'eye-height2-decr': .7, 'eye-eyefold-down': .4}),
    LookPart('Single lid', {
      'eye-epicanthus-in': .8,
      'eye-eyefold-convex': .8,
      'eye-eyefold-down': .5,
    }),
    LookPart('Upturned', {'eye-corner2-up': .9, 'eye-corner1-down': .3}),
    LookPart('Downturned', {'eye-corner2-down': .9, 'eye-corner1-up': .2}),
    LookPart('Deep set', {
      'eyebrows-trans-forward': .8,
      'eye-eyefold-concave': .7,
      'eye-scale-decr': .2,
    }),
    LookPart('Large', {'eye-scale-incr': 1, 'eye-height2-incr': .35}),
    LookPart('Wide set', {'eye-trans-out': .8}),
  ];

  static const noses = [
    LookPart('Straight'),
    LookPart('Small', {
      'nose-scale-vert-decr': .5,
      'nose-scale-horiz-decr': .6,
      'nose-scale-depth-decr': .4,
    }),
    LookPart('Button', {
      'nose-point-up': .8,
      'nose-curve-concave': .7,
      'nose-volume-incr': .3,
    }),
    LookPart('Sharp', {
      'nose-width1-decr': .7,
      'nose-width2-decr': .7,
      'nose-point-width-decr': .8,
      'nose-scale-depth-incr': .3,
    }),
    LookPart('Broad', {
      'nose-scale-horiz-incr': .8,
      'nose-flaring-incr': .5,
      'nose-nostrils-width-incr': .5,
    }),
    LookPart('Long', {'nose-scale-vert-incr': .9, 'nose-point-down': .3}),
    LookPart('Hooked', {
      'nose-hump-incr': .9,
      'nose-curve-convex': .6,
      'nose-point-down': .6,
    }),
    LookPart('Roman', {'nose-greek-incr': .9, 'nose-scale-depth-incr': .6}),
    LookPart('Flat', {
      'nose-scale-depth-decr': .8,
      'nose-width1-incr': .6,
      'nose-width2-incr': .4,
    }),
  ];

  static const mouths = [
    LookPart('Even'),
    LookPart('Full', {
      'mouth-upperlip-volume-incr': .8,
      'mouth-lowerlip-volume-incr': .8,
      'mouth-lowerlip-height-incr': .5,
      'mouth-upperlip-height-incr': .5,
    }),
    LookPart('Thin', {
      'mouth-upperlip-volume-decr': .7,
      'mouth-lowerlip-volume-decr': .7,
      'mouth-upperlip-height-decr': .6,
      'mouth-lowerlip-height-decr': .5,
    }),
    LookPart('Wide', {'mouth-scale-horiz-incr': .8}),
    LookPart('Small', {'mouth-scale-horiz-decr': .7}),
    LookPart('Smiling', {
      'mouth-angles-up': .9,
      'mouth-scale-horiz-incr': .4,
      'cheek-volume-incr': .25,
    }),
    LookPart('Serious', {'mouth-angles-down': .7}),
    LookPart('Bow', {
      'mouth-cupidsbow-incr': .9,
      'mouth-upperlip-height-incr': .5,
      'mouth-scale-horiz-decr': .2,
    }),
  ];

  static const earKinds = [
    LookPart('Even'),
    LookPart('Small', {'ear-scale-decr': .8}),
    LookPart('Large', {'ear-scale-incr': .8, 'ear-lobe-incr': .4}),
    LookPart('Sticking out', {'ear-wing-incr': .9}),
    LookPart('Close', {'ear-wing-decr': .8}),
    LookPart('Round', {'ear-shape-round': .9}),
    LookPart('Pointed', {'ear-shape-pointed': .7}),
  ];

  static const browKinds = [
    LookPart('Natural'),
    LookPart('Straight', {'eyebrows-angle-down': .1}),
    LookPart('Arched', {'eyebrows-angle-up': .5, 'eyebrows-trans-up': .3}),
    LookPart('Thick', {'eyebrows-trans-down': .2}),
    LookPart('Thin'),
    LookPart('Angled', {'eyebrows-angle-down': .35}),
  ];

  static const beards = [
    LookPart('Clean'),
    LookPart('Stubble'),
    LookPart('Moustache'),
    LookPart('Goatee'),
    LookPart('Short beard'),
    LookPart('Full beard'),
  ];

  static List<LookPart> get hairs => _hairParts;
  static final _hairParts = [for (final c in HairCut.all) LookPart(c.name)];
  static int hairNamed(String name) =>
      HairCut.all.indexWhere((c) => c.name == name);

  /// An athlete of [nation] made up by [dice], with the face, skin, hair and
  /// height found most often there.
  factory Look.random(Random dice, String nation, {required bool woman}) =>
      born(dice, nation, woman: woman).$2;

  /// The same, with the family line they come from.
  static (Kin, Look) born(Random dice, String nation, {required bool woman}) {
    final p = People.of(nation);
    T pick<T>(Map<T, int> odds) {
      var n = dice.nextInt(odds.values.fold(0, (a, b) => a + b));
      for (final MapEntry(:key, :value) in odds.entries) {
        if ((n -= value) < 0) return key;
      }
      return odds.keys.last;
    }

    // One in so many was born to a family from somewhere else.
    final kin = pick(p.kin);
    final sex = dice.nextInt(14) == 0
        ? unisex
        : woman
        ? female
        : male;
    // Two dice make the middle of the road likelier than its ends.
    double bell() => dice.nextDouble() + dice.nextDouble() - 1;
    final (short, tall) = woman ? p.women : p.men;
    final height = ((short + tall) / 2 + bell() * (tall - short) / 2).round();
    final (light, dark) = kin.skin;
    final cuts = [
      for (int i = 0; i < HairCut.all.length; i++)
        for (int k = HairCut.all[i].odds(woman: woman, kin: kin); k > 0; k--) i,
    ];
    return (
      kin,
      Look(
        sex: sex,
        build: woman
            ? pick(const {0: 36, 1: 44, 2: 12, 3: 3, 4: 4, 5: 1})
            : pick(const {0: 24, 1: 38, 2: 18, 3: 10, 4: 7, 5: 3}),
        height: height.clamp(lowest, highest),
        skin: light + dice.nextInt(dark - light + 1),
        face: pick(kin.faces),
        shape: dice.nextInt(shapes.length),
        eyes: pick(kin.eyes),
        nose: pick(kin.noses),
        mouth: dice.nextInt(mouths.length),
        ears: pick(const {0: 8, 1: 3, 2: 2, 3: 2, 4: 3, 5: 2, 6: 1}),
        brows: woman
            ? pick(const {0: 4, 1: 3, 2: 4, 4: 4})
            : pick(const {0: 4, 1: 3, 2: 1, 3: 4, 5: 3}),
        beard: woman || sex == unisex ? 0 : pick(kin.beards),
        hair: cuts[dice.nextInt(cuts.length)],
        tone: pick(kin.tones),
        iris: pick(kin.irises),
      ),
    );
  }
}

/// What a family line looks like: the odds of each of its parts.
class Kin {
  const Kin({
    required this.faces,
    required this.skin,
    required this.tones,
    this.irises = const {0: 3, 1: 1},
    this.eyes = _anyEyes,
    this.noses = _anyNoses,
    this.beards = const {0: 12, 1: 2},
    this.coiled = false,
  });
  final Map<int, int> faces, tones, irises, eyes, noses, beards;
  final (int, int) skin;

  /// Tightly curled hair, which has cuts of its own.
  final bool coiled;

  static const _anyEyes = {0: 4, 1: 2, 2: 1, 4: 2, 5: 2, 6: 2, 7: 2, 8: 1};
  static const _anyNoses = {0: 4, 1: 2, 2: 2, 3: 2, 4: 1, 5: 2, 6: 1, 7: 2};
  static const _eastEyes = {0: 4, 2: 3, 3: 5, 4: 3, 5: 1, 7: 1, 8: 1};
  static const _eastNoses = {0: 4, 1: 3, 2: 2, 3: 1, 4: 2, 8: 2};
  static const _black = {0: 12, 1: 5, 2: 2};

  static const chinese = Kin(
    faces: {0: 1},
    skin: (1, 3),
    tones: _black,
    eyes: _eastEyes,
    noses: _eastNoses,
  );
  static const korean = Kin(
    faces: {1: 1},
    skin: (0, 2),
    tones: {0: 8, 1: 6, 2: 4, 3: 2},
    eyes: _eastEyes,
    noses: {0: 4, 1: 2, 3: 3, 7: 1},
  );
  static const japanese = Kin(
    faces: {2: 1},
    skin: (0, 3),
    tones: {0: 8, 1: 5, 2: 3, 3: 1},
    eyes: _eastEyes,
    noses: {0: 4, 1: 2, 3: 2, 5: 2, 7: 1},
  );
  static const viet = Kin(
    faces: {3: 9, 0: 1},
    skin: (2, 5),
    tones: _black,
    eyes: {0: 5, 1: 2, 2: 2, 3: 2, 4: 2, 5: 1, 7: 2},
    noses: {0: 4, 1: 3, 2: 2, 4: 2, 8: 2},
  );
  static const thai = Kin(
    faces: {4: 1},
    skin: (3, 6),
    tones: _black,
    noses: {0: 3, 1: 2, 2: 1, 4: 3, 8: 2},
  );
  static const malay = Kin(
    faces: {5: 8, 4: 2},
    skin: (4, 7),
    tones: _black,
    noses: {0: 3, 1: 2, 2: 1, 4: 4, 8: 2},
    beards: {0: 10, 1: 2, 2: 1, 3: 2},
  );
  static const indian = Kin(
    faces: {6: 1},
    skin: (4, 8),
    tones: _black,
    eyes: {0: 3, 1: 3, 5: 2, 6: 3, 7: 4},
    noses: {0: 3, 3: 1, 4: 1, 5: 3, 6: 3, 7: 2},
    beards: {0: 4, 1: 3, 2: 3, 3: 1, 4: 4, 5: 1},
  );
  static const arab = Kin(
    faces: {7: 1},
    skin: (3, 5),
    tones: _black,
    noses: {0: 2, 5: 3, 6: 3, 7: 3},
    beards: {0: 2, 1: 3, 3: 1, 4: 4, 5: 2},
  );
  static const nordic = Kin(
    faces: {8: 7, 9: 2},
    skin: (0, 1),
    tones: {1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 4, 7: 1},
    irises: {1: 1, 2: 1, 3: 3, 4: 6},
    beards: {0: 6, 1: 4, 4: 3, 5: 1},
  );
  static const british = Kin(
    faces: {9: 6, 8: 2},
    skin: (0, 1),
    tones: {0: 1, 1: 3, 2: 5, 3: 5, 4: 3, 5: 2, 7: 3},
    irises: {1: 3, 2: 2, 3: 3, 4: 4},
    beards: {0: 6, 1: 4, 2: 1, 4: 3, 5: 1},
  );
  static const french = Kin(
    faces: {10: 5, 9: 4},
    skin: (0, 3),
    tones: {0: 2, 1: 5, 2: 5, 3: 4, 4: 2, 5: 1},
    irises: {0: 2, 1: 4, 2: 3, 3: 2, 4: 2},
    beards: {0: 5, 1: 4, 2: 1, 3: 1, 4: 3, 5: 1},
  );
  static const latin = Kin(
    faces: {11: 1},
    skin: (2, 5),
    tones: {0: 8, 1: 6, 2: 3},
    irises: {0: 4, 1: 4, 2: 1},
    beards: {0: 4, 1: 4, 2: 1, 3: 1, 4: 2},
  );
  static const african = Kin(
    faces: {12: 7, 13: 3},
    skin: (6, 9),
    tones: {0: 9, 1: 2},
    irises: {0: 1},
    noses: {0: 3, 4: 4, 8: 2, 7: 1},
    beards: {0: 5, 1: 3, 3: 2, 4: 3},
    coiled: true,
  );
  static const caribbean = Kin(
    faces: {14: 6, 12: 3},
    skin: (5, 8),
    tones: {0: 8, 1: 4},
    irises: {0: 4, 1: 2},
    beards: {0: 5, 1: 3, 3: 2, 4: 3},
    coiled: true,
  );
}

/// Who lives in a country: its family lines with their odds, and how tall
/// its players are, in centimetres.
class People {
  const People(this.kin, this.men, this.women);
  final Map<Kin, int> kin;
  final (int, int) men, women;

  static People of(String nation) => _all[nation] ?? _kindred[nation]!;

  /// The countries without players of their own in the ranking, by the
  /// people who live there.
  static final _kindred = {
    for (final MapEntry(:key, :value) in _regions.entries)
      for (final code in key.split(' ')) code: value,
  };
  static const _regions = {
    'TH KH LA MM': People({Kin.thai: 1}, (163, 185), (153, 173)),
    'PH BN TL': People({Kin.malay: 6, Kin.thai: 3}, (162, 185), (152, 173)),
    'SG': People({Kin.chinese: 7, Kin.malay: 2, Kin.indian: 2}, (166, 188), (
      155,
      176,
    )),
    'HK MO TW': People({Kin.chinese: 1}, (168, 191), (157, 179)),
    'KP': People({Kin.korean: 1}, (166, 188), (155, 176)),
    'MN KZ KG BT': People({Kin.chinese: 5, Kin.korean: 3}, (166, 190), (
      155,
      177,
    )),
    'UZ TM TJ': People({Kin.arab: 3, Kin.korean: 2}, (167, 190), (156, 177)),
    'BD NP LK MV PK AF': People({Kin.indian: 1}, (165, 190), (153, 176)),
    'BH IR IQ JO KW LB OM PS QA SA SY AE YE EG DZ LY MA TN': People(
      {Kin.arab: 1},
      (168, 192),
      (156, 178),
    ),
    'TR AZ AM GE CY GR AL XK MT': People(
      {Kin.arab: 2, Kin.french: 5},
      (170, 194),
      (159, 180),
    ),
    'SE NO IS FO FI EE LV LT': People({Kin.nordic: 1}, (174, 201), (163, 186)),
    'DE AT CH LI LU NL BE PL CZ SK HU SI': People(
      {Kin.nordic: 4, Kin.british: 5, Kin.french: 3},
      (173, 200),
      (162, 185),
    ),
    'RU UA BY MD RO BG RS HR BA ME MK': People(
      {Kin.nordic: 3, Kin.british: 3, Kin.french: 5},
      (172, 199),
      (161, 184),
    ),
    'IT ES PT AD SM MC GI IL': People({Kin.french: 1}, (170, 194), (159, 180)),
    'GB IE': People(
      {Kin.british: 14, Kin.indian: 2, Kin.african: 1, Kin.caribbean: 1},
      (172, 197),
      (160, 183),
    ),
    'US CA NZ': People(
      {
        Kin.british: 9,
        Kin.chinese: 3,
        Kin.caribbean: 2,
        Kin.latin: 2,
        Kin.indian: 2,
        Kin.viet: 1,
      },
      (171, 197),
      (160, 183),
    ),
    'GL': People({Kin.korean: 3, Kin.nordic: 2}, (165, 190), (154, 177)),
    'AR UY': People({Kin.french: 7, Kin.latin: 4}, (170, 193), (158, 179)),
    'BO CL CO CR EC SV GT HN MX NI PA PY PE PR VE': People(
      {Kin.latin: 1},
      (164, 189),
      (153, 175),
    ),
    'AW BS BB BZ CU DM DO GD GY HT JM LC SR TT MU RE SC CV': People(
      {Kin.caribbean: 1},
      (169, 195),
      (158, 180),
    ),
    'CK FJ PF GU KI MH FM NR NC PW PG WS SB TO TV VU': People(
      {Kin.malay: 2, Kin.caribbean: 3},
      (168, 192),
      (158, 180),
    ),
    'AO BJ BW BF BI CM CF TD KM CG CD CI DJ GQ ER SZ ET GA GM GH GN GW KE '
            'LS LR MG MW ML MR MZ NA NE RW ST SN SL SO ZA SS SD TZ TG UG ZM ZW':
        People({Kin.african: 1}, (168, 196), (158, 182)),
  };

  static const _all = {
    'VN': People({Kin.viet: 1}, (163, 184), (153, 173)),
    'CN': People({Kin.chinese: 1}, (170, 196), (160, 184)),
    'KR': People({Kin.korean: 1}, (170, 192), (159, 180)),
    'JP': People({Kin.japanese: 1}, (166, 188), (154, 175)),
    'ID': People({Kin.malay: 8, Kin.chinese: 2}, (164, 187), (153, 174)),
    'MY': People({Kin.malay: 5, Kin.chinese: 4, Kin.indian: 2}, (165, 188), (
      154,
      175,
    )),
    'IN': People({Kin.indian: 1}, (166, 192), (154, 179)),
    'DK': People({Kin.nordic: 16, Kin.arab: 1, Kin.african: 1}, (176, 201), (
      164,
      186,
    )),
    'FR': People(
      {Kin.french: 13, Kin.african: 4, Kin.caribbean: 2, Kin.arab: 3},
      (171, 196),
      (160, 182),
    ),
    'AU': People(
      {
        Kin.british: 11,
        Kin.french: 2,
        Kin.chinese: 4,
        Kin.malay: 1,
        Kin.indian: 2,
        Kin.viet: 1,
      },
      (171, 197),
      (160, 183),
    ),
    'NG': People({Kin.african: 1}, (170, 196), (159, 181)),
    'BR': People(
      {Kin.latin: 8, Kin.caribbean: 5, Kin.french: 3, Kin.japanese: 1},
      (168, 193),
      (157, 179),
    ),
  };
}
