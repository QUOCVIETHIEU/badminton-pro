part of 'main.dart';

/// Smash power: five shuttles fall to the racket, each faster than the one
/// before. The nearer to the right moment the smash, the harder it goes.
class _SmashGame extends _MiniPage {
  const _SmashGame(super.menu);
  @override
  State<_SmashGame> createState() => _SmashGameState();
}

class _Drop extends ChangeNotifier {
  /// Seconds since the shuttle began to fall, or since it was hit.
  double t = -1;

  /// Seconds from the top to the bottom.
  double fall = 1.3;

  /// The speed of the smash in km/h, 0 after a miss; null while it falls.
  int? speed;

  /// Where a hit one left from.
  double from = 0;
  double get y => (t / fall).clamp(0.0, 1.0);
  void moved() => notifyListeners();
}

class _SmashGameState extends State<_SmashGame>
    with SingleTickerProviderStateMixin, _MiniRound {
  static const smashes = 5;

  /// Where along the fall the racket meets the shuttle.
  static const sweet = .60;
  final drop = _Drop(), dice = Random();
  final marks = <int>[];
  late final Ticker ticker;
  Duration last = Duration.zero;
  int top = 0;

  @override
  MiniGame get game => MiniGame.smash;
  @override
  String get title => 'Smash power';
  @override
  IconData get icon => Icons.speed_rounded;
  @override
  Color get color => const Color(0xffe0482f);
  @override
  int get score => marks.fold(0, (a, b) => a + b);

  @override
  void initState() {
    super.initState();
    ready();
    ticker = createTicker(_tick);
    begin();
  }

  @override
  void dispose() {
    ticker.dispose();
    drop.dispose();
    sounds.dispose();
    super.dispose();
  }

  @override
  void begin() {
    marks.clear();
    top = 0;
    _next();
    last = Duration.zero;
    if (!ticker.isActive) ticker.start();
  }

  void _next() => drop
    ..speed = null
    ..fall = 1.35 - .13 * marks.length
    // It never comes at the same moment.
    ..t = -.7 - dice.nextDouble() * .9;

  void _tick(Duration now) {
    final dt = min(.05, (now - last).inMicroseconds / 1e6);
    last = now;
    drop.t += dt;
    if (drop.speed == null) {
      if (drop.t >= drop.fall) _strike(missed: true);
    } else if (drop.t >= 1.1) {
      if (marks.length == smashes) {
        ticker.stop();
        finish();
      } else {
        setState(_next);
      }
    }
    drop.moved();
  }

  void _strike({bool missed = false}) {
    if (over || drop.speed != null || drop.t < 0) return;
    final late = (drop.t - drop.fall * sweet).abs();
    final mark = missed
        ? 0
        : late < .032
        ? 4
        : late < .065
        ? 3
        : late < .11
        ? 2
        : late < .17
        ? 1
        : 0;
    if (mark == 0) {
      play(CourtClip.floor);
    } else {
      play(mark > 2 ? CourtClip.smash : CourtClip.halfSmash);
      mark > 2 ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
    }
    setState(() {
      marks.add(mark);
      drop
        ..from = drop.y
        ..speed = mark == 0 ? 0 : (426 - late * 1350).round()
        ..t = 0;
      top = max(top, drop.speed!);
    });
  }

  @override
  Widget build(BuildContext context) => shell([
    GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _strike(),
      child: LayoutBuilder(
        builder: (context, box) {
          final hit = _SmashPainter.spot(box.biggest, sweet);
          return Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(painter: _SmashPainter(drop, back: true)),
              ),
              // The player's own racket, its face at the right spot.
              Positioned(
                left: hit.dx - 202,
                top: hit.dy - 74,
                width: 270,
                height: 270,
                child: AnimatedBuilder(
                  animation: drop,
                  builder: (_, child) {
                    final k = drop.speed == null || drop.speed == 0
                        ? 0.0
                        : sin(min(1.0, drop.t / .28) * pi);
                    return Transform.rotate(
                      angle: .62 * k,
                      alignment: const Alignment(-.8, .8),
                      child: child,
                    );
                  },
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _ProductMesh(
                        'Racket',
                        _outfit(season)['Racket']!,
                        // As the hall behind it: no light of its own.
                        const Color(0xff3a171d),
                      ),
                    ),
                  ),
                ),
              ),
              RepaintBoundary(
                child: CustomPaint(painter: _SmashPainter(drop, back: false)),
              ),
            ],
          );
        },
      ),
    ),
    if (!over) ...[
      board(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            slots(marks, smashes, 4),
            if (top > 0)
              Row(
                spacing: 8,
                children: [
                  _T('Fastest', style: _sport(12, _muted)),
                  Text('$top km/h', style: _sport(18, _gold)),
                ],
              ),
          ],
        ),
      ),
      if (marks.isEmpty) hint('Tap when the shuttle meets the lime line.'),
      if (drop.speed case final int speed)
        Positioned(
          right: 40,
          top: 96,
          child: verdict(
            speed == 0 ? _tr('Missed the shuttle') : '$speed km/h',
            marks.last / 4,
            marks.length,
          ),
        ),
      Positioned(
        right: 26,
        bottom: 24,
        width: 200,
        height: 56,
        child: _ConfirmButton(
          label: 'Smash it',
          icon: Icons.bolt_rounded,
          color: lime,
          text: navy,
          onTap: _strike,
        ),
      ),
    ],
  ]);
}

