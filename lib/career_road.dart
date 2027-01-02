part of 'main.dart';

// Career road as a level map. A road winds through one region per act;
// milestones are numbered medals on it, and the picked one is described
// in the card beside the map, where long names have room to wrap.

class _Act {
  final String numeral, title, line;
  final int first, last; // Chapter ids, inclusive.
  const _Act(this.numeral, this.title, this.line, this.first, this.last);
}

// The five acts of badminton_roadmap_spec.md.
const _acts = [
  _Act('I', 'Local circuit', 'Club Cup to Metro Cup', 1, 3),
  _Act('II', 'Junior nationals', 'Club Nationals to Junior U19', 4, 6),
  _Act('III', 'National elite', 'National Open and Games', 7, 8),
  _Act('IV', 'Challenger', 'Rookie Cup to Challenger 200', 9, 11),
  _Act('V', 'Pro Tour', 'Open 100 to the World Games', 12, _lastChapter),
];

/// Milestones on the road; the catalog's chapter table has the same count.
const _lastChapter = 22;

/// What kind of event a catalog tier is, in words a player understands.
String _tierLabel(String tier) => switch (tier) {
  'Club' || 'District' || 'Province' => 'Local',
  'ClubNationals' || 'JuniorU17' || 'JuniorU19' => 'National junior',
  'National' || 'NationalGames' => 'National',
  'Future' || 'Series' || 'Challenge' => 'Challenger',
  'Lift100' => 'Open 100',
  'Lift300' => 'Open 300',
  'Lift500' => 'Masters 500',
  'Lift750' => 'Masters 750',
  'Crown' => 'Masters 1000',
  'Finals' => 'Tour Finals',
  'Continental' => 'Continental',
  'Intercontinental' => 'Intercontinental',
  'World' => 'World',
  'Games' => 'World Games',
  _ => tier,
};

const _goals = {
  'WIN': 'Win the title',
  'F': 'Reach the final',
  'SF': 'Reach the semi-final',
  'QF': 'Reach the quarter-final',
  'MEDAL': 'Win a medal',
  'NUMBER_ONE': 'Reach world #1',
  'HOLD_13': 'Hold #1 for 13 weeks',
};

/// Each act's metal, light to dark: bronze, silver, gold, platinum and
/// diamond, like the divisions of a ranked ladder.
const _metals = [
  [Color(0xffffc896), Color(0xffc27a45), Color(0xff6b3a1c)],
  [Color(0xfff2f6fa), Color(0xffaab8c6), Color(0xff56636f)],
  [Color(0xffffe69a), Color(0xffe0ac2a), Color(0xff7c560a)],
  [Color(0xffc6fff4), Color(0xff4fd1c5), Color(0xff17635e)],
  [Color(0xffe2d6ff), Color(0xff9b7bff), Color(0xff3d2591)],
];

/// Row and slot of a milestone on the serpentine road: eight slots per
/// row, the first row runs east, the second west, the third east again.
(int, int) _cell(int id) => id <= 8
    ? (0, id - 1)
    : id <= 15
    ? (1, 7 - (id - 9))
    : (2, id - 15);

class CareerRoadMap extends StatefulWidget {
  final Season season;

  /// The next milestone's button, e.g. Register now or Play match.
  final Widget Function(int id) action;
  const CareerRoadMap(this.season, {super.key, required this.action});
  @override
  State<CareerRoadMap> createState() => CareerRoadMapState();
}

