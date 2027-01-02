part of 'model.dart';

/// The library every head is put together from (see tool/anatomy.py): one
/// mesh, and how far each target moves its points. Lengths are in the units
/// of the library; a head is [scale] metres a unit.
class HeadLibrary {
  HeadLibrary._(
    this._near,
    this._far,
    this._group,
    this._ball,
    this._moves,
    this._ref,
    this._seams,
    this._cards,
  );
  static const scale = .110;

  int get _count => _group.length;
  final Float64List _ref;
  final _Weave _near, _far;
  final Uint16List _group;

  /// How far aside the middle of an eye is, and how wide the eye is.
  final (double, double) _ball;
  final Map<String, _Move> _moves;

  /// Where the close head lies on the picture of the skin.
  final _Seams _seams;

  /// Six kinds of brows, and the lashes of a man and of a woman.
  final List<_Card> _cards;
  static late HeadLibrary loaded;

  /// Reads the library at the start of [data] and how many bytes it took.
  static int load(ByteData data) {
    var at = 0;
    int whole() => data.getUint32((at += 4) - 4, Endian.little);
    int half() => data.getUint16((at += 2) - 2, Endian.little);
    double real() => data.getFloat32((at += 4) - 4, Endian.little);
    // Some points beside the skin come last, for the lashes to hang on.
    final n = whole(), beside = whole();
    final faces = whole(), far = whole(), moves = whole();
    final ref = Float64List(3 * (n + beside));
    for (int i = 0; i < ref.length; i++) {
      ref[i] = real();
    }
    Int32List corners(int count) {
      final list = Int32List(3 * count);
      for (int i = 0; i < list.length; i++) {
        list[i] = half();
      }
      return list;
    }

    final near = corners(faces);
    final seams = Float32List(6 * faces);
    for (int i = 0; i < seams.length; i++) {
      seams[i] = real();
    }
    final group = Uint16List(n);
    for (int i = 0; i < n; i++) {
      group[i] = half();
    }
    final coarse = corners(far);
    final ball = (real(), real());
    final all = <String, _Move>{};
    for (int m = 0; m < moves; m++) {
      final letters = whole(), count = whole();
      final name = String.fromCharCodes([
        for (int i = 0; i < letters; i++) data.getUint8(at++),
      ]);
      final size = real(), aside = real(), wide = real();
      final index = Uint16List(count), by = Float32List(3 * count);
      for (int i = 0; i < count; i++) {
        index[i] = half();
      }
      for (int i = 0; i < by.length; i++) {
        by[i] = data.getInt16((at += 2) - 2, Endian.little) * size;
      }
      all[name] = _Move(index, by, aside, wide);
    }
    final cards = [
      for (int k = whole(); k > 0; k--)
        () {
          final points = whole(), faces = whole();
          final on = Uint16List(3 * points);
          for (int i = 0; i < on.length; i++) {
            on[i] = half();
          }
          final rows = Float32List(8 * points);
          for (int i = 0; i < rows.length; i++) {
            rows[i] = real();
          }
          return _Card(on, rows, corners(faces));
        }(),
    ];
    final fine = _Weave.fine(near, n);
    final plain = _Weave.plain(coarse, group.reduce(max) + 1);
    final average = _average(ref, group, plain.count);
    final close = fine.necked(fine.laid(ref));
    loaded = HeadLibrary._(
      close,
      plain.necked(plain.laid(average)),
      group,
      ball,
      all,
      ref,
      _Seams(close, seams),
      cards,
    );
    _heads.clear();
    return at;
  }

  /// Moves [name] by so much of its full way.
  void _add(Float64List p, String name, double share) {
    final move = _moves[name];
    assert(move != null, name);
    if (move == null || share == 0) return;
    final at = move.at, by = move.by;
    for (int i = 0, k = 0; i < at.length; i++, k += 3) {
      final j = 3 * at[i];
      p[j] += by[k] * share;
      p[j + 1] += by[k + 1] * share;
      p[j + 2] += by[k + 2] * share;
    }
  }

  /// What [look] asks of every target.
  Map<String, double> _mix(Look look) {
    final mix = <String, double>{};
    void more(String name, double share) =>
        mix[name] = (mix[name] ?? 0) + share;
    final f = look.feminine;
    const grounds = ['asian', 'caucasian', 'african'];
    final face = Look.faces[look.face].moves;
    final whole = grounds.fold(0.0, (sum, g) => sum + (face[g] ?? 0));
    for (final g in grounds) {
      final share = (face[g] ?? 0) / whole;
      more('$g-male', share * (1 - f));
      more('$g-female', share * f);
    }
    // A man's jaw and brow are heavier; the softer parts suit a woman better.
    for (final (part, share) in [
      (face, 1.0),
      (Look.shapes[look.shape].moves, .46),
      (Look.eyeKinds[look.eyes].moves, .75),
      (Look.noses[look.nose].moves, .85 - .2 * f),
      (Look.mouths[look.mouth].moves, .5),
      (Look.earKinds[look.ears].moves, .7 - .2 * f),
      (Look.browKinds[look.brows].moves, .25),
    ]) {
      for (final MapEntry(:key, :value) in part.entries) {
        if (grounds.contains(key)) continue;
        // Hints of a nose: full ones are too much on top of each other.
        more(key, value * share * (key.startsWith('nose') ? .45 : .9));
      }
    }
    // Balance the shared features before applying the build.
    for (final MapEntry(:key, value: (him, her)) in _charm.entries) {
      more(key, (him + (her - him) * f) * (_whole.contains(key) ? 1 : _mild));
    }
    final (muscle, heavy, slim) = const [
      (.0, .0, .5),
      (.35, .0, .1),
      (.85, .1, .0),
      (.7, .08, .0),
      (.6, .14, .0),
      (.5, .24, .0),
    ][look.build];
    for (final (sex, share) in [('male', 1 - f), ('female', f)]) {
      more('muscle-$sex', muscle * share);
      more('heavy-$sex', heavy * share);
      more('slim-$sex', slim * share);
    }
    if (look.build >= 4) more('head-fat-incr', look.build == 5 ? .25 : .10);
    return mix;
  }

  /// Finishes the face [p] by hand where the targets fall short: a defined
  /// jawline, cheek volume and a continuous nose-to-chin profile.
  /// All masks use the original head so they stay aligned across builds.
  void _refine(Float64List p, double f) {
    double bell(double v, double at, double wide) {
      final t = (v - at) / wide;
      return t * t > 12 ? 0 : exp(-t * t);
    }

    for (int k = 0; k < p.length; k += 3) {
      final x = _ref[k], y = _ref[k + 1], z = _ref[k + 2];
      // A round crown.
      p[k] *= 1 + .02 * _ramp(.40, .95, z);
      if (z > .55) p[k + 2] -= (p[k + 2] - .55) * .03;
      if (y < -.1 || z > .6) continue;
      final u = x.abs(), front = _ramp(.45, .85, y);
      // The jaw, from the ear to the chin.
      final jaw = bell(z, -.78, .35) * _ramp(-.10, .32, y);
      p[k] *= 1 + (.058 - .05 * f) * jaw;
      final cheek = bell(z, -.51, .28) * bell(u, .45, .24) * front;
      p[k + 1] += (.065 - .025 * f) * cheek;
      final bridge = bell(z, -.13, .23) * bell(u, 0, .115) * front;
      p[k + 1] += (.058 - .026 * f) * bridge;
      // The nose: its wings closer, its tip a little back.
      final nose = bell(z, -.36, .17) * bell(u, 0, .24) * front;
      p[k] *= 1 - (.05 + .01 * f) * nose;
      p[k + 1] -= (.010 + .015 * f) * nose;
      p[k + 2] +=
          .012 * bell(z, -.38, .11) * bell(u, 0, .13) * _ramp(.95, 1.2, y);
      // The mouth lies back, and the chin comes forward.
      final mouth = bell(z, -.66, .17) * bell(u, 0, .40) * front;
      p[k] *= 1 + .075 * mouth;
      p[k + 1] -= (.065 - .015 * f) * mouth;
      final chin = bell(z, -1.02, .15) * bell(u, 0, .26) * front;
      p[k + 1] += (.045 - .015 * f) * chin;
      // A short nose, close above the mouth, and a short chin.
      final ahead = _ramp(.0, .75, y);
      p[k + 2] += (.030 + .030 * f) * _ramp(-.06, -.40, z) * ahead;
      p[k + 2] += (.018 + .016 * f) * _ramp(-.40, -.62, z) * ahead;
      p[k + 2] += (.052 - .014 * f) * _ramp(-.74, -1.0, z) * ahead;
    }
  }

