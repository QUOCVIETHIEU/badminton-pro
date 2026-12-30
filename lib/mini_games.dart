part of 'main.dart';

const _miniTone = Color(0xff17a673);

Future<void> _openMini(BuildContext context, Widget page) =>
    _showCase<void>(context, (ctx) => _fitCase(ctx, _MiniGames.height, page));

/// All the mini games on one page: the lucky wheel on the left, the four
/// games of skill beside it.
class _MiniGames extends StatelessWidget {
  const _MiniGames(this.menu);
  final _CareerMenuState menu;
  static const height = 372.0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: menu.changes,
    builder: (context, _) {
      final s = menu.current!, tone = _Tone.of(_miniTone);
      return _GameCase(
        tone: tone,
        width: double.infinity,
        height: height,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 18, 0, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _CaseTag(
                    tone,
                    'Mini games',
                    icon: Icons.sports_esports_rounded,
                  ),
                  const Spacer(),
                  _T('Money on hand', style: _sport(11, _muted)),
                  const SizedBox(width: 8),
                  Text(usd(s.money), style: _sport(18, lime)),
                  // Beside the close button.
                  const SizedBox(width: 98),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 18,
                    children: [
                      Expanded(flex: 24, child: _wheel(context, s)),
                      Expanded(
                        flex: 50,
                        child: Column(
                          spacing: 12,
                          children: [
                            _pair(context, s, const [
                              MiniGame.target,
                              MiniGame.smash,
                            ]),
                            _pair(context, s, const [
                              MiniGame.corners,
                              MiniGame.gear,
                            ]),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _wheel(BuildContext context, Season s) {
    void open() => _openMini(context, _WheelPage(menu));
    return _WheelStand(
      title: 'Lucky wheel',
      onTap: open,
      wheel: _Wheel(),
      note: _T(
        s.canSpin ? 'One free spin today' : 'Spin again tomorrow',
        maxLines: 1,
        style: _sport(11.5, s.canSpin ? lime : _ice),
      ),
      button: s.canSpin
          ? _ConfirmButton(
              label: 'Spin',
              icon: Icons.casino_rounded,
              color: lime,
              text: navy,
              onTap: open,
            )
          : const _QuietButton('Taken', null, icon: Icons.check_rounded),
    );
  }

  Widget _pair(BuildContext context, Season s, List<MiniGame> games) =>
      Expanded(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            for (final g in games) Expanded(child: _plate(context, s, g)),
          ],
        ),
      );

  Widget _plate(BuildContext context, Season s, MiniGame g) {
    final (title, about, page) = switch (g) {
      MiniGame.target => (
        'Hit the target',
        'Land it in the ring',
        _TargetGame(menu),
      ),
      MiniGame.smash => ('Smash power', 'Hit it on time', _SmashGame(menu)),
      MiniGame.corners => (
        'Six corners',
        'Reach every shuttle',
        _CornersGame(menu),
      ),
      MiniGame.gear => (
        'Gear pairs',
        'Remember where they lie',
        _PairsGame(menu),
      ),
    };
    // These two are open once a day; the others pay their best round.
    final once = g == MiniGame.target || g == MiniGame.gear;
    final left = switch (g) {
      MiniGame.target =>
        (s.targetLeft == 0 && s.targetOpen
                ? Rewards.targetShots
                : s.targetLeft) *
            _TargetMatch.worth.first,
      MiniGame.gear => s.gearOpen ? g.perfect : 0,
      _ => g.prize - s.paidToday(g),
    };
    return _MiniCard(
      game: g,
      title: title,
      about: about,
      left: left > 0 ? left : null,
      shut: once && left == 0,
      onTap: () async {
        if (once && left == 0) return;
        if (page is! _TargetGame) {
          _openMini(context, page);
          return;
        }
        if (s.targetLeft == 0) await menu.change(s.renewTarget);
        if (!context.mounted || menu.error != null) return;
        // This one is played on the court itself, not in a dialog.
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
      },
    );
  }
}

abstract class _MiniPage extends StatefulWidget {
  const _MiniPage(this.menu);
  final _CareerMenuState menu;
}

/// A word on the last try, on a plate that springs up.
Widget _verdict(String text, double share, Object key) => IgnorePointer(
  child: TweenAnimationBuilder(
    key: ValueKey(key),
    tween: Tween(begin: .6, end: 1.0),
    duration: const Duration(milliseconds: 180),
    curve: Curves.easeOutBack,
    builder: (_, k, child) => Transform.scale(scale: k, child: child),
    child: CustomPaint(
      painter: _LeanPainter([
        _MiniRound._markColor(share),
        Color.lerp(_MiniRound._markColor(share), Colors.black, .18)!,
      ]),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(34, 7, 34, 7),
        child: Text(text, style: _sport(21, navy)),
      ),
    ),
  ),
);

/// What the games of skill share: sounds, the points on the left, and the
/// page at the end of a round that pays and leads on to the next.
mixin _MiniRound<T extends _MiniPage> on State<T> {
  MiniGame get game;
  String get title;
  IconData get icon;
  Color get color;
  int get score;

  /// Whether the round is the only one of the day.
  bool get once => false;

  /// The heading of the end page, and a point as it is written there.
  String get ending => record ? 'New record!' : 'Round over';
  String points(int n) => game.perfect == game.prize ? usd(n) : '$n';

  /// Clears the board for a new round.
  void begin();

  final sounds = CourtAudio();
  bool over = false, record = false, saving = false;
  int pay = 0;

  Season get season => widget.menu.current!;

  void ready() => sounds
    ..enabled = _Prefs.sound
    ..warmUp();

  void play(CourtClip clip, [double volume = 1]) =>
      sounds.play((clip: clip, volume: volume));

  Future<void> finish() async {
    if (over) return;
    final s = season, won = score;
    setState(() {
      over = saving = true;
      pay = once ? won : s.roundPay(game, won);
      record = won > bestBefore;
    });
    if (record) play(CourtClip.applause);
    await widget.menu.change(() => save(won));
    if (mounted) setState(() => saving = false);
  }

  /// The best round before this one.
  int get bestBefore => season.bestEver(game);

  /// Writes down a round of [won] points and pays for it.
  Future<void> save(int won) => season.finishRound(game, won);

  Widget shell(List<Widget> stage) {
    final tone = _Tone.of(color);
    return _GameCase(
      tone: tone,
      width: double.infinity,
      height: _MiniGames.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ...stage,
          Positioned(
            left: 0,
            top: 18,
            child: _CaseTag(tone, title, icon: icon),
          ),
          if (over) _result(tone),
        ],
      ),
    );
  }

  /// The points so far, over [below].
  Widget board(Widget below) => Positioned(
    left: 26,
    top: 58,
    child: IgnorePointer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('$score', style: _sport(46)),
              Text(' / ${game.perfect}', style: _sport(17, _muted)),
            ],
          ),
          below,
        ],
      ),
    ),
  );

  /// A leaning slot for each of [count] tries, with the points it brought.
  Widget slots(List<int> marks, int count, int best) => Row(
    spacing: 5,
    children: [
      for (var i = 0; i < count; i++)
        Container(
          width: 21,
          height: 19,
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            shape: _Lean(
              side: BorderSide(
                color: i == marks.length ? lime : const Color(0x809fb6d8),
                width: i == marks.length ? 1.8 : 1,
              ),
            ),
            color: i >= marks.length
                ? const Color(0x66060d18)
                : _markColor(marks[i] / best),
          ),
          child: i < marks.length
              ? Text('${marks[i]}', style: _sport(12, navy))
              : null,
        ),
    ],
  );

  static Color _markColor(double share) => share >= 1
      ? lime
      : share > .6
      ? _gold
      : share > 0
      ? const Color(0xffff9d5c)
      : const Color(0xff7f8ca3);

  /// How to play, at the foot on the left.
  Widget hint(String text) => Positioned(
    left: 26,
    bottom: 26,
    width: 180,
    child: IgnorePointer(
      child: _T(text, maxLines: 4, style: _sport(12.5, _ice)),
    ),
  );

  Widget _result(_Tone tone) {
    final s = season;
    return ColoredBox(
      color: const Color(0xcc050b14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 22),
          Text(
            _caps(context, ending),
            style: _sport(20, record ? _gold : tone.light),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(points(score), style: _sport(76)),
              Text(' / ${points(game.perfect)}', style: _sport(26, _muted)),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 14,
            children: [
              if (!once && pay > 0) ...[
                _T('You earned', style: _sport(14, _ice)),
                Text('+${usd(pay)}', style: _sport(26, lime)),
              ] else if (!once) ...[
                _T('Best today', style: _sport(14, _ice)),
                Text(points(max(score, s.bestToday(game))), style: _sport(26)),
              ],
              if (!once) _Blade(tone.light),
              _T('Your best', style: _sport(14, _ice)),
              Text(points(max(score, s.bestEver(game))), style: _sport(26)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                if (once)
                  SizedBox(
                    width: 210,
                    child: _ConfirmButton(
                      label: 'Close',
                      icon: Icons.close_rounded,
                      arrow: false,
                      color: lime,
                      text: navy,
                      onTap: () => Navigator.pop(context),
                    ),
                  )
                else ...[
                  SizedBox(
                    width: 170,
                    child: _QuietButton(
                      'Close',
                      () => Navigator.pop(context),
                      icon: Icons.close_rounded,
                    ),
                  ),
                  SizedBox(
                    width: 250,
                    child: _ConfirmButton(
                      label: 'Next round',
                      icon: Icons.replay_rounded,
                      arrow: false,
                      color: lime,
                      text: navy,
                      onTap: () {
                        if (saving) return;
                        setState(() {
                          over = false;
                          begin();
                        });
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 7),
          Text(
            once
                ? _tr('A new round tomorrow')
                : s.paidToday(game) + (saving ? pay : 0) < game.prize
                ? _tr('Beat today\'s best to earn up to {n} more').replaceFirst(
                    '{n}',
                    usd(game.prize - s.paidToday(game) - (saving ? pay : 0)),
                  )
                : _tr('Today\'s prize is all yours. Play for fun!'),
            style: _sport(12, _muted),
          ),
        ],
      ),
    );
  }
}

/// The lucky wheel: a free spin a day. The slices are equal, and so are
/// their chances.
class _WheelPage extends _MiniPage {
  const _WheelPage(super.menu);
  @override
  State<_WheelPage> createState() => _WheelPageState();
}

class _WheelPageState extends State<_WheelPage>
    with SingleTickerProviderStateMixin {
  late final turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4600),
  )..addListener(_peg);
  final sounds = CourtAudio();
  double to = 0;
  int passed = 0;

  /// The slice drawn; shown once the wheel stands still.
  int? won;
  bool still = true;

  double get _angle => Curves.easeOutQuart.transform(turn.value) * to;

  /// The hub lights up as the wheel is let go, and calms as it stops.
  double get _fire =>
      !turn.isAnimating || MediaQuery.disableAnimationsOf(context)
      ? 0
      : min(1, min(turn.value / .05, (1 - turn.value) / .12));

  @override
  void initState() {
    super.initState();
    sounds
      ..enabled = _Prefs.sound
      ..warmUp();
  }

  @override
  void dispose() {
    turn.dispose();
    sounds.dispose();
    super.dispose();
  }

  /// A tap for every slice that passes the pointer.
  void _peg() {
    final now = _angle ~/ (pi / 4);
    if (now == passed) return;
    passed = now;
    HapticFeedback.selectionClick();
  }

  Future<void> _spin() async {
    final s = widget.menu.current!;
    if (!still || !s.canSpin) return;
    final dice = Random(), slot = dice.nextInt(Rewards.wheel.length);
    // Paid at once, so closing the page while it turns loses nothing.
    await widget.menu.change(() => s.spin(slot));
    if (!mounted || widget.menu.error != null) return;
    setState(() {
      still = false;
      won = Rewards.wheel[slot];
      to =
          2 * pi * 6 -
          (slot + .5) * pi / 4 +
          (dice.nextDouble() - .5) * pi / 4 * .7;
    });
    sounds.play((clip: CourtClip.deepClear, volume: .8));
    turn.duration = MediaQuery.disableAnimationsOf(context)
        ? const Duration(milliseconds: 300)
        : const Duration(milliseconds: 4600);
    await turn.forward(from: 0);
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    sounds.play((clip: CourtClip.applause, volume: 1));
    setState(() => still = true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.menu.changes,
    builder: (context, _) {
      final s = widget.menu.current!, tone = _Tone.of(_giftTone);
      final shown = still ? won : null;
      return _GameCase(
        tone: tone,
        width: double.infinity,
        height: _MiniGames.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: 0,
              top: 18,
              child: _CaseTag(tone, 'Lucky wheel', icon: Icons.casino_rounded),
            ),
            Positioned(
              left: 120,
              top: 40,
              bottom: 16,
              width: 330,
              child: Center(
                child: AnimatedBuilder(
                  animation: turn,
                  builder: (_, _) => _Wheel(
                    angle: _angle,
                    seconds: turn.value * 4.6,
                    fire: _fire,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 466,
              right: 40,
              top: 60,
              bottom: 26,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),
                  if (shown != null) ...[
                    Text(
                      _caps(context, 'You won'),
                      style: _sport(22, tone.light),
                    ),
                    Text('+${usd(shown)}', style: _sport(66, lime)),
                  ] else ...[
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _caps(context, 'One free spin a day'),
                        style: _sport(25),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _T(
                      'Every slice has the same chance.',
                      maxLines: 2,
                      style: _sport(14, _ice),
                    ),
                  ],
                  const Spacer(),
                  SizedBox(
                    width: 280,
                    height: 56,
                    child: !still || s.canSpin
                        ? Opacity(
                            opacity: still ? 1 : .4,
                            child: _ConfirmButton(
                              label: 'Spin',
                              icon: Icons.casino_rounded,
                              arrow: false,
                              color: lime,
                              text: navy,
                              onTap: _spin,
                            ),
                          )
                        : _QuietButton(
                            'Spin again tomorrow',
                            () => Navigator.pop(context),
                            icon: Icons.event_available_rounded,
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// The wheel with its prizes and the pointer above it.
class _Wheel extends StatelessWidget {
  const _Wheel({this.angle = 0, this.seconds = 0, this.fire = 0});

  /// The turn of the wheel, and the light on its hub ([_WheelHub]).
  final double angle, seconds, fire;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (_, box) {
          final r = box.maxWidth / 2;
          return Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              Transform.rotate(
                angle: angle,
                child: RepaintBoundary(
                  child: const CustomPaint(
                    painter: _WheelPainter(),
                    child: SizedBox.expand(),
                  ),
                ),
              ),
              const CustomPaint(painter: _WheelFront()),
              Center(
                child: _WheelHub(r * .285, seconds: seconds, fire: fire),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter();

  /// One colour for each sum, so the slices that face each other match.
  static const _colors = {
    6: Color(0xfff0a51c),
    4: Color(0xff7a3ff0),
    3: Color(0xff0f9c86),
    1: Color(0xff2459c9),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final at = size.center(Offset.zero), r = size.width / 2;
    canvas.drawCircle(
      at + Offset(0, r * .04),
      r,
      Paint()
        ..color = const Color(0xa6000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .06),
    );
    final inner = r * .90, most = Rewards.wheel.reduce(max);
    canvas
      ..save()
      ..translate(at.dx, at.dy);
    for (var i = 0; i < 8; i++) {
      final sum = Rewards.wheel[i], top = sum == most, color = _colors[sum]!;
      canvas
        ..save()
        ..rotate(i * pi / 4)
        ..drawArc(
          Rect.fromCircle(center: Offset.zero, radius: inner),
          -pi / 2,
          pi / 4,
          true,
          Paint()
            ..shader = ui.Gradient.radial(
              Offset.zero,
              inner,
              [
                Color.lerp(color, const Color(0xff050a14), .62)!,
                color,
                Color.lerp(color, white, .16)!,
              ],
              const [0, .72, 1],
            ),
        )
        ..drawLine(
          Offset.zero,
          Offset(0, -inner),
          Paint()
            ..color = const Color(0xffffe3a0)
            ..strokeWidth = r * .012,
        );
      canvas.rotate(pi / 8);
      final text = TextPainter(
        text: TextSpan(
          text: usd(sum),
          style: _sport(r * (top ? .27 : .22), top ? navy : white),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text
        ..paint(canvas, Offset(-text.width / 2, -r * .65 - text.height / 2))
        ..dispose();
      canvas.restore();
    }
    // The rim, with a lamp at every slice and between.
    canvas.drawCircle(
      Offset.zero,
      r * .945,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .11
        ..shader = ui.Gradient.linear(
          Offset(-r, -r),
          Offset(r, r),
          const [
            Color(0xfffff0c2),
            Color(0xffc98512),
            Color(0xffffdf8e),
            Color(0xff8a5606),
          ],
          const [0, .4, .6, 1],
        ),
    );
    canvas.drawCircle(
      Offset.zero,
      r * .89,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .014
        ..color = const Color(0xff4a2c04),
    );
    for (var i = 0; i < 16; i++) {
      final lamp = Offset.fromDirection(i * pi / 8, r * .945);
      canvas.drawCircle(
        lamp,
        r * .026,
        Paint()..color = i.isEven ? white : const Color(0xff6b4205),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WheelPainter old) => false;
}

/// The pointer, which does not turn.
class _WheelFront extends CustomPainter {
  const _WheelFront();

  @override
  void paint(Canvas canvas, Size size) {
    final at = size.center(Offset.zero), r = size.width / 2;
    final tip = Offset(at.dx, r * .24);
    final left = Path()
      ..addPolygon([
        tip,
        Offset(at.dx - r * .10, -r * .07),
        Offset(at.dx, -r * .02),
      ], true);
    final right = Path()
      ..addPolygon([
        tip,
        Offset(at.dx, -r * .02),
        Offset(at.dx + r * .10, -r * .07),
      ], true);
    canvas
      ..drawPath(
        Path.combine(
          PathOperation.union,
          left,
          right,
        ).shift(Offset(0, r * .025)),
        Paint()
          ..color = const Color(0xa6000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .02),
      )
      ..drawPath(left, Paint()..color = const Color(0xffefffb0))
      ..drawPath(right, Paint()..color = const Color(0xffa5cf22));
  }

  @override
  bool shouldRepaint(_WheelFront old) => false;
}
