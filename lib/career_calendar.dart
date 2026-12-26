part of 'main.dart';

const _gearCategory = {
  'racket': 'Racket',
  'shoes': 'Shoes',
  'kit': 'Kit',
  'accessory': 'Accessory',
};
String _prepLabel(String key) => _gearCategory.containsKey(key)
    ? 'Locker'
    : switch (key) {
        'chapter' => 'Road',
        'rank' || 'race' => 'Rankings',
        _ => 'Home',
      };

/// Names of the entry conditions, as the store reports them.
const _requirementLabels = {
  'chapter': 'Completed chapters',
  'rank': 'World ranking',
  'invite': 'Invitation',
  'race': 'Season race',
  'fee': 'Entry and travel cost',
  'racket': 'Racket tier',
  'kit': 'Kit tier',
  'shoes': 'Shoes tier',
  'accessory': 'Accessory tier',
};

/// The road's milestones as a rail of cards: those still to play on the
/// Calendar, the ones already won on Completed. Milestones unlock one after
/// another, so the cards carry no dates, only what each one takes.
class _Calendar extends StatefulWidget {
  const _Calendar({
    super.key,
    required this.menu,
    required this.season,
    this.done = false,
  });
  final _CareerMenuState menu;
  final Season season;

  /// Completed milestones instead of the ones ahead.
  final bool done;

  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  final scroll = ScrollController();

  /// Where the rail is scrolled to; drives the arrows.
  double before = 0, after = 0;

  /// One card plus its gap, and how many cards show at once.
  double step = 220;
  int perPage = 1;

  /// Milestones on the rail, in order, and the first one in view.
  List<int> shown = [];
  int first = 0;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  bool track(ScrollMetrics m) {
    if (m.axis != Axis.horizontal) return false;
    final b = m.extentBefore, a = m.extentAfter;
    final f = (m.pixels / step).round();
    final changed =
        (b > 1) != (before > 1) || (a > 1) != (after > 1) || f != first;
    before = b;
    after = a;
    first = f;
    // Metrics can change during layout; rebuild after the frame.
    if (changed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
    return false;
  }

  /// Turns the rail by a page of whole cards, so none is left cut off.
  void slide(int direction) {
    if (!scroll.hasClients) return;
    final p = scroll.position;
    final card = (p.pixels / step).round() + direction * perPage;
    scroll.animateTo(
      (card * step).clamp(0, p.maxScrollExtent),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  /// Turns the rail to the first card of act [act].
  void jump(int act) {
    final i = shown.indexWhere((id) => _actOf(id) == act);
    if (i < 0 || !scroll.hasClients) return;
    scroll.animateTo(
      (i * step).clamp(0, scroll.position.maxScrollExtent),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final s = widget.season;
    final last = min(_lastChapter, s.roadEvents.length);
    // Ahead: from the next milestone to the last. Done: latest first.
    final ids = widget.done
        ? [for (var id = min(s.chapter, last); id >= 1; id--) id]
        : [for (var id = s.chapter + 1; id <= last; id++) id];
    shown = [
      for (final id in ids)
        if (s.roadEvents[id - 1] != null) id,
    ];
    // Acts with a card in view light up in the header.
    final inView = {
      for (var i = first; i < min(first + perPage, shown.length); i++)
        if (i >= 0) _actOf(shown[i]),
    };
    final cards = <Widget>[
      for (final id in shown)
        _Milestone(key: ValueKey(id), menu: widget.menu, season: s, id: id),
      if (ids.isEmpty)
        widget.done
            ? _Notice(
                text: 'No milestone completed yet',
                hint: 'Win in the calendar to see it here',
                icon: Icons.emoji_events_outlined,
                action: 'Calendar',
                actionIcon: Icons.calendar_month,
                onTap: () => widget.menu.go(1),
              )
            : _Notice(
                text: 'You completed the career road',
                hint: 'Every milestone is behind you',
                icon: Icons.workspace_premium_rounded,
                action: 'Completed',
                actionIcon: Icons.military_tech_rounded,
                onTap: () => widget.menu.go(7),
              ),
    ];

    final header = SizedBox(
      height: 32,
      child: Row(
        children: [
          // Road progress: the count, then a rule that runs into the acts.
          _caption('MILESTONES COMPLETED', _ice),
          const SizedBox(width: 9),
          Container(
            padding: const EdgeInsets.fromLTRB(9, 2, 10, 3),
            decoration: ShapeDecoration(
              color: lime.withAlpha(22),
              shape: BeveledRectangleBorder(
                side: BorderSide(color: lime.withAlpha(150)),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(6),
                  bottomRight: Radius.circular(6),
                ),
              ),
            ),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${s.chapter}',
                    style: const TextStyle(fontSize: 15, color: lime),
                  ),
                  TextSpan(
                    text: '/$last',
                    style: const TextStyle(fontSize: 11, color: _muted),
                  ),
                ],
              ),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 1.5,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0x99d4ff3f),
                    Color(0x334ea8df),
                    Color(0x14ffffff),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // One tab per act: lit while its cards are on screen, tap to go.
          _actTrack(
            inView: inView,
            open: (a) => shown.any((id) => _actOf(id) == a),
            onTap: jump,
          ),
        ],
      ),
    );

    final rail = LayoutBuilder(
      builder: (context, c) {
        const gap = 10.0;
        // As many cards as fit at about 210 wide, filling the row.
        final count = ((c.maxWidth + gap) / (210 + gap)).floor().clamp(1, 99);
        final width = (c.maxWidth - gap * (count - 1)) / count;
        step = width + gap;
        perPage = count;
        // An empty rail shows its notice alone, centred, two thirds wide.
        if (ids.isEmpty) {
          return Center(
            child: FractionallySizedBox(widthFactor: 2 / 3, child: cards.last),
          );
        }
        Widget arrow(int direction) => Align(
          alignment: direction < 0
              ? Alignment.centerLeft
              : Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Material(
              color: const Color(0xee0d2136),
              shape: _cut.copyWith(side: const BorderSide(color: lime)),
              elevation: 6,
              shadowColor: Colors.black,
              child: InkWell(
                customBorder: _cut,
                onTap: () => slide(direction),
                child: SizedBox(
                  width: 32,
                  height: 52,
                  child: Icon(
                    direction < 0
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    color: lime,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
        );
        // A soft fade where more cards sit off screen.
        Widget fade(bool left) => Positioned(
          top: 0,
          bottom: 0,
          left: left ? 0 : null,
          right: left ? null : 0,
          width: 42,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: left ? Alignment.centerLeft : Alignment.centerRight,
                  end: left ? Alignment.centerRight : Alignment.centerLeft,
                  colors: const [Color(0xcc06121f), Color(0x0006121f)],
                ),
              ),
            ),
          ),
        );
        return NotificationListener<ScrollMetricsNotification>(
          onNotification: (n) => track(n.metrics),
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) => track(n.metrics),
            child: Stack(
              children: [
                ListView.separated(
                  controller: scroll,
                  scrollDirection: Axis.horizontal,
                  physics: const ClampingScrollPhysics(),
                  itemCount: cards.length,
                  separatorBuilder: (_, _) => const SizedBox(width: gap),
                  itemBuilder: (_, i) =>
                      SizedBox(width: width, child: cards[i]),
                ),
                if (before > 1) ...[fade(true), arrow(-1)],
                if (after > 1) ...[fade(false), arrow(1)],
              ],
            ),
          ),
        );
      },
    );

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: 8),
          Expanded(child: rail),
        ],
      ),
    );
  }
}