  /// What every face needs in full: lips that meet, small ears that lie
  /// close, a slim head, and a slimmer neck for a woman.
  void _settle(Float64List p, double f) {
    double bell(double v, double at, double wide) {
      final t = (v - at) / wide;
      return t * t > 12 ? 0 : exp(-t * t);
    }

    for (int k = 0; k < p.length; k += 3) {
      final x = _ref[k], y = _ref[k + 1], z = _ref[k + 2];
      p[k] *= .965 - .15 * f * _ramp(-.95, -1.35, z);
      // Small ears that lie close.
      final ear = _ramp(.68, .80, x.abs()) * _ramp(.45, .30, y);
      if (ear > 0 && z > -.6 && z < .4) {
        p[k + 2] += (-.02 - p[k + 2]) * (.14 + .06 * f) * ear;
      }
      if (y < -.1 || z > .6) continue;
      final u = x.abs();
      // The lips meet.
      final apart = z + .668 - .22 * u * u;
      p[k + 2] -=
          .62 *
          apart *
          exp(-pow(apart / .060, 4)) *
          bell(u, 0, .30) *
          _ramp(.85, 1.0, y);
    }
  }

  /// Draws the upper lids of [p] down to the lower ones, round a ball [wide]
  /// that lies [back] from where eyes lie.
  void _shut(Float64List p, double wide, double back) {
    final q = _near.split(p);
    final own = p.length;
    for (int side = 0; side < 2; side++) {
      List<P> edge(List<int> points) =>
          [for (final i in points) P(q[3 * i], q[3 * i + 1], q[3 * i + 2])]
            ..sort((a, b) => a.x.compareTo(b.x));
      final up = edge(_lids[side]), low = edge(_lows[side]);
      double at(List<P> line, double x) {
        if (x <= line.first.x) return line.first.z;
        for (int i = 1; i < line.length; i++) {
          final a = line[i - 1], b = line[i];
          if (x > b.x) continue;
          return a.z + (b.z - a.z) * (x - a.x) / max(1e-9, b.x - a.x);
        }
        return line.last.z;
      }

      final from = up.first.x, to = up.last.x, heart = (from + to) / 2;
      final sign = heart.sign;
      for (int k = 0; k < own; k += 3) {
        final x = p[k], z = p[k + 2];
        if (x * sign < 0 || x < from || x > to || _ref[k + 1] < .45) continue;
        final high = at(up, x), deep = at(low, x), gap = high - deep;
        if (gap < .004 || z < deep + .45 * gap || z > high + .09) continue;
        final down = 1 - _ramp(.005, .085, z - high);
        p[k + 2] = z - gap * 1.04 * down;
        // Out over the ball.
        final a = x - heart, c = p[k + 2] + .0135;
        final r = wide * 1.10, rest = r * r - a * a - c * c;
        if (rest > 0) {
          final out = .0812 / scale - back + sqrt(rest);
          if (p[k + 1] < out) p[k + 1] += (out - p[k + 1]) * min(1, down * 1.6);
        }
      }
    }
  }

  /// Lets the face [p] show its [mood].
  void _feel(Float64List p, Mood mood) {
    if (mood == Mood.calm) return;
    double bell(double v, double at, double wide) {
      final t = (v - at) / wide;
      return t * t > 12 ? 0 : exp(-t * t);
    }

    for (int k = 0; k < p.length; k += 3) {
      final x = _ref[k], y = _ref[k + 1], z = _ref[k + 2], u = x.abs();
      if (y < .2 || z > .6 || z < -1.3) continue;
      final line = -.668 + .22 * u * u, apart = z - line;
      final front = _ramp(.45, .85, y);
      if (mood == Mood.friendly) {
        // The base face already lifts the lip corners and closes the mouth.
        // Raise the corners slightly without pulling the lips sideways.
        final corner = bell(u, .26, .14) * bell(apart, 0, .15) * front;
        p[k + 2] += .014 * corner;
        final cheek = bell(u, .43, .23) * bell(z, -.37, .20) * front;
        p[k + 1] += .018 * cheek;
        p[k + 2] += .013 * cheek;
        // Ease the upper lid open, tapering off before the brow and canthi.
        final lid = bell(u, .30, .135) * bell(z, .035, .065) * front;
        final ease = _ramp(.065, .010, p[k + 2]);
        p[k + 2] += .015 * ease * lid * _ramp(-.045, .025, z);
        continue;
      }
      final corner = bell(u, .27, .12) * bell(z, -.65, .13) * front;
      if (mood == Mood.joy) {
        // The corners of the mouth go out and up, and the cheeks with them.
        p[k] += x.sign * .043 * corner;
        p[k + 1] -= .030 * corner;
        p[k + 2] += .047 * corner;
        final cheek = bell(u, .42, .17) * bell(z, -.36, .17) * front;
        p[k + 1] += .035 * cheek;
        p[k + 2] += .035 * cheek;
        // The lips part over the teeth.
        final gap = 1 - _fourth((u / .275).clamp(.0, 1.0));
        p[k + 2] += .033 * gap * bell(apart, .05, .085) * front;
        p[k + 2] -=
            .045 *
            gap *
            _ramp(.85, 1.0, y) *
            _ramp(.020, -.035, apart) *
            bell(min(apart, 0), 0, .5);
        // Smiling eyes, and brows at ease.
        final under = bell(u, .29, .18) * bell(z, -.14, .07) * front;
        p[k + 1] += .016 * under;
        p[k + 2] += .030 * under;
        p[k + 2] += .020 * bell(u, .30, .25) * bell(z, .19, .09) * front;
      } else {
        // The corners sink, and the lips press together.
        p[k + 2] -= .040 * corner;
        p[k + 2] += .012 * bell(u, 0, .14) * bell(z, -.72, .12) * front;
        // The brows rise towards each other.
        final brow = bell(z, .18, .11) * front;
        p[k + 2] +=
            (.050 * bell(u, .12, .11) - .030 * bell(u, .46, .14)) * brow;
        p[k] -= x.sign * .018 * bell(u, .13, .08) * brow;
      }
    }
  }

  /// How much of it: real faces are good-looking by themselves.
  static const _mild = .45;
  static const _whole = {
    'head-fat-decr',
    'cheek-volume-incr',
    'mouth-upperlip-volume-decr',
    'mouth-lowerlip-volume-decr',
    'mouth-angles-up',
  };

  /// What makes a face handsome, for a man and for a woman.
  static const _charm = {
    'eye-scale-incr': (.60, .76),
    'eye-corner2-up': (.15, .35),
    'eye-height2-incr': (.44, .16),
    'eyebrows-trans-up': (.14, .18),
    'head-oval': (.05, .30),
    'head-scale-horiz-decr': (.12, .28),
    'head-scale-vert-incr': (.0, .0),
    'mouth-upperlip-volume-decr': (.35, .30),
    'mouth-lowerlip-volume-decr': (.35, .25),
    'head-fat-decr': (.24, .18),
    'cheek-bones-incr': (.25, .10),
    'cheek-volume-incr': (.16, .12),
    'chin-width-incr': (.32, .04),
    'chin-bones-incr': (.10, .0),
    'chin-prominent-incr': (.20, .05),
    'chin-height-decr': (.0, .25),
    'nose-scale-horiz-decr': (0.35, 0.5),
    'nose-scale-vert-decr': (0.25, 0.4),
    'nose-scale-depth-decr': (.10, .25),
    'nose-point-width-decr': (.25, .40),
    'nose-greek-incr': (.15, .0),
    'mouth-angles-up': (.32, .36),
    'mouth-scale-horiz-incr': (.45, .25),
    'neck-scale-horiz-decr': (.0, .55),
  };

  /// The heads last used, for a court ([near] is false) and close up.
  static final _heads = <(int, bool, bool, Mood), ReadyHead>{};
  ReadyHead head(
    Look look, {
    required bool near,
    bool distant = false,
    Mood mood = Mood.calm,
  }) {
    final key = (look.copyWith(height: Look.lowest).id, near, distant, mood);
    final old = _heads.remove(key);
    if (old != null) return _heads[key] = old;
    if (_heads.length > 23) _heads.remove(_heads.keys.first);
    final ReadyHead made;
    if (distant) {
      final full = head(look, near: false, mood: mood);
      made = full.lighter();
    } else {
      made = _build(look, near, mood);
    }
    return _heads[key] = made;
  }

