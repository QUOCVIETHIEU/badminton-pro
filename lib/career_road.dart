part of 'main.dart';

// Career road map. Acts are the parent milestones and own a landmass each.
// Chapters are the child milestones along a dashed route. Every chapter
// is cleared at one tournament tier, listed in its detail panel.

// A stop is a chapter position in world units. Labels sit above or below.
typedef _Stop = (double x, double y, bool above);

class _Act {
  final String numeral, title, line;
  final int first, last; // Chapter ids, inclusive.
  const _Act(this.numeral, this.title, this.line, this.first, this.last);
}

const _acts = [
  _Act('I', 'Domestic circuit', 'Club to trials', 1, 5),
  _Act('II', 'International', 'Futures to continental', 6, 10),
  _Act('III', 'World tour', 'Lift 300 to 750', 11, 16),
  _Act('IV', 'World elite', 'World #1', 17, 24),
];

// World units. Each act owns a wide island to suit landscape screens. The
// route runs east along the north coast, returns west along the south coast
// and ends beside the home club where it began.
const _world = Rect.fromLTWH(0, 0, 1600, 760);
const _islands = [
  Rect.fromLTWH(40, 40, 720, 300),
  Rect.fromLTWH(840, 40, 720, 300),
  Rect.fromLTWH(840, 420, 720, 300),
  Rect.fromLTWH(40, 420, 720, 300),
];
final List<_Stop> _stops = [
  for (final (i, a) in _acts.indexed)
    for (int id = a.first; id <= a.last; id++)
      () {
        final box = _islands[i];
        final n = a.last - a.first, k = id - a.first;
        final f = n == 0 ? .5 : k / n;
        final x = i < 2
            ? box.left + 70 + f * (box.width - 140)
            : box.right - 70 - f * (box.width - 140);
        final above = k.isEven;
        return (x, box.center.dy + (above ? -38.0 : 38.0), above);
      }(),
];

const _goals = {
  'WIN': 'Win the title',
  'F': 'Reach the final',
  'SF': 'Reach the semi-final',
  'QF': 'Reach the quarter-final',
  'MEDAL': 'Win a medal',
  'NUMBER_ONE': 'Reach world #1',
  'HOLD_13': 'Hold #1 for 13 weeks',
};

Rect _actBounds(_Act act) => _islands[_acts.indexOf(act)];

class CareerRoadMap extends StatefulWidget {
  final Season season;
  final VoidCallback onHome;
  const CareerRoadMap(this.season, {super.key, required this.onHome});
  @override
  State<CareerRoadMap> createState() => CareerRoadMapState();
}

class CareerRoadMapState extends State<CareerRoadMap> {
  int? act; // null shows the whole road.
  int? picked;

  Season get s => widget.season;
  int get done => s.chapter;
  int actOf(int chapter) =>
      _acts.indexWhere((a) => chapter >= a.first && chapter <= a.last);
  RowData? eventOf(int id) =>
      id - 1 < s.roadEvents.length ? s.roadEvents[id - 1] : null;

  @override
  void initState() {
    super.initState();
    act = actOf(min(24, done + 1));
    // Open on the next milestone, so the page answers "what now?" first.
    if (done < 24) picked = done + 1;
  }

  Rect get camera {
    if (act == null) return _world;
    final b = _actBounds(_acts[act!]);
    // Leave room for the labels that extend away from each stop.
    return Rect.fromLTRB(b.left - 60, b.top, b.right + 60, b.bottom);
  }

  void choose(int? index) => setState(() {
    act = index;
    if (index != null && picked != null && actOf(picked!) != index) {
      picked = null;
    }
  });

