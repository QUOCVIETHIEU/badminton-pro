import 'dart:math';

/// The main colours a player can choose for any piece of gear, by name.
const dyes = [
  ('Ruby', 0xe0263c),
  ('Amber', 0xff7a1a),
  ('Gold', 0xf2b21c),
  ('Lime', 0xa8db1e),
  ('Emerald', 0x16a35a),
  ('Teal', 0x12b5b0),
  ('Sky', 0x2fa4ff),
  ('Royal', 0x2450e0),
  ('Violet', 0x7a3be8),
  ('Pink', 0xf0479c),
  ('Graphite', 0x434a57),
];

/// A colour as the eye orders them (OKLCH): how light, how strong, and which
/// hue, as an angle.
typedef Shade = ({double light, double strong, double hue});

double _linear(int c) {
  final v = c / 255;
  return v <= .04045 ? v / 12.92 : pow((v + .055) / 1.055, 2.4).toDouble();
}

Shade shadeOf(int rgb) {
  final r = _linear(rgb >> 16 & 255),
      g = _linear(rgb >> 8 & 255),
      b = _linear(rgb & 255);
  double root(double v) => pow(v, 1 / 3).toDouble();
  final l = root(.4122214708 * r + .5363325363 * g + .0514459929 * b);
  final m = root(.2119034982 * r + .6806995451 * g + .1073969566 * b);
  final s = root(.0883024619 * r + .2817188376 * g + .6299787005 * b);
  final x = 1.9779984951 * l - 2.4285922050 * m + .4505937099 * s;
  final y = .0259040371 * l + .7827717662 * m - .8086757660 * s;
  return (
    light: .2104542553 * l + .7936177850 * m - .0040720468 * s,
    strong: sqrt(x * x + y * y),
    hue: atan2(y, x),
  );
}

/// The nearest colour a screen can show: too strong a one pales, and keeps
/// its light and its hue.
int rgbOf(Shade c) {
  List<double> at(double strong) {
    final x = strong * cos(c.hue), y = strong * sin(c.hue);
    final l = pow(c.light + .3963377774 * x + .2158037573 * y, 3) + .0;
    final m = pow(c.light - .1055613458 * x - .0638541728 * y, 3) + .0;
    final s = pow(c.light - .0894841775 * x - 1.2914855480 * y, 3) + .0;
    return [
      4.0767416621 * l - 3.3077115913 * m + .2309699292 * s,
      -1.2684380046 * l + 2.6097574011 * m - .3413193965 * s,
      -.0041960863 * l - .7034186147 * m + 1.7076147010 * s,
    ];
  }

  bool shown(List<double> v) => v.every((k) => k > -.0005 && k < 1.0005);
  var now = at(c.strong);
  if (!shown(now)) {
    var low = 0.0, high = c.strong;
    for (var k = 0; k < 12; k++) {
      final mid = (low + high) / 2;
      shown(at(mid)) ? low = mid : high = mid;
    }
    now = at(low);
  }
  var rgb = 0;
  for (final v in now) {
    final k = v.clamp(0.0, 1.0);
    final e = k <= .0031308 ? 12.92 * k : 1.055 * pow(k, 1 / 2.4) - .055;
    rgb = rgb << 8 | (255 * e).round().clamp(0, 255);
  }
  return rgb;
}

/// Turns the whole palette of a design to another main colour. The hues keep
/// their distances, so what matched still matches; light stays light and
/// dark stays dark, only drawn toward how light the new colour is.
class Dye {
  Dye._(int base, int trim, int to) : _to = shadeOf(to) {
    final body = shadeOf(base), edge = shadeOf(trim);
    // The main colour is the body's, or the trim's when that is all but grey.
    final plain = body.strong <= .035 && body.strong <= edge.strong;
    _from = plain ? edge : body;
    _white = plain && body.light > .75;
    _black = plain && body.light < .45;
  }

  static final _all = <(int, int, int), Dye>{};

  /// The dye of a design in [base] and [trim] for the main colour [to].
  static Dye of(int base, int trim, int to) =>
      _all[(base, trim, to)] ??= Dye._(base, trim, to);

  final Shade _to;
  late final Shade _from;

  /// Whether the design is a white or a black one with coloured details:
  /// then its cloth takes a tint too, or picking a colour would hardly show.
  late final bool _white, _black;
  final _known = <int, int>{};

  static double _rise(double a, double b, double v) {
    final t = ((v - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  int call(int rgb) => _known[rgb] ??= _turn(rgb);

  /// Green beside a red or a pink clashes: such an accent goes on to gold or
  /// to turquoise, whichever is nearer.
  double _calm(double hue, double accent) {
    const low = 1.75, high = 3.35;
    final at = hue % (2 * pi), main = _to.hue % (2 * pi);
    if (at < low || at > high || (main > low && main < high)) return hue;
    return at + ((at < 2.6 ? 1.62 : 3.45) - at) * accent;
  }

  int _turn(int rgb) {
    final c = shadeOf(rgb);
    var off = (c.hue - _from.hue) % (2 * pi);
    if (off > pi) off -= 2 * pi;
    // Grey has no hue worth keeping; how much of an accent the rest is.
    // On a white or black design a cool or warm grey is still the cloth.
    final sure = _white || _black
        ? _rise(.040, .070, c.strong)
        : _rise(.012, .045, c.strong);
    final accent = _rise(.85, 1.55, off.abs()) * sure;
    final plain = _to.strong < .05;
    // A grey main colour leaves the accents as they were.
    final hue = plain
        ? (accent > .5 ? c.hue : _to.hue)
        : _calm(_to.hue + off * sure, accent);
    final power = plain
        ? _to.strong / max(.05, _from.strong)
        : (.75 * _to.strong / max(.05, _from.strong) + .25).clamp(.7, 3.2);
    final own = c.strong * (power + (1 - power) * accent);
    // Shadows and blacks take a breath of the new colour.
    final breath = plain
        ? 0.0
        : (_black ? .050 : .020) * (1 - sure) * (1 - _rise(.25, .60, c.light));
    final pastel = _white && !plain
        ? (1 - sure) * _rise(.62, .78, c.light) * (1 - _rise(.97, 1, c.light))
        : 0.0;
    // Bends the light so that the main colour comes nearer the new one,
    // while black and white stay where they are.
    final mid = _from.light.clamp(.22, .90);
    final near = .42 + .40 * _rise(.75, .92, mid);
    final goal = mid + near * (_to.light - mid);
    final bend = log(goal) / log(mid);
    final bent = pow(c.light.clamp(0.0, 1.0), bend).toDouble();
    final part = sure * (1 - accent);
    return rgbOf((
      light: c.light + (bent - c.light) * part - .085 * pastel,
      strong: min(.30, own + breath + .075 * pastel),
      hue: hue,
    ));
  }
}