  /// Takes in a head for the court that was made elsewhere.
  void keep(Look look, Mood mood, ReadyHead head) =>
      _heads[(look.copyWith(height: Look.lowest).id, false, false, mood)] =
          head;

  /// The unmoved head, to tell which point is the tip of the nose.
  late final _plainNear = _near.laid(_ref), _plainFar = _far.laid(_far0(_ref));
  Float64List _far0(Float64List p) => _average(p, _group, _far.count);

  /// The middle of each group of the points [p].
  static Float64List _average(Float64List p, Uint16List group, int n) {
    final q = Float64List(3 * n), share = Float64List(n);
    for (int i = 0; i < group.length; i++) {
      final g = group[i];
      share[g]++;
      for (int c = 0; c < 3; c++) {
        q[3 * g + c] += p[3 * i + c];
      }
    }
    for (int i = 0; i < q.length; i++) {
      q[i] /= share[i ~/ 3];
    }
    return q;
  }

  /// How much each point belongs to what the targets [names] move.
  Float64List _region(List<String> names, bool near, [double power = 1]) {
    final own = Float64List(_count);
    for (final name in names) {
      final move = _moves[name]!;
      var most = 1e-9;
      final size = Float64List(move.at.length);
      for (int i = 0, k = 0; i < size.length; i++, k += 3) {
        final x = move.by[k], y = move.by[k + 1], z = move.by[k + 2];
        most = max(most, size[i] = sqrt(x * x + y * y + z * z));
      }
      for (int i = 0; i < size.length; i++) {
        if (move.at[i] >= _count) continue;
        own[move.at[i]] = max(own[move.at[i]], pow(size[i] / most, power) + .0);
      }
    }
    final spread = Float64List(3 * _count);
    for (int i = 0; i < _count; i++) {
      spread[3 * i] = own[i];
    }
    final full = near ? _near.split(spread) : _far0(spread);
    return Float64List.fromList([
      for (int i = 0; i < full.length; i += 3) full[i],
    ]);
  }

  late final _ears = [
    for (final near in [false, true]) _region(['ear-wing-incr'], near),
  ];

  ReadyHead _build(Look look, bool near, Mood mood) {
    final p = Float64List.fromList(_ref);
    var (aside, wide) = _ball;
    for (final MapEntry(:key, :value) in _mix(look).entries) {
      _add(p, key, value);
      aside += _moves[key]!.aside * value;
      wide += _moves[key]!.wide * value;
    }
    final real = Float64List.fromList(p);
    _refine(p, look.feminine);
    for (int i = 0; i < p.length; i++) {
      p[i] = real[i] + (p[i] - real[i]) * _mild;
    }
    _settle(p, look.feminine);
    aside *= .965;
    // Larger eyes, lids and all.
    final open = 1.055 + .005 * look.feminine;
    for (int k = 0; k < p.length; k += 3) {
      if (_ref[k + 1] < .45) continue;
      final s = _ref[k].sign;
      final x = (_ref[k].abs() - _ball.$1) / .30, z = (_ref[k + 2] + .01) / .22;
      final d = x * x + z * z;
      if (d > 4) continue;
      final by = (open - 1) * exp(-d * d * .8) * _ramp(.03, .16, _ref[k].abs());
      p[k] += (p[k] - s * aside) * by;
      p[k + 2] += (p[k + 2] + .0135) * by * (z > 0 ? .55 : .15);
    }
    _feel(p, mood);
    final back = wide * (open - 1) * .75;
    wide *= open;
    // The brows stay where they are when the lids close.
    Float64List? above;
    if (near && mood == Mood.regret) {
      above = _near.laid(p);
      for (int i = 0; i < above.length; i++) {
        above[i] *= scale;
      }
      _shut(p, wide, back);
    }
    final weave = near ? _near : _far;
    final skin = weave.laid(near ? p : _far0(p));
    final plain = near ? _plainNear : _plainFar;
    final n = weave.count;
    if (near) {
      weave.smooth(skin, _calm, const [.55, .45]);
      weave.smooth(skin, _under, const [.6, .6]);
    }
    final body = Body(true, detail: near);
    final ears = _ears[near ? 1 : 0];
    final skull = _Skull(skin, n, ears);
    final cut = HairCut.all[look.hair];
    final colours = _paint(look, cut, plain, n, near);
    // Short hair stands a little off the scalp.
    for (int i = 0; i < 3 * (n + _Weave.collar * weave.rim.length); i++) {
      skin[i] *= scale;
    }
    for (int i = 0; i < n; i++) {
      final full = colours.cover[i];
      if (full == 0) continue;
      final k = 3 * i;
      final x = skin[k], y = skin[k + 1] + .008, z = skin[k + 2] - .030;
      final up = cut.stubble * full / sqrt(x * x + y * y + z * z);
      skin[k] += x * up;
      skin[k + 1] += y * up;
      skin[k + 2] += z * up;
    }
    final total = n + _Weave.collar * weave.rim.length;
    _column(skin, n, weave.rim, look.feminine);
    final from = body.points.extend(total);
    body.points.raw.setRange(from, from + 3 * total, skin);
    final tint = body.colors.extend(total);
    for (int i = 0; i < n; i++) {
      body.colors.raw[tint + i] = colours.rgb[i];
    }
    final throat = _shade(Look.skins[look.skin], .80);
    for (int i = n; i < total; i++) {
      final blend = ((i - n) ~/ weave.rim.length + 1) / _Weave.collar;
      final rim = weave.rim[(i - n) % weave.rim.length];
      body.colors.raw[tint + i] = near
          ? _shade(colours.rgb[rim], 1 - .16 * min(1, blend * 2.5))
          : _Comb.blend(
              _Comb.blend(colours.rgb[rim], throat, .7),
              _shade(Look.skins[look.skin], .84),
              min(1, blend * 2.5),
            );
    }
    final f = body.faces.extend(weave.all.length ~/ 3);
    body.faces.raw.setRange(f, f + weave.all.length, weave.all);
    body.normals.extend(total);
    _turn(body, total);
    if (near) {
      weave.smooth(body.normals.raw, _still, const [.6, .45]);
      _soften(body, n, total, ears, look.feminine == 1);
      _seams.cut(body, total, look.feminine == 1 ? _plainNear : null);
    }
    final tied = body.points.length;
    // Dark between the lips, whichever way they part.
    final mouth = 3 * _lip[near ? 1 : 0];
    body.oval(
      P(0, skin[mouth + 1] - .0150, skin[mouth + 2]),
      .019,
      .010,
      .0045,
      mood == Mood.joy && !near ? 0xf3efe8 : _shade(Look.skins[look.skin], .26),
      segments: near ? 20 : 6,
    );
    // The eyes, whose lids close round them.
    for (final s in [-1.0, 1.0]) {
      _eye(
        body,
        look,
        P(aside * scale * s, .0812 - back * scale, -.0014),
        wide * scale,
        near,
        mood,
      );
    }
    if (near) {
      _teeth(body, skin, mood == Mood.joy);
      final tone = Look.tones[look.tone];
      // Fair brows are darker than the hair.
      final brow = _shade(
        tone,
        1 - .5 * _ramp(60, 200, (tone >> 16 & 255) + .0),
      );
      final browStart = body.points.length;
      _cards[look.brows].hang(body, p, above ?? skin, _count, brow, .004);
      // Keep the original textured brow. Give the inner end more body
      // and ease the steep peak of the angled style.
      if (look.brows == 5) {
        for (var i = browStart; i < body.points.length; i++) {
          final v = body.points[i], x = v.x.abs();
          final arch = _ramp(.012, .042, x) * _ramp(.061, .042, x);
          final line = .008 + .008 * arch;
          final lift = .004 - .003 * arch - .003 * _ramp(.045, .060, x);
          final thickness = .42 - .22 * look.feminine;
          body.points[i] = v + P(0, 0, lift + (v.z - line) * thickness);
        }
      }
      if (mood == Mood.friendly) {
        // Lift the inner brow to release the frown, keeping the tail.
        for (var i = browStart; i < body.points.length; i++) {
          final v = body.points[i];
          body.points[i] =
              v + P(0, 0, .0004 + .0030 * _ramp(.052, .012, v.x.abs()));
        }
      }
      // Every mood has the same parts, so that one can turn into another:
      // what does not show is inside the head.
      final shut = mood == Mood.regret, her = look.feminine > .5;
      void inside(int from) {
        for (int i = from; i < body.points.length; i++) {
          body.points.raw[3 * i + 1] -= .045;
        }
      }

      final line = body.points.length;
      for (final low in _lows) {
        _closed(body, skin, low, look.feminine);
      }
      if (!shut) inside(line);
      final lashes = body.points.length;
      _cards[her ? 7 : 6].hang(
        body,
        p,
        skin,
        _count,
        her ? 0x0c090b : 0x1d1513,
        .006,
        both: true,
      );
      if (shut) inside(lashes);
    }
    final bare = body.points.length;
    cut._growOn(
      _Comb(
        body,
        skull,
        Look.tones[look.tone],
        Look.skins[look.skin],
        near,
        cut.sides,
      ),
    );
    return ReadyHead(body, tied, bare);
  }

