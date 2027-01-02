// Makes assets/metal.webp: how each stuff of the cups and medals looks from
// every side under the lamps of an arena. Run it with
//   dart run tool/metal.dart /tmp/metal.png
// and turn the picture into a webp. lib/forge.dart names the cells in order.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const cell = 256, columns = 4, rows = 5;

typedef V = (double, double, double);
V mul(V a, double k) => (a.$1 * k, a.$2 * k, a.$3 * k);
V add(V a, V b) => (a.$1 + b.$1, a.$2 + b.$2, a.$3 + b.$3);
V by(V a, V b) => (a.$1 * b.$1, a.$2 * b.$2, a.$3 * b.$3);
double dot(V a, V b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
V unit(V a) => mul(a, 1 / sqrt(dot(a, a)));
V cross(V a, V b) => (
  a.$2 * b.$3 - a.$3 * b.$2,
  a.$3 * b.$1 - a.$1 * b.$3,
  a.$1 * b.$2 - a.$2 * b.$1,
);
double step(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// A lit panel somewhere round the thing.
class Lamp {
  Lamp(V at, this.wide, this.high, this.light, [this.soft = .03])
    : at = unit(at) {
    right = unit(cross((0, 1, 0), this.at));
    up = cross(this.at, right);
  }
  final V at;
  late final V right, up;
  final double wide, high, soft;
  final V light;

  V seen(V r) {
    final d = dot(r, at);
    if (d <= .02) return (0, 0, 0);
    final x = (dot(r, right) / d).abs(), y = (dot(r, up) / d).abs();
    final k =
        (1 - step(wide - soft, wide + soft, x)) *
        (1 - step(high - soft, high + soft, y));
    return mul(light, k);
  }
}

final lamps = [
  // The big soft box, high on the left.
  Lamp((-.62, .52, .58), .40, .27, (7.5, 7.2, 6.6), .06),
  // A tall strip on the right and light from behind on either side.
  Lamp((.90, .10, .42), .085, .95, (5.4, 5.8, 6.4), .025),
  Lamp((.74, .05, -.67), .22, 1.5, (2.6, 4.2, 5.6), .08),
  Lamp((-.93, .0, -.36), .15, 1.4, (4.2, 4.0, 3.8), .06),
  Lamp((0, .98, .12), .8, .30, (4.2, 4.3, 4.6), .10),
  // What the floor throws back.
  Lamp((.1, -.66, .74), .75, .13, (1.3, 1.05, .8), .10),
];

V around(V r) {
  final y = r.$2;
  // A dark hall: paler toward the roof, a hard horizon, a warm floor.
  final sky = .055 + .34 * step(.0, .9, y);
  final ground = .05 + .30 * step(-.02, -.55, y) * (1 - .6 * step(-.5, -1, y));
  final k = step(-.03, .03, y);
  var c = add(
    mul((.80, .92, 1.12), sky * k),
    mul((1.10, .94, .78), ground * (1 - k)),
  );
  c = mul(c, 1 - .45 * step(.80, 1, r.$3));
  for (final l in lamps) {
    c = add(c, l.seen(r));
  }
  return c;
}

final dice = Random(5);
final cloud = [
  for (var i = 0; i < 160; i++)
    () {
      final a = i * 2.399963, k = sqrt((i + .5) / 160);
      return (cos(a) * k, sin(a) * k);
    }(),
];

/// Light from about [r], over a cone as wide as [rough].
V mirror(V r, double rough) {
  if (rough == 0) return around(r);
  final side = unit(cross(r, r.$2.abs() < .9 ? (0, 1, 0) : (1, 0, 0)));
  final top = cross(r, side);
  var sum = (.0, .0, .0);
  for (final (x, y) in cloud) {
    final way = add(r, add(mul(side, x * rough), mul(top, y * rough)));
    sum = add(sum, around(unit(way)));
  }
  return mul(sum, 1 / cloud.length);
}

double tone(double x) {
  final y = (x * (2.51 * x + .03)) / (x * (2.43 * x + .59) + .14);
  return pow(y.clamp(0.0, 1.0), 1 / 2.2).toDouble();
}

/// A metal by what it throws back, [low] in its shadows.
V metal(V n, V r, V f0, V low, double rough) {
  final edge = pow(1 - n.$3, 5).toDouble();
  final f = add(f0, mul(add((1, 1, 1), mul(f0, -1)), edge * .7));
  return add(by(mirror(r, rough), f), low);
}

/// Something coloured under a clear coat.
V coated(V n, V r, V colour, {double gloss = .07, double deep = 0}) {
  final key = unit((-.5, .62, .62));
  final lit = .22 + .95 * max(0.0, dot(n, key)) + .18 * max(0.0, n.$1);
  // Light that went through gathers on the far side.
  final through = deep * pow(max(0.0, dot(n, unit((.55, -.55, .55)))), 2.0);
  final edge = pow(1 - n.$3, 5).toDouble();
  final f = gloss + (1 - gloss) * edge * .55;
  // The lamps shine through to less than white, so the colour stays.
  final back = mirror(r, 0), most = max(back.$1, max(back.$2, back.$3));
  return add(mul(colour, lit + through), mul(back, f / (1 + .45 * most)));
}

typedef Look = V Function(V n, V r);
const gold = (1.0, .535, .125), goldLow = (.060, .021, .002);
const silver = (.93, .95, .98), silverLow = (.016, .018, .022);
const bronze = (.93, .46, .21), bronzeLow = (.040, .013, .005);
const ice = (.74, .90, 1.0), iceLow = (.012, .024, .034);
const black = (.15, .16, .19), blackLow = (.003, .004, .006);

final stuffs = <Look>[
  (n, r) => metal(n, r, gold, goldLow, 0),
  (n, r) => metal(n, r, gold, goldLow, .34),
  (n, r) => metal(n, r, silver, silverLow, 0),
  (n, r) => metal(n, r, silver, silverLow, .34),
  (n, r) => metal(n, r, bronze, bronzeLow, 0),
  (n, r) => metal(n, r, bronze, bronzeLow, .34),
  (n, r) => metal(n, r, ice, iceLow, 0),
  (n, r) => metal(n, r, ice, iceLow, .34),
  (n, r) => metal(n, r, black, blackLow, .03),
  // Polished black stone, lacquered wood, silk.
  (n, r) => coated(n, r, (.010, .012, .018), gloss: .075),
  (n, r) => coated(n, r, (.120, .034, .012), gloss: .07),
  (n, r) {
    final k = .30 + .75 * max(0.0, dot(n, unit((-.4, .5, .76))));
    final sheen = .55 * pow(max(0.0, 1 - (n.$1 + .25).abs()), 5);
    return mul((1, 1, 1), k + sheen);
  },
  // Enamels: ruby, sapphire, emerald, amethyst, turquoise, amber.
  (n, r) => coated(n, r, (.300, .003, .012), deep: 1.3),
  (n, r) => coated(n, r, (.004, .036, .330), deep: 1.3),
  (n, r) => coated(n, r, (.002, .130, .046), deep: 1.3),
  (n, r) => coated(n, r, (.110, .010, .280), deep: 1.3),
  (n, r) => coated(n, r, (.002, .130, .190), deep: 1.3),
  (n, r) => coated(n, r, (.480, .110, .003), deep: 1.2),
  // Clear crystal.
  (n, r) => add(
    mul(mirror(r, 0), .42),
    mul(mirror(unit((-n.$1 * 1.2, -n.$2 * 1.2, -.4)), .08), .22),
  ),
];

void main(List<String> args) {
  const w = cell * columns, h = cell * rows;
  final px = Uint8List(h * (1 + 3 * w));
  for (final (i, look) in stuffs.indexed) {
    final left = cell * (i % columns), top = cell * (i ~/ columns);
    for (var y = 0; y < cell; y++) {
      for (var x = 0; x < cell; x++) {
        // The disc of all directions fills 94% of the cell; past its edge the
        // edge goes on, so nothing bleeds in from a neighbour.
        var sum = (.0, .0, .0);
        for (final (ox, oy) in const [
          (.25, .25),
          (.75, .25),
          (.25, .75),
          (.75, .75),
        ]) {
          var a = ((x + ox) / cell * 2 - 1) / .94;
          var b = -((y + oy) / cell * 2 - 1) / .94;
          final d = sqrt(a * a + b * b);
          if (d > .999) {
            a *= .999 / d;
            b *= .999 / d;
          }
          final V n = (a, b, sqrt(1 - a * a - b * b));
          final c = look(n, (2 * n.$3 * a, 2 * n.$3 * b, 2 * n.$3 * n.$3 - 1));
          sum = add(sum, (tone(c.$1), tone(c.$2), tone(c.$3)));
        }
        final at = (top + y) * (1 + 3 * w) + 1 + 3 * (left + x);
        px[at] = (sum.$1 / 4 * 255).round();
        px[at + 1] = (sum.$2 / 4 * 255).round();
        px[at + 2] = (sum.$3 / 4 * 255).round();
      }
    }
  }
  File(args.single).writeAsBytesSync(png(w, h, px));
}

Uint8List png(int w, int h, Uint8List raw) {
  final out = BytesBuilder()..add([137, 80, 78, 71, 13, 10, 26, 10]);
  void chunk(String name, List<int> data) {
    final body = [...name.codeUnits, ...data];
    out
      ..add((ByteData(4)..setUint32(0, data.length)).buffer.asUint8List())
      ..add(body)
      ..add((ByteData(4)..setUint32(0, crc(body))).buffer.asUint8List());
  }

  final head = ByteData(13)
    ..setUint32(0, w)
    ..setUint32(4, h)
    ..setUint8(8, 8)
    ..setUint8(9, 2);
  chunk('IHDR', head.buffer.asUint8List());
  chunk('IDAT', zlib.encode(raw));
  chunk('IEND', const []);
  return out.toBytes();
}

int crc(List<int> data) {
  var c = 0xffffffff;
  for (final b in data) {
    c ^= b;
    for (var k = 0; k < 8; k++) {
      c = c & 1 == 1 ? 0xedb88320 ^ (c >> 1) : c >> 1;
    }
  }
  return c ^ 0xffffffff;
}