class _SmashPainter extends CustomPainter {
  _SmashPainter(this.drop, {required this.back}) : super(repaint: drop);
  final _Drop drop;

  /// The hall behind the racket, or the shuttle before it.
  final bool back;

  static Offset spot(Size size, double y) =>
      Offset(size.width * .52, -10 + (size.height + 10) * y);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final hit = spot(size, _SmashGameState.sweet);
    if (back) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), const [
            Color(0xff1c0f1d),
            Color(0xff471a1c),
          ]),
      );
      // Blades of light that lean the way the smash goes.
      for (final (x, wide, alpha) in [
        (.30, .10, 12), (.46, .16, 18), (.70, .07, 12), //
      ]) {
        canvas.drawPath(
          Path()..addPolygon([
            Offset(w * x + h * .3, 0),
            Offset(w * (x + wide) + h * .3, 0),
            Offset(w * (x + wide) - h * .3, h),
            Offset(w * x - h * .3, h),
          ], true),
          Paint()..color = white.withAlpha(alpha),
        );
      }
      return;
    }
    // The right height, broken where the shuttle comes through.
    for (final side in [-1.0, 1.0]) {
      canvas.drawPath(
        Path()..addPolygon([
          hit + Offset(side * 26, -2),
          hit + Offset(side * 96, -2),
          hit + Offset(side * 90, 2),
          hit + Offset(side * 26, 2),
        ], true),
        Paint()..color = lime,
      );
    }
    final speed = drop.speed;
    const u = 13.0;
    if (speed == null) {
      if (drop.t < 0) return;
      final at = spot(size, drop.y);
      for (var i = 5; i > 0; i--) {
        canvas.drawLine(
          at - Offset(0, 16.0 + i * 9),
          at - Offset(0, 7.0 + i * 9),
          Paint()
            ..color = white.withAlpha(90 - i * 15)
            ..strokeWidth = 9 - i * 1.2,
        );
      }
      _RangePainter._shuttle(canvas, at, pi / 2, u);
      return;
    }
    if (speed == 0) {
      // Past the racket, down to the floor.
      final y = min(1.1, drop.from + drop.t * .9);
      _RangePainter._shuttle(canvas, spot(size, y), pi / 2, u);
      return;
    }
    final from = spot(size, drop.from), k = drop.t / .24;
    if (k < 1) {
      final to = from + Offset(w * .55 * k, h * .5 * k);
      canvas.drawPath(
        Path()..addPolygon([
          from,
          to + const Offset(6, -8),
          to + const Offset(-6, 8),
        ], true),
        Paint()..color = const Color(0xb3ffb27a),
      );
      _RangePainter._shuttle(canvas, to, .75, u);
    }
    // Chips of light at the strings.
    final burst = (drop.t / .3).clamp(0.0, 1.0);
    if (burst < 1) {
      for (var i = 0; i < 10; i++) {
        final way = Offset.fromDirection(i * pi / 5 + .2, 14 + 44 * burst);
        canvas.drawLine(
          from + way,
          from + way * 1.3,
          Paint()
            ..color = lime.withAlpha((230 * (1 - burst)).round())
            ..strokeWidth = 3,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SmashPainter old) => old.drop != drop;
}

/// One half of a court from above, with the net on top and the six corners
/// a player runs to.
abstract final class _CourtPlan {
  static const spots = [
    Offset(.13, .15), Offset(.87, .15), Offset(.10, .50), //
    Offset(.90, .50), Offset(.15, .85), Offset(.85, .85),
  ];

  static Offset at(Rect court, Offset spot) => Offset(
    court.left + court.width * spot.dx,
    court.top + court.height * spot.dy,
  );

  static void lines(Canvas canvas, Rect r) {
    final line = Paint()
      ..color = const Color(0xd9f5fcff)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.2, r.height * .008);
    double x(double k) => r.left + r.width * k;
    double y(double k) => r.top + r.height * k;
    canvas
      ..drawRect(
        r.inflate(r.height * .07),
        Paint()
          ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [
            Color(0xff0c5a48),
            Color(0xff12856a),
          ]),
      )
      ..drawRect(r, line)
      ..drawLine(Offset(x(.075), r.top), Offset(x(.075), r.bottom), line)
      ..drawLine(Offset(x(.925), r.top), Offset(x(.925), r.bottom), line)
      ..drawLine(Offset(r.left, y(.295)), Offset(r.right, y(.295)), line)
      ..drawLine(Offset(r.left, y(.887)), Offset(r.right, y(.887)), line)
      ..drawLine(Offset(x(.5), y(.295)), Offset(x(.5), r.bottom), line)
      ..drawLine(
        Offset(r.left - r.height * .05, r.top),
        Offset(r.right + r.height * .05, r.top),
        Paint()
          ..color = white
          ..strokeWidth = max(2.5, r.height * .018),
      );
  }
}