  /// Rounds the lower neck and the rings under it to one even column, slim on
  /// a woman.
  static void _column(Float64List skin, int n, Int32List rim, double f) {
    if (f == 1) {
      // Blend the nape down from the skull, but leave the jaw intact.
      // The centreline recedes towards the shoulders and the base widens
      // continuously, independent of the uneven cut around the source mesh.
      for (int k = 0; k < skin.length; k += 3) {
        final z = skin[k + 2];
        if (z > -.065) continue;
        final x = skin[k], y = skin[k + 1];
        final throat = _ramp(-.04, .035, y);
        final blend = _ramp(-.065 - .056 * throat, -.154 - .012 * throat, z);
        if (blend == 0) continue;
        final depth = _ramp(-.087, -.202, z);
        final flare = _ramp(-.119, -.215, z);
        final axis = -.010 - .008 * depth;
        final dy = y + .022;
        final radius = sqrt(x * x + dy * dy);
        if (radius < .022) continue;
        skin[k] += (x * (.052 + .022 * flare) / radius - x) * blend;
        skin[k + 1] += (axis + dy * (.055 + .016 * flare) / radius - y) * blend;
      }
      return;
    }
    var wide = .0, front = -1.0, back = 1.0, top = -1.0;
    for (final i in rim) {
      wide = max(wide, skin[3 * i].abs());
      front = max(front, skin[3 * i + 1]);
      back = min(back, skin[3 * i + 1]);
      top = max(top, skin[3 * i + 2]);
    }
    final middle = (front + back) / 2,
        deep = (front - back) / 2 * (1 - .10 * f);
    wide *= .88 - .06 * f;
    final flare = .90 + .24 * f;
    for (int i = 0; i < n + _Weave.collar * rim.length; i++) {
      final k = 3 * (i < n ? i : rim[(i - n) % rim.length]), z = skin[k + 2];
      final by = i < n ? _ramp(top + .022 + .010 * f, top, z) : 1.0;
      if (by == 0) continue;
      final x = skin[k] / wide, y = (skin[k + 1] - middle) / deep;
      final l = sqrt(x * x + y * y);
      // Inside the throat.
      if (l < .6) continue;
      final ring = i < n ? 0.0 : ((i - n) ~/ rim.length + 1) / _Weave.collar;
      final out = (1 + (flare - 1) * ring * ring) / l;
      skin[3 * i] += (x * out * wide - skin[3 * i]) * by;
      skin[3 * i + 1] += (middle + y * out * deep - skin[3 * i + 1]) * by;
    }
  }

  /// An eye: the white in the shade of its lid, a wide iris with a dark rim
  /// that is lighter below, and the light in it.
  ///
  /// [shut], the ball wears the skin of the lid instead, and the iris is
  /// inside it.
  static void _eye(
    Body body,
    Look look,
    P heart,
    double size,
    bool near,
    Mood mood,
  ) {
    final shut = mood == Mood.regret;
    final r = size * 1.05, from = body.points.length;
    if (near) {
      // A real eye, seen from the front, in the shade of its lid.
      if (shut) heart = heart - const P(0, .016);
      body.oval(heart, r, r, r, 0xffffff, segments: 52);
      final count = body.points.length - from, at = Float32List(2 * count);
      final irisScale = .22 - .095 * look.feminine;
      for (int i = 0; i < count; i++) {
        final p = body.points[from + i];
        final x = (p.x - heart.x) / r, up = (p.z - heart.z) / r;
        final tile = 4 + look.iris * 140 + 68;
        // Keep the iris proportionate to the lid opening. Center the iris
        // on each eye so the gaze follows the head as the preview rotates.
        final v = up - .025;
        final zoom =
            66 * (1 + irisScale * (1 - _ramp(.32, .86, x * x + v * v)));
        at[2 * i] = (tile + x * zoom) / 2048;
        at[2 * i + 1] = 1 + (740 + 2 + 68 - v * zoom) / 2048;
        body.colors[from + i] = _shade(
          0xfffdfb,
          (1 - .42 * _ramp(.10, .50, up)) *
              (1 - .20 * _ramp(.48, .95, x.abs())),
        );
      }
      body.hide.add((start: from, at: at));
      // The light in it.
      body.oval(
        heart + P(-r * .13, r, r * .15),
        r * .075,
        .0003,
        r * .085,
        0xffffff,
        segments: 12,
      );
      return;
    }
    final lid = _shade(Look.skins[look.skin], .94);
    body.oval(heart, r, r, r, shut ? lid : 0xe4dfda, segments: 8);
    final iris = Look.irises[look.iris];
    // Flat on the ball, a hair further out each time.
    void disc(double wide, double out, int colour, [double up = 0]) =>
        body.oval(
          heart + P(0, r * (shut ? .5 : out), up),
          wide,
          .0004,
          wide,
          colour,
          segments: 6,
        );
    disc(r * .56, .955, _shade(iris, .42), r * .05);
  }

  /// How freely each point may be smoothed: [_calm] for the skin itself, the
  /// folds from nose to mouth and the cheeks, [_still] for the light on it,
  /// everywhere but on lids, lips, nostrils and ears.
  late final _calm = _quiet(.9, .45), _still = _quiet(1, .65);
  Float64List _quiet(double most, double nose) {
    final p = _plainNear, ears = _ears[1];
    return Float64List.fromList([
      for (int i = 0; i < _near.count; i++)
        () {
          final x = p[3 * i].abs(), y = p[3 * i + 1], z = p[3 * i + 2];
          if (y < .1) return .0;
          double spot(double cx, double cz, double w, double h) => exp(
            -pow(pow((x - cx) / w, 2) + pow((z - cz) / h, 2), 2),
          ).toDouble();
          final eye = spot(.29, 0, .25, z < 0 ? .105 : .15),
              lips = spot(0, -.67, .33, .17);
          final tip = spot(0, -.36, .20, .18);
          return most *
              (1 - eye) *
              (1 - lips) *
              (1 - (1 - nose) * tip) *
              (1 - _share(ears[i] * 4)) *
              _ramp(.1, .3, y);
        }(),
    ]);
  }

  /// Below the eyes, where no bag is to show.
  late final _under = Float64List.fromList([
    for (int i = 0; i < _near.count; i++)
      _plainNear[3 * i + 1] < .4
          ? 0
          : exp(
              -pow((_plainNear[3 * i].abs() - .31) / .24, 4) -
                  pow((_plainNear[3 * i + 2] + .185) / .085, 4),
            ).toDouble(),
  ]);

  /// The point in the middle of the line between the lips.
  late final _lip = [
    for (final p in [_plainFar, _plainNear])
      () {
        var best = 0, least = 9.0;
        for (int i = 0; 3 * i < p.length; i++) {
          final x = p[3 * i].abs(), y = p[3 * i + 1], z = p[3 * i + 2];
          final off = x + (y - 1.05).abs() + 2 * (z + .668).abs();
          if (off < least) {
            least = off;
            best = i;
          }
        }
        return best;
      }(),
  ];

  /// The rims of the upper and the lower lip, from corner to corner.
  late final _rims = [
    for (final off in const [.016, -.036])
      () {
        const steps = 16;
        final p = _plainNear;
        final best = List.filled(steps + 1, 0);
        final least = List.filled(steps + 1, 9.0);
        for (int i = 0; i < _near.count; i++) {
          final x = p[3 * i], y = p[3 * i + 1], z = p[3 * i + 2];
          if (y < .85 || x.abs() > .30 || (z + .66).abs() > .2) continue;
          final shut = 1 - _fourth(min(1, x.abs() / .27));
          final high = (z - (-.668 + .22 * x * x + off * shut)).abs();
          for (int k = 0; k <= steps; k++) {
            final aside = (x - .27 * (2 * k / steps - 1)).abs();
            // The outside of the lip, not the gum behind it.
            final d = aside + 1.6 * high - .8 * y;
            if (d < least[k]) {
              least[k] = d;
              best[k] = i;
            }
          }
        }
        return best;
      }(),
  ];

