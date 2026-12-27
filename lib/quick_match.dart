part of 'main.dart';

/// Exhibition loadout, independent of any save slot or shop purchases.
class _QuickMatch extends Match {
  _QuickMatch(super.sound);

  // Tier 7 Solstice: Aero Force, Glide Endure, Chevron Endure, Wrap Endure.
  // Keep this preset usable on web, where the career database isn't loaded.
  static const Outfit outfit = {
    'Racket': (base: 0x101522, trim: 0xd8fe50, shape: 'Aero', detail: 4),
    'Shoes': (base: 0x101522, trim: 0xd8fe50, shape: 'Glide', detail: 7),
    'Kit': (base: 0x101522, trim: 0xd8fe50, shape: 'Chevron', detail: 8),
    'Accessory': (base: 0x101522, trim: 0xd8fe50, shape: 'Wrap', detail: 9),
  };

  @override
  int get _powerBonus => 13;
  @override
  int get _accuracyBonus => 13;
  @override
  int get bottleRecovery => 50;

  @override
  void setup() {
    super.setup();
    // Max training and endurance give 100 stamina. Fatigue within the
    // rally still applies, including the normal cost of consecutive jumps.
    me.effortScale = 1 - .007 * 50;
    me.speedScale = 1 + .007 * 12;
  }

  @override
  double openingEnergy(Player p, int played) =>
      p == me ? 100 : super.openingEnergy(p, played);
}

/// The career player shown on the Quick Match setup.
typedef QuickProfile = ({
  String name,
  String nation,
  int rank,
  int best,
  int points,
  bool left,
});

class _QuickSetup extends StatelessWidget {
  const _QuickSetup({
    required this.level,
    required this.mode,
    required this.woman,
    required this.onLevel,
    required this.onMode,
    required this.onWoman,
    required this.start,
    required this.exit,
    this.me,
  });

  final int level;
  final MatchMode mode;
  final bool woman;
  final ValueChanged<int> onLevel;
  final ValueChanged<MatchMode> onMode;
  final ValueChanged<bool> onWoman;
  final VoidCallback start, exit;
  // Null without a career: the card then shows a guest.
  final QuickProfile? me;

  static const _doubles = [MatchMode.men, MatchMode.women, MatchMode.mixed];
  static const _orange = Color(0xffffa94d);

  bool get _single => mode == MatchMode.singles;