/// Six corners: twenty shuttles come down round the court, one at a time and
/// ever sooner. Each has to be touched before its ring has closed.
class _CornersGame extends _MiniPage {
  const _CornersGame(super.menu);
  @override
  State<_CornersGame> createState() => _CornersGameState();
}

class _Feet extends ChangeNotifier {
  int spot = 0;

  /// Seconds the shuttle has been up; below 0 between two.
  double t = -1;
  double life = 1.2;

  /// Where the player stands and is on the way to, on the court plan.
  Offset now = const Offset(.5, .55), to = const Offset(.5, .55);

  /// The last corner reached or missed, and how long ago.
  int? done;
  bool good = false;
  double since = 9;
  void moved() => notifyListeners();
}

class _CornersGameState extends State<_CornersGame>
    with SingleTickerProviderStateMixin, _MiniRound {
  static const shuttles = 20;
  final feet = _Feet(), dice = Random();
  late final Ticker ticker;
  Duration last = Duration.zero;
  int count = 0, hits = 0;

  @override
  MiniGame get game => MiniGame.corners;
  @override
  String get title => 'Six corners';
  @override
  IconData get icon => Icons.directions_run_rounded;
  @override
  Color get color => const Color(0xff2f7fe8);
  @override
  int get score => hits;

  @override
  void initState() {
    super.initState();
    ready();
    ticker = createTicker(_tick);
    begin();
  }

  @override
  void dispose() {
    ticker.dispose();
    feet.dispose();
    sounds.dispose();
    super.dispose();
  }

  @override
  void begin() {
    count = hits = 0;
    feet
      ..done = null
      ..now = feet.to = const Offset(.5, .55);
    _next();
    feet.t = -1;
    last = Duration.zero;
    if (!ticker.isActive) ticker.start();
  }

  void _next() {
    // Never the same corner twice running.
    feet
      ..spot = (feet.spot + 1 + dice.nextInt(5)) % 6
      ..life = max(.56, 1.25 - .038 * count)
      ..t = -.14;
  }

  void _tick(Duration now) {
    final dt = min(.05, (now - last).inMicroseconds / 1e6);
    last = now;
    feet
      ..t += dt
      ..since += dt
      ..now = Offset.lerp(feet.now, feet.to, 1 - exp(-dt * 16))!;
    if (feet.t >= feet.life) _end(false);
    feet.moved();
  }

  void _end(bool good) {
    if (over) return;
    play(good ? CourtClip.drive : CourtClip.floor, good ? .8 : .6);
    if (good) HapticFeedback.lightImpact();
    setState(() {
      count++;
      if (good) hits++;
      feet
        ..done = feet.spot
        ..good = good
        ..since = 0;
    });
    if (count == shuttles) {
      ticker.stop();
      finish();
    } else {
      _next();
    }
  }

  void _touch(Offset at, Rect court) {
    if (over || feet.t < 0) return;
    int? near;
    for (final (i, spot) in _CourtPlan.spots.indexed) {
      if ((_CourtPlan.at(court, spot) - at).distance < 46) near = i;
    }
    if (near == null) return;
    // A wrong corner costs the shuttle: no drumming on all six.
    feet.to = _CourtPlan.spots[near];
    _end(near == feet.spot);
  }

  @override
  Widget build(BuildContext context) => shell([
    LayoutBuilder(
      builder: (_, box) {
        final court = _CornersPainter.court(box.biggest);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _touch(d.localPosition, court),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const RepaintBoundary(
                child: CustomPaint(painter: _CornersFloor()),
              ),
              RepaintBoundary(
                child: CustomPaint(painter: _CornersPainter(feet)),
              ),
            ],
          ),
        );
      },
    ),
    if (!over) ...[
      board(
        SizedBox(
          width: 130,
          height: 8,
          child: CustomPaint(painter: _LeftPainter(1 - count / shuttles)),
        ),
      ),
      if (count == 0) hint('Tap each shuttle before its ring closes.'),
    ],
  ]);
}