/// Header of the milestone card: the act plate, the act and the count,
/// as on the road map's card.
List<Widget> _milestoneHeader({
  required _Act act,
  required List<Color> metal,
  required int id,
  required String pill,
  required Color pillColor,
}) => [
  Padding(
    padding: const EdgeInsets.fromLTRB(11, 9, 11, 0),
    child: Row(
      children: [
        SizedBox(
          width: 27,
          height: 30,
          child: CustomPaint(
            painter: _HexPainter(
              fill: metal,
              edge: white.withAlpha(170),
              glow: metal[0],
              selected: false,
            ),
            child: Center(
              child: Text(
                act.numeral,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  color: Color(0xff0b1522),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${_tr('Act')} ${act.numeral}'.toUpperCase(),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                  color: metal[0].withAlpha(220),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _tr(act.title).toUpperCase(),
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.15,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    letterSpacing: .3,
                    color: white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: pill == 'Locked'
                  ? const EdgeInsets.symmetric(horizontal: 4, vertical: 2)
                  : const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: pillColor,
                borderRadius: BorderRadius.circular(4),
              ),
              // A locked milestone shows just a padlock.
              child: pill == 'Locked'
                  ? const Icon(Icons.lock_rounded, size: 8, color: navy)
                  : Text(
                      _tr(pill).toUpperCase(),
                      style: const TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .6,
                        color: navy,
                      ),
                    ),
            ),
            const SizedBox(height: 3),
            Text.rich(
              TextSpan(
                children: [
                  // A flag stands for "milestone", to keep the header short.
                  const WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: EdgeInsets.only(right: 3),
                      child: Icon(Icons.flag_rounded, size: 12, color: _muted),
                    ),
                  ),
                  TextSpan(
                    text: id.toString().padLeft(2, '0'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      color: white,
                    ),
                  ),
                  const TextSpan(
                    text: '/$_lastChapter',
                    style: TextStyle(fontSize: 9, color: _muted),
                  ),
                ],
              ),
              maxLines: 1,
              style: const TextStyle(fontWeight: FontWeight.w900, height: 1.1),
            ),
          ],
        ),
      ],
    ),
  ),
  // Metal rule fading out under the header.
  Container(
    height: 1.5,
    margin: const EdgeInsets.fromLTRB(11, 7, 11, 0),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          metal[0].withAlpha(200),
          metal[1].withAlpha(90),
          metal[1].withAlpha(0),
        ],
        stops: const [0, .45, 1],
      ),
    ),
  ),
];

