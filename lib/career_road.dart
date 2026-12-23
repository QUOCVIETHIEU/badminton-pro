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
  final VoidCallback onCalendar;
  const CareerRoadMap(this.season, {super.key, required this.onCalendar});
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

  @override
  void initState() {
    super.initState();
    act = actOf(min(24, done + 1));
  }

  Rect get camera {
    if (act == null) return _world;
    final b = _actBounds(_acts[act!]);
    // Leave room for the labels that extend away from each stop.
    return Rect.fromLTRB(b.left - 60, b.top, b.right + 60, b.bottom);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 820;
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
        final detail = picked == null ? null : _detail(picked!);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _actBar(),
            const SizedBox(height: 8),
            Expanded(
              child: wide && detail != null
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        Expanded(child: map),
                        SizedBox(
                          width: 330,
                          child: SingleChildScrollView(child: detail),
                        ),
                      ],
                    )
                  : Stack(
                      children: [
                        Positioned.fill(child: map),
                        if (detail != null)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: c.maxHeight * .62,
                              ),
                              child: SingleChildScrollView(child: detail),
                            ),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  Widget _actBar() {
    Widget chip(String label, int? index) {
      final selected = act == index;
      final locked = index != null && _acts[index].first > done + 1;
      return ChoiceChip(
        avatar: locked ? const Icon(Icons.lock_outline, size: 15) : null,
        label: _T(label),
        selected: selected,
        onSelected: (_) => setState(() {
          act = index;
          picked = null;
        }),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 6,
        children: [
          chip('Whole road', null),
          for (final (i, a) in _acts.indexed) chip('Act ${a.numeral}', i),
          const SizedBox(width: 10),
          _caption('$done / 24 MILESTONES', _muted),
        ],
      ),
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
      onTap: () => setState(() {
        act = index;
        picked = null;
      }),
      highlight: current,
      pointer: null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _caption(
            'ACT ${a.numeral}   ·   $cleared/$total',
            current ? navy : (locked ? _muted : lime),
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

  Widget _chapterTag(int id) {
    final row = s.chapters[id - 1];
    final cleared = id <= done;
    final current = id == done + 1;
    final ink = current ? navy : (cleared || picked == id ? white : _muted);
    return _Plate(
      onTap: () => setState(() => picked = picked == id ? null : id),
      highlight: current,
      selected: picked == id,
      pointer: _stops[id - 1].$3 ? AxisDirection.down : AxisDirection.up,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(
            cleared
                ? Icons.check_circle
                : current
                ? Icons.flag_rounded
                : Icons.lock_outline,
            size: 14,
            color: cleared ? lime : ink,
          ),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _T(
                  '${row['tier'] == 'ANY' ? 'RANKING' : row.str('tier').toUpperCase()}  ·  ${row['target'] == 'HOLD_13'
                      ? '13 WEEKS'
                      : row['target'] == 'NUMBER_ONE'
                      ? '#1'
                      : row['target']}',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .8,
                    color: current ? navy : (cleared ? lime : _muted),
                  ),
                ),
                _T(
                  '$id   ${_goals[row['target']]} ',
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .3,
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

  Widget _detail(int id) {
    final row = s.chapters[id - 1];
    final cleared = id <= done;
    final current = id == done + 1;
    final a = _acts[actOf(id)];
    final tier = row.str('tier');
    final events = s.events.where((e) => e['tier'] == tier).toList();
    final milestone = cleared && id - 1 < s.milestones.length
        ? s.milestones[id - 1]
        : null;
    return _box([
      Row(
        children: [
          Expanded(
            child: _caption(
              'ACT ${a.numeral}   /   CHAPTER $id   /   ${cleared
                  ? 'CLEARED'
                  : current
                  ? 'NOW'
                  : 'LOCKED'}',
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() => picked = null),
            icon: const Icon(Icons.close, size: 18),
          ),
        ],
      ),
      _heading(tier == 'ANY' ? 'Rankings' : tier, 24),
      _T(
        "${_goals[row['target']] ?? row['target']}${tier == 'ANY' ? '' : '  ·  $tier'}",
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      _T("Bonus  \$${row['bonus']}", style: const TextStyle(color: _muted)),
      if (milestone != null)
        _T(
          "Cleared in week ${milestone['week_no']}",
          style: const TextStyle(color: lime),
        ),
      if (tier != 'ANY') ...[
        const SizedBox(height: 4),
        _caption('TOURNAMENTS THIS YEAR', _muted),
        if (events.isEmpty)
          const _T('No event at this tier in your region this year.'),
        for (final e in events) _stage(e, playable: current),
        if (current) _cta('Open calendar', widget.onCalendar, primary: false),
      ] else
        _T(
          id == 23
              ? 'Finish chapter 22, then top the ranking at a weekly update.'
              : 'Hold world #1 for 13 straight weekly updates.',
          style: const TextStyle(color: _muted),
        ),
    ]);
  }

  Widget _stage(RowData e, {required bool playable}) {
    final past = e.numAt('week') < s.day;
    final gate = s.gate(e);
    final open = playable && gate == null && s.event == null;
    final note = s.event?['id'] == e['id']
        ? 'IN COMPETITION'
        : past
        ? 'Past'
        : open
        ? 'Open now'
        : gate ?? '';
    return InkWell(
      onTap: () async {
        if (past) {
          final week = s.week - s.day + e.numAt('week');
          final entries = await s.archives();
          final played = entries
              .where((r) => r['week_no'] == week && r['name'] == e['name'])
              .firstOrNull;
          if (played != null) {
            final draw = await s.archivedDraw(week);
            if (mounted) _broadcast(context, s, played, archive: draw);
            return;
          }
        }
        if (mounted) _broadcast(context, s, e);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          spacing: 8,
          children: [
            SizedBox(
              width: 38,
              child: _T(
                'W${e['week']}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: past ? _muted : white,
                ),
              ),
            ),
            Expanded(
              child: _T(
                e.str('name'),
                style: TextStyle(color: past ? _muted : white),
              ),
            ),
            Flexible(
              child: _T(
                note,
                style: TextStyle(
                  fontSize: 12,
                  color: open ? lime : _muted,
                  fontWeight: open ? FontWeight.w800 : null,
                ),
              ),
            ),
            const Icon(Icons.account_tree_outlined, size: 16, color: _aqua),
          ],
        ),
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
            constraints: const BoxConstraints(maxWidth: 136),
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
