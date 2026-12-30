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

  // Pro and Expert keep their names in every language.
  String name(BuildContext context) =>
      index > 2 ? label.toUpperCase() : _caps(context, label);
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
            const SizedBox(height: 10),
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
                      0,
                      band,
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
                      foot,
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

class _LevelPainter extends CustomPainter {
  const _LevelPainter(this.level, {required this.own, required this.lit});
  final _OnlineLevel level;
  final bool own, lit;

  /// The band on top with the player's standing, and the one at the foot
  /// that carries the stake.
  static const band = 27.0, foot = 38.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size, w = size.width, h = size.height;
    final plate = _LevelPlate._shape._path(rect), color = level.color;
    const night = Color(0xff070d18);
    final light = Color.lerp(color, white, .6)!;
    if (lit) {
      canvas.drawPath(
        plate,
        Paint()
          ..color = color.withAlpha(own ? 190 : 120)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13),
      );
    }
    canvas
      ..drawPath(
        plate,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), [
            Color.lerp(color, night, own ? .30 : .52)!,
            Color.lerp(color, night, own ? .80 : .88)!,
          ]),
      )
      ..save()
      ..clipPath(plate);
    // Light from behind the emblem.
    final heart = Offset(w / 2, h * .36);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(heart, w * .46, [
          light.withAlpha(own ? 120 : 70),
          light.withAlpha(0),
        ]),
    );
    // Broad stripes that rise behind it, one for each step like its own.
    for (var i = 0; i <= level.index; i++) {
      final y = h * .72 - i * h * .15, thick = h * .075;
      canvas.drawPath(
        Path()..addPolygon([
          Offset(0, y),
          Offset(w / 2, y - h * .26),
          Offset(w, y),
          Offset(w, y + thick),
          Offset(w / 2, y - h * .26 + thick),
          Offset(0, y + thick),
        ], true),
        Paint()..color = white.withAlpha(own ? 20 : 13),
      );
    }
    canvas
      ..drawRect(
        Rect.fromLTRB(0, 0, w, band),
        Paint()
          ..color = own ? lime : Color.lerp(color, night, .72)!.withAlpha(235),
      )
      ..drawRect(
        Rect.fromLTRB(0, h - foot, w, h),
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(w, 0), [
            Color.lerp(color, night, own ? .05 : .35)!,
            Color.lerp(color, night, own ? .45 : .68)!,
          ]),
      )
      ..drawRect(
        Rect.fromLTRB(0, h - foot, w, h - foot + 1.2),
        Paint()..color = light.withAlpha(own ? 230 : 150),
      );
    if (!own) {
      canvas.drawRect(
        Rect.fromLTRB(0, band - 1.2, w, band),
        Paint()..color = light.withAlpha(110),
      );
    }
    canvas
      ..restore()
      // A metal edge that catches the light at two corners.
      ..drawPath(
        plate,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.miter
          ..strokeWidth = lit ? 3 : 2.2
          ..shader = own
              ? ui.Gradient.linear(
                  Offset.zero,
                  Offset(w, h),
                  const [Color(0xfff4ffc9), lime, Color(0xff86ad1c), lime],
                  const [0, .3, .65, 1],
                )
              : ui.Gradient.linear(
                  Offset.zero,
                  Offset(w, h),
                  [
                    Color.lerp(color, white, .85)!,
                    color,
                    Color.lerp(color, night, .45)!,
                    light,
                  ],
                  const [0, .3, .65, 1],
                ),
      );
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
    for (final side in [-1.0, 1.0]) {
      for (var k = 0; k < step; k++) {
        final y = -.42 + .34 * k, out = 1.66 - .17 * k;
        canvas.drawPath(
          shape([
            (side * .88, y - .10),
            (side * out, y - .52),
            (side * (out - .16), y - .10),
            (side * .86, y + .17),
          ]),
          metal,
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