  /// A round arrow that steps a setting.
  Widget _arrow(IconData icon, VoidCallback? tap) => Material(
    color: Colors.transparent,
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: tap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: tap == null
                ? const Color(0x224ea8df)
                : const Color(0x664ea8df),
          ),
        ),
        child: Icon(
          icon,
          size: 20,
          color: tap == null ? const Color(0x444ea8df) : _ice,
        ),
      ),
    ),
  );

  /// One settings line: its name on the left, a stepper on the right.
  /// A disabled line keeps its place so the panel never jumps.
  Widget _line(
    String label,
    Widget value, {
    VoidCallback? back,
    VoidCallback? next,
    int count = 0,
    int at = 0,
  }) {
    final off = back == null && next == null;
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: off ? const Color(0x0dffffff) : const Color(0x1a4ea8df),
        border: Border.all(
          color: off ? const Color(0x114ea8df) : const Color(0x334ea8df),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: _caption(label, off ? const Color(0x664ea8df) : _aqua),
          ),
          _arrow(Icons.chevron_left_rounded, back),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                Opacity(opacity: off ? .35 : 1, child: value),
                // Where this choice sits among the others.
                if (count > 1)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 3,
                    children: [
                      for (var i = 0; i < count; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: i == at ? 12 : 4,
                          height: 3,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            color: i == at ? lime : const Color(0x444ea8df),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          _arrow(Icons.chevron_right_rounded, next),
        ],
      ),
    );
  }

  Widget _value(String text, {IconData? icon, Color color = white}) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      if (icon != null) Icon(icon, size: 17, color: color),
      _T(
        text,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          color: color,
        ),
      ),
    ],
  );

  /// Singles or doubles, as one switch with a sliding light.
  Widget _switch() => Container(
    height: 44,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      color: const Color(0x66061120),
      border: Border.all(color: const Color(0x334ea8df)),
    ),
    child: Stack(
      children: [
        AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: _single ? Alignment.centerLeft : Alignment.centerRight,
          child: FractionallySizedBox(
            widthFactor: .5,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                // A soft light blue, so lime stays the colour of the start.
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xffa9e4ff), Color(0xff7cc8f0)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xff7cc8f0).withAlpha(70),
                    blurRadius: 12,
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: Row(
            children: [
              for (final (single, icon, name, sub) in [
                (true, Icons.person_rounded, 'Singles', '1 V 1'),
                (false, Icons.people_alt_rounded, 'Doubles', '2 V 2'),
              ])
                Expanded(
                  child: Semantics(
                    selected: _single == single,
                    button: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => single
                          ? onMode(MatchMode.singles)
                          : _single
                          ? onMode(MatchMode.men)
                          : null,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 6,
                        children: [
                          Icon(
                            icon,
                            size: 19,
                            color: _single == single ? navy : _muted,
                          ),
                          _T(
                            name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              color: _single == single ? navy : _ice,
                            ),
                          ),
                          Text(
                            sub,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: .6,
                              color: _single == single
                                  ? navy.withAlpha(160)
                                  : _muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  /// Back to the main menu: a small capsule with the arrow in its own
  /// ring, like the setup's steppers.
  Widget _backButton() => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: exit,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        padding: const EdgeInsets.fromLTRB(3, 3, 11, 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: const Color(0x334ea8df),
          border: Border.all(color: const Color(0x664ea8df)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 7,
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xff0b1a2e),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                size: 14,
                color: _ice,
              ),
            ),
            _T(
              'Main menu',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: _ice,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// The player's own card, an ID in the ranking style: avatar and name,
  /// then the world rank in large lime type, then best rank and points.
  Widget _playerCard() {
    final p = me;
    Widget stat(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 1,
        children: [
          _T(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 9.5, color: _muted),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              color: _ice,
            ),
          ),
        ],
      ),
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: const Color(0x66061120),
        border: Border.all(color: lime.withAlpha(70)),
      ),
      child: Stack(
        children: [
          // The court, faint behind the card.
          const Positioned.fill(
            child: Opacity(
              opacity: .7,
              child: CustomPaint(painter: _CourtLines()),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(height: 3, color: lime),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: LayoutBuilder(
                    builder: (context, box) => FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: box.maxWidth,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                // Avatar with the flag pinned to it.
                                SizedBox(
                                  width: 46,
                                  height: 46,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: const Color(0xff0b1a2e),
                                          border: Border.all(
                                            color: lime,
                                            width: 2,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: lime.withAlpha(70),
                                              blurRadius: 12,
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          _single
                                              ? Icons.person_rounded
                                              : Icons.people_alt_rounded,
                                          color: lime,
                                          size: 22,
                                        ),
                                      ),
                                      if (p != null)
                                        Positioned(
                                          right: 0,
                                          bottom: 0,
                                          child: Text(
                                            _flag(p.nation),
                                            style: const TextStyle(
                                              fontSize: 15,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: 2,
                                    children: [
                                      p == null
                                          ? _T(
                                              'Player',
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w900,
                                                color: white,
                                              ),
                                            )
                                          : Text(
                                              p.name.toUpperCase(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: .6,
                                                color: white,
                                              ),
                                            ),
                                      Row(
                                        spacing: 5,
                                        children: [
                                          if (p != null) ...[
                                            Text(
                                              p.nation,
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w900,
                                                color: _aqua,
                                              ),
                                            ),
                                            _T(
                                              p.left
                                                  ? 'Left-handed'
                                                  : 'Right-handed',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: _muted,
                                              ),
                                            ),
                                          ] else
                                            _T(
                                              'Guest',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: _muted,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            // The rank, the card's headline.
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  p == null ? '#–' : '#${p.rank}',
                                  style: TextStyle(
                                    fontSize: 34,
                                    height: 1,
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                    color: lime,
                                    shadows: [
                                      Shadow(
                                        color: lime.withAlpha(80),
                                        blurRadius: 14,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 3),
                                    child: _fit(_caption('WORLD', _muted)),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Container(
                              height: 1,
                              color: const Color(0x334ea8df),
                            ),
                            const SizedBox(height: 7),
                            Row(
                              children: [
                                stat(
                                  'Career best',
                                  p == null ? '–' : '#${p.best}',
                                ),
                                stat(
                                  'Points',
                                  p == null ? '–' : _grouped(p.points),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Two plain strengths per level, shown as tags.
  static const _strengths = [
    ['Slow tempo', 'Few smashes'],
    ['Quick feet', 'Punishes short lifts'],
    ['Heavy smash', 'Few errors'],
    ['Top speed', 'No free points'],
  ];

  /// One trait as a bar, scaled between the easiest and hardest opponent.
  Widget _trait(String name, double Function(_Difficulty d) of, bool low) {
    final values = [for (final d in difficulties) of(d)];
    final lo = values.reduce(min), hi = values.reduce(max);
    var t = hi == lo ? 1.0 : (of(difficulties[level]) - lo) / (hi - lo);
    if (low) t = 1 - t;
    return Row(
      spacing: 8,
      children: [
        SizedBox(
          width: 74,
          child: _T(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, color: _muted),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Stack(
              children: [
                Container(height: 6, color: const Color(0x224ea8df)),
                AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  widthFactor: .3 + .7 * t,
                  child: Container(
                    height: 6,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xffff8a8a), Color(0xffff5a5a)],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// The opponent each level stands for, taken from the career world
  /// ranking: #10, #5, #2 and #1, men's or women's.
  static const _rivals = {
    false: [
      (
        rank: 10,
        name: 'Ren Ono',
        nation: 'JP',
        points: 70990,
        style: 'Rush',
        left: true,
        height: 163,
      ),
      (
        rank: 5,
        name: 'Rune Lund',
        nation: 'DK',
        points: 84830,
        style: 'Deceiver',
        left: true,
        height: 165,
      ),
      (
        rank: 2,
        name: 'Cal West',
        nation: 'AU',
        points: 90480,
        style: 'AllRound',
        left: false,
        height: 166,
      ),
      (
        rank: 1,
        name: 'Tao Qin',
        nation: 'CN',
        points: 93400,
        style: 'Counter',
        left: false,
        height: 178,
      ),
    ],
    true: [
      (
        rank: 10,
        name: 'Aki Ono',
        nation: 'JP',
        points: 67000,
        style: 'AllRound',
        left: false,
        height: 171,
      ),
      (
        rank: 5,
        name: 'Lou Legrand',
        nation: 'FR',
        points: 77920,
        style: 'Sculptor',
        left: false,
        height: 185,
      ),
      (
        rank: 2,
        name: 'Meera Jain',
        nation: 'IN',
        points: 104890,
        style: 'AllRound',
        left: false,
        height: 165,
      ),
      (
        rank: 1,
        name: 'Erin Brooks',
        nation: 'AU',
        points: 119290,
        style: 'Counter',
        left: false,
        height: 181,
      ),
    ],
  };

  /// The rival's profile, in the manner of a world ranking card: rank,
  /// name and facts, then how the level plays. It shows what fits.
  Widget _profile() => LayoutBuilder(
    builder: (context, box) {
      if (box.maxHeight < 44) return const SizedBox.shrink();
      final r = _rivals[mode == MatchMode.women]![level];
      final medal = switch (r.rank) {
        1 => _gold,
        2 => const Color(0xffd7e2ec),
        _ => _aqua,
      };
      final full = box.maxHeight >= 96;
      Widget fact(String text) => _T(
        text,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: _muted,
        ),
      );
      const dot = Text('·', style: TextStyle(color: _muted, fontSize: 10.5));
      return Container(
        padding: const EdgeInsets.fromLTRB(0, 8, 12, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xff16304b), Color(0xff0d1d31)],
          ),
          border: Border.all(color: const Color(0x334ea8df)),
        ),
        child: LayoutBuilder(
          builder: (context, inner) => FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: inner.maxWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 9,
                children: [
                  Row(
                    children: [
                      // The rank block, edged in the medal colour.
                      Container(
                        width: 70,
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(color: medal, width: 3),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '#${r.rank}',
                              style: TextStyle(
                                fontSize: 28,
                                height: 1,
                                fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic,
                                color: medal,
                              ),
                            ),
                            const SizedBox(height: 3),
                            _T(
                              'WORLD',
                              style: const TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1,
                                color: _muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: const Color(0x334ea8df),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 3,
                          children: [
                            Row(
                              spacing: 7,
                              children: [
                                Text(
                                  _flag(r.nation),
                                  style: const TextStyle(fontSize: 16),
                                ),
                                Flexible(
                                  child: Text(
                                    r.name.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: .6,
                                      color: white,
                                    ),
                                  ),
                                ),
                                Text(
                                  r.nation,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: _aqua,
                                  ),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 5,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                fact(
                                  r.style == 'AllRound' ? 'All-round' : r.style,
                                ),
                                dot,
                                fact(r.left ? 'Left-handed' : 'Right-handed'),
                                dot,
                                Text(
                                  '${r.height} cm',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: _muted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Ranking points, right aligned like a ranking table.
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _grouped(r.points),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              color: _ice,
                            ),
                          ),
                          _T(
                            'Points',
                            style: const TextStyle(fontSize: 9, color: _muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (full)
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Column(
                        spacing: 7,
                        children: [
                          Row(
                            spacing: 16,
                            children: [
                              Expanded(
                                child: _trait('Speed', (d) => d.speed, false),
                              ),
                              Expanded(
                                child: _trait(
                                  'Reflexes',
                                  (d) => d.reaction,
                                  true,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            spacing: 16,
                            children: [
                              Expanded(
                                child: _trait('Power', (d) => d.pace, true),
                              ),
                              Expanded(
                                child: _trait(
                                  'Accuracy',
                                  (d) => d.accuracy,
                                  false,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  /// The start, on the right of the report: read it, then play.
  Widget _startButton() => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(9),
      boxShadow: [BoxShadow(color: lime.withAlpha(90), blurRadius: 16)],
    ),
    child: FilledButton(
      onPressed: start,
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        backgroundColor: lime,
        foregroundColor: navy,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      child: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            _T(
              'Start Match',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
              ),
            ),
            Icon(Icons.play_arrow_rounded, size: 24),
          ],
        ),
      ),
    ),
  );

  static const _launchHeight = 66.0;

  /// The bottom card, always the same height: the rival's strengths on
  /// the left, the start on the right.
  Widget _launch() => Container(
    height: _launchHeight,
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      color: const Color(0x1a4ea8df),
      border: Border.all(color: const Color(0x334ea8df)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 6),
            child: LayoutBuilder(
              // Scaled down if a longer translation needs more room.
              builder: (context, inner) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      _caption('STRENGTHS', _muted),
                      Row(
                        spacing: 5,
                        children: [
                          for (final tag in _strengths[level])
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(5),
                                color: const Color(0x1fff8a8a),
                                border: Border.all(
                                  color: const Color(0x55ff8a8a),
                                ),
                              ),
                              child: _T(
                                tag,
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xffffb0b0),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 150, child: _startButton()),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final at = _doubles.indexOf(mode);
    void stepDoubles(int by) => onMode(_doubles[(at + by) % 3]);
    void stepLevel(int by) => onLevel((level + by) % difficulties.length);
    final mixed = mode == MatchMode.mixed;
    return ColoredBox(
      color: const Color(0xb3020b19),
      child: SafeArea(
        minimum: const EdgeInsets.all(8),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 640,
              height: 352,
              child: Stack(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // The player's side: title, their card and the loadout.
                      Container(
                        width: 236,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        decoration: const ShapeDecoration(
                          // Deep navy like the setup beside it, warmed by a
                          // faint lime light from the top corner.
                          gradient: RadialGradient(
                            center: Alignment(-1.1, -1.1),
                            radius: 1.5,
                            colors: [
                              Color(0xff23402f),
                              Color(0xff112338),
                              Color(0xff0a1628),
                            ],
                            stops: [0, .42, 1],
                          ),
                          shape: BeveledRectangleBorder(
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(16),
                            ),
                            side: BorderSide(color: Color(0x664ea8df)),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!kIsWeb) _backButton(),
                            const SizedBox(height: 6),
                            Row(
                              spacing: 6,
                              children: [
                                const Icon(
                                  Icons.sports_esports_rounded,
                                  color: lime,
                                  size: 18,
                                ),
                                _caption('EXHIBITION · OFFLINE', lime),
                              ],
                            ),
                            // Room above for stacked Vietnamese marks (Ấ, Ầ).
                            const SizedBox(height: 8),
                            _heading('QUICK MATCH', 30),
                            const SizedBox(height: 10),
                            Expanded(child: _playerCard()),
                            const SizedBox(height: 10),
                            // The fixed exhibition loadout.
                            for (final (icon, text, color) in [
                              (Icons.trending_up_rounded, 'Max form', lime),
                              (Icons.bolt_rounded, '100 stamina', _orange),
                              (
                                Icons.diamond_rounded,
                                'Mythic gear',
                                const Color(0xffc99bff),
                              ),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Row(
                                  spacing: 7,
                                  children: [
                                    Icon(icon, size: 14, color: color),
                                    _T(
                                      text,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: color,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      // The settings, then the start.
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          decoration: const ShapeDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xf7172f4a), Color(0xf709172b)],
                            ),
                            shape: BeveledRectangleBorder(
                              borderRadius: BorderRadius.only(
                                bottomRight: Radius.circular(16),
                              ),
                              side: BorderSide(color: Color(0x664ea8df)),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 8,
                            children: [
                              _caption('MATCH SETUP', _muted),
                              _switch(),
                              // Only what applies: the doubles type in doubles,
                              // the side to play in mixed.
                              if (!_single)
                                _line(
                                  'DOUBLES',
                                  _value(
                                    mode.title,
                                    icon: switch (mode) {
                                      MatchMode.men => Icons.man_rounded,
                                      MatchMode.women => Icons.woman_rounded,
                                      _ => Icons.wc_rounded,
                                    },
                                  ),
                                  back: () => stepDoubles(2),
                                  next: () => stepDoubles(1),
                                  count: 3,
                                  at: at,
                                ),
                              if (mixed)
                                _line(
                                  'PLAY AS',
                                  _value(
                                    woman ? 'Woman' : 'Man',
                                    icon: woman
                                        ? Icons.woman_rounded
                                        : Icons.man_rounded,
                                  ),
                                  back: () => onWoman(!woman),
                                  next: () => onWoman(!woman),
                                  count: 2,
                                  at: woman ? 1 : 0,
                                ),
                              _line(
                                'OPPONENT',
                                _value(
                                  difficulties[level].name,
                                  icon: Icons.smart_toy_rounded,
                                  color: const Color(0xffff8a8a),
                                ),
                                back: () => stepLevel(difficulties.length - 1),
                                next: () => stepLevel(1),
                                count: difficulties.length,
                                at: level,
                              ),
                              // The rival in the middle, as much as fits; the
                              // start always at the bottom, at one height.
                              Expanded(child: _profile()),
                              _launch(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  // VS, pinned on the seam between the two sides.
                  Positioned(
                    // Small enough to sit in the 32 gap between the cards.
                    left: 236 - 13,
                    top: 352 / 2 - 13,
                    child: Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xff0b1a2e),
                        border: Border.all(color: const Color(0x884ea8df)),
                        boxShadow: const [
                          BoxShadow(color: Color(0x99000000), blurRadius: 6),
                        ],
                      ),
                      child: ShaderMask(
                        shaderCallback: (r) => const LinearGradient(
                          colors: [lime, Color(0xffff6b6b)],
                        ).createShader(r),
                        child: const Text(
                          'VS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            color: white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A badminton court in faint lines, lying across the matchup: one side
/// for the player, the net behind the VS, the other side for the CPU.
class _CourtLines extends CustomPainter {
  const _CourtLines();

  @override
  void paint(Canvas canvas, Size size) {
    // Real proportions: 13.4 m long, 6.1 m wide.
    final w = min(size.width * .98, size.height * .98 / .455);
    final h = w * .455;
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: w,
      height: h,
    );
    Offset at(double x, double y) =>
        Offset(rect.left + x * w, rect.top + y * h);
    final line = Paint()
      ..color = const Color(0x22d4ff3f)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    void seg(double x1, double y1, double x2, double y2) =>
        canvas.drawLine(at(x1, y1), at(x2, y2), line);
    canvas.drawRect(rect, line);
    // Singles side lines, long and short service lines, centre lines.
    seg(0, .075, 1, .075);
    seg(0, .925, 1, .925);
    for (final x in [.057, .352, .648, .943]) {
      seg(x, 0, x, 1);
    }
    seg(0, .5, .352, .5);
    seg(.648, .5, 1, .5);
    // The net, a little brighter and past the side lines.
    canvas.drawLine(
      at(.5, -.08),
      at(.5, 1.08),
      Paint()
        ..color = const Color(0x55d4ff3f)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_CourtLines old) => false;
}