/// First milestone of the Super Grand Slam row, the road's last stretch.
const _grandSlam = 16;

/// Each stage of the road has its own four-word motto, shown on its cards.
String _slogan(int id) => id >= _grandSlam
    ? 'Write your legend'
    : const [
        'Test yourself',
        'Prove your mettle',
        'Wear the flag',
        'Rise beyond borders',
        'Take on the world',
      ][_actOf(id)];

/// Act of milestone [id], 0 to 4.
int _actOf(int id) =>
    max(0, _acts.indexWhere((a) => id >= a.first && id <= a.last));

/// The five acts as one connected track of hex badges, like the road map:
/// acts in view are lit in their metal, the others wait in outline; a tap
/// turns the rail to that act.
Widget _actTrack({
  required Set<int> inView,
  required bool Function(int) open,
  required void Function(int) onTap,
}) {
  Widget link(int a) {
    final lit = inView.contains(a) && inView.contains(a + 1);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 12,
      height: 2,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(1),
        gradient: LinearGradient(
          colors: [
            _metals[a][1].withAlpha(lit ? 255 : 70),
            _metals[a + 1][1].withAlpha(lit ? 255 : 70),
          ],
        ),
      ),
    );
  }

  Widget badge(int a) {
    final m = _metals[a], on = inView.contains(a), can = open(a);
    final size = on ? 26.0 : 22.0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: can ? () => onTap(a) : null,
      child: SizedBox(
        width: 28,
        height: 30,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: size,
            height: size * 1.1,
            child: CustomPaint(
              painter: _HexPainter(
                fill: on
                    ? m
                    : const [
                        Color(0xff1f3550),
                        Color(0xff142639),
                        Color(0xff0c1a29),
                      ],
                edge: on
                    ? white.withAlpha(180)
                    : m[1].withAlpha(can ? 170 : 60),
                glow: on ? m[0] : null,
                selected: false,
              ),
              child: Center(
                child: Text(
                  _acts[a].numeral,
                  style: TextStyle(
                    fontSize: on ? 10 : 8.5,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    color: on
                        ? const Color(0xff0b1522)
                        : can
                        ? m[0]
                        : _muted.withAlpha(90),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var a = 0; a < _acts.length; a++) ...[
        if (a > 0) link(a - 1),
        badge(a),
      ],
    ],
  );
}

/// Card frame shared by the calendar's cards: cut corners and a tinted edge.
/// A milestone card dresses up with its act: [level] 0 is a plain bronze
/// card, each act after it adds engraving, filigree, a sheen and sparkle.
Widget _fixtureFrame({
  required Color edge,
  required Widget body,
  Widget? footer,
  Widget? note,
  bool focus = false,
  int level = 0,
  List<Color>? metal,
}) {
  final top = metal == null
      ? (focus ? const Color(0xf71a4560) : const Color(0xf2142c47))
      : Color.lerp(
          focus ? const Color(0xf71a4560) : const Color(0xf2142c47),
          metal[2],
          .08 + .06 * level,
        )!;
  // The card floats: a soft shadow under it, no extra thickness.
  return CustomPaint(
    painter: _CardLift(focus),
    child: _cardFace(top, edge, body, footer, note, focus, level, metal),
  );
}

Widget _cardFace(
  Color top,
  Color edge,
  Widget body,
  Widget? footer,
  Widget? note,
  bool focus,
  int level,
  List<Color>? metal,
) {
  return Container(
    clipBehavior: Clip.antiAlias,
    decoration: ShapeDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, const Color(0xf2091729)],
      ),
      shape: _cut.copyWith(
        side: BorderSide(color: edge, width: 1 + .25 * level),
      ),
      shadows: metal != null && level >= 3
          ? [
              BoxShadow(
                color: metal[1].withAlpha(40 + 20 * (level - 3)),
                blurRadius: 14,
              ),
            ]
          : null,
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (metal != null && level > 0)
          IgnorePointer(child: CustomPaint(painter: _Finish(level, metal))),
        // Light from above: a soft gloss and a bright upper bevel.
        const IgnorePointer(child: CustomPaint(painter: _CardGloss())),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Everything above the buttons; shrinks only when it cannot fit.
            Expanded(
              child: LayoutBuilder(
                builder: (_, c) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: SizedBox(width: c.maxWidth, child: body),
                ),
              ),
            ),
            if (footer != null)
              Padding(
                padding: EdgeInsets.fromLTRB(8, 6, 8, note == null ? 8 : 7),
                child: footer,
              )
            else if (note == null)
              const SizedBox(height: 8),
            ?note,
          ],
        ),
      ],
    ),
  );
}

