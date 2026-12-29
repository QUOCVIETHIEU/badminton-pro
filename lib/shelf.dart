part of 'main.dart';

/// Pictures of what never moves. The screen is drawn anew for every frame in
/// which anything on it moves; what stands still is then laid down as one
/// picture instead of shape by shape.
abstract final class _Stills {
  static final _kept = <Object, ui.Image>{};

  /// Draws what [draw] does over [size], from the picture kept under [key].
  /// Of each [kind] the last [most] stay. [fine] draws it larger and shrinks
  /// it, for the edges of a mesh.
  static void paint(
    Canvas canvas,
    Size size,
    String kind,
    Object key,
    void Function(Canvas canvas) draw, {
    int most = 2,
    double fine = 1,
  }) {
    if (size.isEmpty) return;
    final sharp = ui.PlatformDispatcher.instance.views.first.devicePixelRatio;
    final full = (kind, key, size, sharp);
    // Taken out and put back, so the oldest key is the one least used.
    final image =
        _kept.remove(full) ?? _CasePainter._picture(size, sharp * fine, draw);
    _kept[full] = image;
    final alike = [
      for (final k in _kept.keys)
        if (k is (String, Object, Size, double) && k.$1 == kind) k,
    ];
    if (alike.length > most) _kept.remove(alike.first)?.dispose();
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width + .0, image.height + .0),
      Offset.zero & size,
      Paint()
        ..filterQuality = fine == 1 ? FilterQuality.low : FilterQuality.medium,
    );
  }
}

/// The pictures of the Store's cases. Each takes a good part of a tenth of a
/// second to draw, so none is drawn while a frame waits for it: one small
/// step is done after each frame, first for the cases on show, then for those
/// the player may turn to next.
abstract final class _Cases {
  /// How many pixels are kept: some forty cases on a phone.
  static const _room = 20000000;
  static final _made = <Object, ui.Image>{};
  static final _wanted = <_CaseArt>[];
  static List<_CaseArt> _later = [];
  static Object? _owner;

  /// Tells each time a case is ready.
  static final arrivals = ValueNotifier(0);

  /// Whether the shelf slides; nothing is drawn meanwhile.
  static bool get moving => _moving;
  static bool _moving = false;
  static set moving(bool v) {
    _moving = v;
    if (!v) _go();
  }

  static ui.Image? of(_CaseArt art) {
    final image = _made.remove(art.key);
    if (image != null) _made[art.key] = image;
    return image;
  }

  /// Asks for a case on show.
  static void want(_CaseArt art) {
    _wanted
      ..removeWhere((a) => a.key == art.key)
      ..add(art);
    if (!art.ready) art.fetch();
    _go();
  }

  static void forget(_CaseArt art) =>
      _wanted.removeWhere((a) => a.key == art.key);

  /// The cases to draw when there is nothing else to do, likeliest first.
  /// They are [owner]'s until it leaves.
  static void ahead(Object owner, List<_CaseArt> arts) {
    _owner = owner;
    _later = [];
    if (arts.isEmpty) return;
    // Leaves room for those on show.
    final most = max(0, _room ~/ arts.first.pixels - 4);
    _later = [
      for (final a in arts.take(most))
        if (!_made.containsKey(a.key)) a,
    ];
    _go();
  }

  static void leave(Object owner) {
    if (_owner != owner) return;
    _later = [];
    _pause?.cancel();
    _pause = null;
    moving = false;
  }

  /// Between two steps for later: time for the graphics chip to catch up, so
  /// a touch is answered at once.
  static const _breath = Duration(milliseconds: 90);
  static Timer? _pause;

  static bool _listens = false, _waits = false;
  static _CaseArt? _now;
  static int _step = 0;

  static void _go() {
    if (!_listens) {
      _listens = true;
      _Gear.arrivals.addListener(_go);
      _FlagArt.arrivals.addListener(_go);
    }
    final next = _next;
    if (_waits || next == null) return;
    if (!_wanted.contains(next)) {
      _pause ??= Timer(_breath, () {
        _pause = null;
        // Work that can wait never disturbs a movement.
        if (!moving && SchedulerBinding.instance.transientCallbackCount == 0) {
          _work();
        }
        _go();
      });
      return;
    }
    _waits = true;
    final binding = SchedulerBinding.instance;
    binding
      ..addPostFrameCallback((_) {
        _waits = false;
        _work();
        _go();
      })
      ..scheduleFrame();
  }

