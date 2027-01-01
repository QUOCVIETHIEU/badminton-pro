import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:math';
import 'package:badminton_pro/model.dart';

void main() {
  Body.loadAthletes(
    File('assets/athletes.bin').readAsBytesSync().buffer.asByteData(),
  );
  for (final blue in [true, false]) {
    final body = portrait(blue);
    final name = blue ? 'Minh' : 'Khoa';
    final bytes = BytesBuilder();
    final views = <Map>[], accessors = <Map>[];
    void add(
      TypedData buffer,
      int type,
      String format,
      int count, {
      Map? bounds,
    }) {
      final index = views.length;
      views.add({
        'buffer': 0,
        'byteOffset': bytes.length,
        'byteLength': buffer.lengthInBytes,
      });
      bytes.add(buffer.buffer.asUint8List());
      accessors.add({
        'bufferView': index,
        'componentType': type,
        'count': count,
        'type': format,
        ...?bounds,
      });
    }

    final n = body.points.length;
    List<double> axis(P p) => [-p.x, p.z, p.y];
    final coords = body.points.map(axis).toList();
    List<double> bound(double Function(double, double) reduce) =>
        List.generate(3, (i) => coords.map((v) => v[i]).reduce(reduce));
    add(
      Float32List.fromList(coords.expand((v) => v).toList()),
      5126,
      'VEC3',
      n,
      bounds: {'min': bound(min), 'max': bound(max)},
    );
    add(
      Float32List.fromList(body.normals.expand(axis).toList()),
      5126,
      'VEC3',
      n,
    );
    add(
      Float32List.fromList([
        for (final c in body.colors)
          for (final s in [16, 8, 0])
            pow(((c >> s) & 255) / 255, 2.2).toDouble(),
      ]),
      5126,
      'VEC3',
      n,
    );
    add(
      Uint32List.fromList([
        for (final (a, b, c) in body.faces) ...[a, b, c],
      ]),
      5125,
      'SCALAR',
      body.faces.length * 3,
    );
    final json = jsonEncode({
      'asset': {'version': '2.0', 'generator': 'Badminton Career'},
      'scene': 0,
      'scenes': [
        {
          'nodes': [0],
        },
      ],
      'nodes': [
        {'mesh': 0, 'name': name},
      ],
      'meshes': [
        {
          'primitives': [
            {
              'attributes': {'POSITION': 0, 'NORMAL': 1, 'COLOR_0': 2},
              'indices': 3,
              'material': 0,
            },
          ],
        },
      ],
      'materials': [
        {
          'doubleSided': true,
          'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .78},
        },
      ],
      'accessors': accessors,
      'bufferViews': views,
      'buffers': [
        {'byteLength': bytes.length},
      ],
    });
    final header = utf8.encode(json.padRight((json.length + 3) ~/ 4 * 4));
    final out = BytesBuilder();
    void integers(List<int> v) =>
        out.add(Uint32List.fromList(v).buffer.asUint8List());
    integers([
      0x46546c67,
      2,
      28 + header.length + bytes.length,
      header.length,
      0x4e4f534a,
    ]);
    out.add(header);
    integers([bytes.length, 0x004e4942]);
    out.add(bytes.takeBytes());
    File('models/$name.glb').writeAsBytesSync(out.takeBytes());
    stdout.writeln('$name: $n vertices, ${body.faces.length} triangles');
  }
}