/// The shadow a floating card casts on the page, drawn outside its shape.
class _CardLift extends CustomPainter {
  const _CardLift(this.focus);
  final bool focus;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = _cut.getOuterPath(Offset.zero & size);
    // A wide soft shadow below, then a tight one that grounds the edge.
    canvas.drawPath(
      shape.shift(const Offset(0, 8)),
      Paint()
        ..color = Colors.black.withAlpha(focus ? 150 : 120)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawPath(
      shape.shift(const Offset(0, 2)),
      Paint()
        ..color = Colors.black.withAlpha(110)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
  }

  @override
  bool shouldRepaint(_CardLift old) => old.focus != focus;
}

/// Light on a raised card face, as on the hub panels: a gloss over the
/// top, a shade toward the bottom and a bright bevel along the upper edge.
class _CardGloss extends CustomPainter {
  const _CardGloss();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withAlpha(30),
            Colors.white.withAlpha(0),
            Colors.black.withAlpha(0),
            Colors.black.withAlpha(46),
          ],
          stops: const [0, .38, .7, 1],
        ).createShader(r),
    );
    canvas.drawPath(
      _cut.getOuterPath(r.deflate(1.2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xaa9fdcff), Color(0x334ea8df), Color(0x00000000)],
          stops: [0, .4, .8],
        ).createShader(r),
    );
  }

  @override
  bool shouldRepaint(_CardGloss old) => false;
}