/// How many shuttles are left, as a leaning bar.
class _LeftPainter extends CustomPainter {
  const _LeftPainter(this.share);
  final double share;

  @override
  void paint(Canvas canvas, Size size) {
    const lean = _Lean(slope: .5);
    canvas
      ..drawPath(
        lean._path(Offset.zero & size),
        Paint()..color = const Color(0x66ffffff),
      )
      ..drawPath(
        lean._path(Offset.zero & Size(max(5, size.width * share), size.height)),
        Paint()..color = lime,
      );
  }

  @override
  bool shouldRepaint(_LeftPainter old) => old.share != share;
}

class _CornersFloor extends CustomPainter {
  const _CornersFloor();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          const [Color(0xff061521), Color(0xff0c2745)],
        ),
    );
    _CourtPlan.lines(canvas, _CornersPainter.court(size));
  }

  @override
  bool shouldRepaint(_CornersFloor old) => false;
}

class _CornersPainter extends CustomPainter {
  _CornersPainter(this.feet) : super(repaint: feet);
  final _Feet feet;

  /// Clear of the points on the left and the close button on the right.
  static Rect court(Size size) =>
      Rect.fromLTRB(size.width * .28, 50, size.width * .84, size.height - 38);

  /// A right shoe from above: wide at the toes, narrow at the heel.
  static final _sole = Path()
    ..moveTo(-1, -19)
    ..cubicTo(6, -19, 9.5, -12, 8.5, -5)
    ..cubicTo(7.8, 0, 6.4, 4, 6.2, 10)
    ..cubicTo(6, 21, -6.6, 21, -6.6, 10)
    ..cubicTo(-6.6, 4, -8, 0, -8, -6)
    ..cubicTo(-8, -13, -6, -19, -1, -19)
    ..close();
  static final _upper = _sole.transform(
    (Matrix4.diagonal3Values(.74, .87, 1)).storage,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final r = court(size);
    for (final (i, spot) in _CourtPlan.spots.indexed) {
      final at = _CourtPlan.at(r, spot);
      canvas.drawCircle(at, 27, Paint()..color = const Color(0x40040f1c));
      if (feet.done == i && feet.since < .35) {
        final k = feet.since / .35;
        canvas.drawCircle(
          at,
          27 + 16 * k,
          Paint()
            ..color = (feet.good ? lime : const Color(0xffff5a4d)).withAlpha(
              (170 * (1 - k)).round(),
            ),
        );
      }
    }
    // The player: a pair of shoes seen from above, toes to the net.
    final me = _CourtPlan.at(r, feet.now);
    for (final side in [-1.0, 1.0]) {
      canvas
        ..save()
        ..translate(me.dx + side * 11, me.dy + side * 3)
        // Drawn as a right shoe; the left one is its mirror.
        ..scale(side, 1)
        ..rotate(.14)
        ..drawPath(
          _sole.shift(const Offset(0, 3)),
          Paint()..color = const Color(0x66000000),
        )
        ..drawPath(_sole, Paint()..color = white)
        ..drawPath(_upper, Paint()..color = const Color(0xff2f7fe8))
        ..drawOval(
          const Rect.fromLTRB(-4.6, 1, 4, 14.5),
          Paint()..color = const Color(0xff0b1a30),
        );
      for (final y in [-8.5, -5.0, -1.5]) {
        canvas.drawLine(
          Offset(-3.4, y),
          Offset(3.4, y),
          Paint()
            ..color = white
            ..strokeWidth = 1.5
            ..strokeCap = StrokeCap.round,
        );
      }
      canvas.restore();
    }
    if (feet.t < 0) return;
    final at = _CourtPlan.at(r, _CourtPlan.spots[feet.spot]);
    final left = 1 - (feet.t / feet.life).clamp(0.0, 1.0);
    canvas
      ..drawCircle(at, 27, Paint()..color = const Color(0xb3061120))
      ..drawArc(
        Rect.fromCircle(center: at, radius: 29),
        -pi / 2,
        2 * pi * left,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = Color.lerp(
            const Color(0xffff5a4d),
            lime,
            (left * 1.6).clamp(0, 1),
          )!,
      );
    // It comes down as the ring closes.
    _RangePainter._shuttle(
      canvas,
      at + const Offset(-2, 8),
      pi * .42,
      11 + 5 * left,
    );
  }