  /// What an open smile shows between the lips: one even row of teeth, and
  /// the dark of the mouth below it. Lips that are not [open] hide it.
  void _teeth(Body body, Float64List skin, bool open) {
    final n = _rims[0].length;
    final [top, low] = [
      for (final rim in _rims)
        () {
          final line = [
            for (final i in rim)
              P(skin[3 * i], skin[3 * i + 1], skin[3 * i + 2]),
          ];
          for (int pass = 0; pass < 8; pass++) {
            for (int i = 1; i < n - 1; i++) {
              line[i] = (line[i - 1] + line[i] * 2 + line[i + 1]) * .25;
            }
          }
          return line;
        }(),
    ];
    final ends = [top.first.mix(low.first, .5), top.last.mix(low.last, .5)];
    const rows = [0.0, .13, .69, .78, 1.0];
    const shades = [0x8d7468, 0xd7c7ba, 0xcdbcb0, 0x4a1d1c, 0x3a1516];
    final from = body.points.length;
    for (int i = 0; i < n; i++) {
      // Closed to a point at both corners.
      final t = 2 * i / (n - 1) - 1, wide = open ? sqrt(1 - t * t) : 0.0;
      final end = ends[t < 0 ? 0 : 1], shut = _fourth(t);
      final a = top[i].mix(end, shut), b = low[i].mix(end, shut);
      // A subtle scallop at the biting edge keeps the upper teeth
      // distinct without adding geometry to the expression blend.
      final seam = i.isEven ? 1.0 : 0.0;
      final normal = P(t * .62, 1, .04).unit;
      for (int j = 0; j < rows.length; j++) {
        final down = rows[j] - (j == 2 ? .065 * seam : 0);
        body.points.add(a.mix(b, down * wide) + const P(0, .0004));
        body.normals.add(normal);
        body.colors.add(
          _Comb.blend(
            shades[j],
            0x3a1516,
            max(.09 * seam, _ramp(.54, .96, t.abs())),
          ),
        );
      }
    }
    for (int i = 0; i < n - 1; i++) {
      for (int j = 0; j < rows.length - 1; j++) {
        final a = from + i * rows.length + j, b = a + rows.length;
        body.faces.add((a, b, a + 1));
        body.faces.add((a + 1, b, b + 1));
      }
    }
    body.lifts.add((start: from, end: body.points.length, by: .008));
  }

  /// The edge of each upper lid, from the nose outward: of all points in
  /// front of the eye, those nearest to its middle.
  late final _lids = _edges(1), _lows = _edges(-1);
  List<List<int>> _edges(double up) => [
    for (final s in [-1.0, 1.0])
      () {
        final p = _plainNear;
        final (aside, wide) = _ball;
        const steps = 22;
        final best = List.filled(steps + 1, -1);
        final least = List.filled(steps + 1, 9.0);
        for (int i = 0; i < _near.count; i++) {
          final x = (p[3 * i] * s - aside) / wide,
              z = (p[3 * i + 2] + .0135) / wide;
          final d = sqrt(x * x + z * z);
          if (d > 1.5 || d < .2) continue;
          final y = (p[3 * i + 1] - .0812 / scale) / wide;
          // Only what lies over the ball.
          if (y < sqrt(max(.0, 1.06 - d * d)) + .02) continue;
          final a = atan2(z * up, -x);
          final at = (a / pi * steps).round();
          if (a < -.12 || at < 0 || at > steps) continue;
          if (d < least[at]) {
            least[at] = d;
            best[at] = i;
          }
        }
        return [
          for (final i in best)
            if (i >= 0) i,
        ];
      }(),
  ];

  /// The lashes of a closed eye, one soft dark line along the lower lid.
  static void _closed(Body body, Float64List skin, List<int> low, double f) {
    final line = [
      for (final i in low) P(skin[3 * i], skin[3 * i + 1], skin[3 * i + 2]),
    ]..sort((a, b) => a.x.compareTo(b.x));
    final n = line.length;
    if (n < 4) return;
    for (int pass = 0; pass < 12; pass++) {
      for (int i = 1; i < n - 1; i++) {
        line[i] = (line[i - 1] + line[i] * 2 + line[i + 1]) * .25;
      }
    }
    final from = body.points.length;
    for (int i = 0; i < n; i++) {
      final thick =
          (.0007 + .0006 * f) * sqrt(sin(pi * (.04 + .92 * i / (n - 1))));
      for (final up in [-thick * 1.3, thick * .7]) {
        body.points.add(line[i] + P(0, .0012, up));
        body.normals.add(const P(0, .6, -.8));
        body.colors.add(0x1a1011);
      }
    }
    for (int i = 0; i < n - 1; i++) {
      final a = from + 2 * i;
      body.faces.add((a, a + 1, a + 2));
      body.faces.add((a + 1, a + 3, a + 2));
    }
    body.lifts.add((start: from, end: body.points.length, by: .008));
  }

  /// Turns the skin a little towards the round of the head, so light runs
  /// softly over the cheeks.
  static void _soften(
    Body body,
    int count,
    int total,
    Float64List ears,
    bool fitted,
  ) {
    final p = body.points.raw, n = body.normals.raw;
    // The neck is a smooth column.
    for (int i = 0; i < total; i++) {
      final k = 3 * i;
      final by = fitted
          ? 9 * _ramp(-.095, -.150, p[k + 2])
          : 14 * _ramp(-.112, -.135, p[k + 2]);
      if (by == 0) continue;
      final x = p[k], y = p[k + 1] + .022, l = sqrt(x * x + y * y);
      final a = n[k] + x / l * by, b = n[k + 1] + y / l * by, c = n[k + 2];
      final w = 1 / sqrt(a * a + b * b + c * c);
      n[k] = a * w;
      n[k + 1] = b * w;
      n[k + 2] = c * w;
    }
    for (int i = 0; i < count; i++) {
      final k = 3 * i, by = .12 * (1 - _share(ears[i] * 3));
      if (by == 0) continue;
      final x = p[k], y = p[k + 1] - .01, z = (p[k + 2] + .035) * .7;
      final l = sqrt(x * x + y * y + z * z);
      final a = n[k] + x / l * by,
          b = n[k + 1] + y / l * by,
          c = n[k + 2] + z / l * by;
      final w = 1 / sqrt(a * a + b * b + c * c);
      n[k] = a * w;
      n[k + 1] = b * w;
      n[k + 2] = c * w;
    }
  }

  static int _shade(int c, double by) {
    int part(int shift) => ((c >> shift & 255) * by).round().clamp(0, 255);
    return part(16) << 16 | part(8) << 8 | part(0);
  }

  /// Normals of the first [count] points, from the faces so far.
  static void _turn(Body body, int count) {
    final p = body.points.raw, n = body.normals.raw, f = body.faces.raw;
    n.fillRange(0, 3 * count, 0);
    for (int i = 0; i < 3 * body.faces.length; i += 3) {
      final a = 3 * f[i], b = 3 * f[i + 1], c = 3 * f[i + 2];
      final ax = p[b] - p[a],
          ay = p[b + 1] - p[a + 1],
          az = p[b + 2] - p[a + 2];
      final bx = p[c] - p[a],
          by = p[c + 1] - p[a + 1],
          bz = p[c + 2] - p[a + 2];
      final x = ay * bz - az * by, y = az * bx - ax * bz, z = ax * by - ay * bx;
      for (final k in [a, b, c]) {
        n[k] += x;
        n[k + 1] += y;
        n[k + 2] += z;
      }
    }
    for (int k = 0; k < 3 * count; k += 3) {
      final l = sqrt(n[k] * n[k] + n[k + 1] * n[k + 1] + n[k + 2] * n[k + 2]);
      final s = 1 / max(l, 1e-12);
      n[k] *= s;
      n[k + 1] *= s;
      n[k + 2] *= s;
    }
  }

