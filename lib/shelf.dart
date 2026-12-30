part of 'main.dart';

/// Pictures of what never moves. The screen is drawn anew for every frame in
/// which anything on it moves; what stands still is then laid down as one
/// picture instead of shape by shape.
abstract final class _Stills {
  static final _kept = <Object, ui.Image>{};

  /// Draws what [draw] does over [size], from the picture kept under [key].
  /// Of each [kind] the last [most] stay. [fine] draws it larger and shrinks
  /// it, for the edges of a mesh. [spill] is how far shadows fall outside. With [hollow]
  /// only the edge is drawn, up to that far inside: the rest lies under
  /// something else, and to fill it would cost as much as if it were seen.
  static void paint(
    Canvas canvas,
    Size size,
    String kind,
    Object key,
    void Function(Canvas canvas) draw, {
    int most = 2,
    double fine = 1,
    double spill = 0,
    double? hollow,
  }) {
    if (size.isEmpty) return;
    final sharp = ui.PlatformDispatcher.instance.views.first.devicePixelRatio;
    final full = (kind, key, size, sharp);
    // Taken out and put back, so the oldest key is the one least used.
    final image =
        _kept.remove(full) ??
        _CasePainter._picture(
          Size(size.width + 2 * spill, size.height + 2 * spill),
          sharp * fine,
          (c) => draw(c..translate(spill, spill)),
        );
    _kept[full] = image;
    final alike = [
      for (final k in _kept.keys)
        if (k is (String, Object, Size, double) && k.$1 == kind) k,
    ];
    if (alike.length > most) _kept.remove(alike.first)?.dispose();
    if (hollow != null) {
      final to = (Offset.zero & size).inflate(spill);
      final inner = (Offset.zero & size).deflate(hollow);
      final xs = [to.left, inner.left, inner.right, to.right];
      final ys = [to.top, inner.top, inner.bottom, to.bottom];
      final wide = image.width / to.width, tall = image.height / to.height;
      // One mesh, so there is no seam between its parts.
      canvas.drawVertices(
        ui.Vertices(
          ui.VertexMode.triangles,
          [
            for (final y in ys)
              for (final x in xs) Offset(x, y),
          ],
          textureCoordinates: [
            for (final y in ys)
              for (final x in xs)
                Offset((x - to.left) * wide, (y - to.top) * tall),
          ],
          indices: [
            for (var k = 0; k < 9; k++)
              if (k != 4)
                for (final n in const [0, 1, 4, 1, 5, 4])
                  k ~/ 3 * 4 + k % 3 + n,
          ],
        ),
        BlendMode.srcOver,
        Paint()
          ..shader = ImageShader(
            image,
            TileMode.clamp,
            TileMode.clamp,
            Matrix4.identity().storage,
            filterQuality: FilterQuality.low,
          ),
      );
      return;
    }
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width + .0, image.height + .0),
      (Offset.zero & size).inflate(spill),
      Paint()
        ..filterQuality = fine == 1 ? FilterQuality.low : FilterQuality.medium,
    );
  }
}

/// [art] as a picture of itself, for painters with soft shadows on pages where
/// something moves: a blur is worked out anew in every frame, and a few large
/// ones take all the time a phone has for it. [key] tells apart what the same
/// kind of painter draws.
class _Baked extends CustomPainter {
  const _Baked(
    this.art, {
    this.key = 0,
    this.spill = 20,
    this.fine,
    this.hollow,
    this.most = 40,
  });
  final CustomPainter art;
  final Object key;
  final double spill;
  final double? hollow;

  /// How many pictures are kept: few of those that fill a page.
  final int most;

  /// Pixels for each one of the screen, by default as many as a page fitted to
  /// the screen by [_fitCase] is enlarged.
  final double? fine;

  @override
  void paint(Canvas canvas, Size size) {
    final view = ui.PlatformDispatcher.instance.views.first;
    final tall = view.physicalSize.shortestSide / view.devicePixelRatio;
    _Stills.paint(
      canvas,
      size,
      'baked $most',
      (art.runtimeType, key),
      (c) => art.paint(c, size),
      most: most,
      fine: fine ?? (tall / 392).clamp(1.0, 1.6),
      spill: spill,
      hollow: hollow,
    );
  }

  @override
  bool shouldRepaint(_Baked old) =>
      old.key != key || old.art.runtimeType != art.runtimeType;
}

/// A page that lies still as one picture while another covers it or while it
/// comes and goes. All pages under a dialog are drawn again for each of its
/// frames, so without this every page opened made the game slower.
class _Still extends StatefulWidget {
  const _Still({this.fades = false, required this.child});

  /// Whether the page fades and grows in with its route. It does so as a
  /// picture: to fade the page itself takes a layer as large as the screen.
  final bool fades;
  final Widget child;

  @override
  State<_Still> createState() => _StillState();
}

class _StillState extends State<_Still> with SingleTickerProviderStateMixin {
  final still = SnapshotController();

