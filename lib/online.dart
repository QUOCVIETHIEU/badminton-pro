part of 'main.dart';

/// The rooms of online singles, one for each stretch of the world ranking.
/// A player may only enter the one their own rank belongs to. Each has its
/// one stake: both players put it in, and the winner takes the two.
enum _OnlineLevel {
  novice('Novice', 101, null, 20, Color(0xff7f93ad)),
  intermediate('Intermediate', 41, 100, 100, Color(0xff17a673)),
  skilled('Skilled', 21, 40, 300, Color(0xff2f7fe8)),
  pro('Pro', 11, 20, 1000, Color(0xff8b46f0)),
  expert('Expert', 1, 10, 3000, Color(0xffe39a12));

  const _OnlineLevel(this.label, this.from, this.to, this.stake, this.color);
  final String label;

  /// The best and the last world rank let in; the lowest room has no end.
  final int from;
  final int? to;
  final int stake;
  final Color color;

  static _OnlineLevel of(int rank) => values.lastWhere(
    (l) => rank >= l.from && rank <= (l.to ?? rank),
    orElse: () => expert,
  );

  /// The ranks let in, as on the plates: 11 – 20.
  String get ranks => to == null ? '> ${from - 1}' : '$from – $to';

  /// How far [rank] has come through this room, 0 to 1. The lowest is
  /// measured by its orders of magnitude, as its ranks have no end.
  double along(int rank) => switch (to) {
    null => (1 - log(rank / (from - 1)) / ln10).clamp(0.0, 1.0),
    final last => (last - rank) / (last - from + 1),
  };

  String name(BuildContext context) => _caps(context, label);
}

const _onlineTone = Color(0xff8b46f0);

/// Looks for an opponent online. There is no online play yet, so for now
/// this page only shows the rooms and nothing is staked.
Future<void> _online(BuildContext context, Season s) => _showCase<void>(
  context,
  (ctx) => _fitCase(ctx, _OnlineCaseState.height, _OnlineCase(s)),
);

class _OnlineCase extends StatefulWidget {
  const _OnlineCase(this.season);
  final Season season;

  @override
  State<_OnlineCase> createState() => _OnlineCaseState();
}