  /// Skin, lips, brows, beard and the scalp, by where a point lies on the
  /// unmoved head, so they move along with its features.
  ({Int32List rgb, Float64List cover}) _paint(
    Look look,
    HairCut cut,
    Float64List plain,
    int n,
    bool near,
  ) {
    final rgb = Int32List(n), cover = Float64List(n);
    final base = Look.skins[look.skin], tone = Look.tones[look.tone];
    final ears = _ears[near ? 1 : 0];
    final dark = look.skin / (Look.skins.length - 1), f = look.feminine;
    // Warm, as skin is under lamps.
    final br = near ? look.hide >> 16 & 255 : (base >> 16 & 255) * 1.10,
        bg = near ? look.hide >> 8 & 255 : (base >> 8 & 255) * 1.06,
        bb = near ? look.hide & 255 : (base & 255) * 1.03;
    final hr = tone >> 16 & 255, hg = tone >> 8 & 255, hb = tone & 255;
    final beard = look.beard;
    for (int i = 0; i < n; i++) {
      final x = plain[3 * i], y = plain[3 * i + 1], z = plain[3 * i + 2];
      final u = x.abs();
      var r = 1.0, g = 1.0, b = 1.0;
      double spot(double cx, double cy, double w, double h) {
        if (y < .34) return 0;
        final a = (u - cx) / w, b = (z - cy) / h, d = a * a + b * b;
        return d > 9 ? 0 : exp(-d);
      }

      void tint(double weight, double tr, double tg, double tb) {
        // Close up the picture of the skin has all this.
        if (near) return;
        r *= 1 + weight * tr;
        g *= 1 + weight * tg;
        b *= 1 + weight * tb;
      }

      // Round the eyes, the cheeks, under the nose and the lip, the jaw.
      tint(spot(.31, .03, .2, .09), -.04, -.06, -.06);
      tint(spot(.31, -.18, .19, .055), .09, .10, .10);
      tint(spot(.44, -.27, .17, .13), .04, -.04 - .03 * f, -.03 - .02 * f);
      tint(spot(0, -.40, .15, .05) * (near ? 1 : .45), -.10, -.13, -.13);
      tint(spot(0, -.94, .43, .22), -.03, -.03, -.03);
      tint(spot(.56, -.50, .16, .18), -.05, -.06, -.06);
      tint(spot(0, -.14, .057, .21), .07, .08, .08);
      tint(
        _ramp(-.90, -1.12, z) * ((y - .05) * 2).clamp(.0, 1.0),
        -.20,
        -.24,
        -.25,
      );
      tint(ears[i] * .8, .02, -.07, -.06);
      // The line of the lashes, heavier on a woman.
      tint(
        spot(.3, .046, .17, .019),
        -.36 - .2 * f,
        -.42 - .2 * f,
        -.40 - .2 * f,
      );
      var cr = br * r, cg = bg * g, cb = bb * b;
      // Lips: a deeper red of the same skin, and the line between them.
      const corner = .262;
      var lip = .0;
      if (u < corner && y > .9) {
        final t = u / corner, line = -.668 + .22 * u * u;
        final round = sqrt(1 - t * t);
        final top =
            line + .094 * pow(round, 1.25) - .010 * exp(-pow(u / .03, 2));
        final bottom = line - .128 * round;
        final soft = near ? .016 : .05;
        lip =
            _ramp(top + soft, top - soft, z) *
            _ramp(bottom - soft, bottom + soft, z);
        final red = near ? 0.0 : .46 + .26 * f;
        final lr = br * (.92 - .08 * dark) + 8 * f,
            lg = bg * (.64 - .08 * f),
            lb = bb * (.70 - .04 * f);
        cr += (lr - cr) * lip * red;
        cg += (lg - cg) * lip * red;
        cb += (lb - cb) * lip * red;
        final inside = _ramp(1.058, 1.034, y + 1.9 * u * u);
        final shut = max(
          (near ? inside : 0) * _ramp(.085, .050, (z - line).abs()),
          exp(-pow((z - line) / .017, 2)) * lip * (near ? .5 : .3),
        );
        cr *= 1 - .55 * shut;
        cg *= 1 - .62 * shut;
        cb *= 1 - .58 * shut;
      }
      void hairy(double share, [double deep = 1]) {
        cr += (hr * deep - cr) * share;
        cg += (hg * deep - cg) * share;
        cb += (hb * deep - cb) * share;
      }

      // Brows along the forehead, thinner to both ends.
      final (thick, strong) = const [
        (.030, .74),
        (.030, .76),
        (.028, .74),
        (.040, .84),
        (.021, .66),
        (.033, .80),
      ][look.brows];
      final arc = .132 + .036 * sin(((u - .115) / .42).clamp(.0, 1.0) * 2.6);
      if (!near && y > .62 && z > -.1 && z < .4) {
        final t = (z - arc) / (thick * (1 - .20 * f));
        hairy(
          exp(-t * t * t * t) *
              ((u - .107) * 23).clamp(.0, 1.0) *
              ((.565 - u) * 12).clamp(.0, 1.0) *
              strong *
              .8,
          // Fair brows are darker than the hair.
          1 - .5 * _ramp(60, 200, hr + .0),
        );
      }
      // The beard: where it grows, and how much of it is left.
      if (f < 1) {
        // Along the jaw from the ear to the chin, and up to below the lip.
        final jaw =
            _ramp(.05, .20, y) *
            _ramp(-1.22, -1.02, z) *
            _ramp(.05, -.12, z + .62 * _ramp(.12, .80, y));
        final over = y > .5
            ? exp(
                    -_fourth((u - .07) / .24) -
                        _fourth((z + .535 + .075 * _ramp(.10, .31, u)) / .073),
                  ) *
                  (.66 + .34 * _ramp(0, .065, u))
            : .0;
        final chin = y > .4
            ? exp(-_fourth(u / .22) - _fourth((z + .98) / .20))
            : .0;
        // It ends under the jaw and leaves the throat bare.
        final throat = _ramp(-.98, -1.08, z) * _ramp(.72, .46, y);
        final full =
            max(jaw, max(over, chin)) *
            (1 - lip) *
            (1 - ears[i]) *
            (1 - throat);
        final grown = switch (beard) {
          0 => .025 * max(jaw, over) * (1 - f) * (1 - lip),
          1 => .34 * full,
          2 => .88 * over * (1 - lip),
          3 => .86 * max(over, chin * (1 - throat)) * (1 - lip),
          4 => .67 * full,
          _ => .93 * full,
        };
        // Break up the uniform colour of facial hair in close-ups only.
        if (grown > 0) {
          final grain = near && beard != 0
              ? .96 + .04 * cos(370 * u + 64 * sin(44 * z))
              : 1.0;
          hairy(grown * grain);
        }
      }
      // The scalp under the hair.
      final line = _hairline(y, u);
      var full = _ramp(-.045, .035, z - line) * (1 - _ramp(.02, .10, ears[i]));
      full *= cut.scalp(P(x, y, z));
      if (full > 0) {
        cover[i] = full;
        hairy(full);
      }
      int whole(double v) => v.round().clamp(0, 255);
      rgb[i] = whole(cr) << 16 | whole(cg) << 8 | whole(cb);
    }
    return (rgb: rgb, cover: cover);
  }
}

double _fourth(double x) => x * x * x * x;