  @override
  bool shouldRepaint(_CornersPainter old) => old.feet != feet;
}

/// Gear pairs: twelve cards, shown for a moment, then turned over.
class _PairsGame extends _MiniPage {
  const _PairsGame(super.menu);
  @override
  State<_PairsGame> createState() => _PairsGameState();
}

class _PairsGameState extends State<_PairsGame> with _MiniRound {
  final dice = Random();

  /// The gear on each card, as category and finish.
  List<(String, Finish)> cards = [];
  final open = <int>{}, found = <int>{};
  int wrong = 0;

  /// While the cards are shown, or two that differ lie open.
  bool wait = true;
  Timer? timer;

  @override
  MiniGame get game => MiniGame.pairs;
  @override
  String get title => 'Gear pairs';
  @override
  IconData get icon => Icons.style_rounded;
  @override
  Color get color => const Color(0xff8b46f0);

  /// Two mistakes are free, each more costs two points.
  @override
  int get score => found.length < cards.length
      ? (game.perfect * found.length / 12).floor()
      : max(4, game.perfect - 2 * max(0, wrong - 2));

  @override
  void initState() {
    super.initState();
    ready();
    begin();
  }

  @override
  void dispose() {
    timer?.cancel();
    sounds.dispose();
    super.dispose();
  }

  @override
  void begin() {
    final s = season, worn = _outfit(s);
    // What the player wears is drawn already; the rest are small things.
    final small = [
      for (final i in s.items)
        if (_isKind(i)) i,
    ]..shuffle(dice);
    final gear = [
      for (final c in ['Racket', 'Kit', 'Shoes']) (c, worn[c]!),
      for (final i in small.take(3))
        (i.str('category'), _outfit(s, preview: i)[i['category']]!),
    ];
    cards = [...gear, ...gear]..shuffle(dice);
    open.clear();
    found.clear();
    wrong = 0;
    wait = true;
    timer?.cancel();
    timer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => wait = false);
    });
  }

  bool get _peek => wait && open.isEmpty && found.isEmpty;

  void _turn(int i) {
    if (wait || over || open.contains(i) || found.contains(i)) return;
    HapticFeedback.selectionClick();
    play(CourtClip.tap, .7);
    setState(() => open.add(i));
    if (open.length < 2) return;
    final same = cards[open.first] == cards[open.last];
    wait = true;
    timer = Timer(Duration(milliseconds: same ? 380 : 850), () {
      if (!mounted) return;
      setState(() {
        if (same) {
          found.addAll(open);
          HapticFeedback.mediumImpact();
          play(CourtClip.drive, .8);
        } else {
          wrong++;
        }
        open.clear();
        wait = false;
      });
      if (found.length == cards.length) {
        timer = Timer(const Duration(milliseconds: 600), finish);
      }
    });
  }

  @override
  Widget build(BuildContext context) => shell([
    const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff150d2b), Color(0xff2a1552)],
        ),
      ),
    ),
    Positioned(
      left: 192,
      right: 40,
      top: 58,
      bottom: 24,
      child: Column(
        spacing: 9,
        children: [
          for (var row = 0; row < 2; row++)
            Expanded(
              child: Row(
                spacing: 9,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = row * 6; i < row * 6 + 6; i++)
                    Expanded(
                      child: _GearCard(
                        key: ValueKey(i),
                        gear: cards[i],
                        up: _peek || open.contains(i) || found.contains(i),
                        found: found.contains(i),
                        onTap: () => _turn(i),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    ),
    if (!over) ...[
      Positioned(
        left: 26,
        top: 62,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${found.length ~/ 2} / 6', style: _sport(40)),
            _T('Pairs found', style: _sport(12, _muted)),
            const SizedBox(height: 16),
            Text(
              '$wrong',
              style: _sport(26, wrong > 2 ? const Color(0xffff9d5c) : white),
            ),
            _T('Mistakes', style: _sport(12, _muted)),
          ],
        ),
      ),
      Positioned(
        left: 26,
        bottom: 26,
        width: 146,
        child: _T(
          _peek ? 'Remember the cards!' : 'Two mistakes are free.',
          maxLines: 3,
          style: _sport(13, _peek ? lime : _ice),
        ),
      ),
    ],
  ]);
}