class _OnlineCaseState extends State<_OnlineCase>
    with SingleTickerProviderStateMixin {
  static const height = 372.0;

  /// How large a room beside the one looked at is drawn.
  static const _side = .8;
  static const _last = 4;

  late final int rank = widget.season.p.numAt('world_rank').toInt();
  late final _OnlineLevel own = _OnlineLevel.of(rank);

  /// The room looked at; only [own] can be entered.
  late _OnlineLevel level = own;

  /// Where the row of rooms stands: runs to the index of [level].
  late final at = AnimationController.unbounded(
    vsync: this,
    value: own.index.toDouble(),
  );

  /// Whether the player has asked for an opponent.
  bool asked = false;

  @override
  void dispose() {
    at.dispose();
    super.dispose();
  }

  void _show(_OnlineLevel next) {
    if (next != level) HapticFeedback.selectionClick();
    setState(() {
      level = next;
      asked = false;
    });
    at.animateTo(
      next.index.toDouble(),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _release(DragEndDetails drag) {
    final speed = drag.primaryVelocity ?? 0;
    final to = speed.abs() > 250
        ? (speed < 0 ? at.value.floor() + 1 : at.value.ceil() - 1)
        : at.value.round();
    _show(_OnlineLevel.values[to.clamp(0, _last)]);
  }

  @override
  Widget build(BuildContext context) {
    final tone = _Tone.of(_onlineTone);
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
                  widget.season.woman
                      ? "Online  ·  Women's singles"
                      : "Online  ·  Men's singles",
                  icon: Icons.public_rounded,
                ),
                const Spacer(),
                _T('Your rank', style: _sport(11, _muted)),
                const SizedBox(width: 8),
                Text('#$rank', style: _sport(18)),
                const SizedBox(width: 12),
                _Blade(tone.light),
                const SizedBox(width: 12),
                _T('Money on hand', style: _sport(11, _muted)),
                const SizedBox(width: 8),
                Text(usd(widget.season.money), style: _sport(18, lime)),
                // Beside the close button.
                const SizedBox(width: 98),
              ],
            ),
            const SizedBox(height: 15),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: LayoutBuilder(
                  builder: (_, box) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: (drag) {
                      final step = box.maxWidth / (1 + 2 * _side) * _side;
                      at.value = (at.value - drag.primaryDelta! / step).clamp(
                        -.25,
                        _last + .25,
                      );
                    },
                    onHorizontalDragEnd: _release,
                    child: AnimatedBuilder(
                      animation: at,
                      builder: (_, _) => _stage(box.biggest),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: SizedBox(
                height: 48,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: asked ? _answer(tone) : _road()),
                    const SizedBox(width: 14),
                    SizedBox(
                      width: 250,
                      child: level == own
                          ? _ConfirmButton(
                              label: 'Find opponent',
                              icon: Icons.person_search_rounded,
                              arrow: false,
                              color: lime,
                              text: navy,
                              onTap: () => setState(() => asked = true),
                            )
                          : _QuietButton(
                              'Back to your room',
                              () => _show(own),
                              icon: own.index < level.index
                                  ? Icons.undo_rounded
                                  : Icons.redo_rounded,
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
  }

  /// Three rooms at a time, the one looked at the largest. They climb like
  /// steps from left to right, and a gate joins each to the next.
  Widget _stage(Size box) {
    final wide = box.width / (1 + 2 * _side);
    final focus = at.value.clamp(0.0, _last.toDouble());
    final first = (focus - 1).clamp(0.0, _last - 2.0);
    final sizes = [
      for (var i = 0; i <= _last; i++)
        1 - (1 - _side) * min(1.0, (i - focus).abs()),
    ];
    // The left edge of each room, then moved so that [first] stands left.
    final edges = [0.0];
    for (final s in sizes) {
      edges.add(edges.last + wide * s);
    }
    final whole = first.floor();
    final shift =
        edges[whole] + (edges[whole + 1] - edges[whole]) * (first - whole);
    double shown(int i) =>
        (1 - max(first - i, i - first - 2)).clamp(0.0, 1.0).toDouble();
    final order = [for (var i = 0; i <= _last; i++) i]
      ..sort((a, b) => sizes[a].compareTo(sizes[b]));
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final i in order)
          if (shown(i) > 0)
            Positioned(
              key: ValueKey(i),
              left: edges[i] - shift,
              top:
                  box.height *
                  (1 - sizes[i]) *
                  (1 - ((i - first) / 2).clamp(0.0, 1.0)),
              width: wide * sizes[i],
              height: box.height * sizes[i],
              child: Opacity(
                opacity: shown(i),
                child: FittedBox(
                  child: SizedBox(
                    width: wide,
                    height: box.height,
                    child: RepaintBoundary(
                      child: _LevelPlate(
                        _OnlineLevel.values[i],
                        rank: rank,
                        lit: i == level.index,
                        onTap: () => _show(_OnlineLevel.values[i]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        for (var i = 0; i < _last; i++)
          if (min(shown(i), shown(i + 1)) > 0)
            Positioned(
              key: ValueKey('gate$i'),
              left: edges[i + 1] - shift + wide * .055 - _Gate.size.width / 2,
              // Between the emblems, clear of the names below them.
              top: box.height * .44 - _Gate.size.height / 2,
              child: IgnorePointer(
                child: Opacity(
                  opacity: min(shown(i), shown(i + 1)),
                  child: _Gate(
                    _OnlineLevel.values[i + 1],
                    passed: own.index > i,
                    next: own.index == i,
                  ),
                ),
              ),
            ),
      ],
    );
  }

  /// The whole way from the lowest room to the highest, and how far along it
  /// the player is. Touching a step shows its room.
  Widget _road() => CustomPaint(
    painter: _RoadPainter(own.index + own.along(rank)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final l in _OnlineLevel.values)
          Expanded(
            child: Semantics(
              button: true,
              selected: l == level,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _show(l),
                child: Column(
                  children: [
                    SizedBox(
                      width: 60,
                      height: 31,
                      child: Opacity(
                        opacity: l.index > own.index && l != level ? .6 : 1,
                        child: CustomPaint(painter: _EmblemPainter(l)),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l.name(context),
                      maxLines: 1,
                      style: _sport(9.5, l == level ? white : _muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );

  /// Why no opponent is looked for yet.
  Widget _answer(_Tone tone) {
    final short = own.stake - widget.season.money;
    return Align(
      alignment: Alignment.centerLeft,
      child: short > 0
          ? _T(
              '${_tr('Still missing')} ${usd(short)}',
              style: _sport(16, const Color(0xffff8a8a)),
            )
          : _T(
              'Online play is coming soon. No money was taken.',
              maxLines: 2,
              style: _sport(14, tone.light),
            ),
    );
  }
}

/// The way from the lowest room to the highest: lime as far as the player
/// has come, with a mark where they stand.
class _RoadPainter extends CustomPainter {
  const _RoadPainter(this.place);

  /// 0 at the first step, 4 at the last.
  final double place;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 5, y = size.height * .36;
    final from = cell / 2, here = from + cell * place;
    // Broken at the emblems, which stand in the gaps.
    for (var i = 0; i < 4; i++) {
      final a = from + cell * i + 27, b = from + cell * (i + 1) - 27;
      canvas.drawLine(
        Offset(a, y),
        Offset(b, y),
        Paint()
          ..color = const Color(0xff3a4565)
          ..strokeWidth = 3,
      );
      if (here > a) {
        canvas.drawLine(
          Offset(a, y),
          Offset(min(here, b), y),
          Paint()
            ..color = lime
            ..strokeWidth = 3,
        );
      }
    }
    // Between two steps the mark stays clear of both emblems.
    final step = place.floor(), part = place - step;
    if (step >= 4) return;
    final x = from + cell * step + 30 + (cell - 60) * part;
    canvas.drawPath(
      Path()..addPolygon([
        Offset(x, y - 7),
        Offset(x + 6, y),
        Offset(x, y + 7),
        Offset(x - 6, y),
      ], true),
      Paint()..color = lime,
    );
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.place != place;
}

/// The gate from one room up to [to]: an arrow with the world rank that
/// opens it. Lime once passed, edged in lime when it is the next.
class _Gate extends StatelessWidget {
  const _Gate(this.to, {required this.passed, required this.next});
  final _OnlineLevel to;
  final bool passed, next;

  static const size = Size(62, 46);

  @override
  Widget build(BuildContext context) {
    final ink = passed ? navy : (next ? lime : _ice);
    return CustomPaint(
      size: size,
      painter: _GatePainter(passed: passed, next: next),
      child: SizedBox.fromSize(
        size: size,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 6, 15, 6),
          child: FittedBox(
            child: Column(
              children: [
                Text('TOP', style: _sport(9.5, ink).copyWith(height: 1)),
                Text('${to.to}', style: _sport(19, ink).copyWith(height: 1.05)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GatePainter extends CustomPainter {
  const _GatePainter({required this.passed, required this.next});
  final bool passed, next;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final arrow = Path()
      ..addPolygon([
        const Offset(0, 0),
        Offset(w - 14, 0),
        Offset(w, h / 2),
        Offset(w - 14, h),
        Offset(0, h),
        Offset(8, h / 2),
      ], true);
    canvas
      ..drawPath(
        arrow.shift(const Offset(0, 3)),
        Paint()
          ..color = const Color(0xb3000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..drawPath(
        arrow,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, h),
            passed
                ? [const Color(0xffe9ff9a), lime]
                : [const Color(0xff2c3658), const Color(0xff131a30)],
          ),
      )
      ..drawPath(
        arrow,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.miter
          ..strokeWidth = 1.6
          ..color = passed
              ? const Color(0xfff6ffd8)
              : (next ? lime : const Color(0xff7f8db3)),
      );
  }

  @override
  bool shouldRepaint(_GatePainter old) =>
      old.passed != passed || old.next != next;
}

/// One room: a leaning plate in its colour with its emblem, the world ranks
/// let in and the stake. The band on top says how the player stands to it:
/// their own, already passed, or how many places are still to climb.
class _LevelPlate extends StatelessWidget {
  const _LevelPlate(
    this.level, {
    required this.rank,
    required this.lit,
    required this.onTap,
  });
  final _OnlineLevel level;
  final int rank;
  final bool lit;
  final VoidCallback onTap;

  static const _shape = _Lean(slope: .13);

  @override
  Widget build(BuildContext context) {
    final mine = _OnlineLevel.of(rank), own = mine == level;
    final light = Color.lerp(level.color, white, .55)!;
    final passed = mine.index > level.index;
    return Semantics(
      button: true,
      selected: lit,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: _shape,
          onTap: onTap,
          child: CustomPaint(
            painter: _LevelPainter(level, own: own, lit: lit),
            child: LayoutBuilder(
              builder: (_, box) {
                final w = box.maxWidth, h = box.maxHeight;
                // Every line is centred on the lean of the plate.
                Widget line(double top, double high, Widget child) =>
                    Positioned(
                      left: h * _shape.slope * (.5 - (top + high / 2) / h),
                      top: top,
                      width: w,
                      height: high,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 34),
                        child: FittedBox(fit: BoxFit.scaleDown, child: child),
                      ),
                    );
                const band = _LevelPainter.band, foot = _LevelPainter.foot;
                return Stack(
                  children: [
                    line(
                      5,
                      band - 6,
                      Row(
                        spacing: 6,
                        children: own
                            ? [_T('YOUR LEVEL', style: _sport(13, navy))]
                            : [
                                Icon(
                                  passed
                                      ? Icons.check_rounded
                                      : Icons.lock_rounded,
                                  color: light,
                                  size: 15,
                                ),
                                Text(
                                  passed
                                      ? _tr('Already passed')
                                      : _tr(
                                          'Places to climb: {n}',
                                        ).replaceFirst(
                                          '{n}',
                                          '${rank - level.to!}',
                                        ),
                                  style: _sport(13, light),
                                ),
                              ],
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: band + 4,
                      bottom: foot + 62,
                      child: CustomPaint(painter: _EmblemPainter(level)),
                    ),
                    line(
                      h - foot - 61,
                      32,
                      Text(level.name(context), style: _sport(27)),
                    ),
                    line(
                      h - foot - 31,
                      25,
                      Row(
                        spacing: 6,
                        children: [
                          _T('Ranks', style: _sport(14, _ice)),
                          Text(level.ranks, style: _sport(20, light)),
                        ],
                      ),
                    ),
                    line(
                      h - foot,
                      foot - 5,
                      Row(
                        spacing: 8,
                        children: [
                          _T('Stake', style: _sport(13, white.withAlpha(210))),
                          Text(usd(level.stake), style: _sport(25)),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The body of a room's card. Each level has its own make, richer from step
/// to step: a bolted steel plate, jade armour with guarded corners, cut
/// sapphire with fins, a violet storm with horns, and black stone veined
/// with gold under a crown.
class _LevelPainter extends CustomPainter {
  const _LevelPainter(this.level, {required this.own, required this.lit});
  final _OnlineLevel level;
  final bool own, lit;

  /// The band on top with the player's standing, and the one at the foot
  /// that carries the stake.
  static const band = 31.0, foot = 41.0;

  static const _night = Color(0xff060a14);

  Color get _pale => Color.lerp(level.color, white, .82)!;
  Color get _light => Color.lerp(level.color, white, .45)!;
  Color get _deep => Color.lerp(level.color, _night, .72)!;

  /// [ring] drawn in by [by], every edge kept parallel.
  static List<Offset> _inset(List<Offset> ring, double by) {
    final n = ring.length;
    Offset normal(int i) {
      final d = ring[(i + 1) % n] - ring[i % n];
      return Offset(-d.dy, d.dx) / d.distance;
    }

    return [
      for (var i = 0; i < n; i++)
        () {
          final a = normal(i + n - 1), b = normal(i);
          return ring[i] + (a + b) * (by / (1 + a.dx * b.dx + a.dy * b.dy));
        }(),
    ];
  }

  /// A ridge of metal along [ring]: its outer face turned to the light where
  /// it looks up and left, its inner face the other way.
  void _ridge(Canvas canvas, List<Offset> ring, double wide) {
    final top = _inset(ring, wide * .5), inner = _inset(ring, wide);
    void face(List<Offset> from, List<Offset> to, double turn) {
      for (var i = 0; i < ring.length; i++) {
        final j = (i + 1) % ring.length, d = ring[j] - ring[i];
        final up = turn * (d.dx * .8 - d.dy * .6) / d.distance;
        canvas.drawPath(
          Path()..addPolygon([from[i], from[j], to[j], to[i]], true),
          Paint()
            ..color = up > 0
                ? Color.lerp(level.color, _pale, .25 + .75 * up)!
                : Color.lerp(level.color, _deep, .15 - .8 * up)!,
        );
      }
    }

    face(ring, top, 1);
    face(top, inner, -1);
    canvas.drawPath(
      Path()..addPolygon(top, true),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = _pale.withAlpha(200),
    );
  }

  /// A blade of metal from the edge [a]–[b] to [tip], folded down its middle.
  void _blade(Canvas canvas, Offset a, Offset b, Offset tip) {
    final mid = (a + b) / 2;
    canvas
      ..drawPath(
        Path()..addPolygon([a, mid, tip], true),
        Paint()..color = _pale,
      )
      ..drawPath(
        Path()..addPolygon([mid, b, tip], true),
        Paint()..color = Color.lerp(level.color, _night, .30)!,
      )
      ..drawPath(
        Path()..addPolygon([a, tip, b], false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8
          ..color = _light,
      );
  }

  /// A cut stone with four faces.
  void _gem(Canvas canvas, Offset at, double wide, double high) {
    final points = [
      at - Offset(0, high),
      at + Offset(wide, 0),
      at + Offset(0, high),
      at - Offset(wide, 0),
    ];
    final faces = [_light, _deep, level.color, _pale];
    for (var i = 0; i < 4; i++) {
      canvas.drawPath(
        Path()..addPolygon([points[i], points[(i + 1) % 4], at], true),
        Paint()..color = faces[i],
      );
    }
    canvas.drawPath(
      Path()..addPolygon(points, true),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.miter
        ..strokeWidth = 1.2
        ..color = _pale,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    const slope = .13;
    final h = size.height, lean = h * slope, w = size.width - lean;
    final step = level.index;
    // Drawn upright, then leant over as a whole.
    canvas
      ..save()
      ..translate(lean, 0)
      ..skew(-slope, 0);

    final cut = 9.0 + step * 2.5;
    final ring = [
      Offset(cut, 0), Offset(w - cut, 0), Offset(w, cut), //
      Offset(w, h - cut), Offset(w - cut, h), Offset(cut, h),
      Offset(0, h - cut), Offset(0, cut),
    ];
    final edge = 5.0 + step * .6;
    final outline = Path()..addPolygon(ring, true);
    final room = Path()..addPolygon(_inset(ring, edge), true);
    canvas.drawPath(
      outline,
      Paint()
        ..color = lit
            ? (own ? lime : level.color).withAlpha(own ? 150 : 170)
            : const Color(0x80000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, lit ? 13 : 7),
    );

    void both(void Function(double Function(double x) at) draw) {
      draw((x) => x);
      draw((x) => w - x);
    }

    // What grows out from behind the frame.
    both((x) {
      void blade(
        double ax,
        double ay,
        double bx,
        double by,
        double tx,
        double ty,
      ) => _blade(
        canvas,
        Offset(x(ax), ay),
        Offset(x(bx), by),
        Offset(x(tx), ty),
      );
      if (step >= 2) {
        blade(2, h * .70, 2, h * .83, -9, h * .64);
        blade(2, h * .80, 2, h * .93, -9, h * .74);
      }
      if (step >= 3) {
        blade(2, 46, 2, 22, -11, 8);
        blade(3, 26, 30, 2, -9, -10);
        blade(26, 2, 58, 2, 18, -9);
      }
      if (step >= 4) {
        blade(2, 68, 2, 44, -11, 30);
        blade(54, 2, 84, 2, 46, -8);
        blade(w / 2 - 36, 2, w / 2 - 10, 2, w / 2 - 32, -8);
      }
    });
    if (step >= 4) {
      _blade(
        canvas,
        Offset(w / 2 - 13, 3),
        Offset(w / 2 + 13, 3),
        Offset(w / 2, -12),
      );
    }
    if (step >= 2) {
      final wide = 18.0 + step * 6;
      _blade(
        canvas,
        Offset(w / 2 - wide, h - 2),
        Offset(w / 2 + wide, h - 2),
        Offset(w / 2, h + 3 + step * 1.5),
      );
    }

    canvas
      ..save()
      ..clipPath(room);
    _scene(canvas, w, h);
    // Calm behind the name and the ranks.
    canvas.drawRect(
      Rect.fromLTRB(0, h * .46, w, h - foot),
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, h * .46), Offset(0, h * .72), [
          _night.withAlpha(0),
          _night.withAlpha(own ? 130 : 165),
        ]),
    );
    canvas
      ..drawRect(
        Rect.fromLTRB(0, 0, w, band),
        Paint()..color = own ? lime : _night.withAlpha(185),
      )
      ..drawRect(
        Rect.fromLTRB(0, band - 1.4, w, band),
        Paint()..color = own ? const Color(0xfff4ffc9) : _light.withAlpha(170),
      )
      ..drawRect(
        Rect.fromLTRB(0, h - foot, w, h),
        Paint()
          ..shader = ui.Gradient.linear(Offset(0, h - foot), Offset(0, h), [
            Color.lerp(level.color, _night, own ? .12 : .28)!,
            Color.lerp(level.color, _night, .66)!,
          ]),
      )
      ..drawRect(
        Rect.fromLTRB(0, h - foot, w, h - foot + 1.4),
        Paint()..color = _pale.withAlpha(210),
      )
      ..restore();

    _ridge(canvas, ring, edge);
    if (own) {
      canvas.drawPath(
        Path()..addPolygon(_inset(ring, edge), true),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = lime,
      );
    }
    if (step >= 1) both((x) => _guards(canvas, x, h, cut));
    if (step == 0) {
      both((x) {
        for (final y in [band + 13, h - foot - 13]) {
          _bolt(canvas, Offset(x(edge + 11), y));
        }
      });
    }
    if (step >= 3) {
      _gem(canvas, Offset(w / 2, h - 2), step == 4 ? 13 : 9, 6);
      both((x) => _gem(canvas, Offset(x(3), h * .60), 5, 11));
    }
    if (step == 4) _gem(canvas, Offset(w / 2, 1), 9, 6);
    canvas.restore();
  }

  /// Plates over the corners of one side, longer on the higher levels.
  void _guards(Canvas canvas, double Function(double x) x, double h, double c) {
    final long = 22.0 + level.index * 7, tall = 14.0 + level.index * 5;
    for (final low in [false, true]) {
      double y(double v) => low ? h - v : v;
      final plate = Path()
        ..addPolygon([
          Offset(x(-2), y(c - 1)),
          Offset(x(c - 1), y(-2)),
          Offset(x(c + long), y(-2)),
          Offset(x(c + long - 8), y(7)),
          Offset(x(c + 4), y(7)),
          Offset(x(7), y(c + 4)),
          Offset(x(7), y(c + tall - 7)),
          Offset(x(-2), y(c + tall)),
        ], true);
      canvas
        ..drawPath(
          plate.shift(const Offset(0, 1.5)),
          Paint()..color = const Color(0x8c000000),
        )
        ..drawPath(
          plate,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(x(-2), y(-2)),
              Offset(x(c + long * .7), y(c + tall * .7)),
              [_pale, _light, level.color, _pale],
              const [0, .35, .7, 1],
            ),
        )
        ..drawPath(
          plate,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .9
            ..color = Color.lerp(_pale, white, .5)!,
        );
    }
  }

  /// A six-sided bolt head.
  void _bolt(Canvas canvas, Offset at) {
    List<Offset> six(double r) => [
      for (var i = 0; i < 6; i++) at + Offset.fromDirection(i * pi / 3 + .3, r),
    ];
    canvas
      ..drawPath(
        Path()..addPolygon(six(5.2), true),
        Paint()..color = const Color(0xb3060a14),
      )
      ..drawPath(
        Path()..addPolygon(six(4.2), true),
        Paint()
          ..shader = ui.Gradient.linear(
            at - const Offset(4, 4),
            at + const Offset(4, 4),
            [_pale, _deep],
          ),
      )
      ..drawPath(Path()..addPolygon(six(2.1), true), Paint()..color = _deep);
  }

  /// What the card is made of.
  void _scene(Canvas canvas, double w, double h) {
    final step = level.index,
        color = level.color,
        heart = Offset(w / 2, h * .37);
    final (high, low) = switch (step) {
      0 => (.18, .74),
      4 => (.80, .95),
      _ => (.34, .86),
    };
    canvas.drawRect(
      Rect.fromLTRB(0, 0, w, h),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(w * .3, h), [
          Color.lerp(color, _night, high)!,
          Color.lerp(color, _night, low)!,
        ]),
    );
    void glow(int alpha) => canvas.drawRect(
      Rect.fromLTRB(0, 0, w, h),
      Paint()
        ..shader = ui.Gradient.radial(heart, w * .5, [
          _light.withAlpha(own ? alpha : alpha * 3 ~/ 4),
          _light.withAlpha(0),
        ]),
    );
    switch (step) {
      case 0:
        // Rolled steel: broad sheens, and a plate let into it.
        for (final (at, wide, alpha) in [
          (.08, .14, 46), (.27, .04, 30), (.62, .22, 38), (.90, .03, 34), //
        ]) {
          canvas.drawPath(
            Path()..addPolygon([
              Offset(w * at + 60, 0),
              Offset(w * (at + wide) + 60, 0),
              Offset(w * (at + wide) - 60, h),
              Offset(w * at - 60, h),
            ], true),
            Paint()..color = white.withAlpha(alpha),
          );
        }
      case 1:
        // Overlapping armour, each plate lit along its upper edge.
        for (var i = 0; i < 6; i++) {
          final y = -h * .06 + i * h * .17;
          final plate = Path()
            ..addPolygon([
              Offset(0, y),
              Offset(w * .32, y),
              Offset(w * .5, y + h * .13),
              Offset(w * .68, y),
              Offset(w, y),
              Offset(w, h),
              Offset(0, h),
            ], true);
          canvas
            ..drawPath(
              plate,
              Paint()
                ..shader =
                    ui.Gradient.linear(Offset(0, y), Offset(0, y + h * .30), [
                      Color.lerp(color, _night, .22 + i * .07)!,
                      Color.lerp(color, _night, .74 + i * .03)!,
                    ]),
            )
            ..drawPath(
              plate,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.3
                ..color = _light.withAlpha(120),
            );
        }
        glow(70);
      case 2:
        _facets(
          canvas,
          w,
          h,
          (light) {
            return Color.lerp(
              Color.lerp(color, _night, .78)!,
              Color.lerp(color, white, .38)!,
              light * light,
            )!;
          },
          _pale.withAlpha(46),
          .7,
        );
        glow(80);
      case 3:
        glow(170);
        final flash = Random(7);
        void strike(bool left) {
          for (final (from, to) in [(.16, .30), (.34, .52), (.62, .44)]) {
            _lightning(canvas, flash, left, w, h * from, h * to);
          }
        }

        strike(true);
        strike(false);
      case _:
        _facets(
          canvas,
          w,
          h,
          (light) {
            return Color.lerp(
              const Color(0xff0b0806),
              const Color(0xff4c3410),
              light * light,
            )!;
          },
          const Color(0xffffc95a).withAlpha(150),
          1.1,
        );
        glow(130);
    }
  }

  /// Flat faces of a cut stone, no two turned the same way.
  void _facets(
    Canvas canvas,
    double w,
    double h,
    Color Function(double light) shade,
    Color seam,
    double thick,
  ) {
    const across = 5, down = 5;
    final dice = Random(11 + level.index);
    final knots = [
      for (var j = 0; j <= down; j++)
        for (var i = 0; i <= across; i++)
          Offset(
            w / across * (i + (i % across == 0 ? 0 : dice.nextDouble() - .5)),
            h / down * (j + (j % down == 0 ? 0 : dice.nextDouble() - .5)),
          ),
    ];
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thick
      ..color = seam;
    for (var j = 0; j < down; j++) {
      for (var i = 0; i < across; i++) {
        final a = knots[j * (across + 1) + i];
        final b = knots[j * (across + 1) + i + 1];
        final c = knots[(j + 1) * (across + 1) + i + 1];
        final d = knots[(j + 1) * (across + 1) + i];
        for (final face in [
          [a, b, c],
          [a, c, d],
        ]) {
          final path = Path()..addPolygon(face, true);
          canvas
            ..drawPath(path, Paint()..color = shade(dice.nextDouble()))
            ..drawPath(path, line);
        }
      }
    }
  }

  /// A bolt that strikes from one side towards the emblem and thins out.
  void _lightning(
    Canvas canvas,
    Random dice,
    bool left,
    double w,
    double from,
    double to,
  ) {
    const joints = 6;
    final spine = [
      for (var i = 0; i <= joints; i++)
        Offset(
          w * .40 * i / joints,
          from +
              (to - from) * i / joints +
              (i == 0 || i == joints ? 0 : (dice.nextDouble() - .5) * 26),
        ),
    ];
    Offset at(Offset p) => left ? p : Offset(w - p.dx, p.dy);
    final bolt = Path()
      ..addPolygon([
        for (final (i, p) in spine.indexed)
          at(p - Offset(0, 2.6 * (1 - i / joints))),
        for (final (i, p) in spine.indexed.toList().reversed)
          at(p + Offset(0, 2.6 * (1 - i / joints))),
      ], true);
    final fork = Path()
      ..addPolygon([
        at(spine[2] - const Offset(0, 1.4)),
        at(spine[2] + const Offset(16, 20)),
        at(spine[2] + const Offset(30, 25)),
        at(spine[2] + const Offset(13, 23)),
      ], true);
    for (final path in [bolt, fork]) {
      canvas
        ..drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..color = level.color.withAlpha(200)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        )
        ..drawPath(path, Paint()..color = const Color(0xffeadcff));
    }
  }

  @override
  bool shouldRepaint(_LevelPainter old) =>
      old.lit != lit || old.own != own || old.level != level;
}

/// The emblem of a level: a cut shield in its metal with a stripe for each
/// step, a pair of blades more at its sides for each, and a crown for the
/// highest.
class _EmblemPainter extends CustomPainter {
  const _EmblemPainter(this.level);
  final _OnlineLevel level;

  static const _shield = [
    (.0, -1.0), (.40, -.80), (.80, -.88), (.76, .16), (.0, 1.0), //
    (-.76, .16), (-.80, -.88), (-.40, -.80),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final color = level.color, step = level.index;
    final u = min(size.height / 2.75, size.width / 3.5);
    canvas
      ..save()
      ..translate(size.width / 2, size.height * .56)
      ..skew(-.13, 0)
      ..scale(u);
    Path shape(List<(double, double)> points, [double by = 1]) => Path()
      ..addPolygon([for (final (x, y) in points) Offset(x * by, y * by)], true);
    final pale = Color.lerp(color, white, .78)!;
    final mid = Color.lerp(color, white, .18)!;
    final dark = Color.lerp(color, const Color(0xff050a14), .62)!;
    final metal = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-1, -1.2),
        const Offset(1, 1.1),
        [pale, mid, pale, dark],
        const [0, .38, .55, 1],
      );
    canvas.drawPath(
      shape(_shield, 1.05).shift(const Offset(.05, .12)),
      Paint()
        ..color = const Color(0x99000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .12),
    );
    // The wings: feathers side by side with an even gap, never over one
    // another, each folded along its middle and lit alike on both sides.
    const root = [.90, .90, .84, .70];
    for (final side in [-1.0, 1.0]) {
      for (var k = 0; k < step; k++) {
        final from = root[k], out = 1.68 - .16 * k;
        // Down from the upper edge of the feather, [x] out from the shield.
        (double, double) at(double x, double down) =>
            (side * x, -.40 + .31 * k + down - .70 * (x - .90));
        canvas
          ..drawPath(
            shape([at(from, 0), at(out, 0), at(from, .115)]),
            Paint()..color = Color.lerp(color, white, .74)!,
          )
          ..drawPath(
            shape([
              at(from, .115),
              at(out, 0),
              at(out - .15, .22),
              at(from, .22),
            ]),
            Paint()..color = Color.lerp(color, white, .22)!,
          );
      }
    }
    if (level == _OnlineLevel.expert) {
      canvas.drawPath(
        shape(const [
          (-.46, -1.02), (-.60, -1.46), (-.25, -1.24), (.0, -1.62), //
          (.25, -1.24), (.60, -1.46), (.46, -1.02), (.0, -1.16),
        ]),
        metal,
      );
    }
    canvas
      ..drawPath(shape(_shield), metal)
      ..drawPath(shape(_shield, .86), Paint()..color = dark)
      ..drawPath(
        shape(_shield, .80),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, -.8),
            const Offset(0, .8),
            [mid, Color.lerp(color, const Color(0xff050a14), .45)!],
          ),
      )
      // One half of the face catches the light.
      ..save()
      ..clipRect(const Rect.fromLTRB(-1, -1, 0, 1))
      ..drawPath(shape(_shield, .80), Paint()..color = white.withAlpha(34))
      ..restore();
    const gap = .235, half = .40, thick = .135, rise = .17;
    final first = -.06 + step * gap / 2;
    for (var i = 0; i <= step; i++) {
      final y = first - i * gap;
      canvas.drawPath(
        shape([
          (-half, y), (.0, y - rise), (half, y), //
          (half, y + thick), (.0, y - rise + thick), (-half, y + thick),
        ]),
        Paint()..color = white,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EmblemPainter old) => old.level != level;
}
