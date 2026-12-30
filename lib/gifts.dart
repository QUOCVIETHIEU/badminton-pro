part of 'main.dart';

const _giftTone = Color(0xffe39a12);

/// The gifts for coming back: seven days in a row, today's tasks, the target
/// game, and the place for rewarded ads.
Future<void> _gifts(BuildContext context, _CareerMenuState menu) =>
    _showCase<void>(
      context,
      (ctx) => _fitCase(ctx, _GiftCaseState.height, _GiftCase(menu)),
    );

extension _GiftDoor on _CareerMenuState {
  /// The way to the gifts beside the money, with a mark while any is ready.
  Widget _giftButton(Season s) {
    final ready = s.giftsReady.length + (s.canSpin ? 1 : 0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _headerIcon(
          Icons.redeem_rounded,
          _tr('Daily gifts'),
          () => _gifts(context, this),
          accent: _gold,
        ),
        if (ready > 0)
          Positioned(
            right: -3,
            top: -3,
            child: IgnorePointer(
              child: Container(
                width: 16,
                height: 16,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xffff3d4f),
                  border: Border.all(color: navy, width: 1.5),
                ),
                child: Text(
                  '$ready',
                  style: const TextStyle(
                    fontSize: 9,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    color: white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _GiftCase extends StatefulWidget {
  const _GiftCase(this.menu);
  final _CareerMenuState menu;

  @override
  State<_GiftCase> createState() => _GiftCaseState();
}

class _GiftCaseState extends State<_GiftCase> {
  static const height = 398.0;

  /// What was just taken, shown until the page closes.
  (int, int)? got;

  Future<void> _take(Season s) async {
    final (cash, drinks) = s.giftsWorth;
    HapticFeedback.mediumImpact();
    await widget.menu.change(s.takeGifts);
    if (mounted && widget.menu.error == null) {
      setState(() => got = (cash, drinks.length));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.menu.changes,
    builder: (context, _) {
      final s = widget.menu.current!, tone = _Tone.of(_giftTone);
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
                  _CaseTag(tone, 'Daily gifts', icon: Icons.redeem_rounded),
                  const Spacer(),
                  _T('Days in a row', style: _sport(11, _muted)),
                  const SizedBox(width: 8),
                  Text('${s.daysInRow}', style: _sport(18)),
                  const SizedBox(width: 12),
                  _Blade(tone.light),
                  const SizedBox(width: 12),
                  _T('Money on hand', style: _sport(11, _muted)),
                  const SizedBox(width: 8),
                  Text(usd(s.money), style: _sport(18, lime)),
                  // Beside the close button.
                  const SizedBox(width: 98),
                ],
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: SizedBox(
                  height: _GiftRoute.height,
                  child: _GiftRoute(s, onDrink: (id) => _look(s, id)),
                ),
              ),
              // Clear air between the week and today.
              const SizedBox(height: 32),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      Expanded(flex: 30, child: _tasks(s)),
                      Expanded(flex: 25, child: _game(s)),
                      Expanded(
                        flex: 19,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _ad()),
                            // Apart: the screen and the gift are two things.
                            const SizedBox(height: 14),
                            SizedBox(
                              height: 69,
                              child: FittedBox(
                                child: SizedBox.fromSize(
                                  size: _GiftBox.size,
                                  child: _claim(s),
                                ),
                              ),
                            ),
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

  /// Opens the Store's own view of a drink: what it does and how to use it.
  Future<void> _look(Season s, String id) async {
    await widget.menu._tryItem(s, s.items.firstWhere((i) => i['id'] == id));
    // One may have been bought there.
    if (mounted) setState(() {});
  }

  Widget _claim(Season s) {
    if (s.giftsReady.isNotEmpty) {
      final (cash, drinks) = s.giftsWorth;
      return _GiftBox(
        label: _tr('Take gifts'),
        worth: cash > 0
            ? '+${usd(cash)}'
            : drinks.isNotEmpty
            ? '×${drinks.length}'
            : '',
        onTap: () => _take(s),
      );
    }
    final cash = got?.$1 ?? 0;
    return cash == 0
        ? _GiftBox(label: _tr('All taken. Come back tomorrow!'))
        : _GiftBox(label: _tr('Received'), worth: '+${usd(cash)}');
  }

  Widget _tasks(Season s) {
    Widget row(String task, String label) {
      final done = s.taskDone(task), taken = s.taskTaken(task);
      final gift = s.taskGift(task);
      return Expanded(
        child: Row(
          children: [
            CustomPaint(size: const Size(20, 16), painter: _TickPainter(done)),
            const SizedBox(width: 9),
            Expanded(
              child: _T(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _sport(12.5, taken ? _muted : white),
              ),
            ),
            const SizedBox(width: 6),
            taken
                ? _T('Taken', style: _sport(11, _muted))
                : gift.drink != null
                ? GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _look(s, gift.drink!),
                    child: Row(
                      spacing: 4,
                      children: [
                        SizedBox(
                          width: 24,
                          height: 28,
                          child: _DrinkArt(s, gift.drink!),
                        ),
                        Text(
                          _drinkName(s, gift.drink!),
                          style: _sport(13, done ? lime : _gold),
                        ),
                        const _InfoMark(),
                      ],
                    ),
                  )
                : Text(
                    '+${usd(gift.cash)}',
                    style: _sport(15, done ? lime : _gold),
                  ),
          ],
        ),
      );
    }

    return _Clipboard(
      title: "Today's tasks",
      child: Column(
        children: [
          row('match', 'Play an event match'),
          row('win', 'Win an event match'),
          row('game', 'Play a mini game'),
          row('all', 'All three'),
        ],
      ),
    );
  }

  Widget _game(Season s) {
    void open() => _openMini(context, _MiniGames(widget.menu));
    return _Arcade(
      title: 'Mini games',
      onTap: open,
      screen: _Wheel(s),
      note: Text(
        s.canSpin
            ? _tr('Free spin waiting')
            : _tr(
                '{n} games, prizes every day',
              ).replaceFirst('{n}', '${MiniGame.values.length + 1}'),
        style: _sport(11.5, s.canSpin ? lime : _ice).copyWith(height: 1.25),
      ),
      button: _ConfirmButton(
        label: 'Play round',
        color: lime,
        text: navy,
        onTap: open,
      ),
    );
  }

  /// There are no ads in the game yet, so this promises nothing.
  Widget _ad() => _CourtScreen(
    child: Row(
      children: [
        const Icon(
          Icons.smart_display_rounded,
          size: 26,
          color: Color(0xffc0a4ff),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: _T('Watch an ad', maxLines: 1, style: _sport(13.5)),
              ),
              _T('Coming soon', style: _sport(11, _muted)),
            ],
          ),
        ),
      ],
    ),
  );
}

/// A leaning plate that holds one mini game on their page.
class _GiftPanel extends StatelessWidget {
  const _GiftPanel({
    required this.color,
    required this.child,
    this.onTap,
    this.back,
  });
  final Color color;
  final Widget child;
  final VoidCallback? onTap;
  final CustomPainter? back;

  static const _shape = _Lean(slope: .10);

  @override
  Widget build(BuildContext context) {
    Color deep(double by) => Color.lerp(color, const Color(0xff070d18), by)!;
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: _shape,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [deep(.56), deep(.88)],
        ),
        shadows: const [
          BoxShadow(
            color: Color(0x80000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        shape: _shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: _shape,
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (back != null)
                RepaintBoundary(child: CustomPaint(painter: back)),
              DecoratedBox(
                decoration: ShapeDecoration(
                  shape: _Lean(
                    slope: _shape.slope,
                    side: BorderSide(
                      width: 1.6,
                      color: Color.lerp(color, white, .4)!.withAlpha(190),
                    ),
                  ),
                ),
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The week of gifts as a route on a map: a line winds from stop to stop,
/// whole and lime as far as the player has come, broken after that. Each stop is a round sign with its gift.
class _GiftRoute extends StatelessWidget {
  const _GiftRoute(this.season, {required this.onDrink});
  final Season season;

  /// Told which drink the player wants to know more about.
  final ValueChanged<String> onDrink;
  static const height = 97.0;

  static double _radius(int n) => n == 7 ? 33 : 26;

  /// The middle of stop [n], from 1.
  static Offset _stop(int n, double width) => Offset(
    46 + (width - 106) * (n - 1) / 6,
    n == 7 ? 35 : (n.isOdd ? 41 : 28),
  );

  @override
  Widget build(BuildContext context) {
    final s = season, today = s.giftDay;
    return LayoutBuilder(
      builder: (context, box) => CustomPaint(
        painter: _RoutePainter(today),
        child: Stack(
          children: [
            for (var n = 1; n <= 7; n++)
              ..._sign(
                context,
                n,
                _stop(n, box.maxWidth),
                taken: n < today || n == today && s.dayTaken,
                now: n == today && !s.dayTaken,
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _sign(
    BuildContext context,
    int n,
    Offset at, {
    required bool taken,
    required bool now,
  }) {
    final gift = season.dayGift(n), r = _radius(n), great = n == 7;
    return [
      Positioned.fromRect(
        rect: Rect.fromCircle(center: at, radius: r),
        child: CustomPaint(
          painter: _SignPainter(great: great, now: now, taken: taken),
          child: Padding(
            padding: EdgeInsets.all(great ? 11 : 8),
            child: Opacity(
              opacity: taken ? .3 : 1,
              child: great
                  ? Row(
                      children: [
                        const Expanded(
                          flex: 6,
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _CashPainter(3),
                          ),
                        ),
                        Expanded(
                          flex: 4,
                          child: _DrinkArt(season, gift.drink!),
                        ),
                      ],
                    )
                  : gift.drink != null
                  ? _DrinkArt(season, gift.drink!)
                  : CustomPaint(
                      size: Size.infinite,
                      painter: _CashPainter(n > 3 ? n ~/ 2 : n),
                    ),
            ),
          ),
        ),
      ),
      if (taken)
        Positioned.fromRect(
          rect: Rect.fromCircle(center: at, radius: r),
          child: const Icon(Icons.check_rounded, color: lime, size: 32),
        ),
      if (gift.drink case final drink?) ...[
        Positioned.fromRect(
          // The sign and its name.
          rect: Rect.fromLTRB(
            at.dx - 48,
            at.dy - r - 4,
            at.dx + 48,
            at.dy + r + 24,
          ),
          child: Semantics(
            button: true,
            label: _drinkName(season, drink),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onDrink(drink),
            ),
          ),
        ),
      ],
      Positioned(
        left: at.dx - 64,
        width: 128,
        top: at.dy + r + 3,
        height: 20,
        // The taps go to the sign behind.
        child: IgnorePointer(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: 5,
              children: [
                Text(
                  _tr('Day {n}').replaceFirst('{n}', '$n'),
                  style: _sport(11, now ? lime : _muted),
                ),
                Text(
                  gift.cash > 0
                      ? usd(gift.cash)
                      : _drinkName(season, gift.drink!),
                  style: _sport(
                    16,
                    taken ? _muted : (now ? lime : (great ? _gold : white)),
                  ),
                ),
                if (gift.drink != null && !taken)
                  _InfoMark(now ? lime : _muted),
              ],
            ),
          ),
        ),
      ),
    ];
  }
}

/// The route that joins the stops.
class _RoutePainter extends CustomPainter {
  const _RoutePainter(this.today);
  final int today;

  @override
  void paint(Canvas canvas, Size size) {
    /// The route from the first stop to stop [last].
    Path way(int last) {
      var from = _GiftRoute._stop(1, size.width);
      final path = Path()..moveTo(from.dx, from.dy);
      for (var n = 2; n <= last; n++) {
        final to = _GiftRoute._stop(n, size.width), mid = (from.dx + to.dx) / 2;
        path.cubicTo(mid, from.dy, mid, to.dy, to.dx, to.dy);
        from = to;
      }
      return path;
    }

    Paint pen(double wide, Color color) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = wide
      ..strokeCap = StrokeCap.round
      ..color = color;
    // Still to come: a broken line. Behind the player: a whole one in lime.
    for (final m in way(7).computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 12) {
        canvas.drawPath(
          m.extractPath(d, d + 5),
          pen(3, const Color(0xff7d8fb3)),
        );
      }
    }
    if (today == 1) return;
    final done = way(today);
    canvas
      ..drawPath(
        done,
        pen(8, lime.withAlpha(90))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawPath(done, pen(4, lime));
  }

  @override
  bool shouldRepaint(_RoutePainter old) => old.today != today;
}

/// The round sign of one stop: lime for today, gold for the great gift.
class _SignPainter extends CustomPainter {
  const _SignPainter({
    required this.great,
    required this.now,
    required this.taken,
  });
  final bool great, now, taken;

  @override
  void paint(Canvas canvas, Size size) {
    final at = size.center(Offset.zero), r = size.width / 2;
    final color = now
        ? lime
        : great
        ? _giftTone
        : const Color(0xff5b8fe0);
    const night = Color(0xff070d18);
    canvas
      ..drawCircle(
        at + Offset(0, now ? 0 : 3),
        r,
        Paint()
          ..color = now || great && !taken
              ? color.withAlpha(170)
              : const Color(0xb3000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, now ? 9 : 5),
      )
      // A metal rim, a dark groove and the face.
      ..drawCircle(
        at,
        r,
        Paint()
          ..shader = ui.Gradient.linear(
            at - Offset(r * .7, r),
            at + Offset(r * .7, r),
            [
              Color.lerp(color, white, taken ? .2 : .75)!,
              Color.lerp(color, night, taken ? .55 : .1)!,
              Color.lerp(color, night, taken ? .7 : .45)!,
            ],
            const [0, .5, 1],
          ),
      )
      ..drawCircle(at, r - 3, Paint()..color = night)
      ..drawCircle(
        at,
        r - 4.2,
        Paint()
          ..shader = ui.Gradient.linear(at - Offset(0, r), at + Offset(0, r), [
            Color.lerp(
              great ? _giftTone : const Color(0xff3f6fb8),
              night,
              taken ? .75 : .25,
            )!,
            Color.lerp(
              great ? _giftTone : const Color(0xff3f6fb8),
              night,
              .80,
            )!,
          ]),
      );
  }

  @override
  bool shouldRepaint(_SignPainter old) =>
      old.now != now || old.taken != taken || old.great != great;
}

/// A bottle, can or pouch from the store.
String _drinkName(Season s, String id) => s.items
    .firstWhere((i) => i['id'] == id)
    .str('name')
    .split(' ')
    .first
    .toUpperCase();

/// Says that a tap tells more.
class _InfoMark extends StatelessWidget {
  const _InfoMark([this.color = _muted]);
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Icon(Icons.info_outline_rounded, size: 13, color: color);
}

class _DrinkArt extends StatelessWidget {
  const _DrinkArt(this.season, this.id);
  final Season season;
  final String id;

  @override
  Widget build(BuildContext context) {
    final item = season.items.firstWhere((i) => i['id'] == id);
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ProductMesh(
          'Drink',
          _outfit(season, preview: item)['Drink']!,
          _gold,
        ),
      ),
    );
  }
}

/// A fan of [notes] banknotes.
class _CashPainter extends CustomPainter {
  const _CashPainter(this.notes);
  final int notes;

  @override
  void paint(Canvas canvas, Size size) {
    final u = min(size.width / 2.75, size.height / 1.75);
    canvas
      ..save()
      ..translate(size.width / 2, size.height * .54);
    for (var i = 0; i < notes; i++) {
      final turn = notes == 1 ? -.12 : -.42 + .56 * i / (notes - 1);
      canvas
        ..save()
        ..translate(u * .10 * (i - (notes - 1) / 2), -u * .05 * i)
        ..rotate(turn);
      final note = Rect.fromCenter(
        center: Offset.zero,
        width: u * 1.86,
        height: u * .92,
      );
      canvas
        ..drawRect(
          note.shift(Offset(u * .03, u * .07)),
          Paint()
            ..color = const Color(0x8c000000)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .05),
        )
        ..drawRect(
          note,
          Paint()
            ..shader = ui.Gradient.linear(
              note.topLeft,
              note.bottomRight,
              const [Color(0xffdcf7a8), Color(0xff86c63c), Color(0xff4f9427)],
              const [0, .55, 1],
            ),
        )
        ..drawRect(
          note.deflate(u * .08),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * .035
            ..color = const Color(0xff2f6418),
        );
      // Leaning blocks at both ends, as on the game's own plates.
      for (final side in [-1.0, 1.0]) {
        canvas.drawPath(
          Path()..addPolygon([
            Offset(side * u * .62 + u * .06, -u * .24),
            Offset(side * u * .62 + u * .18, -u * .24),
            Offset(side * u * .62 - u * .02, u * .24),
            Offset(side * u * .62 - u * .14, u * .24),
          ], true),
          Paint()..color = const Color(0x992f6418),
        );
      }
      final sign = TextPainter(
        text: TextSpan(text: '\$', style: _sport(u * .66, navy)),
        textDirection: TextDirection.ltr,
      )..layout();
      sign.paint(canvas, Offset(-sign.width / 2, -sign.height / 2));
      sign.dispose();
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CashPainter old) => old.notes != notes;
}

/// A leaning box with a tick once [done].
class _TickPainter extends CustomPainter {
  const _TickPainter(this.done);
  final bool done;

  @override
  void paint(Canvas canvas, Size size) {
    final box = const _Lean(slope: .3)._path(Offset.zero & size);
    canvas.drawPath(
      box,
      Paint()
        ..style = done ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = done ? lime : const Color(0xff7f9cc8),
    );
    if (!done) return;
    final w = size.width, h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(w * .30, h * .52)
        ..lineTo(w * .45, h * .74)
        ..lineTo(w * .72, h * .28),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = navy,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.done != done;
}
