part of 'main.dart';

// Cups and medals. They are real 3D pieces, made by lib/cups.dart out of the
// parts in lib/forge.dart. Menus show pictures of them that
// tool/bake_cups.dart takes ahead of time, so a page full of cups costs next
// to nothing; the close look in lib/cup_viewer.dart turns the piece itself.

/// The cup of an event, or a medal.
@immutable
class Trophy {
  /// The cup awarded at event [id] of [tier].
  const Trophy.of(this.id, this.tier) : place = 0;

  /// The medal for [place] 1, 2 or 3.
  const Trophy.medal(this.place) : id = 'medal$place', tier = '';

  final String id, tier;

  /// 0 for a cup.
  final int place;

  /// What a player takes home from event [id] with [result]: the cup, a
  /// medal or, as null, nothing. Both losing semi-finalists get bronze,
  /// except at the Games, which play for it.
  static Trophy? won(String id, String tier, Object? result) =>
      switch (result) {
        'WIN' => Trophy.of(id, tier),
        'F' => const Trophy.medal(2),
        'BRONZE' => const Trophy.medal(3),
        'SF' when tier != 'Games' => const Trophy.medal(3),
        _ => null,
      };

  /// The 3D piece itself.
  Cast cast() => place > 0 ? castMedal(place) : castCup(id, tier);

  static const _bronze = [
    Color(0xffffd2a6),
    Color(0xffc27a45),
    Color(0xff5e3016),
  ];
  static const _silver = [
    Color(0xffffffff),
    Color(0xffb4c1cd),
    Color(0xff4f5b66),
  ];
  static const _golden = [
    Color(0xfffff1b8),
    Color(0xffe3ad2b),
    Color(0xff6e4806),
  ];
  static const _platinum = [
    Color(0xfff2faff),
    Color(0xff9fc4dc),
    Color(0xff2f4d62),
  ];

  /// Its metal, light to dark, for the glow around it.
  List<Color> get metal => switch ((place, tier)) {
    (1, _) => _golden,
    (2, _) => _silver,
    (3, _) => _bronze,
    (_, 'Club' || 'District' || 'Province') => _bronze,
    (_, 'ClubNationals' || 'JuniorU17' || 'Lift100' || 'Lift300') => _silver,
    (_, 'JuniorU19' || 'Future' || 'Series' || 'Challenge') => _platinum,
    _ => _golden,
  };

  /// What it is made of, in words.
  String get made => switch ((place, tier)) {
    (1, _) => 'Cast in gold',
    (2, _) => 'Cast in silver',
    (3, _) || (_, 'Club' || 'District') => 'Cast in bronze',
    (_, 'Province') => 'Bronze and gold',
    (_, 'ClubNationals' || 'JuniorU17' || 'Lift100' || 'Lift300') =>
      'Silver and gold',
    (_, 'JuniorU19' || 'Future' || 'Series' || 'Finals') => 'Platinum and gold',
    (_, 'Challenge') => 'Black steel and platinum',
    (_, 'Lift750') => 'Black steel and gold',
    _ => 'Cast in gold',
  };

  @override
  bool operator ==(Object other) =>
      other is Trophy && other.id == id && other.tier == tier;
  @override
  int get hashCode => Object.hash(id, tier);
}

/// The pictures of cups and medals, fetched when first shown.
class _CupArt extends ChangeNotifier {
  _CupArt._();

  /// Speaks up when another picture is here.
  static final news = _CupArt._();
  static const _most = 72;
  static final _kept = <String, ui.Image>{};
  static final _asked = <String>{};

  /// The picture of [t], or null until it is here.
  static ui.Image? of(Trophy t) {
    final kept = _kept.remove(t.id);
    if (kept != null) return _kept[t.id] = kept;
    if (_asked.add(t.id)) _fetch(t);
    return null;
  }

  static Future<void> _fetch(Trophy t) async {
    ui.Image image;
    try {
      image = await _decode('assets/cups/${t.id}.webp');
    } on Object {
      // An event without a picture: one is taken on the spot.
      await loadMetal();
      if (!Cast.ready) return;
      image = await photographCup(t.cast());
    }
    _kept[t.id] = image;
    _asked.remove(t.id);
    while (_kept.length > _most) {
      _kept.remove(_kept.keys.first)!.dispose();
    }
    news.notifyListeners();
  }

  static Future<ui.Image> _decode(String asset) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  static Future<void>? _metal;
}

/// Gets what the cups are made of ready, for the close look.
Future<void> loadMetal() => _CupArt._metal ??= () async {
  try {
    Cast.metal = await _CupArt._decode('assets/metal.webp');
  } on Object {
    // Without it cups keep to their pictures.
  }
}();

/// A picture of [cast] from the front, [high] pixels high and as wide as the
/// piece; drawn three times as large and shrunk, so its edges are smooth.
Future<ui.Image> photographCup(Cast cast, {int high = 360}) async {
  const times = 3;
  final wide = (high * (2 * cast.wide * .90 + .04)).ceil();
  ui.Image take(ui.PictureRecorder r, int w, int h) {
    final picture = r.endRecording();
    final image = picture.toImageSync(w, h);
    picture.dispose();
    return image;
  }

  final first = ui.PictureRecorder();
  cast.draw(
    Canvas(first),
    Offset(wide * times / 2, high * times * .955),
    high * times * .90,
    tilt: .14,
  );
  final large = take(first, wide * times, high * times);
  final second = ui.PictureRecorder();
  Canvas(second)
    ..scale(1 / times)
    ..drawImage(
      large,
      Offset.zero,
      Paint()..filterQuality = FilterQuality.medium,
    );
  final small = take(second, wide, high);
  large.dispose();
  return small;
}

/// Draws [t] standing on the bottom of [box], scaled to fit. A dim cup is
/// drained of colour and dark, for what is not won yet.
void paintTrophy(
  Canvas canvas,
  Rect box,
  Trophy t, {
  bool dim = false,
  double opacity = 1,
}) {
  final image = _CupArt.of(t);
  if (image == null) return;
  final w = image.width.toDouble(), h = image.height.toDouble();
  final k = min(box.width / w, box.height / h);
  canvas.drawImageRect(
    image,
    Offset.zero & Size(w, h),
    Rect.fromLTWH(box.center.dx - w * k / 2, box.bottom - h * k, w * k, h * k),
    Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(0, 0, 0, opacity)
      ..colorFilter = dim ? _dimCup : null,
  );
}

/// A quarter of the colour and under half of the light, a little blue.
const _dimCup = ColorFilter.matrix([
  .22, .21, .03, 0, 8, //
  .07, .37, .03, 0, 13,
  .07, .24, .20, 0, 22,
  0, 0, 0, 1, 0,
]);

/// A cup or medal as a widget.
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
  _TrophyPainter(this.trophy, this.dim) : super(repaint: _CupArt.news);

  @override
  void paint(Canvas canvas, Size size) =>
      paintTrophy(canvas, Offset.zero & size, trophy, dim: dim);

  @override
  bool shouldRepaint(_TrophyPainter old) =>
      old.trophy != trophy || old.dim != dim;
}