/// The finish of a milestone card, richer with every act.
class _Finish extends CustomPainter {
  const _Finish(this.level, this.metal);
  final int level;
  final List<Color> metal;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, r = Offset.zero & size;
    // Act II on: fine engraved diagonals, like guilloché.
    final hair = Paint()
      ..color = metal[0].withAlpha(6 + 3 * level)
      ..strokeWidth = .6;
    for (double x = -h; x < w; x += 13 - level.toDouble()) {
      canvas.drawLine(Offset(x, h), Offset(x + h, 0), hair);
    }
    if (level >= 3) {
      // A sheen over the top and one glare stripe.
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h * .34),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x16ffffff), Color(0x00ffffff)],
          ).createShader(Rect.fromLTWH(0, 0, w, h * .34)),
      );
      canvas.drawPath(
        Path()
          ..moveTo(w * .62, 0)
          ..lineTo(w * .62 + 22, 0)
          ..lineTo(w * .62 + 22 - h * .5, h)
          ..lineTo(w * .62 - h * .5, h)
          ..close(),
        Paint()..color = const Color(0x08ffffff),
      );
      // An inner frame.
      canvas.drawPath(
        _cut.getOuterPath(r.deflate(5)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8
          ..color = metal[1].withAlpha(70),
      );
    }
    if (level >= 4) {
      // A gem glow behind the cup and scattered sparkles.
      canvas.drawCircle(
        Offset(w / 2, h * .27),
        w * .5,
        Paint()
          ..shader =
              RadialGradient(
                colors: [metal[1].withAlpha(60), metal[1].withAlpha(0)],
              ).createShader(
                Rect.fromCircle(center: Offset(w / 2, h * .27), radius: w * .5),
              ),
      );
      final spark = Paint()..color = metal[0].withAlpha(170);
      for (final (fx, fy, k) in const [
        (.12, .18, 4.0),
        (.88, .34, 3.0),
        (.2, .6, 2.5),
        (.84, .72, 4.0),
        (.5, .06, 2.5),
        (.32, .9, 3.0),
      ]) {
        final c = Offset(w * fx, h * fy);
        canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy - k)
            ..quadraticBezierTo(c.dx, c.dy, c.dx + k, c.dy)
            ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + k)
            ..quadraticBezierTo(c.dx, c.dy, c.dx - k, c.dy)
            ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - k),
          spark,
        );
      }
    }
    if (level >= 2) {
      // Metal filigree in the two square corners.
      // The Super Grand Slam trims its filigree in gold.
      final trim = level >= 5
          ? const [Color(0xfffff1b8), Color(0xffe3ad2b)]
          : [metal[0], metal[1]];
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(colors: trim).createShader(r);
      void bracket(Offset o, double dx, double dy, double k) {
        canvas.drawPath(
          Path()
            ..moveTo(o.dx + dx * k, o.dy)
            ..lineTo(o.dx, o.dy)
            ..lineTo(o.dx, o.dy + dy * k),
          line,
        );
        canvas.drawCircle(
          o + Offset(dx * (k + 4), 0),
          1.3,
          Paint()..color = trim[0],
        );
        canvas.drawCircle(
          o + Offset(0, dy * (k + 4)),
          1.3,
          Paint()..color = trim[0],
        );
      }

      final k = 12.0 + 3 * min(level, 4);
      bracket(Offset(w - 7, 7), -1, 1, k);
      bracket(Offset(7, h - 7), 1, -1, k);
      if (level >= 3) {
        line.strokeWidth = .9;
        bracket(Offset(w - 11, 11), -1, 1, k * .55);
        bracket(Offset(11, h - 11), 1, -1, k * .55);
      }
      if (level >= 5) {
        // A gold rule along the top edge with a jewel at its centre.
        canvas.drawLine(
          Offset(w * .3, 2.5),
          Offset(w * .7, 2.5),
          Paint()
            ..strokeWidth = 1.2
            ..shader = const LinearGradient(
              colors: [Color(0x00e3ad2b), Color(0xfffff1b8), Color(0x00e3ad2b)],
            ).createShader(Rect.fromLTWH(w * .3, 0, w * .4, 5)),
        );
        canvas.drawPath(
          Path()
            ..moveTo(w / 2, 0)
            ..lineTo(w / 2 + 4, 3)
            ..lineTo(w / 2, 6.5)
            ..lineTo(w / 2 - 4, 3)
            ..close(),
          Paint()..color = const Color(0xffffe69a),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Finish old) => old.level != level;
}

/// A cup on a lit stand.
Widget _showcase(Trophy t, double height, {bool dim = false}) => SizedBox(
  height: height,
  child: Stack(
    children: [
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, .35),
              radius: .7,
              colors: [
                t.metal[1].withAlpha(dim ? 30 : 80),
                t.metal[2].withAlpha(0),
              ],
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 1,
        child: Center(
          child: Container(
            width: height * 1.4,
            height: 12,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              gradient: RadialGradient(
                colors: [
                  t.metal[0].withAlpha(dim ? 25 : 60),
                  t.metal[1].withAlpha(0),
                ],
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: 3,
        bottom: 5,
        child: TrophyView(t, dim: dim),
      ),
    ],
  ),
);

/// The next milestone's one button, shared by the Calendar and the Road
/// card: play or continue the entered event, register, go back to the
/// event under way, or fix what is missing.
Widget _milestoneButton(_CareerMenuState menu, Season s, int id) {
  final e = s.roadEvents[id - 1]!;
  final active = s.event?['id'] == e['id'];
  final busy = s.event != null && !active;
  final missing = s
      .requirements(e)
      .where((c) => c.key != 'chapter' && c.failure != null)
      .toList();
  final fix = missing.firstOrNull;
  return active
      ? _hubButton(
          menu.saved == null ? 'Play match' : 'Continue match',
          () => menu.play(s),
          primary: true,
          kicker: _matchKicker(s),
        )
      : busy
      ? _hubButton('Back to competition', () => menu.prepareFor('home'))
      : missing.isEmpty
      ? _hubButton(
          'Register now',
          () => menu._enter(s, e),
          primary: true,
          kicker: 'Open now',
        )
      // Missing gear or money: the button goes where to fix it.
      : fix != null
      ? _hubButton(_prepLabel(fix.key), () => menu.prepareFor(fix.key))
      : _hubButton('Not eligible', null);
}

/// One milestone of the road: its event, cup, costs and what unlocks it.
class _Milestone extends StatelessWidget {
  const _Milestone({
    super.key,
    required this.menu,
    required this.season,
    required this.id,
  });
  final _CareerMenuState menu;
  final Season season;
  final int id;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final s = season, e = s.roadEvents[id - 1]!;
    final row = s.chapters[id - 1];
    final won = id <= s.chapter, next = id == s.chapter + 1;
    final locked = !won && !next;
    final active = next && s.event?['id'] == e['id'];
    final busy = next && s.event != null && !active;
    const amber = Color(0xffffbf68);

    // Entry conditions. Milestones open in order, so a later one first
    // asks for the one before it; then gear and money, as the store checks.
    final store = s.requirements(e).where((c) => c.key != 'chapter');
    final checks = [
      if (!won && id > 1)
        (
          key: 'chapter',
          value: '${id - 1}',
          failure: s.chapter < id - 1 ? 'Win milestone ${id - 1}' : null,
        ),
      if (!won) ...store,
    ];
    final missing = checks.where((c) => c.failure != null).toList();
    final allowed = next && s.event == null && missing.isEmpty;

    final act = max(0, _acts.indexWhere((a) => id >= a.first && id <= a.last));
    final metal = _metals[act];
    final trophy = Trophy.of(e.str('id'), e.str('tier'));
    final target = _goals[row['target']] ?? 'Win the title';
    final aim = won
        ? 'You won this title'
        : id >= _lastChapter
        ? '$target to finish the road'
        : '$target to unlock milestone ${id + 1}';
    final aimColor = won ? _gold : (locked ? _muted : lime);
    final tint = active || allowed
        ? lime
        : won
        ? _gold
        : next
        ? metal[0]
        : _muted;

    // One figure: icon, small label, big value.
    Widget figure(IconData icon, String label, String value, Color color) =>
        Expanded(
          child: Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _T(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      style: const TextStyle(fontSize: 9.5, color: _muted),
                    ),
                    Text(
                      value,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        color: color == _gold ? _gold : white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    String money(int v) => v == 0 ? _tr('Free') : '\$$v';
    // What it costs on a cool panel, what it pays on a gold band.
    Widget band(List<Widget> figures, Color color) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 9),
      padding: const EdgeInsets.fromLTRB(9, 5, 6, 5),
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          colors: [color.withAlpha(40), color.withAlpha(8)],
        ),
        shape: BeveledRectangleBorder(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(7),
            bottomRight: Radius.circular(7),
          ),
          side: BorderSide(color: color.withAlpha(80)),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            figures[0],
            VerticalDivider(width: 14, color: color.withAlpha(60)),
            figures[1],
          ],
        ),
      ),
    );
    final costs = Column(
      children: [
        band([
          figure(
            Icons.confirmation_number_rounded,
            'Entry fee',
            money(e.numAt('entry')),
            _aqua,
          ),
          figure(
            Icons.flight_takeoff_rounded,
            'Travel cost',
            money(e.numAt('travel')),
            _aqua,
          ),
        ], const Color(0xff4ea8df)),
        const SizedBox(height: 5),
        band([
          figure(Icons.emoji_events_rounded, 'Prize', '\$${e['prize']}', _gold),
          figure(
            Icons.workspace_premium_rounded,
            'Milestone bonus',
            '+\$${row['bonus']}',
            _gold,
          ),
        ], _gold),
      ],
    );
    // Gear the event asks for, one tile per slot: what tier it needs and
    // whether the player has it. The milestone order and the money are
    // shown elsewhere on the card, so they are not repeated here.
    final gear = checks
        .where((c) => const ['racket', 'shoes', 'kit'].contains(c.key))
        .toList();
    Widget gearTile(({String key, String value, String? failure}) c) {
      final ok = c.failure == null;
      final need = int.tryParse(c.value.split('/').last.trim()) ?? 1;
      final slot = _gearCategory[c.key]!;
      // Each slot keeps its own colour; the corner says owned or not.
      final color = _slotColors[slot]!;
      return Expanded(
        child: Material(
          color: color.withAlpha(ok ? 14 : 26),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(color: color.withAlpha(ok ? 60 : 130)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _showGearNeed(context, menu, s, slot, need, e),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 5, 4),
              // Shrinks to fit, so three tiles share a narrow card.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _GearIcon(slot, size: 15, color: color),
                    const SizedBox(width: 5),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _T(
                          slot,
                          maxLines: 1,
                          style: const TextStyle(fontSize: 8.5, color: _muted),
                        ),
                        Text(
                          '${_tr('Tier')} $need+',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.15,
                            fontWeight: FontWeight.w900,
                            color: ok ? white : color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 5),
                    Icon(
                      ok ? Icons.check_circle_rounded : Icons.lock_rounded,
                      size: 11,
                      color: ok ? lime : color,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final showChecks = !won && !active && !allowed && gear.isNotEmpty;
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._milestoneHeader(
          act: _acts[act],
          metal: metal,
          id: id,
          pill: active
              ? 'IN COMPETITION'
              : won
              ? 'Won'
              : next
              ? 'Required'
              : 'Locked',
          pillColor: active
              ? lime
              : won
              ? _gold
              : next
              ? metal[0]
              : const Color(0xff5d7088),
        ),
        const SizedBox(height: 8),
        // The cup in a square case on the left; level and name on the right.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: ShapeDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      metal[1].withAlpha(locked ? 26 : 60),
                      const Color(0x660a1626),
                    ],
                  ),
                  shape: BeveledRectangleBorder(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(9),
                      bottomRight: Radius.circular(9),
                    ),
                    side: BorderSide(
                      color: metal[0].withAlpha(locked ? 60 : 130),
                    ),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(4, 5, 4, 2),
                child: _showcase(trophy, 51, dim: locked),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        // A light motto line: a short metal dash and
                        // small spaced text, no box.
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 10,
                              height: 1.5,
                              color: metal[0].withAlpha(locked ? 110 : 220),
                            ),
                            const SizedBox(width: 5),
                            _T(
                              _slogan(id).toUpperCase(),
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w800,
                                fontStyle: FontStyle.italic,
                                letterSpacing: 1.1,
                                color: metal[0].withAlpha(locked ? 150 : 255),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _T(
                      e.str('name'),
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.12,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        color: locked ? _ice : white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 7),
        costs,
        if (showChecks) ...[
          const SizedBox(height: 7),
          // Its own group: a titled panel of gear tiles.
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 9),
            padding: const EdgeInsets.fromLTRB(7, 5, 7, 7),
            decoration: BoxDecoration(
              color: const Color(0x330a1626),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: (gear.any((c) => c.failure != null) ? amber : _muted)
                    .withAlpha(60),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.shield_rounded,
                      size: 11,
                      color: next ? amber : _muted,
                    ),
                    const SizedBox(width: 4),
                    _T(
                      'GEAR REQUIRED',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.3,
                        color: next ? amber : _muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(spacing: 5, children: [for (final c in gear) gearTile(c)]),
              ],
            ),
          ),
        ],
        if (busy) ...[
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: _T(
              'Finish your current event before entering another.',
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(fontSize: 11, color: _muted),
            ),
          ),
        ],
        const SizedBox(height: 6),
      ],
    );

    // Only the next milestone has a button; the rest say what they need.
    final Widget? footer = next ? _milestoneButton(menu, s, id) : null;
    return _fixtureFrame(
      edge: next
          ? tint.withAlpha(200)
          : id >= _grandSlam
          ? _gold.withAlpha(170)
          : metal[1].withAlpha(70 + 30 * act),
      focus: next,
      level: id >= _grandSlam ? 5 : act,
      metal: metal,
      body: body,
      footer: footer,
      note: _hint(won, aim, aimColor),
    );
  }

  /// The card's footer: a hint that tells the player what this milestone
  /// leads to, set apart from the facts above it.
  Widget _hint(bool won, String aim, Color color) {
    final text = color == _muted ? _ice : color;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 3, 10, 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withAlpha(34), color.withAlpha(10)],
        ),
        border: Border(top: BorderSide(color: color.withAlpha(70))),
      ),
      child: Row(
        children: [
          Icon(
            won ? Icons.emoji_events_rounded : Icons.sports_score_rounded,
            size: 11,
            color: text,
          ),
          const SizedBox(width: 5),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: _T(
                aim,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 9,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  fontStyle: FontStyle.italic,
                  color: text,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A message card for an empty rail: an empty slot with a dashed outline,
/// a faint emblem, one line of guidance and a small link onward.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.text,
    required this.hint,
    required this.icon,
    required this.action,
    required this.actionIcon,
    required this.onTap,
  });
  final String text, hint, action;
  final IconData icon, actionIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _DashedSlot(),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [_aqua.withAlpha(36), _aqua.withAlpha(0)],
              ),
              border: Border.all(color: _aqua.withAlpha(70)),
            ),
            child: Icon(icon, size: 30, color: _aqua.withAlpha(170)),
          ),
          const SizedBox(height: 14),
          _T(
            text,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              color: white,
            ),
          ),
          const SizedBox(height: 5),
          _T(
            hint,
            textAlign: TextAlign.center,
            maxLines: 3,
            style: const TextStyle(fontSize: 10.5, height: 1.35, color: _muted),
          ),
          const SizedBox(height: 16),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(20),
              child: Ink(
                padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
                decoration: BoxDecoration(
                  color: lime.withAlpha(20),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: lime.withAlpha(140)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(actionIcon, size: 13, color: lime),
                    const SizedBox(width: 6),
                    _T(
                      action,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: lime,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 15,
                      color: lime,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The outline of an empty card slot: a faint fill and a dashed edge.
class _DashedSlot extends CustomPainter {
  const _DashedSlot();

  @override
  void paint(Canvas canvas, Size size) {
    final shape = _cut.getOuterPath((Offset.zero & size).deflate(.75));
    canvas.drawPath(
      shape,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xd9122a45), Color(0xe6091729)],
        ).createShader(Offset.zero & size),
    );
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x664ea8df);
    for (final metric in shape.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, d + 5), dash);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedSlot old) => false;
}