  @override
  Widget build(BuildContext context) {
    final map = LayoutBuilder(
      builder: (_, box) {
        final width = max(890.0, box.maxWidth);
        final height = max(300.0, box.maxHeight);
        return FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(width: width, height: height, child: _map()),
        );
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 46, child: _actBar()),
        const SizedBox(height: 8),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Expanded(child: map),
              if (picked != null) SizedBox(width: 270, child: _detail(picked!)),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _actBar() {
    Widget card({
      required bool selected,
      required VoidCallback onTap,
      required Widget child,
      int flex = 10,
      Color accent = _aqua,
    }) => Expanded(
      flex: flex,
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? const Color(0xff1a557b) : const Color(0xe6102540),
          shape: _cut.copyWith(
            side: BorderSide(
              color: selected ? accent : const Color(0x554ea8df),
              width: selected ? 1.4 : 1,
            ),
          ),
          elevation: selected ? 4 : 0,
          shadowColor: accent.withAlpha(120),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: child,
            ),
          ),
        ),
      ),
    );

    return Row(
      spacing: 6,
      children: [
        card(
          flex: 7,
          selected: act == null,
          onTap: () => choose(null),
          child: _fit(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.public_rounded, size: 18, color: _aqua),
                const SizedBox(width: 7),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _T(
                      'Whole road',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: white,
                      ),
                    ),
                    _T(
                      '$done / 24 milestones',
                      style: const TextStyle(fontSize: 10.5, color: _muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        for (final (i, a) in _acts.indexed)
          () {
            final total = a.last - a.first + 1;
            final cleared = (done - a.first + 1).clamp(0, total);
            final locked = a.first > done + 1;
            final complete = cleared == total;
            final accent = complete ? _gold : (locked ? _muted : lime);
            return card(
              selected: act == i,
              accent: accent,
              onTap: () => choose(i),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: locked
                          ? const Color(0xff1b3550)
                          : accent.withAlpha(40),
                      border: Border.all(color: accent.withAlpha(170)),
                    ),
                    child: locked
                        ? const Icon(
                            Icons.lock_rounded,
                            size: 13,
                            color: _muted,
                          )
                        : complete
                        ? const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: _gold,
                          )
                        : Text(
                            a.numeral,
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _fit(
                                _T(
                                  a.title,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                    color: locked ? _muted : white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$cleared/$total',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: locked ? _muted : accent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: cleared / total,
                            minHeight: 3,
                            color: accent,
                            backgroundColor: const Color(0x33ffffff),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }(),
      ],
    );
  }

  Widget _map() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: TweenAnimationBuilder<Rect?>(
        tween: RectTween(end: camera),
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeInOutCubic,
        builder: (context, view, _) => LayoutBuilder(
          builder: (context, c) {
            final size = Size(c.maxWidth, c.maxHeight);
            final v = view ?? camera;
            final scale = min(size.width / v.width, size.height / v.height);
            final origin = Offset(
              (size.width - v.width * scale) / 2 - v.left * scale,
              (size.height - v.height * scale) / 2 - v.top * scale,
            );
            Offset at(double x, double y) => origin + Offset(x, y) * scale;
            // Child labels fade in once the camera is close to one act.
            final zoom = ((_world.width / v.width - 1.15) / .7).clamp(.0, 1.0);
            return Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    onTap: () => setState(() => picked = null),
                    child: CustomPaint(
                      painter: _RoadPainter(
                        origin: origin,
                        scale: scale,
                        done: done,
                        focus: act,
                        zoom: zoom,
                      ),
                    ),
                  ),
                ),
                if (zoom < 1)
                  for (final (i, a) in _acts.indexed)
                    _anchor(
                      at(_actBounds(a).center.dx, _actBounds(a).center.dy - 20),
                      center: true,
                      opacity: 1 - zoom,
                      child: _actTag(i),
                    ),
                if (zoom > 0)
                  for (int id = 1; id <= 24; id++)
                    if (act == null || actOf(id) == act)
                      _anchor(
                        at(_stops[id - 1].$1, _stops[id - 1].$2),
                        above: _stops[id - 1].$3,
                        opacity: zoom,
                        child: _chapterTag(id),
                      ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _anchor(
    Offset p, {
    required Widget child,
    bool above = true,
    bool center = false,
    double opacity = 1,
  }) => Positioned(
    left: p.dx,
    top: p.dy + (center ? 0 : (above ? -22 : 25)),
    child: FractionalTranslation(
      translation: Offset(
        -.5,
        center
            ? -.5
            : above
            ? -1
            : 0,
      ),
      child: IgnorePointer(
        ignoring: opacity < .5,
        child: Opacity(opacity: opacity, child: child),
      ),
    ),
  );

  Widget _actTag(int index) {
    final a = _acts[index];
    final cleared = (done - a.first + 1).clamp(0, a.last - a.first + 1);
    final total = a.last - a.first + 1;
    final locked = a.first > done + 1;
    final current = !locked && cleared < total;
    return _Plate(
      onTap: () => choose(index),
      highlight: current,
      pointer: null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _caption(
            'ACT ${a.numeral}   ·   $cleared/$total',
            current ? navy : (locked ? _muted : _gold),
          ),
          _T(
            a.title.toUpperCase(),
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              letterSpacing: .4,
              color: current ? navy : white,
            ),
          ),
          _T(
            locked ? 'Locked' : a.line,
            style: TextStyle(
              fontSize: 11,
              color: current ? navy.withValues(alpha: .75) : _muted,
            ),
          ),
        ],
      ),
    );
  }

  /// Map label: milestone number and status over the event's name.
  Widget _chapterTag(int id) {
    final cleared = id <= done;
    final current = id == done + 1;
    final e = eventOf(id);
    final ink = current ? navy : (cleared ? white : const Color(0xffb7c8d8));
    final status = current
        ? 'Up next'
        : cleared
        ? 'Won'
        : null;
    return _Plate(
      onTap: () => setState(() => picked = picked == id ? null : id),
      highlight: current,
      selected: picked == id,
      pointer: _stops[id - 1].$3 ? AxisDirection.down : AxisDirection.up,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 7,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: current
                  ? navy
                  : cleared
                  ? _gold.withAlpha(45)
                  : const Color(0xff1b3550),
              border: Border.all(
                color: current
                    ? navy
                    : cleared
                    ? _gold
                    : const Color(0x664ea8df),
              ),
            ),
            child: cleared
                ? const Icon(Icons.check_rounded, size: 13, color: _gold)
                : current
                ? Text(
                    '$id',
                    style: const TextStyle(
                      color: lime,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  )
                : const Icon(Icons.lock_rounded, size: 11, color: _muted),
          ),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _T(
                  status == null
                      ? 'MILESTONE $id'
                      : 'MILESTONE $id  ·  ${status.toUpperCase()}',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .8,
                    color: current ? navy : (cleared ? _gold : _muted),
                  ),
                ),
                const SizedBox(height: 1),
                _T(
                  e?.str('name') ?? 'Milestone $id',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Side panel for one milestone: its event, what to do and what it pays.
  Widget _detail(int id) {
    final row = s.chapters[id - 1];
    final cleared = id <= done;
    final current = id == done + 1;
    final a = _acts[actOf(id)];
    final e = eventOf(id);
    final accent = current
        ? lime
        : cleared
        ? _gold
        : _muted;
    final status = current
        ? 'Up next'
        : cleared
        ? 'Won'
        : 'Locked';
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
      decoration: ShapeDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xf7183656), Color(0xf209172b)],
        ),
        shape: _cut.copyWith(
          side: BorderSide(color: accent.withAlpha(current ? 200 : 110)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _fit(
                  _caption('ACT ${a.numeral}   ·   MILESTONE $id', _aqua),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: current ? lime : accent.withAlpha(40),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: _T(
                  status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .6,
                    color: current ? navy : accent,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: _tr('Close'),
                onPressed: () => setState(() => picked = null),
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ],
          ),
          Expanded(
            child: _fit(
              SizedBox(
                width: 248,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    _heading(e?.str('name') ?? 'Milestone $id', 22),
                    _T(
                      cleared
                          ? 'You won this title'
                          : id == 24
                          ? 'Win the title to finish the road'
                          : 'Win the title to unlock milestone ${id + 1}',
                      style: TextStyle(
                        color: accent == _muted ? white : accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    if (e != null)
                      SizedBox(
                        height: 46,
                        child: Row(
                          spacing: 5,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _eventFact(
                              Icons.stadium_rounded,
                              'Event level',
                              _T(e.str('tier')),
                            ),
                            _eventFact(
                              Icons.confirmation_number_rounded,
                              'Entry fee',
                              s.cost(e) == 0
                                  ? const _T('Free')
                                  : Text('\$${s.cost(e)}'),
                            ),
                          ],
                        ),
                      ),
                    if (e != null)
                      SizedBox(
                        height: 46,
                        child: Row(
                          spacing: 5,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _eventFact(
                              Icons.emoji_events_rounded,
                              'Prize',
                              Text('\$${e['prize']}'),
                            ),
                            _eventFact(
                              Icons.workspace_premium_rounded,
                              'Milestone bonus',
                              Text('\$${row['bonus']}'),
                            ),
                          ],
                        ),
                      ),
                    _T(
                      row.str('title'),
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11.5,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (current)
            _cta('Go to registration', widget.onHome)
          else if (!cleared)
            _T(
              'Win the earlier milestones first',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
        ],
      ),
    );
  }
}

/// Dark label plate with an optional pointer towards its map stop.
class _Plate extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final bool highlight, selected;
  final AxisDirection? pointer;
  const _Plate({
    required this.child,
    required this.onTap,
    required this.pointer,
    this.highlight = false,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final fill = highlight ? lime : const Color(0xff0b1a29);
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        painter: _PlatePainter(
          fill,
          pointer,
          selected ? lime : Colors.white.withValues(alpha: .08),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            10,
            pointer == AxisDirection.up ? 15 : 7,
            10,
            pointer == AxisDirection.down ? 16 : 8,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 164),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _PlatePainter extends CustomPainter {
  final Color fill, edge;
  final AxisDirection? pointer;
  _PlatePainter(this.fill, this.pointer, this.edge);

  @override
  void paint(Canvas canvas, Size size) {
    const tip = 8.0;
    final t = pointer == AxisDirection.up ? tip : 0.0;
    final bottom = size.height - (pointer == AxisDirection.down ? tip : 0.0);
    final mid = size.width / 2;
    final path = Path()..moveTo(0, t);
    if (pointer == AxisDirection.up) {
      path
        ..lineTo(mid - 8, t)
        ..lineTo(mid, 0)
        ..lineTo(mid + 8, t);
    }
    path
      ..lineTo(size.width, t)
      ..lineTo(size.width, bottom);
    if (pointer == AxisDirection.down) {
      path
        ..lineTo(mid + 8, bottom)
        ..lineTo(mid, size.height)
        ..lineTo(mid - 8, bottom);
    }
    path.lineTo(0, bottom);
    path.close();
    canvas.drawShadow(path, Colors.black, 4, false);
    canvas.drawPath(path, Paint()..color = fill);
    // A short baseline gives each plate the weight of a printed label.
    canvas.drawLine(
      Offset(2, bottom - 1),
      Offset(size.width - 2, bottom - 1),
      Paint()
        ..color = Colors.white.withValues(alpha: .22)
        ..strokeWidth = 1.5,
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = edge,
    );
  }

  @override
  bool shouldRepaint(_PlatePainter old) =>
      old.fill != fill || old.edge != edge || old.pointer != pointer;
}

class _RoadPainter extends CustomPainter {
  final Offset origin;
  final double scale, zoom;
  final int done;
  final int? focus;
  _RoadPainter({
    required this.origin,
    required this.scale,
    required this.done,
    required this.focus,
    required this.zoom,
  });

  // Angular landmasses are generated once from a fixed seed.
  static final List<(int, List<Offset>, int)> _land = _shapes();

  static List<(int, List<Offset>, int)> _shapes() {
    final rng = Random(6);
    final out = <(int, List<Offset>, int)>[];
    List<Offset> shard(Offset c, double rx, double ry, int n) => [
      for (int i = 0; i < n; i++)
        () {
          final t = 2 * pi * (i + rng.nextDouble() * .5) / n;
          final k = .72 + rng.nextDouble() * .42;
          return c + Offset(cos(t) * rx * k, sin(t) * ry * k);
        }(),
    ];
    // Open sea shards behind everything.
    for (int i = 0; i < 26; i++) {
      final c = Offset(
        rng.nextDouble() * _world.width,
        rng.nextDouble() * _world.height,
      );
      out.add((
        -1,
        shard(c, 70 + rng.nextDouble() * 160, 50 + rng.nextDouble() * 120, 5),
        rng.nextInt(3),
      ));
    }
    for (final (i, a) in _acts.indexed) {
      final b = _actBounds(a);
      out.add((i, shard(b.center, b.width * .56, b.height * .6, 11), 0));
      for (int k = 0; k < 4; k++) {
        final c =
            b.center +
            Offset(
              (rng.nextDouble() - .5) * b.width * .8,
              (rng.nextDouble() - .5) * b.height * .8,
            );
        out.add((i, shard(c, b.width * .3, b.height * .3, 6), 1 + k % 2));
      }
    }
    return out;
  }

  Offset at(double x, double y) => origin + Offset(x, y) * scale;
  Offset stop(int id) => at(_stops[id - 1].$1, _stops[id - 1].$2);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff0c2033), Color(0xff06121e)],
        ).createShader(Offset.zero & size),
    );
    for (final (owner, points, shade) in _land) {
      final path = Path()
        ..addPolygon([for (final p in points) at(p.dx, p.dy)], true);
      final Color color;
      if (owner < 0) {
        color = [
          const Color(0xff10283e),
          const Color(0xff0e2234),
          const Color(0xff13304a),
        ][shade];
      } else {
        final a = _acts[owner];
        final locked = a.first > done + 1;
        final base = locked
            ? const Color(0xff1b3650)
            : done >= a.last
            ? const Color(0xff3f6b88)
            : const Color(0xff4d7c9a);
        final lift = [0.0, .07, -.06][shade];
        final dim = focus != null && focus != owner ? .45 : 0.0;
        color = Color.lerp(
          lift >= 0
              ? Color.lerp(base, white, lift)
              : Color.lerp(base, navy, -lift),
          navy,
          dim * zoom,
        )!;
      }
      if (owner >= 0 && shade == 0) {
        for (final dy in [18.0, 10.0, 4.0]) {
          canvas.drawPath(
            path.shift(Offset(0, dy * scale)),
            Paint()..color = Color.lerp(navy, color, (20 - dy) * .04)!,
          );
        }
      }
      canvas.drawPath(path, Paint()..color = color);
      if (owner >= 0 && shade == 0) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = _aqua.withAlpha(100),
        );
      }
    }
    // Route between consecutive chapters.
    for (int id = 1; id < 24; id++) {
      final from = stop(id), to = stop(id + 1);
      final mid = (from + to) / 2;
      final n = to - from;
      final bend = Offset(-n.dy, n.dx) * (.12 * (id.isEven ? 1 : -1));
      final path = Path()
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(mid.dx + bend.dx, mid.dy + bend.dy, to.dx, to.dy);
      final travelled = id + 1 <= done + 1;
      final ahead = id == done + 1;
      _dash(
        canvas,
        path,
        Paint()
          ..color = travelled
              ? lime
              : ahead
              ? white
              : white.withValues(alpha: .28)
          ..strokeWidth = max(2.5, 7 * scale)
          ..strokeCap = StrokeCap.butt
          ..style = PaintingStyle.stroke,
        max(8, 22 * scale),
        max(6, 14 * scale),
      );
    }
    for (int id = 1; id <= 24; id++) {
      final p = stop(id);
      final cleared = id <= done, current = id == done + 1;
      // A raised miniature arena at each stop, with a lit court for the next match.
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.scale(scale * (current ? 1.18 : 1.0));
      final ink = current
          ? lime
          : cleared
          ? _gold
          : const Color(0xff88acc9);
      final brush = Paint();
      if (current) {
        canvas.drawCircle(
          Offset.zero,
          52,
          brush
            ..shader = const RadialGradient(
              colors: [Color(0xaaacff39), Colors.transparent],
            ).createShader(const Rect.fromLTWH(-52, -52, 104, 104)),
        );
        brush.shader = null;
      }
      const pad = [
        Offset(-34, -1),
        Offset(-7, -15),
        Offset(34, 0),
        Offset(7, 14),
      ];
      final base = Path()..addPolygon(pad, true);
      for (final y in [10.0, 7.0, 4.0, 0.0]) {
        canvas.drawPath(
          base.shift(Offset(0, y)),
          brush
            ..color = y == 7
                ? ink
                : y == 0
                ? const Color(0xff203956)
                : navy,
        );
      }
      Offset q(double u, double v) =>
          pad[0] + (pad[1] - pad[0]) * u + (pad[3] - pad[0]) * v;
      final court = Path()
        ..addPolygon([
          q(.09, .09),
          q(.91, .09),
          q(.91, .91),
          q(.09, .91),
        ], true);
      canvas.drawPath(
        court,
        brush
          ..color = current
              ? const Color(0xff16bfa2)
              : cleared
              ? const Color(0xff257aaf)
              : const Color(0xff354969),
      );
      brush
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = white;
      canvas.drawPath(court, brush);
      canvas.drawLine(q(.5, .09), q(.5, .91), brush);
      for (final t in [.32, .68]) {
        canvas.drawLine(q(.09, t), q(.91, t), brush);
      }
      final l = q(.05, .5), r = q(.95, .5);
      const up = Offset(0, 9);
      canvas.drawPath(
        Path()
          ..moveTo(l.dx, l.dy)
          ..lineTo(l.dx, l.dy - 9)
          ..lineTo(r.dx, r.dy - 9)
          ..lineTo(r.dx, r.dy),
        brush
          ..color = navy
          ..strokeWidth = 3,
      );
      canvas.drawLine(
        l - up,
        r - up,
        brush
          ..color = ink
          ..strokeWidth = 1.6,
      );
      canvas.restore();
    }
  }

  void _dash(Canvas canvas, Path path, Paint paint, double on, double off) {
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += on + off) {
        canvas.drawPath(
          metric.extractPath(d, min(d + on, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.origin != origin ||
      old.scale != scale ||
      old.done != done ||
      old.focus != focus ||
      old.zoom != zoom;
}