  static _CaseArt? get _next =>
      moving ? null : (_ready(_wanted) ?? _ready(_later));

  static _CaseArt? _ready(List<_CaseArt> arts) =>
      arts.where((a) => a.ready).firstOrNull;

  static void _work() {
    final art = _next;
    if (art == null) return;
    if (_now?.key != art.key) {
      _now = art;
      _step = 0;
    }
    final steps = art.steps;
    if (_step < steps.length) {
      steps[_step++]();
      return;
    }
    _made[art.key] = art.draw();
    _now = null;
    bool same(_CaseArt a) => a.key == art.key;
    _wanted.removeWhere(same);
    _later.removeWhere(same);
    var pixels = 0;
    for (final i in _made.values) {
      pixels += i.width * i.height;
    }
    while (pixels > _room && _made.length > 1) {
      final old = _made.remove(_made.keys.first)!;
      pixels -= old.width * old.height;
      old.dispose();
    }
    arrivals.value++;
  }
}

/// A case with its item, or an empty one until its picture is ready.
class _Case extends StatefulWidget {
  const _Case({
    required this.finish,
    required this.tier,
    required this.tight,
    required this.slot,
    this.bare = false,
    this.gleam = 0,
  });
  final Finish finish;
  final int tier;
  final bool tight, bare;
  final String slot;

  /// How bright the light is that now and then crosses it.
  final double gleam;

  @override
  State<_Case> createState() => _CaseState();
}

class _CaseState extends State<_Case> with SingleTickerProviderStateMixin {
  late final fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  _CaseArt? art;
  ui.Image? image;
  bool waits = false;

  @override
  void initState() {
    super.initState();
    _Cases.arrivals.addListener(_look);
  }

  @override
  void dispose() {
    _Cases.arrivals.removeListener(_look);
    if (waits) _Cases.forget(art!);
    image?.dispose();
    fade.dispose();
    super.dispose();
  }

  void _take(ui.Image made) {
    waits = false;
    image?.dispose();
    // Its own hold on the picture, whatever the store of them lets go.
    image = made.clone();
  }

  void _look() {
    if (!waits) return;
    final made = _Cases.of(art!);
    if (made == null) return;
    // One that takes the place of another, in a new colour, is just there.
    final first = image == null;
    setState(() => _take(made));
    if (!first) return;
    MediaQuery.disableAnimationsOf(context)
        ? fade.value = 1
        : fade.forward(from: 0);
  }

  void _seek(_CaseArt next) {
    if (next.key == art?.key) return;
    if (waits) _Cases.forget(art!);
    // Not the old picture in another shape.
    if (art != null && art!.size != next.size) {
      image?.dispose();
      image = null;
    }
    art = next;
    if (_Cases.of(next) case final made?) {
      _take(made);
      fade.value = 1;
    } else {
      waits = true;
      _Cases.want(next);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (box.biggest.isEmpty) return const SizedBox();
      _seek(
        _CaseArt(
          widget.finish,
          widget.tier,
          widget.tight,
          size: box.biggest,
          sharp: MediaQuery.devicePixelRatioOf(context),
          bare: widget.bare,
          slot: widget.slot,
        ),
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: _CasePainter(art!, image, fade)),
          ),
          if (widget.gleam > 0 && image != null)
            IgnorePointer(child: _Gleam(widget.gleam)),
        ],
      );
    },
  );
}

class _CasePainter extends CustomPainter {
  _CasePainter(this.art, this.image, this.fade) : super(repaint: fade);
  final _CaseArt art;
  final ui.Image? image;
  final Animation<double> fade;

  @override
  void paint(Canvas canvas, Size size) {
    final image = this.image;
    if (image == null || fade.value < 1) art.empty(canvas);
    if (image == null) return;
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width + .0, image.height + .0),
      Offset.zero & size,
      Paint()
        ..filterQuality = FilterQuality.low
        ..color = Color.fromRGBO(255, 255, 255, fade.value),
    );
  }

  @override
  bool shouldRepaint(_CasePainter old) =>
      old.image != image || old.art.key != art.key;

  static ui.Image _picture(
    Size size,
    double scale,
    void Function(Canvas canvas) draw,
  ) {
    final recorder = ui.PictureRecorder();
    draw(Canvas(recorder)..scale(scale));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (size.width * scale).ceil(),
      (size.height * scale).ceil(),
    );
    picture.dispose();
    return image;
  }
}