/// One colour per gear slot, used where a card lists the gear it needs.
const _slotColors = {
  'Racket': Color(0xff4fc3ff),
  'Shoes': Color(0xffff9f43),
  'Kit': Color(0xffc08bff),
};

/// What exactly to buy for a gear requirement: the items of [slot] at
/// [tier] or above, owned ones first, then the cheapest. Each row buys or
/// equips on the spot; the footer opens the store at that slot.
Future<void> _showGearNeed(
  BuildContext context,
  _CareerMenuState menu,
  Season s,
  String slot,
  int tier,
  RowData event,
) {
  final accent = _slotColors[slot]!;
  int owned(RowData i) => i.numAt('owned') > 0 ? 0 : 1;
  final items =
      s.items
          .where((i) => i['category'] == slot && i.numAt('tier') >= tier)
          .toList()
        ..sort(
          (a, b) => owned(a) != owned(b)
              ? owned(a) - owned(b)
              : a.numAt('tier') != b.numAt('tier')
              ? a.numAt('tier') - b.numAt('tier')
              : a.numAt('price') - b.numAt('price'),
        );
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: _tr('Close'),
    barrierColor: const Color(0xd9020811),
    transitionDuration: const Duration(milliseconds: 240),
    transitionBuilder: (_, a, _, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(
        scale: Tween(
          begin: .9,
          end: 1.0,
        ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
        child: child,
      ),
    ),
    pageBuilder: (ctx, _, _) {
      void close() => Navigator.pop(ctx);
      Widget row(RowData item) {
        final has = item.numAt('owned') > 0;
        final wearing = item['equipped'] != null;
        final price = item.numAt('price');
        final locked = s.event != null || (!has && s.money < price);
        return Container(
          height: 50,
          padding: const EdgeInsets.fromLTRB(4, 3, 6, 3),
          decoration: BoxDecoration(
            color: accent.withAlpha(has ? 26 : 12),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: accent.withAlpha(has ? 120 : 50)),
          ),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 44,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _ProductMesh(
                      slot,
                      _outfit(s, preview: item)[slot]!,
                      accent,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.str('name'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    _T(
                      '${_tr('Tier')} ${item['tier']}   ·   ${_itemStats(item)}',
                      maxLines: 1,
                      style: TextStyle(fontSize: 10, color: accent),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 34,
                child: wearing
                    ? _hubButton('Equipped', null)
                    : _hubButton(
                        has ? 'Equip' : "Buy  \$$price",
                        locked
                            ? null
                            : () {
                                close();
                                menu.change(() => s.purchase(item));
                              },
                        primary: true,
                      ),
              ),
            ],
          ),
        );
      }

      return SafeArea(
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 520,
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                decoration: ShapeDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xff143456), Color(0xff081527)],
                  ),
                  shape: BeveledRectangleBorder(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                    side: BorderSide(color: accent.withAlpha(200), width: 1.5),
                  ),
                  shadows: [
                    BoxShadow(color: accent.withAlpha(60), blurRadius: 28),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: ShapeDecoration(
                            color: accent.withAlpha(40),
                            shape: BeveledRectangleBorder(
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(8),
                                bottomRight: Radius.circular(8),
                              ),
                              side: BorderSide(color: accent),
                            ),
                          ),
                          child: Center(
                            child: _GearIcon(slot, size: 22, color: accent),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _T(
                                'GEAR REQUIRED',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.4,
                                  color: accent,
                                ),
                              ),
                              Text(
                                '${_tr(slot)} · ${_tr('Tier')} $tier+',
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              Text(
                                '${_tr('Needed for')} ${_tr(event.str('name'))}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: _tr('Close'),
                          onPressed: close,
                          icon: const Icon(Icons.close_rounded, color: _ice),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // The cheapest few that qualify; the store has the rest.
                    for (final (i, item) in items.take(4).indexed) ...[
                      if (i > 0) const SizedBox(height: 5),
                      row(item),
                    ],
                    if (s.event != null) ...[
                      const SizedBox(height: 6),
                      _T(
                        'Equipment locked during competition',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11, color: _muted),
                      ),
                    ],
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 38,
                      child: _hubButton('Open store', () {
                        close();
                        menu.prepareFor(slot.toLowerCase());
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