  /// Runs while the page above leaves: this one stays a picture until then.
  late final thaw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  )..addStatusListener((_) => _look());
  Animation<double>? way;
  bool covered = false;

  void _look([AnimationStatus? _]) => still.allowSnapshotting =
      covered ||
      thaw.isAnimating ||
      (way?.isAnimating ?? false) ||
      widget.fades && (way?.isDismissed ?? false);
  _Entrance? entrance;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = ModalRoute.of(context)?.animation;
    if (next != way) {
      way?.removeStatusListener(_look);
      way = next?..addStatusListener(_look);
      entrance?.dispose();
      entrance = _Entrance(widget.fades ? next : null);
    }
    final now = !(ModalRoute.isCurrentOf(context) ?? true);
    if (covered && !now) thaw.forward(from: 0);
    covered = now;
    _look();
  }

  @override
  void dispose() {
    way?.removeStatusListener(_look);
    entrance?.dispose();
    thaw.dispose();
    still.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SnapshotWidget(
    controller: still,
    mode: SnapshotMode.permissive,
    autoresize: true,
    painter: entrance ??= _Entrance(null),
    child: widget.child,
  );
}

/// The picture of a page, faded and scaled as far as its route has come in.
class _Entrance extends SnapshotPainter {
  _Entrance(this.way) {
    way?.addListener(notifyListeners);
  }
  final Animation<double>? way;

  @override
  void dispose() {
    way?.removeListener(notifyListeners);
    super.dispose();
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset,
    Size size,
    PaintingContextCallback painter,
  ) => painter(context, offset);

  @override
  void paintSnapshot(
    PaintingContext context,
    Offset offset,
    Size size,
    ui.Image image,
    Size sourceSize,
    double pixelRatio,
  ) {
    final k = way?.value ?? 1;
    if (k == 0) return;
    final scale = .94 + .06 * Curves.easeOutCubic.transform(k);
    final page = offset & size;
    context.canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width + .0, image.height + .0),
      Rect.fromCenter(
        center: page.center,
        width: page.width * scale,
        height: page.height * scale,
      ),
      Paint()
        ..filterQuality = FilterQuality.low
        ..color = Color.fromRGBO(0, 0, 0, k),
    );
  }

  @override
  bool shouldRepaint(_Entrance old) => old.way != way;
}

/// Draws the pages behind the gift button while the menu lies still, so that
/// they open at once: the first time takes a page several frames. It shows
/// nothing itself.
class _Ahead extends StatefulWidget {
  const _Ahead(this.menu);
  final _CareerMenuState menu;

  @override
  State<_Ahead> createState() => _AheadState();
}

class _AheadState extends State<_Ahead> {
  Timer? timer;

  /// What is left to draw, and what it is drawn for.
  List<VoidCallback> left = [];
  Object? drawn;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _plan();
  }

  @override
  void didUpdateWidget(_Ahead old) {
    super.didUpdateWidget(old);
    _plan();
  }

  void _plan() {
    final s = widget.menu.current, screen = MediaQuery.sizeOf(context);
    final still = ModalRoute.isCurrentOf(context) ?? true;
    timer?.cancel();
    if (s == null) return;
    final racket = _outfit(s)['Racket'];
    if (drawn != (screen, racket)) {
      drawn = (screen, racket);
      left = [
        () => _drawPage(
          (c) => _fitCase(c, _GiftCaseState.height, _GiftCase(widget.menu)),
        ),
        () => _drawPage(
          (c) => _fitCase(c, _MiniGames.height, _MiniGames(widget.menu)),
        ),
        if (racket != null)
          () {
            final recorder = ui.PictureRecorder();
            _SmashGameState.racket(
              racket,
            ).paint(Canvas(recorder), _SmashGameState.held);
            recorder.endRecording().dispose();
          },
      ];
    }
    if (still && left.isNotEmpty) _wait();
  }

  void _wait() => timer = Timer(const Duration(milliseconds: 450), () {
    if (!mounted) return;
    left.removeAt(0)();
    if (left.isNotEmpty) _wait();
  });

  /// Lays out and paints a page of [_showCase] away from the screen, for the
  /// pictures it leaves in [_Stills].
  void _drawPage(WidgetBuilder builder) {
    final view = View.of(context);
    final room = RenderRepaintBoundary();
    final root = RenderView(
      view: view,
      configuration: ViewConfiguration.fromView(view),
      child: room,
    );
    final pipeline = PipelineOwner()..rootNode = root;
    root.prepareInitialFrame();
    final focus = FocusManager();
    final owner = BuildOwner(focusManager: focus, onBuildScheduled: () {});
    final page = InheritedTheme.captureAll(
      context,
      MediaQuery(
        data: MediaQuery.of(context),
        child: Localizations(
          locale: Localizations.localeOf(context),
          delegates: GlobalMaterialLocalizations.delegates,
          child: TickerMode(
            enabled: false,
            child: Overlay.wrap(child: _casePage(builder)),
          ),
        ),
      ),
    );
    final tree = RenderObjectToWidgetAdapter<RenderBox>(
      container: room,
      child: page,
    ).attachToRenderTree(owner);
    owner
      ..buildScope(tree)
      ..finalizeTree();
    pipeline
      ..flushLayout()
      ..flushCompositingBits()
      ..flushPaint();
    RenderObjectToWidgetAdapter<RenderBox>(
      container: room,
    ).attachToRenderTree(owner, tree);
    owner
      ..buildScope(tree)
      ..finalizeTree();
    pipeline.rootNode = null;
    root.dispose();
    focus.dispose();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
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