/// A card that turns over on its upright axis.
class _GearCard extends StatelessWidget {
  const _GearCard({
    super.key,
    required this.gear,
    required this.up,
    required this.found,
    required this.onTap,
  });
  final (String, Finish) gear;
  final bool up, found;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (category, finish) = gear;
    final face = RepaintBoundary(
      child: CustomPaint(
        painter: _CardFace(found),
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: CustomPaint(
            size: Size.infinite,
            painter: _ProductMesh(category, finish, const Color(0xff5f78b5)),
          ),
        ),
      ),
    );
    const back = RepaintBoundary(
      child: CustomPaint(size: Size.infinite, painter: _CardBack()),
    );
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder(
        tween: Tween(end: up ? 1.0 : 0.0),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeInOut,
        builder: (_, k, _) {
          final shown = k > .5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .0014)
              ..rotateY((shown ? 1 - k : k) * pi),
            child: shown ? face : back,
          );
        },
      ),
    );
  }
}

class _CardFace extends CustomPainter {
  const _CardFace(this.found);
  final bool found;

  @override
  void paint(Canvas canvas, Size size) {
    final card = _CardBack.shape(Offset.zero & size);
    canvas
      ..drawPath(
        card,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, size.height),
            found
                ? const [Color(0xff46661c), Color(0xff16240e)]
                : const [Color(0xff45598c), Color(0xff16203c)],
          ),
      )
      ..drawPath(
        card,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = found ? lime : const Color(0xffb9c9ee),
      );
  }

  @override
  bool shouldRepaint(_CardFace old) => old.found != found;
}

class _CardBack extends CustomPainter {
  const _CardBack();

  /// A card with two corners cut, like the frames of the game.
  static Path shape(Rect r) {
    final c = r.shortestSide * .14;
    return Path()..addPolygon([
      r.topLeft + Offset(c, 0), r.topRight, //
      r.bottomRight - Offset(0, c), r.bottomRight - Offset(c, 0),
      r.bottomLeft, r.topLeft + Offset(0, c),
    ], true);
  }

  static void draw(Canvas canvas, Rect r) {
    final card = shape(r);
    canvas
      ..drawPath(
        card.shift(const Offset(0, 3)),
        Paint()
          ..color = const Color(0x80000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawPath(
        card,
        Paint()
          ..shader = ui.Gradient.linear(r.topLeft, r.bottomRight, const [
            Color(0xffa066ff),
            Color(0xff4a1fa8),
          ]),
      )
      ..save()
      ..clipPath(card);
    // Stripes that rise like those of the online emblems.
    for (var i = 0; i < 4; i++) {
      final y = r.top + r.height * (.36 + i * .24);
      canvas.drawPath(
        Path()..addPolygon([
          Offset(r.left, y), Offset(r.center.dx, y - r.height * .2), //
          Offset(r.right, y), Offset(r.right, y + r.height * .08),
          Offset(r.center.dx, y - r.height * .12),
          Offset(r.left, y + r.height * .08),
        ], true),
        Paint()..color = white.withAlpha(22),
      );
    }
    canvas
      ..restore()
      ..drawPath(
        card,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xffd9c4ff),
      );
    // The mark in the middle, on a dark plate so it keeps its colours.
    final m = r.shortestSide * .46;
    canvas
      ..drawCircle(r.center, m * .72, Paint()..color = const Color(0xff150a30))
      ..save()
      ..translate(r.center.dx - m / 2, r.center.dy - m / 2);
    const _BrandPainter().paint(canvas, Size.square(m));
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, Offset.zero & size);

  @override
  bool shouldRepaint(_CardBack old) => false;
}