class CareerRoadMapState extends State<CareerRoadMap>
    with SingleTickerProviderStateMixin {
  late int picked;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Season get s => widget.season;
  int get done => s.chapter;
  int actOf(int chapter) =>
      _acts.indexWhere((a) => chapter >= a.first && chapter <= a.last);
  RowData? eventOf(int id) =>
      id - 1 < s.roadEvents.length ? s.roadEvents[id - 1] : null;
  String nameOf(int id) => _tr(eventOf(id)?.str('name') ?? 'Milestone $id');
  void pick(int id) => setState(() => picked = id);

  /// Milestone ranges of an act, one per road row it covers.
  List<(int, int)> blocksOf(int index) {
    final a = _acts[index];
    final blocks = <(int, int)>[];
    for (int id = a.first; id <= a.last; id++) {
      if (blocks.isEmpty || _cell(id).$1 != _cell(blocks.last.$2).$1) {
        blocks.add((id, id));
      } else {
        blocks.last = (blocks.last.$1, id);
      }
    }
    return blocks;
  }

  /// The cup awarded at milestone [id]'s event.
  Trophy trophyOf(int id) {
    final e = eventOf(id);
    return Trophy.of(e?.str('id') ?? 'M$id', e?.str('tier') ?? 'Club');
  }

  @override
  void initState() {
    super.initState();
    // Open on the next milestone, so the page answers "what now?" first.
    picked = min(_lastChapter, done + 1);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _map()),
        const SizedBox(width: 10),
        SizedBox(
          width: 272,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: KeyedSubtree(key: ValueKey(picked), child: _card(picked)),
          ),
        ),
      ],
    ),
  );

  // ----------------------------------------------------------------- Map

  bool lockedAct(int index) => _acts[index].first > done + 1;

  Widget _map() => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xf2112840), Color(0xf2060f1b)],
      ),
      border: Border.all(color: const Color(0x334ea8df)),
    ),
    child: LayoutBuilder(
      builder: (_, c) {
        const padX = 12.0, top = 12.0;
        final slot = (c.maxWidth - 2 * padX) / 8;
        final rowH = (c.maxHeight - top - 10) / 3;
        double rowY(int r) => top + rowH * (r + .5);
        // Medals sit a little low in their region, leaving the top for the
        // act label.
        Offset at(int id) {
          final (r, k) = _cell(id);
          return Offset(padX + slot * (k + .5), rowY(r) + 14);
        }

        final medal = (min(slot, rowH) * .44).clamp(22.0, 36.0);
        final regions = [
          for (final a in _acts)
            [
              for (final r in {
                for (int id = a.first; id <= a.last; id++) _cell(id).$1,
              })
                () {
                  final xs = [
                    for (int id = a.first; id <= a.last; id++)
                      if (_cell(id).$1 == r) at(id).dx,
                  ];
                  return Rect.fromLTRB(
                    xs.reduce(min) - slot / 2 + 3,
                    rowY(r) - rowH / 2 + 4,
                    xs.reduce(max) + slot / 2 - 3,
                    rowY(r) + rowH / 2 - 4,
                  );
                }(),
            ],
        ];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _MapPainter(
                  regions: regions,
                  trophies: [
                    for (int i = 0; i < _acts.length; i++)
                      [for (final b in blocksOf(i)) trophyOf(b.$2)],
                  ],
                  locked: [for (int i = 0; i < _acts.length; i++) lockedAct(i)],
                  active: actOf(min(_lastChapter, done + 1)),
                  points: [for (int id = 1; id <= _lastChapter; id++) at(id)],
                  done: done,
                  turn: slot * .75,
                ),
              ),
            ),
            for (int id = 1; id <= _lastChapter; id++)
              () {
                final size = id == _lastChapter ? medal * 1.25 : medal;
                return Positioned(
                  left: at(id).dx - size / 2,
                  top: at(id).dy - size / 2,
                  width: size,
                  height: size,
                  child: _medal(id, size),
                );
              }(),
            for (final (i, rects) in regions.indexed)
              for (final (n, rect) in rects.indexed)
                () {
                  // Never wider than its own region; long names wrap.
                  final width = rect.width - 10;
                  return Positioned(
                    left: rect.left + 6,
                    top: rect.top + 5,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: width),
                      child: _label(i, n),
                    ),
                  );
                }(),
          ],
        );
      },
    ),
  );

  /// Act label: the row's last cup beside "ACT I · 0/3" and the act name.
  /// A long act spans two rows; its second row ([block] 1) is the Super
  /// Grand Slam and gets its own name and count.
  Widget _label(int index, int block) {
    final a = _acts[index];
    final (first, last) = block == 0
        ? (a.first, a.last)
        : blocksOf(index)[block];
    final total = last - first + 1;
    final cleared = (done - first + 1).clamp(0, total);
    final locked = lockedAct(index);
    final metal = _metals[index];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => pick(min(last, max(first, done + 1))),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The cup of the row's last milestone; a locked row shows its
          // lock as a badge on the cup.
          SizedBox(
            width: 18,
            height: 26,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: TrophyView(
                    trophyOf(blocksOf(index)[block].$2),
                    dim: locked,
                  ),
                ),
                if (locked)
                  Positioned(
                    right: -4,
                    bottom: -2,
                    child: Container(
                      width: 13,
                      height: 13,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xff0b1a2a),
                        border: Border.all(color: const Color(0x998fa6bc)),
                      ),
                      child: const Icon(
                        Icons.lock_rounded,
                        size: 8,
                        color: Color(0xffc5d2df),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Wrap, not Row: the count drops below rather than overflow.
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${_tr('Act')} ${a.numeral}'.toUpperCase(),
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .9,
                        color: metal[0].withAlpha(locked ? 150 : 255),
                      ),
                    ),
                    if (!locked) ...[
                      const SizedBox(width: 6),
                      Text(
                        '$cleared/$total',
                        style: const TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          color: white,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  _tr(block == 0 ? a.title : 'Super Grand Slam').toUpperCase(),
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .3,
                    color: locked ? const Color(0xffa3b4c6) : white,
                    shadows: const [
                      Shadow(color: Color(0xaa000000), blurRadius: 3),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Hexagonal milestone badge in its act's metal once won.
  Widget _medal(int id, double size) {
    final won = id <= done, next = id == done + 1, selected = id == picked;
    final finale = id == _lastChapter;
    final metal = _metals[actOf(id)];
    final badge = CustomPaint(
      painter: _HexPainter(
        fill: won
            ? metal
            : next
            ? const [Color(0xfff6ffcf), lime, Color(0xff8fbf12)]
            : finale
            ? const [Color(0xff3b3221), Color(0xff231d12), Color(0xff15110a)]
            : const [Color(0xff1f3550), Color(0xff142639), Color(0xff0c1a29)],
        edge: won || next
            ? white.withAlpha(170)
            : finale
            ? _gold
            : metal[1].withAlpha(170),
        glow: next ? lime : (won ? metal[1] : null),
        selected: selected,
      ),
      child: Center(
        child: finale
            ? Icon(
                Icons.emoji_events_rounded,
                size: size * .46,
                color: won || next ? navy : _gold,
              )
            : won
            ? Icon(Icons.check_rounded, size: size * .46, color: navy)
            : Text(
                '$id',
                style: TextStyle(
                  fontSize: size * .34,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: next ? navy : const Color(0xffd7e3ee),
                ),
              ),
      ),
    );
    return GestureDetector(
      key: ValueKey('node$id'),
      behavior: HitTestBehavior.opaque,
      onTap: () => pick(id),
      child: Semantics(
        button: true,
        selected: selected,
        label: '${_tr('Milestone')} $id',
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (next)
              // Hexagon outline spreading out from the next milestone.
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, _) => Transform.scale(
                    scale: 1 + .45 * _pulse.value,
                    child: CustomPaint(
                      painter: _HexRingPainter(
                        lime.withValues(alpha: .6 * (1 - _pulse.value)),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: AnimatedScale(
                scale: selected ? 1.12 : 1,
                duration: const Duration(milliseconds: 160),
                child: badge,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The racket an event asks for, by its series, and whether the one in
  /// hand is good enough.
  Widget _racketNeed(int tier, bool won) {
    final ok = won || s.p.numAt('racket') >= tier;
    final series = s.items
        .firstWhere((i) => i['category'] == 'Racket' && i['tier'] == tier)
        .str('name')
        .split(' ')
        .first;
    final color = ok ? lime : const Color(0xffffbf68);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Row(
        children: [
          Icon(Icons.sports_tennis_rounded, size: 12, color: color),
          const SizedBox(width: 5),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: _fit(
                Row(
                  spacing: 5,
                  children: [
                    const _T(
                      'Racket needed',
                      style: TextStyle(fontSize: 10.5, color: _muted),
                    ),
                    _T(
                      '$series or better',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Icon(
            ok ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            size: 14,
            color: color,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- Card

  Widget _card(int id) {
    final row = s.chapters[id - 1];
    final won = id <= done, next = id == done + 1;
    final a = _acts[actOf(id)];
    final metal = _metals[actOf(id)];
    final e = eventOf(id);
    final accent = next ? lime : (won ? _gold : _muted);
    final goal = won
        ? 'You won this title'
        : id == _lastChapter
        ? 'Win the title to finish the road'
        : 'Win the title to unlock milestone ${id + 1}';

    Widget stat(IconData icon, String label, String value) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 11, color: metal[0].withAlpha(200)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _tr(label),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: const TextStyle(fontSize: 10, color: _muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 1),
            Text(
              value,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.fade,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w900,
                color: white,
              ),
            ),
          ],
        ),
      ),
    );
    const rule = Color(0x264ea8df);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xf7163352), Color(0xf2091729)],
        ),
        shape: _cut.copyWith(
          side: BorderSide(color: accent.withAlpha(next ? 200 : 110)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Everything above the button; shrinks only when it cannot fit.
          Expanded(
            child: LayoutBuilder(
              builder: (_, c) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: c.maxWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header: act plate, act title, status and milestone count.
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
                                  glow: next ? metal[0] : null,
                                  selected: false,
                                ),
                                child: Center(
                                  child: Text(
                                    a.numeral,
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
                                    '${_tr('Act')} ${a.numeral}'.toUpperCase(),
                                    maxLines: 1,
                                    softWrap: false,
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.6,
                                      color: metal[0].withAlpha(210),
                                    ),
                                  ),
                                  Text(
                                    _tr(a.title).toUpperCase(),
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.fade,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      height: 1.15,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                      letterSpacing: .4,
                                      color: white,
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: next ? lime : accent.withAlpha(40),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    _tr(
                                      next
                                          ? 'Up next'
                                          : (won ? 'Won' : 'Locked'),
                                    ).toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: .6,
                                      color: next ? navy : accent,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text:
                                            '${_tr('Milestone').toUpperCase()} ',
                                        style: const TextStyle(
                                          fontSize: 8,
                                          letterSpacing: 1,
                                          color: _muted,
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
                                        style: TextStyle(
                                          fontSize: 9,
                                          color: _muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    height: 1.1,
                                  ),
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
                      // Showcase: the cup on a lit stand.
                      // Room above the cup so it clears the header rule.
                      SizedBox(
                        height: 66,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    center: const Alignment(0, .35),
                                    radius: .75,
                                    colors: [
                                      metal[1].withAlpha(won || next ? 90 : 40),
                                      metal[2].withAlpha(0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 2,
                              child: Center(
                                child: Container(
                                  width: 96,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(48),
                                    gradient: RadialGradient(
                                      colors: [
                                        metal[0].withAlpha(
                                          won || next ? 70 : 30,
                                        ),
                                        metal[1].withAlpha(0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 12,
                              bottom: 6,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _showCup(
                                  context,
                                  trophyOf(id),
                                  nameOf(id),
                                  won ? 'Champion' : 'Milestone $id',
                                  won: won,
                                ),
                                child: TrophyView(
                                  trophyOf(id),
                                  dim: !won && !next,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Column(
                          children: [
                            Text(
                              nameOf(id),
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                height: 1.12,
                                fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic,
                                color: white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _tr(row.str('title')),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontStyle: FontStyle.italic,
                                color: _muted,
                              ),
                            ),
                            const SizedBox(height: 5),
                            // Goal as a quiet chip.
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withAlpha(24),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: accent.withAlpha(70)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    won
                                        ? Icons.emoji_events_rounded
                                        : Icons.flag_rounded,
                                    size: 12,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      _tr(goal),
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: accent == _muted
                                            ? white
                                            : accent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (e != null)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: const Color(0x330a1626),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: rule),
                          ),
                          child: Column(
                            children: [
                              IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    stat(
                                      Icons.stadium_rounded,
                                      'Event level',
                                      _tr(_tierLabel(e.str('tier'))),
                                    ),
                                    const VerticalDivider(
                                      width: 1,
                                      color: rule,
                                    ),
                                    stat(
                                      Icons.confirmation_number_rounded,
                                      'Entry fee',
                                      s.cost(e) == 0
                                          ? _tr('Free')
                                          : '\$${s.cost(e)}',
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(height: 1, color: rule),
                              IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    stat(
                                      Icons.emoji_events_rounded,
                                      'Prize',
                                      usd(e['prize']),
                                    ),
                                    const VerticalDivider(
                                      width: 1,
                                      color: rule,
                                    ),
                                    stat(
                                      Icons.workspace_premium_rounded,
                                      'Milestone bonus',
                                      '\$${row['bonus']}',
                                    ),
                                  ],
                                ),
                              ),
                              if (e.numAt('racket') > 0) ...[
                                const Divider(height: 1, color: rule),
                                _racketNeed(e.numAt('racket').toInt(), won),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: next
                ? SizedBox(
                    height: 62,
                    // The same button as the Calendar's next milestone.
                    child: widget.action(id),
                  )
                : SizedBox(
                    height: 40,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          won
                              ? Icons.verified_rounded
                              : Icons.lock_outline_rounded,
                          size: 14,
                          color: accent,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _tr(
                              won
                                  ? 'You won this title'
                                  : 'Win the earlier milestones first',
                            ),
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Pointy-top hexagon filling [r], its corners softly rounded.
Path _hex(Rect r) {
  final c = r.center, rad = r.shortestSide / 2;
  final v = [
    for (int i = 0; i < 6; i++)
      c + Offset(cos(pi / 3 * i - pi / 2), sin(pi / 3 * i - pi / 2)) * rad,
  ];
  final round = rad * .2; // Distance from each corner where the curve starts.
  Offset toward(Offset from, Offset to) =>
      from + (to - from) / (to - from).distance * round;
  final start = Offset.lerp(v[0], v[1], .5)!;
  final p = Path()..moveTo(start.dx, start.dy);
  for (int i = 1; i <= 6; i++) {
    final corner = v[i % 6];
    final a = toward(corner, v[i - 1]), b = toward(corner, v[(i + 1) % 6]);
    p
      ..lineTo(a.dx, a.dy)
      ..quadraticBezierTo(corner.dx, corner.dy, b.dx, b.dy);
  }
  return p..close();
}

Shader _metalShader(List<Color> m, Rect r, [int alpha = 255]) => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [for (final c in m) c.withAlpha(alpha)],
  stops: const [0, .5, 1],
).createShader(r);

/// Act regions as dark panels lit in their tier's metal, each with a large
/// faded crest, and the road: gold where travelled, dashed ahead.
class _MapPainter extends CustomPainter {
  final List<List<Rect>> regions;
  final List<bool> locked;
  final int active;
  final List<Offset> points;
  final List<List<Trophy>> trophies; // Last cup of each act block.
  final int done;
  final double turn; // How far the road swings out at a row's end.
  _MapPainter({
    required this.regions,
    required this.trophies,
    required this.locked,
    required this.active,
    required this.points,
    required this.done,
    required this.turn,
  }) : super(repaint: _CupArt.news);

  @override
  void paint(Canvas canvas, Size size) {
    // Arena light falling from the top of the map.
    for (final x in [.2, .55, .85]) {
      final o = Offset(size.width * x, -size.height * .1);
      canvas.drawCircle(
        o,
        size.height * .7,
        Paint()
          ..shader = RadialGradient(
            colors: [const Color(0x169ec9ee), const Color(0x009ec9ee)],
          ).createShader(Rect.fromCircle(center: o, radius: size.height * .7)),
      );
    }

    for (final (i, rects) in regions.indexed) {
      final metal = _metals[i];
      final off = locked[i];
      for (final (n, r) in rects.indexed) {
        final rr = RRect.fromRectAndRadius(r, const Radius.circular(10));
        if (i == active) {
          canvas.drawRRect(
            rr,
            Paint()
              ..color = metal[1].withAlpha(90)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
          );
        }
        canvas.drawRRect(rr, Paint()..color = const Color(0xff0c1b2c));
        // Tier light from the top-left corner.
        canvas.drawRRect(
          rr,
          Paint()
            ..shader = RadialGradient(
              center: Alignment.topLeft,
              radius: 1.4,
              colors: [
                metal[1].withAlpha(off ? 40 : 85),
                metal[2].withAlpha(off ? 12 : 30),
                const Color(0x00000000),
              ],
              stops: const [0, .55, 1],
            ).createShader(r),
        );
        // The act's final cup, large and faded, on its first block.
        {
          canvas.save();
          canvas.clipRRect(rr);
          final h = r.height * 1.1;
          final cup = Rect.fromLTWH(r.right - h * .85, r.top + 4, h * .8, h);
          canvas.saveLayer(
            cup,
            Paint()..color = Color.fromARGB(off ? 26 : 46, 0, 0, 0),
          );
          paintTrophy(canvas, cup, trophies[i][n], dim: off);
          canvas.restore();
          canvas.restore();
        }
        // Metallic rim.
        canvas.drawRRect(
          rr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = i == active ? 1.8 : 1.2
            ..shader = _metalShader(metal, r, off ? 110 : 255),
        );
      }
    }

    Path leg(int i) {
      final a = points[i], b = points[i + 1];
      final path = Path()..moveTo(a.dx, a.dy);
      if ((a.dy - b.dy).abs() < 1) {
        path.lineTo(b.dx, b.dy);
      } else {
        // U-turn at the end of a row, bulging outward.
        final out = a.dx > size.width / 2 ? turn : -turn;
        path.cubicTo(a.dx + out, a.dy, b.dx + out, b.dy, b.dx, b.dy);
      }
      return path;
    }

    for (int i = 0; i + 1 < points.length; i++) {
      final path = leg(i);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..color = const Color(0x99040a12),
      );
      if (i + 1 <= done) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..color = _gold.withAlpha(70)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round
            ..color = _gold,
        );
      } else {
        final dash = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = const Color(0x80b9cde0);
        for (final m in path.computeMetrics()) {
          for (double d = 2; d < m.length; d += 8) {
            canvas.drawPath(m.extractPath(d, min(d + 3, m.length)), dash);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.done != done || old.points.first != points.first || old.turn != turn;
}

/// Milestone badge: a hexagon with a metal fill, a light edge and a sheen.
class _HexPainter extends CustomPainter {
  final List<Color> fill;
  final Color edge;
  final Color? glow;
  final bool selected;
  const _HexPainter({
    required this.fill,
    required this.edge,
    required this.glow,
    required this.selected,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final hex = _hex(r);
    if (glow != null) {
      canvas.drawPath(
        hex,
        Paint()
          ..color = glow!.withAlpha(110)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    canvas.drawShadow(hex, Colors.black, 3, false);
    // Lower rim, a couple of pixels of edge that give the badge thickness.
    canvas.drawPath(
      hex.shift(Offset(0, size.height * .07)),
      Paint()..color = Color.lerp(fill.last, Colors.black, .45)!,
    );
    canvas.drawPath(hex, Paint()..shader = _metalShader(fill, r));
    // Upper sheen.
    canvas.save();
    canvas.clipPath(hex);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * .45),
      Paint()..color = white.withAlpha(28),
    );
    canvas.restore();
    canvas.drawPath(
      hex,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = edge,
    );
    if (selected) {
      canvas.drawPath(
        _hex(r.inflate(4.5)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = white.withAlpha(230),
      );
    }
  }

  @override
  bool shouldRepaint(_HexPainter old) =>
      old.fill != fill ||
      old.edge != edge ||
      old.glow != glow ||
      old.selected != selected;
}

class _HexRingPainter extends CustomPainter {
  final Color color;
  const _HexRingPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    _hex(Offset.zero & size),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color,
  );

  @override
  bool shouldRepaint(_HexRingPainter old) => old.color != color;
}