double _ramp(double from, double to, double x) {
  final t = ((x - from) / (to - from)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// How high hair begins [y] units from the ears forward and [u] aside: round
/// over the forehead, back at the temples, down before the ear and tapered
/// at the nape.
double _hairline(double y, double u) {
  const at = [-.9, -.43, -.2, .05, .13, .22, .32, .46, .62, .80];
  const high = [-.55, -.35, .02, .10, -.06, -.02, .20, .40, .475, .50];
  final front = (.135 - .50 * min(u * u, .40)) * _ramp(.35, .75, y);
  if (y <= at.first) return high.first;
  for (int i = 1; i < at.length; i++) {
    if (y < at[i]) {
      final t = (y - at[i - 1]) / (at[i] - at[i - 1]);
      return high[i - 1] + (high[i] - high[i - 1]) * t + front;
    }
  }
  return high.last + front;
}

class _Move {
  const _Move(this.at, this.by, this.aside, this.wide);
  final Uint16List at;
  final Float32List by;
  final double aside, wide;
}

typedef _Around = ({Int32List points, Int32List ends, Int32List next});

/// The faces of a head and who is next to whom, the same for every look.
class _Weave {
  _Weave._(
    this._own,
    this._pairs,
    this.count,
    this._from,
    this._to,
    this.all,
    this.rim,
  );

  /// How many rings carry the neck on under the collar.
  static const collar = 5;
  final int _own, count;
  final Int32List _pairs, _from, _to, all, rim;

  /// Cuts every face of [f] in four.
  factory _Weave.fine(Int32List f, int n) {
    final middles = <int, int>{}, pairs = <int>[];
    int middle(int a, int b) =>
        middles.putIfAbsent(a < b ? a << 16 | b : b << 16 | a, () {
          pairs.addAll([a, b]);
          return n + pairs.length ~/ 2 - 1;
        });
    final all = <int>[];
    for (int i = 0; i < f.length; i += 3) {
      final a = f[i], b = f[i + 1], c = f[i + 2];
      final x = middle(a, b), y = middle(b, c), z = middle(c, a);
      all.addAll([a, x, z, b, y, x, c, z, y, x, y, z]);
    }
    return _Weave._of(Int32List.fromList(all), n, Int32List.fromList(pairs));
  }
  factory _Weave.plain(Int32List f, int n) => _Weave._of(f, n, Int32List(0));

  factory _Weave._of(Int32List f, int own, Int32List pairs) {
    final n = own + pairs.length ~/ 2;
    final from = Int32List(2 * f.length), to = Int32List(2 * f.length);
    final edges = <int, int>{};
    var k = 0;
    for (int i = 0; i < f.length; i++) {
      final a = f[i], b = f[i % 3 == 2 ? i - 2 : i + 1];
      from[k] = a;
      to[k++] = b;
      from[k] = b;
      to[k++] = a;
      final key = a < b ? a << 17 | b : b << 17 | a;
      edges[key] = (edges[key] ?? 0) + 1;
    }
    final weave = _Weave._(own, pairs, n, from, to, f, Int32List(0));
    // The open edge of the neck is the lowest one.
    weave._open = [
      for (int i = 0; i < f.length; i++)
        if (edges[() {
              final a = f[i], b = f[i % 3 == 2 ? i - 2 : i + 1];
              return a < b ? a << 17 | b : b << 17 | a;
            }()] ==
            1)
          (f[i], f[i % 3 == 2 ? i - 2 : i + 1]),
    ];
    return weave;
  }

  List<(int, int)> _open = const [];

  /// This weave with its neck carried on, once the head [p] shows where the
  /// neck is.
  _Weave necked(Float64List p) {
    final low = [
      for (final e in _open)
        if (max(p[3 * e.$1 + 2], p[3 * e.$2 + 2]) < -1.02) e,
    ];
    final rim = {
      for (final (a, b) in low) ...[a, b],
    }.toList()..sort();
    final place = {for (int i = 0; i < rim.length; i++) rim[i]: i};
    final faces = [...all];
    for (int ring = 0; ring < collar; ring++) {
      int at(int ring, int i) =>
          ring == 0 ? i : count + (ring - 1) * rim.length + place[i]!;
      for (final (i, j) in low) {
        final a = at(ring, i), b = at(ring, j);
        final c = at(ring + 1, i), d = at(ring + 1, j);
        faces.addAll([b, a, c, b, c, d]);
      }
    }
    return _Weave._(
      _own,
      _pairs,
      count,
      _from,
      _to,
      Int32List.fromList(faces),
      Int32List.fromList(rim),
    );
  }

  /// The points [p] with those between them.
  Float64List split(Float64List p) {
    final q = Float64List(3 * count)..setRange(0, 3 * _own, p);
    for (int i = 0, k = 3 * _own; i < _pairs.length; i += 2, k += 3) {
      final a = 3 * _pairs[i], b = 3 * _pairs[i + 1];
      q[k] = (p[a] + p[b]) / 2;
      q[k + 1] = (p[a + 1] + p[b + 1]) / 2;
      q[k + 2] = (p[a + 2] + p[b + 2]) / 2;
    }
    return q;
  }

  /// Draws each point of [p] to the middle of its neighbours, as far as its
  /// [share] and each of [steps] say. Only points with a share are visited.
  void smooth(Float64List p, Float64List share, List<double> steps) {
    final (:points, :ends, :next) = _near[share] ??= _around(share);
    final moved = Float64List(3 * points.length);
    for (final by in steps) {
      for (int i = 0, e = 0, k = 0; i < points.length; i++, k += 3) {
        final end = ends[i], w = by * share[points[i]], each = w / (end - e);
        var x = .0, y = .0, z = .0;
        for (; e < end; e++) {
          final n = next[e];
          x += p[n];
          y += p[n + 1];
          z += p[n + 2];
        }
        final at = 3 * points[i];
        moved[k] = p[at] * (1 - w) + x * each;
        moved[k + 1] = p[at + 1] * (1 - w) + y * each;
        moved[k + 2] = p[at + 2] * (1 - w) + z * each;
      }
      for (int i = 0, k = 0; i < points.length; i++, k += 3) {
        final at = 3 * points[i];
        p[at] = moved[k];
        p[at + 1] = moved[k + 1];
        p[at + 2] = moved[k + 2];
      }
    }
  }

  /// For each share ever smoothed by: its points, where the neighbours of
  /// each end in the list, and the neighbours.
  final _near = Map<Float64List, _Around>.identity();
  _Around _around(Float64List share) {
    final beside = <int, List<int>>{};
    for (int e = 0; e < _from.length; e++) {
      if (share[_from[e]] > .004) {
        (beside[_from[e]] ??= []).add(3 * _to[e]);
      }
    }
    final points = beside.keys.toList()..sort();
    final ends = Int32List(points.length), next = <int>[];
    for (int i = 0; i < points.length; i++) {
      next.addAll(beside[points[i]]!);
      ends[i] = next.length;
    }
    return (
      points: Int32List.fromList(points),
      ends: ends,
      next: Int32List.fromList(next),
    );
  }

  /// The points [p] smoothed without softening lids and lips, and the rings
  /// of the neck after them.
  Float64List laid(Float64List p) {
    final q = split(p),
        sum = Float64List(3 * count),
        times = Float64List(count);
    for (final i in _from) {
      times[i]++;
    }
    for (final by in const [.45, -.31, .36]) {
      sum.fillRange(0, sum.length, 0);
      for (int e = 0; e < _from.length; e++) {
        final a = 3 * _from[e], b = 3 * _to[e];
        sum[a] += q[b];
        sum[a + 1] += q[b + 1];
        sum[a + 2] += q[b + 2];
      }
      for (int i = 0, k = 0; i < count; i++) {
        final t = times[i];
        for (int c = 0; c < 3; c++, k++) {
          if (t > 0) q[k] += by * (sum[k] / t - q[k]);
        }
      }
    }
    final full = Float64List(3 * (count + collar * rim.length))
      ..setRange(0, 3 * count, q);
    for (int i = 0; i < rim.length; i++) {
      final a = 3 * rim[i];
      final x = q[a], y = q[a + 1], z = q[a + 2], turn = atan2(x, y + .21);
      for (int ring = 1; ring <= collar; ring++) {
        final t = ring / collar, k = 3 * (count + (ring - 1) * rim.length + i);
        full[k] = x + (sin(turn) * .62 - x) * t;
        full[k + 1] = y + (cos(turn) * .64 - .28 - y) * t;
        full[k + 2] = z + (-2.03 - z) * t;
      }
    }
    return full;
  }
}

/// How the picture of the skin lies on a close head: its points, and those
/// that are there twice because a seam runs through them.
class _Seams {
  _Seams(_Weave weave, Float32List marks) {
    final total = weave.count + _Weave.collar * weave.rim.length;
    final at = Float32List(2 * total), twins = <int>[], more = <double>[];
    final laid = List.filled(total, false), known = <(int, int, int), int>{};
    corners = Int32List.fromList(weave.all);
    var c = 0;
    void corner(double u, double v) {
      final i = corners[c], key = (i, (u * 1e5).round(), (v * 1e5).round());
      if (!laid[i]) {
        laid[i] = true;
        at[2 * i] = u;
        at[2 * i + 1] = v;
        known[key] = i;
      }
      corners[c++] = known[key] ??= () {
        twins.add(i);
        more.addAll([u, v]);
        return total + twins.length - 1;
      }();
    }

    // Cut in four as the faces themselves are.
    for (int f = 0; f < marks.length; f += 6) {
      final m = [for (int i = f; i < f + 6; i += 2) (marks[i], marks[i + 1])];
      (double, double) half(int a, int b) =>
          ((m[a].$1 + m[b].$1) / 2, (m[a].$2 + m[b].$2) / 2);
      final x = half(0, 1), y = half(1, 2), z = half(2, 0);
      for (final (u, v) in [m[0], x, z, m[1], y, x, m[2], z, y, x, y, z]) {
        corner(u, v);
      }
    }
    for (int i = weave.count; i < total; i++) {
      final rim = weave.rim[(i - weave.count) % weave.rim.length];
      at[2 * i] = at[2 * rim];
      at[2 * i + 1] = at[2 * rim + 1];
    }
    this.twins = Int32List.fromList(twins);
    this.at = Float32List.fromList([...at, ...more]);
  }
  late final Int32List corners, twins;
  late final Float32List at;

  // The jaw and neck have separate atlas islands. Match their boundary
  // by angle on the reference mesh so colour follows the neck vertically
  // even where the UV strip fans out towards the shoulders.
  Float32List? _joined;
  Float32List _joinNeckUV(Float64List rest) {
    final uv = Float32List.fromList(at);
    bool neck(int k) => uv[k] >= 1900 / 2048 && uv[k + 1] >= 1 + 730 / 2048;
    final edge = <(double, int)>[];
    final total = uv.length ~/ 2 - twins.length;
    double angle(int k) {
      final index = k ~/ 2;
      final i = 3 * (index < total ? index : twins[index - total]);
      return atan2(rest[i], rest[i + 1] + .21);
    }

    for (int i = 0; i < twins.length; i++) {
      final a = 2 * twins[i], b = 2 * (total + i);
      if (neck(a) == neck(b)) continue;
      edge.add((angle(a), neck(a) ? b : a));
    }
    if (edge.length < 2) return at;
    edge.sort((a, b) => a.$1.compareTo(b.$1));
    for (int k = 0; k < uv.length; k += 2) {
      if (!neck(k)) continue;
      final v = angle(k);
      var j = 1;
      while (j < edge.length - 1 && edge[j].$1 < v) {
        j++;
      }
      final (low, a) = edge[j - 1];
      final (high, b) = edge[j];
      final t = _share((v - low) / max(1e-9, high - low));
      uv[k] = uv[a] + t * (uv[b] - uv[a]);
      uv[k + 1] = uv[a + 1] + t * (uv[b + 1] - uv[a + 1]);
    }
    return uv;
  }

  /// Parts the finished skin of [body], its first [total] points, where the
  /// seams run.
  void cut(Body body, int total, Float64List? rest) {
    body.faces.raw.setRange(0, corners.length, corners);
    for (final i in twins) {
      body.points.add(body.points[i]);
      body.normals.add(body.normals[i]);
      body.colors.add(body.colors[i]);
    }
    final skin = rest == null ? at : (_joined ??= _joinNeckUV(rest));
    body.hide.add((start: 0, at: skin));
  }
}

/// Real hair on a clear ground: the brows, or the lashes of both eyes. Each
/// of its points hangs on three of the head.
class _Card {
  _Card(this.on, this.rows, this.triangles);
  final Uint16List on;

  /// The share of each of the three, how far beside them the point is, and
  /// its place on the picture.
  final Float32List rows;
  final Int32List triangles;
  late final at = Float32List.fromList([
    for (int i = 0; i < rows.length; i += 8) ...[rows[i + 6], rows[i + 7]],
  ]);

  /// Hangs it on a head: [skin] is in metres and has the first [count]
  /// points of [p], which has all of them.
  void hang(
    Body body,
    Float64List p,
    Float64List skin,
    int count,
    int colour,
    double lift, {
    bool both = false,
  }) {
    final from = body.points.length;
    for (int i = 0, k = 0; k < rows.length; i += 3, k += 8) {
      var at = const P(0, 0), way = const P(0, 0);
      for (int c = 0; c < 3; c++) {
        final j = 3 * on[i + c], own = on[i + c] < count;
        final q = own
            ? P(skin[j], skin[j + 1], skin[j + 2])
            : P(p[j], p[j + 1], p[j + 2]) * HeadLibrary.scale;
        at = at + q * rows[k + c];
        way = way + (own ? body.normals[on[i + c]] : const P(0, .9, .44));
      }
      body.points.add(
        at + P(rows[k + 3], rows[k + 4], rows[k + 5]) * HeadLibrary.scale,
      );
      body.normals.add(way.unit);
      body.colors.add(colour);
    }
    for (int i = 0; i < triangles.length; i += 3) {
      final a = from + triangles[i],
          b = from + triangles[i + 1],
          c = from + triangles[i + 2];
      body.faces.add((a, b, c));
      if (both) body.faces.add((a, c, b));
    }
    body.hide.add((start: from, at: at));
    body.lifts.add((start: from, end: body.points.length, by: lift));
  }
}

/// A head ready to copy onto a body: its [mesh] in metres about the eyes.
/// The first [skin] points are skin, which the neck ties to the chest, and
/// from [hair] on they are hair.
class ReadyHead {
  ReadyHead(this.mesh, this.skin, this.hair);
  final Body mesh;
  final int skin, hair;

  ReadyHead lighter() {
    final light = mesh._lighter(.015);
    return ReadyHead(light, -1, light.points.length);
  }

  /// How far out a band round the forehead lies over the hair, at [t] round
  /// the head.
  late final Float64List girth = () {
    final out = Float64List(48);
    final p = mesh.points.raw;
    for (int k = 0; k < 3 * mesh.points.length; k += 3) {
      final z = p[k + 2];
      if (z < .018 || z > .052) continue;
      final x = p[k], y = p[k + 1] + .008;
      final r = sqrt(pow(x / .083, 2) + pow(y / .124, 2));
      if (r > 1.35) continue;
      final at = (atan2(y / .124, x / .083) / (2 * pi) * 48).round() % 48;
      out[at] = max(out[at], r);
    }
    for (int pass = 0; pass < 2; pass++) {
      for (int i = 0; i < 48; i++) {
        out[i] = max(out[i], (out[(i + 47) % 48] + out[(i + 1) % 48]) / 2);
      }
    }
    return out;
  }();
}

/// How far the scalp is from the middle of the head, every way but through
/// the ears. In metres.
class _Skull {
  _Skull(Float64List p, int count, Float64List ears) {
    final sum = Float64List(_round * (_down + 1)),
        share = Float64List(sum.length);
    for (int i = 0, k = 0; i < count; i++, k += 3) {
      if (ears[i] > .06) continue;
      final x = p[k] * HeadLibrary.scale,
          y = p[k + 1] * HeadLibrary.scale - heart.y,
          z = p[k + 2] * HeadLibrary.scale - heart.z;
      final r = sqrt(x * x + y * y + z * z);
      // Not the throat or the roof of the mouth.
      if (r < .070) continue;
      final a = (atan2(y, x) / (2 * pi) * _round) % _round;
      final d = acos((z / r).clamp(-1.0, 1.0)) / pi * _down;
      final i0 = a.floor() % _round, j0 = min(d.floor(), _down - 1);
      final s = a - a.floor(), t = d - j0;
      for (final (i, j, w) in [
        (i0, j0, (1 - s) * (1 - t)),
        ((i0 + 1) % _round, j0, s * (1 - t)),
        (i0, j0 + 1, (1 - s) * t),
        ((i0 + 1) % _round, j0 + 1, s * t),
      ]) {
        sum[j * _round + i] += r * w;
        share[j * _round + i] += w;
      }
    }
    for (int i = 0; i < sum.length; i++) {
      _far[i] = share[i] > .02 ? sum[i] / share[i] : 0;
    }
    // The top is one point, and holes take after their neighbours.
    for (int pass = 0; pass < 12; pass++) {
      for (int j = 0; j <= _down; j++) {
        for (int i = 0; i < _round; i++) {
          if (_far[j * _round + i] > 0) continue;
          var total = .0, n = 0;
          for (final (a, b) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
            final r = j + b;
            if (r < 0 || r > _down) continue;
            final v = _far[r * _round + (i + a) % _round];
            if (v > 0) {
              total += v;
              n++;
            }
          }
          if (n > 0) _far[j * _round + i] = total / n;
        }
      }
    }
    final top = [
      for (int i = 0; i < _round; i++) _far[i],
    ].reduce((a, b) => a + b);
    _far.fillRange(0, _round, top / _round);
  }
  static const heart = P(0, -.008, .030);
  static const _round = 48, _down = 24;
  final _far = Float64List(_round * (_down + 1));

  /// At [t] round from the right ear forward, and [d] down from the top.
  double at(double t, double d) {
    final a = (t / (2 * pi) * _round) % _round;
    final b = (d / pi * _down).clamp(0.0, _down - .001);
    final i = a.floor() % _round, j = b.floor(), k = (i + 1) % _round;
    final s = a - a.floor(), u = b - j;
    final low = _far[j * _round + i] * (1 - s) + _far[j * _round + k] * s;
    final next =
        _far[(j + 1) * _round + i] * (1 - s) + _far[(j + 1) * _round + k] * s;
    return low + (next - low) * u;
  }

  static P way(double t, double d) =>
      P(sin(d) * cos(t), sin(d) * sin(t), cos(d));
  P on(double t, double d, [double out = 0]) =>
      heart + way(t, d) * (at(t, d) + out);
}
