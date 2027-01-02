part of 'main.dart';

Color _energyColor(double energy) => energy > 50
    ? const Color(0xff51edb4)
    : energy > 25
    ? const Color(0xffffcc55)
    : const Color(0xffff6654);

enum _Glyph {
  left,
  right,
  clear,
  drop,
  drive,
  smash,
  kill,
  trick,
  pause,
  sound,
  mute,
}

/// Top-centre plate: which event and which stage of it is being played.
/// Two short rows keep it narrow, clear of the umpires on either side.
/// Keeps what it built, and its drawing, until [token] changes. While a shot
/// charges the match rebuilds its controls every frame; only the button that
/// is charging has to follow. The token holds all that [make] reads.
class _Kept extends StatefulWidget {
  const _Kept(this.token, this.make);
  final Object token;
  final Widget Function() make;
  @override
  State<_Kept> createState() => _KeptState();
}

class _KeptState extends State<_Kept> {
  Widget? _child;

  @override
  void didUpdateWidget(_Kept old) {
    super.didUpdateWidget(old);
    if (old.token != widget.token) _child = null;
  }

  @override
  void reassemble() {
    super.reassemble();
    _child = null;
  }

  @override
  Widget build(BuildContext context) =>
      _child ??= RepaintBoundary(child: widget.make());
}

class SetIndicator extends StatelessWidget {
  const SetIndicator({super.key, required this.game, required this.scale});
  final Match game;
  final double scale;

  static const _gold = Color(0xffffd36b);

  @override
  Widget build(BuildContext context) {
    final g = game;
    final career = g is _CareerMatch;
    final event = career
        ? (g.season.event?.str('name') ?? 'Career match')
        : 'Quick match';
    final stage = career
        ? g.season.round
        : '${g.mode.title} • ${difficulties[g.level].name}';
    final title = career && stage == 'Final';
    final accent = title ? _gold : lime;
    return IgnorePointer(
      // Between the top of the screen and the far edge of the mat, never on
      // the court. The top inset is ignored: it would push the sign down, and
      // in landscape the notch is at a side.
      child: LayoutBuilder(
        builder: (context, box) {
          final view = g.crowd.venue.event;
          final strip = CourtCamera(
            box.maxWidth,
            box.maxHeight,
            distance: view.distance,
            pitch: view.pitch,
          ).project(const P(0, CourtCamera.matEnd)).y;
          final gap = 4 * scale;
          return Align(
            alignment: Alignment.topCenter,
            child: Container(
              height: strip,
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(vertical: gap),
              child: Semantics(
                label: '$event, $stage',
                excludeSemantics: true,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 160 * scale,
                    maxHeight: 44 * scale,
                  ),
                  child: FittedBox(
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 150),
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xf2163050), Color(0xf5081627)],
                        ),
                        border: Border.all(color: const Color(0x554ea8df)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x88000000),
                            blurRadius: 12,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            event.toUpperCase(),
                            maxLines: 1,
                            textScaler: TextScaler.noScaling,
                            style: const TextStyle(
                              color: Color(0xff7fc4ee),
                              fontSize: 10,
                              height: 1.2,
                              letterSpacing: 1.6,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (title) ...[
                                const Icon(
                                  Icons.emoji_events_rounded,
                                  size: 15,
                                  color: _gold,
                                ),
                                const SizedBox(width: 5),
                              ],
                              Text(
                                stage.toUpperCase(),
                                maxLines: 1,
                                textScaler: TextScaler.noScaling,
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 16,
                                  height: 1.1,
                                  letterSpacing: 1.4,
                                  fontWeight: FontWeight.w900,
                                  shadows: [
                                    Shadow(
                                      color: accent.withAlpha(90),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 26,
                            height: 2,
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(1),
                              boxShadow: [
                                BoxShadow(
                                  color: accent.withAlpha(140),
                                  blurRadius: 5,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A short frosted note over the court after each rally: who took the
/// point, why, the score, and a game or match point warning.
class _PointBanner extends StatelessWidget {
  const _PointBanner({required this.game, required this.frames});
  final Match game;
  final Listenable frames;

  static const _show = 1.85, _fadeIn = .18, _fadeOut = .35;
  static bool _gamePoint(int x, int y) =>
      (x + 1 >= 15 && x + 1 - y >= 2) || x + 1 == 21;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: frames,
    builder: (context, _) {
      final g = game;
      final t = g.clock - g.pointAt;
      if (g.live || g.setFinished || t < 0 || t > _show) {
        return const SizedBox.shrink();
      }
      final shown = min(
        (t / _fadeIn).clamp(0.0, 1.0),
        ((_show - t) / _fadeOut).clamp(0.0, 1.0),
      );
      final ease = Curves.easeOutCubic.transform(shown);
      return IgnorePointer(
        child: Align(
          alignment: const Alignment(0, -.3),
          child: Opacity(
            opacity: ease,
            child: Transform.translate(
              offset: Offset(0, 8 * (1 - ease)),
              child: Transform.scale(scale: .94 + .06 * ease, child: _card(g)),
            ),
          ),
        ),
      );
    },
  );

  Widget _card(Match g) {
    final won = g.lastPointWon;
    final team = won ? Colors.blueAccent : _rivalSide;
    final headline = won
        ? 'YOU SCORE'
        : g.doubles && g is! _CareerMatch
        ? 'RIVALS SCORE'
        : '${MatchScoreboard._label(g, false)} SCORES';
    final reason = g.pointReason.isNotEmpty
        ? g.pointReason
        : won
        ? 'Winner'
        : 'Landed in';
    final mine = _gamePoint(g.a, g.b), theirs = _gamePoint(g.b, g.a);
    final match = mine && g.setsWon == 1 || theirs && g.setsLost == 1;
    final alert = mine || theirs
        ? (match ? 'MATCH POINT' : 'GAME POINT')
        : null;
    return Container(
      height: 30,
      padding: const EdgeInsets.only(right: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xbf163050), Color(0xcc081627)],
        ),
        border: Border.all(color: const Color(0x554ea8df)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 3,
            margin: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: team,
              borderRadius: const BorderRadius.horizontal(
                right: Radius.circular(2),
              ),
            ),
          ),
          const SizedBox(width: 7),
          Text(
            headline,
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: const TextStyle(
              color: white,
              fontSize: 9.5,
              letterSpacing: .7,
              fontWeight: FontWeight.w900,
            ),
          ),
          Container(
            width: 1,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            color: const Color(0x334ea8df),
          ),
          Text(
            reason.toUpperCase(),
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: const TextStyle(
              color: Color(0xff7fc4ee),
              fontSize: 8,
              letterSpacing: .7,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${g.a}–${g.b}',
            textScaler: TextScaler.noScaling,
            style: const TextStyle(
              color: lime,
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              fontFeatures: [ui.FontFeature.tabularFigures()],
            ),
          ),
          if (alert != null) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: lime,
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                alert,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  color: navy,
                  fontSize: 7,
                  letterSpacing: .5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class MatchScoreboard extends StatelessWidget {
  const MatchScoreboard({super.key, required this.game, this.onProfile});
  final ValueChanged<bool>? onProfile;
  final Match game;
  static const height = 112.0;
  static const _cell = 46.0;
  // Where the flags begin, and the names after them.
  static const _edge = 12.0, _inset = _edge + 27 + 10;
  static const _muted = Color(0xff9aafc1);
  static const _nameStyle = TextStyle(
    color: white,
    fontSize: 13,
    fontWeight: FontWeight.w800,
    letterSpacing: .3,
  );

  static String _label(Match game, bool human) => game is _CareerMatch
      ? (human
                ? game.season.p.str('display_name')
                : game.season.rival.str('alias'))
            .toUpperCase()
      : human
      ? (game.doubles ? 'YOUR PAIR' : 'YOU')
      : (game.doubles ? 'RIVALS' : 'OPPONENT');

  /// The board grows with the longer name, so names are shown in full.
  static double widthFor(Match game) => _widths[game] ??= _measure(game);
  static final _widths = Expando<double>();
  static double _measure(Match game) {
    var text = 0.0;
    for (final human in [true, false]) {
      final painter = TextPainter(
        text: TextSpan(text: _label(game, human), style: _nameStyle),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      text = max(text, painter.width);
      painter.dispose();
    }
    return 3 * (_cell + 1) + _inset + min(text, 190).ceilToDouble() + 26;
  }

  Widget _column(int index) {
    final played = index < game.setScores.length;
    final current = !game.setFinished && index == game.setScores.length;
    final (a, b) = played ? game.setScores[index] : (game.a, game.b);
    final title = index == 2 ? 'FINAL' : 'SET ${index + 1}';
    Widget points(bool human) {
      final server = current && human == game.serving;
      final winner = played && (human ? a > b : b > a);
      final score = human ? a : b;
      return Container(
        height: 33,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: server
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xffecff7a), lime],
                )
              : current
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xff2b4560), Color(0xff1d3247)],
                )
              : null,
          boxShadow: server
              ? [BoxShadow(color: lime.withAlpha(110), blurRadius: 10)]
              : null,
        ),
        child: _T(
          played || current ? '$score' : '–',
          semanticsLabel: played || current
              ? "${human ? 'You' : 'Opponent'} $score"
              : 'Not played',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: current ? 20 : 17,
            fontWeight: current || winner ? FontWeight.w900 : FontWeight.w600,
            color: server
                ? navy
                : current || winner
                ? white
                : played
                ? _muted
                : Colors.white24,
            fontFeatures: const [ui.FontFeature.tabularFigures()],
          ),
        ),
      );
    }

    return SizedBox(
      width: _cell,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: current ? const Color(0xff253d52) : null,
              border: Border(
                bottom: BorderSide(
                  color: current ? lime : const Color(0x334ea8df),
                  width: current ? 2 : 1,
                ),
              ),
            ),
            child: _T(
              title,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                color: current ? lime : _muted,
                fontSize: 11,
                letterSpacing: .6,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          points(true),
          const SizedBox(height: 1),
          points(false),
          _clock(
            Alignment.center,
            _T(
              !played && !(current && game.setSeconds > 0)
                  ? '–'
                  : !game.timed
                  ? '–'
                  : clockOf(played ? game.setTimes[index] : game.setSeconds),
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                color: current ? lime : _muted,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                fontFeatures: const [ui.FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The foot of the board: how long each set takes, and the whole match.
  Widget _clock(Alignment at, Widget child) => Container(
    height: 23,
    alignment: at,
    decoration: const BoxDecoration(
      color: Color(0x66030a14),
      border: Border(top: BorderSide(color: Color(0x334ea8df))),
    ),
    child: child,
  );

  Widget _name(bool human) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onProfile == null ? null : () => onProfile!(human),
    child: Container(
      height: 33,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            (human ? Colors.blueAccent : _rivalSide).withAlpha(58),
            Colors.transparent,
          ],
          stops: const [0, .85],
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: _edge),
          _Flag(game.outfitOf(human ? game.me : game.cpu)['Kit']?.nation ?? ''),
          const SizedBox(width: _inset - _edge - 27),
          Expanded(
            child: Text(
              _label(game, human),
              textScaler: TextScaler.noScaling,
              style: _nameStyle,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 26,
            child: !game.setFinished && human == game.serving
                ? Semantics(
                    label: 'Serving',
                    child: Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: lime,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: lime.withAlpha(170),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : null,
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    width: widthFor(game),
    height: height,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      boxShadow: const [
        BoxShadow(
          color: Color(0x99000000),
          blurRadius: 14,
          offset: Offset(0, 4),
        ),
      ],
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xf6163050), Color(0xf8081627)],
      ),
    ),
    foregroundDecoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0x554ea8df)),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 22,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: _edge),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Color(0x334ea8df)),
                      ),
                    ),
                    child: _T(
                      game.mode.caption,
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        color: Color(0xff7fc4ee),
                        fontSize: 10,
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _name(true),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: Color(0x14ffffff),
                  ),
                  _name(false),
                  _clock(
                    Alignment.centerLeft,
                    Padding(
                      padding: const EdgeInsets.only(left: _edge),
                      child: Row(
                        spacing: 5,
                        children: [
                          const Icon(
                            Icons.timer_outlined,
                            size: 13,
                            color: Color(0xff7fc4ee),
                          ),
                          _T(
                            'MATCH',
                            textScaler: TextScaler.noScaling,
                            style: const TextStyle(
                              color: Color(0xff7fc4ee),
                              fontSize: 10,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          _T(
                            game.timed ? clockOf(game.matchSeconds) : '–',
                            textScaler: TextScaler.noScaling,
                            style: const TextStyle(
                              color: white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              fontFeatures: [ui.FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < 3; i++) ...[
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: Color(0x1fffffff),
              ),
              _column(i),
            ],
          ],
        ),
      ),
    ),
  );
}

/// The flag of a player's nation, 27 by 18, as it is sewn on the shirt.
class _Flag extends StatelessWidget {
  const _Flag(this.nation);
  final String nation;

  @override
  Widget build(BuildContext context) => Container(
    width: 27,
    height: 18,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: const Color(0xff1d3247),
      borderRadius: BorderRadius.circular(3),
      boxShadow: const [
        BoxShadow(
          color: Color(0x80000000),
          blurRadius: 4,
          offset: Offset(0, 1),
        ),
      ],
    ),
    // Keeps a white or a dark flag apart from the board.
    foregroundDecoration: BoxDecoration(
      borderRadius: BorderRadius.circular(3),
      border: Border.all(color: const Color(0x59ffffff), width: .8),
    ),
    child: ListenableBuilder(
      listenable: _FlagArt.arrivals,
      builder: (_, _) => RawImage(
        image: _FlagArt.of(nation)?.image,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      ),
    ),
  );
}

class MatchControls extends StatelessWidget {
  const MatchControls({
    super.key,
    required this.game,
    this.onDrink,
    this.hudScale = .75,
    required this.audio,
    required this.toggleAudio,
    required this.pause,
  });
  final Match game;
  final VoidCallback? onDrink;
  final double hudScale;
  final bool audio;
  final VoidCallback toggleAudio, pause;

  Widget _drinkButton() {
    final enabled = game.canDrink && onDrink != null;
    final tint = enabled ? lime : const Color(0xffa3b0c2);
    return Semantics(
      button: true,
      enabled: enabled,
      label:
          'Drink to restore ${game.bottleRecovery} rally energy, ${game.bottles} bottles left',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onDrink : null,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xf2091827),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tint.withAlpha(145)),
          ),
          child: FittedBox(
            child: Row(
              children: [
                CustomPaint(size: const Size(18, 26), painter: _Bottle(tint)),
                const SizedBox(width: 7),
                _T(
                  '×${game.bottles}',
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    color: white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                _T(
                  '+',
                  style: TextStyle(
                    color: tint,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).left;
    // The arrows reach past the safe area, so the left of it is kept here.
    final gutter = inset + 16 * hudScale;
    return SafeArea(
      left: false,
      child: Padding(
        padding: EdgeInsets.all(16 * hudScale).copyWith(left: 0),
        child: LayoutBuilder(
          builder: (context, box) => _layout(
            context,
            BoxConstraints.tight(Size(box.maxWidth - gutter, box.maxHeight)),
            inset,
            gutter,
          ),
        ),
      ),
    );
  }

  Widget _layout(
    BuildContext context,
    BoxConstraints bounds,
    double inset,
    double gutter,
  ) {
    final g = game;
    final base = min(
      bounds.maxHeight * .192,
      bounds.maxWidth * .084,
    ).clamp(48.0, 96.0);
    final moveSize = base * 1.42025;
    final compact = bounds.maxWidth < 12 * base;
    final movePadding = base * (compact ? .06 : .09);
    // Under the thumb: beside a notch, which ends above them, and near the
    // edge of a screen without one.
    final moveLeft = max(
      0.0,
      min(gutter + movePadding, max(10.0, inset * .65)) - movePadding,
    );
    final small = (base * .62).clamp(44.0, 54.0);
    final raise = base * .26;
    final d = min(
      base * 1.20,
      max(44.0, (bounds.maxHeight - small - raise - 32) / 2.84),
    );
    // Leave a gutter between the expanded targets, including the two
    // corners where the lower row meets the smash button.
    final shotPadding = d * .13;
    final lowerPitch = d * 1.38;
    final shotBottom = raise - shotPadding;
    final smashSize = d * 1.5;
    final upperRow = d * 1.34;
    // Clear and Smash share the same right inset and touch padding.
    const smashRight = 0.0;

    // Leave the sideline clear when the controls have narrow side gutters.
    final showTrick = g.trickReady || g.trickQueued;
    final stackedBottom =
        shotBottom + upperRow + smashSize + 2 * shotPadding + 2;
    final roomAbove = bounds.maxHeight - small - stackedBottom - 8;
    final stackTrick =
        bounds.maxWidth < 1.97 * bounds.maxHeight && roomAbove >= 38;
    final trickSize = stackTrick ? min(1.06 * d, roomAbove) : 1.06 * d;
    final boardWidth = g is _Feed ? g.panelWidth : MatchScoreboard.widthFor(g);
    final panelWidth = min(boardWidth * hudScale, bounds.maxWidth * .36);
    final panelHeight = MatchScoreboard.height * panelWidth / boardWidth;
    final drinkHeight = max(44.0, 40 * hudScale);
    final boardScale = panelWidth / boardWidth;
    final drinkTop =
        panelHeight + _RallyTab.size.height * boardScale + 10 * hudScale;
    final serving = g.phase == Phase.ready && g.server == g.me;
    bool uses(Shot s) => g is! _Feed || g.uses(s);
    final nearTurn =
        g.doubles &&
        g.live &&
        g.receiver?.dir == 1 &&
        !g.flight!.fault &&
        !g.missed;
    final turn = nearTurn
        ? (g.receiver == g.me ? 'YOUR SHOT' : 'PARTNER')
        : g.info;
    Widget key(
      _Glyph icon,
      String name,
      VoidCallback action, {
      double? left,
      double? right,
      double? bottom,
      double? top,
      double? diameter,
      double hitPadding = 0,
      double reach = 0,
      bool selected = false,
      bool hint = false,
      String? caption,
      Shot? shot,
      double? direction,
    }) {
      final power = direction != null
          ? (selected ? g.aimCharge : null)
          : shot != null && g.queued == shot
          ? g.charge
          : null;
      final limit = direction != null
          ? g.aimLimit
          : shot == Shot.clear
          ? Match.longClear
          : shot == Shot.drop && g._combinedControls && !g.twoBeatQueued
          ? g.driveThreshold
          : null;
      // Only colours the ring of a charging button.
      final risky = power != null && (direction != null ? g.wide : g.risky);
      return Positioned(
        // Keep the pointer listener mounted as Drop changes to Drive.
        key: ValueKey<Object>(shot ?? name),
        left: left,
        right: right,
        bottom: bottom,
        top: top,
        child: _Kept(
          (
            g,
            icon,
            name,
            diameter,
            hitPadding,
            reach,
            selected,
            hint,
            caption,
            power,
            limit,
            risky,
          ),
          () => _Pad(
            icon: icon,
            name: name,
            diameter: diameter ?? d,
            hitPadding: hitPadding,
            reach: reach,
            action: action,
            selected: selected,
            hint: hint,
            caption: caption,
            onPress: direction != null
                ? (id) => g.pressAim(direction, id)
                : shot != null
                ? (id) {
                    if (g.live || g.canBuffer) g.press(shot, id);
                  }
                : null,
            onRelease: shot == null && direction == null
                ? null
                : (id, cancel) => g.release(id, cancel: cancel),
            power: power,
            limit: limit,
            risky: risky,
          ),
        ),
      );
    }

    Widget stroke(Shot s, _Glyph glyph, double right, double bottom) => key(
      glyph,
      glyph == _Glyph.kill
          ? 'Net Kill'
          : glyph == _Glyph.drive
          ? 'Drive'
          : labels[s.index],
      () {
        if (g.canReturn || (s == Shot.smash && g.smashReady)) g.play(s);
      },
      diameter: s == Shot.smash ? smashSize : d,
      right: right,
      bottom: bottom + shotBottom,
      hitPadding: shotPadding,
      shot: s,
      caption: glyph == _Glyph.kill
          ? 'Net Kill'
          : glyph == _Glyph.drive
          ? 'Drive'
          : !g.twoBeatQueued || g.queued != s
          ? null
          : s != Shot.smash
          ? '2×'
          : g.jumpClearQueued
          ? '2× Clear'
          : '2× Drop',
      selected: !g.trickQueued && g.queued == s,
      hint: g is _Feed
          ? g.canReturn && g.wants(s)
          : s == Shot.smash && g.smashReady,
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        key(
          audio ? _Glyph.sound : _Glyph.mute,
          audio ? 'Mute sound' : 'Enable sound',
          toggleAudio,
          right: small + 16,
          top: 0,
          diameter: small,
        ),
        key(_Glyph.pause, 'Pause', pause, right: 0, top: 0, diameter: small),
        // Grows out from under the scoreboard, so it is drawn first.
        if (g is! _Feed)
          Positioned(
            left: gutter - 14 * hudScale + 12 * boardScale,
            top: panelHeight - 5 * boardScale,
            width: _RallyTab.size.width * boardScale,
            height: _RallyTab.size.height * boardScale,
            child: IgnorePointer(
              child: FittedBox(
                child: _RallyTab(
                  shown: g.live || g.phase == Phase.point,
                  hits: g.hits,
                  // The note over the court already tells who scored.
                  word: g.live || !_Prefs.pointBanner ? turn : '',
                  color: nearTurn
                      ? (g.receiver == g.me ? lime : white)
                      : g.live
                      ? white
                      : g.serving
                      ? lime
                      : const Color(0xffffbb83),
                ),
              ),
            ),
          ),
        Positioned(
          // Sit a little closer to the edge than the buttons do.
          left: gutter - 14 * hudScale,
          top: 0,
          width: panelWidth,
          child: IgnorePointer(
            ignoring: g is! _CareerMatch,
            child: FittedBox(
              child: g is _Feed
                  ? g.panel
                  : _Kept(
                      (
                        g,
                        g.a,
                        g.b,
                        g.serving,
                        g.setFinished,
                        g.setScores.length,
                        g.matchSeconds,
                      ),
                      () => MatchScoreboard(
                        game: g,
                        onProfile: g is! _CareerMatch
                            ? null
                            : (human) {
                                if (g.paused) return;
                                pause();
                                _profile(
                                  context,
                                  g.season,
                                  human ? g.season.self : g.season.rival,
                                  live: g,
                                );
                              },
                      ),
                    ),
            ),
          ),
        ),
        if (g.phase != Phase.over && g is! _CareerMatch && g is! _Feed)
          Positioned(
            top: drinkTop,
            left: gutter,
            height: drinkHeight,
            width: min(panelWidth, max(94.0, 125 * hudScale)),
            child: _Kept((
              g,
              g.canDrink && onDrink != null,
              g.bottles,
              g.bottleRecovery,
            ), _drinkButton),
          ),
        if (!g.setFinished) ...[
          key(
            _Glyph.left,
            'Aim left',
            () => g.selectAim(-1),
            diameter: moveSize,
            hitPadding: movePadding,
            left: 0,
            reach: moveLeft,
            bottom: 0,
            direction: -1,
            selected: g.aim == -1,
          ),
          key(
            _Glyph.right,
            'Aim right',
            () => g.selectAim(1),
            diameter: moveSize,
            hitPadding: movePadding,
            left: moveLeft + moveSize + base * (compact ? .22 : .37),
            bottom: 0,
            direction: 1,
            selected: g.aim == 1,
          ),
          // Serve prompts occupy the same slots as drop and clear.
          if (!serving && uses(Shot.drop))
            stroke(
              Shot.drop,
              g.driveQueued ? _Glyph.drive : _Glyph.drop,
              lowerPitch,
              0,
            ),
          if (!serving && uses(Shot.clear))
            stroke(Shot.clear, _Glyph.clear, 0, 0),
          if (serving && g is _QuickMatch)
            Positioned(
              right: 0,
              bottom: shotBottom + upperRow,
              width: lowerPitch + d + 2 * shotPadding,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _caption('YOUR SERVE   /   SHORT OR LONG'),
              ),
            )
          else
            stroke(
              Shot.smash,
              g.netKillButton ? _Glyph.kill : _Glyph.smash,
              smashRight,
              upperRow,
            ),
          if (showTrick)
            key(
              _Glyph.trick,
              'Trickshot',
              g.playTrick,
              right: stackTrick
                  ? (smashSize - trickSize) / 2 + shotPadding - 3
                  : smashRight + smashSize + 2 * shotPadding + d * .04,
              bottom: stackTrick
                  ? stackedBottom
                  : shotBottom + upperRow + (smashSize - trickSize) / 2,
              diameter: trickSize,
              hitPadding: stackTrick ? 3 : shotPadding,
              caption: 'Trickshot',
              selected: g.trickQueued,
              hint: !g.trickQueued,
            ),
          if ((g is! _Feed || g.wants(Shot.smash)) &&
              g.smashReady &&
              !(showTrick && stackTrick))
            Positioned(
              right: 0,
              width: smashSize + 2 * shotPadding,
              bottom: raise + upperRow + smashSize + 5,
              child: IgnorePointer(
                child: _T(
                  g.netKillReady ? 'KILL NOW' : 'SMASH NOW',
                  textAlign: TextAlign.center,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    color: lime,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    shadows: [Shadow(color: navy, blurRadius: 4)],
                  ),
                ),
              ),
            ),
        ],
        if (serving) ...[
          key(
            _Glyph.drop,
            'Short serve',
            () => g.play(Shot.drop),
            right: lowerPitch,
            bottom: shotBottom,
            hitPadding: shotPadding,
            caption: 'SHORT',
          ),
          key(
            _Glyph.clear,
            'Long serve',
            () => g.play(Shot.clear),
            right: 0,
            bottom: shotBottom,
            hitPadding: shotPadding,
            caption: 'LONG',
          ),
        ],
      ],
    );
  }
}

/// The rally being played, on a tab that hangs from the scoreboard: how many
/// strokes so far and the last one, or whose turn it is in doubles.
class _RallyTab extends StatelessWidget {
  const _RallyTab({
    required this.shown,
    required this.hits,
    required this.word,
    required this.color,
  });
  final bool shown;
  final int hits;
  final String word;
  final Color color;

  /// In the units of the scoreboard. One width for every word, so the tab
  /// stands still while the strokes change; without one it draws in. The top
  /// lies under the board.
  static const size = Size(222, 31);

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: !shown
          ? const SizedBox.shrink()
          : Align(
              alignment: Alignment.centerLeft,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: word.isEmpty ? 134 : size.width,
                child: CustomPaint(
                  painter: const _TabPlate(),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 5, 24, 0),
                    child: Row(
                      children: [
                        _T(
                          'RALLY',
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(
                            color: Color(0xff7fc4ee),
                            fontSize: 10,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(
                          width: 40,
                          child: Text(
                            '$hits',
                            textAlign: TextAlign.center,
                            textScaler: TextScaler.noScaling,
                            style: _sport(15, lime).copyWith(
                              fontFeatures: const [
                                ui.FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        if (word.isNotEmpty) ...[
                          const _Blade(Color(0x997fc4ee)),
                          const SizedBox(width: 9),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: _T(
                                word.toUpperCase(),
                                maxLines: 1,
                                textScaler: TextScaler.noScaling,
                                style: _sport(12, color),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
    ),
  );
}

class _TabPlate extends CustomPainter {
  const _TabPlate();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, lean = h * .5;
    final plate = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w - lean, h)
      ..lineTo(7, h)
      ..lineTo(0, h - 7)
      ..close();
    canvas
      ..drawPath(
        plate,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), const [
            Color(0xf4050e1a),
            Color(0xf412294a),
          ]),
      )
      ..drawPath(
        plate,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0x664ea8df),
      )
      // A lit edge along the slant.
      ..drawLine(
        Offset(w - 1, 2),
        Offset(w - lean, h - 1),
        Paint()
          ..color = lime
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_TabPlate old) => false;
}

Color _powerColor(double power, bool risky) {
  if (risky) return const Color(0xffff563c);
  return Color.lerp(const Color(0xff36e7f5), lime, ease(.22, .76, power))!;
}

class _Pad extends StatefulWidget {
  const _Pad({
    required this.icon,
    required this.name,
    required this.diameter,
    required this.hitPadding,
    this.reach = 0,
    required this.action,
    required this.selected,
    required this.hint,
    this.caption,
    this.onPress,
    this.onRelease,
    this.power,
    this.limit,
    this.risky = false,
  });
  final _Glyph icon;
  final double diameter, hitPadding;

  /// How much further to the left a touch still counts.
  final double reach;
  final String name;
  final String? caption;
  final ValueChanged<int>? onPress;
  final void Function(int, bool)? onRelease;
  final double? power, limit;
  final bool risky;
  final VoidCallback action;
  final bool selected, hint;
  @override
  State<_Pad> createState() => _PadState();
}

class _PadState extends State<_Pad> {
  int? pointer;
  bool get down => pointer != null;
  void release(PointerEvent event) {
    if (event.pointer != pointer) return;
    widget.onRelease?.call(event.pointer, event is PointerCancelEvent);
    setState(() => pointer = null);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.diameter;
    final power = widget.power;
    return Semantics(
      button: true,
      label: widget.name,
      selected: widget.selected,
      onTap: widget.action,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          if (down) return;
          if (event.kind == ui.PointerDeviceKind.mouse &&
              (event.buttons & 1) == 0) {
            return;
          }
          setState(() => pointer = event.pointer);
          if (widget.onPress == null) {
            widget.action();
          } else {
            widget.onPress!(event.pointer);
          }
        },
        onPointerUp: release,
        onPointerCancel: release,
        child: Padding(
          padding: EdgeInsets.all(
            widget.hitPadding,
          ).copyWith(left: widget.hitPadding + widget.reach),
          child: AnimatedScale(
            alignment:
                widget.icon == _Glyph.smash ||
                    widget.icon == _Glyph.kill ||
                    widget.icon == _Glyph.clear
                ? Alignment.centerRight
                : Alignment.center,
            scale: down ? (power == null ? .91 : .93 + .07 * power) : 1,
            duration: Duration(
              milliseconds: widget.hitPadding > 0 && down ? 25 : 65,
            ),
            child: CustomPaint(
              size: Size.square(d),
              painter: _Disc(
                widget.icon,
                widget.selected,
                widget.hint,
                widget.caption != null,
                widget.power,
                widget.limit,
                widget.risky,
              ),
              child: SizedBox.square(
                dimension: d,
                child: widget.caption == null
                    ? null
                    : Align(
                        alignment: widget.icon == _Glyph.trick
                            ? const Alignment(0, .49)
                            : const Alignment(0, .57),
                        child: ExcludeSemantics(
                          child: _T(
                            widget.caption!,
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              fontSize:
                                  d *
                                  (widget.icon == _Glyph.trick ? .137 : .132),
                              fontWeight: FontWeight.w900,
                              color: navy,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Disc extends CustomPainter {
  const _Disc(
    this.icon,
    this.selected,
    this.hint,
    this.caption,
    this.power,
    this.limit,
    this.risky,
  );
  final double? power, limit;
  final bool risky;
  final _Glyph icon;
  final bool selected, hint, caption;

  /// The bare metal button for each size, with room for its shadow. Its
  /// shadow, gradients and sheen are far too much to draw for every button
  /// in every frame.
  static final _plates = <(double, bool), ui.Image>{};
  static const _plateRect = Rect.fromLTRB(-14, -14, 114, 118);

  static ui.Image _plate(double scale, bool gold) {
    if (_plates.remove((scale, gold)) case final kept?) {
      return _plates[(scale, gold)] = kept;
    }
    // Resizing a window would otherwise leave a trail of old sizes.
    if (_plates.length >= 12) _plates.remove(_plates.keys.first)!.dispose();
    final recorder = ui.PictureRecorder();
    _paintPlate(
      Canvas(recorder)
        ..scale(scale)
        ..translate(-_plateRect.left, -_plateRect.top),
      gold,
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (_plateRect.width * scale).ceil(),
      (_plateRect.height * scale).ceil(),
    );
    picture.dispose();
    return _plates[(scale, gold)] = image;
  }

  static void _paintPlate(Canvas c, bool gold) {
    const centre = Offset(50, 50);
    const rect = Rect.fromLTWH(0, 0, 100, 100);
    void disk(double radius, Gradient gradient) => c.drawCircle(
      centre,
      radius,
      Paint()..shader = gradient.createShader(rect),
    );
    c.drawShadow(Path()..addOval(rect), const Color(0xb0000000), 4, true);
    disk(
      50,
      const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xff695f58),
          Color(0xfffefefe),
          Color(0xff78726f),
          Color(0xfffafafa),
        ],
      ),
    );
    disk(
      48.5,
      const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white,
          Color(0xfffdfcfb),
          Color(0xffbcb6b3),
          Color(0xffefece9),
        ],
      ),
    );
    disk(
      43.5,
      const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xff766f6e), Color(0xffcdcac8), Colors.white],
      ),
    );
    disk(
      41.6,
      const RadialGradient(
        center: Alignment(.21, -.34),
        radius: .63,
        colors: [
          Colors.white,
          Color(0xfffcfcfb),
          Color(0xffdedad8),
          Color(0xff8e8986),
        ],
        stops: [0, .47, .76, 1],
      ),
    );
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: centre, radius: 41.6)));
    c.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(100, 100)
        ..lineTo(0, 100)
        ..close(),
      Paint()..color = const Color(0x3e655951),
    );
    c.restore();
    if (gold) {
      disk(
        42,
        const RadialGradient(
          center: Alignment(.28, -.5),
          radius: .86,
          colors: [Color(0xfffffff0), Color(0xffffd059)],
        ),
      );
    }
  }

  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    c.scale(size.width / 100);
    const centre = Offset(50, 50);
    final sharp = ui.PlatformDispatcher.instance.views.first.devicePixelRatio;
    final scale = size.width / 100 * sharp;
    final plate = _plate(scale, icon == _Glyph.trick);
    c.drawImageRect(
      plate,
      Offset.zero & Size(plate.width + .0, plate.height + .0),
      _plateRect.topLeft & Size(plate.width / scale, plate.height / scale),
      Paint()..filterQuality = FilterQuality.low,
    );
    if ((selected || hint) && power == null) {
      c.drawCircle(
        centre,
        46,
        Paint()
          ..color = hint ? lime : const Color(0xffa9ed35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = hint ? 7 : 5,
      );
      if (selected) {
        c.drawCircle(centre, 41, Paint()..color = const Color(0x55c4ff50));
      }
    }
    if (power != null) {
      final value = power!;
      final color = _powerColor(value, risky);
      final sweep = 2 * pi * max(.015, value);
      const start = -pi / 2;
      const radius = 47.0;
      final track = Rect.fromCircle(center: centre, radius: radius);
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..color = navy;
      c.drawCircle(
        centre,
        41,
        Paint()..color = color.withAlpha(40 + (85 * value).round()),
      );
      c.drawCircle(centre, radius, ring);
      // A moving rim remains visible outside the thumb, even on a small pad.
      ring.strokeCap = StrokeCap.round;
      c.drawArc(
        track,
        start,
        sweep,
        false,
        ring
          ..strokeWidth = 14 + 5 * value
          ..color = color.withAlpha(72),
      );
      c.drawArc(
        track,
        start,
        sweep,
        false,
        ring
          ..strokeWidth = 7
          ..color = color,
      );
      if (limit != null) {
        final mark = Offset.fromDirection(start + pi * 2 * limit!);
        c.drawLine(
          centre + mark * 42,
          centre + mark * 52,
          Paint()
            ..strokeWidth = 2.4
            ..color = white,
        );
      }
      final tip = centre + Offset.fromDirection(start + sweep, radius);
      c.drawCircle(tip, 5.2, Paint()..color = color);
      c.drawCircle(tip, 2.8, Paint()..color = white);
    }
    if (caption) {
      c.translate(13, 4);
      c.scale(.74);
    }
    final p = Paint()
      ..color = const Color(0xff302e30)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void fill(Path path) => c.drawPath(path, p..style = PaintingStyle.fill);
    void line(double x, double y, double xx, double yy, double w) => c.drawLine(
      Offset(x, y),
      Offset(xx, yy),
      p
        ..strokeWidth = w
        ..style = PaintingStyle.stroke,
    );
    switch (icon) {
      case _Glyph.left:
      case _Glyph.right:
        c.translate(50, 50);
        if (icon == _Glyph.left) c.rotate(pi);
        fill(
          Path()
            ..moveTo(-27, -10)
            ..lineTo(3, -10)
            ..lineTo(3, -19)
            ..lineTo(29, 0)
            ..lineTo(3, 19)
            ..lineTo(3, 10)
            ..lineTo(-27, 10)
            ..close(),
        );
      case _Glyph.drive:
        // Three speed trails, a flared feather skirt and a rounded cork.
        line(17, 37, 29, 37, 4);
        line(8, 50, 27, 50, 5);
        line(17, 63, 29, 63, 4);
        fill(
          Path()
            ..moveTo(70, 38)
            ..lineTo(70, 62)
            ..lineTo(40, 73)
            ..cubicTo(33, 75, 31, 64, 37, 61)
            ..lineTo(63, 54)
            ..lineTo(37, 57)
            ..cubicTo(29, 57, 29, 43, 37, 43)
            ..lineTo(63, 46)
            ..lineTo(37, 39)
            ..cubicTo(31, 36, 33, 25, 40, 27)
            ..close()
            ..moveTo(74, 38)
            ..lineTo(78, 38)
            ..arcToPoint(
              const Offset(78, 62),
              radius: const Radius.circular(12),
            )
            ..lineTo(74, 62)
            ..close(),
        );
      case _Glyph.kill:
        // A steep finishing arrow over the tape.
        line(14, 52, 42, 52, 5);
        line(19, 53, 19, 75, 4);
        line(29, 54, 29, 71, 2);
        line(39, 54, 39, 71, 2);
        line(19, 62, 41, 62, 2);
        line(19, 71, 41, 71, 2);
        fill(
          Path()
            ..moveTo(19, 18)
            ..quadraticBezierTo(52, 17, 72, 52)
            ..lineTo(84, 46)
            ..lineTo(78, 81)
            ..lineTo(47, 64)
            ..lineTo(59, 59)
            ..quadraticBezierTo(49, 34, 19, 18)
            ..close(),
        );
      case _Glyph.drop:
      case _Glyph.clear:
        if (icon == _Glyph.clear) {
          c.translate(0, 100);
          c.scale(1, -1);
        }
        fill(
          Path()
            ..moveTo(20, 42)
            ..cubicTo(32, 15, 65, 23, 72, 55)
            ..lineTo(82, 53)
            ..lineTo(66, 78)
            ..lineTo(44, 57)
            ..lineTo(55, 56)
            ..quadraticBezierTo(46, 31, 20, 42)
            ..close(),
        );
      case _Glyph.trick:
        // A curling trajectory and a glint at the point of deception.
        c.drawPath(
          Path()
            ..moveTo(18, 59)
            ..cubicTo(18, 18, 62, 19, 55, 39)
            ..cubicTo(48, 57, 20, 43, 73, 21),
          p
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6,
        );
        fill(
          Path()
            ..moveTo(56, 17)
            ..lineTo(81, 16)
            ..lineTo(74, 39)
            ..close(),
        );
        fill(
          Path()
            ..moveTo(72, 41)
            ..lineTo(76, 51)
            ..lineTo(86, 55)
            ..lineTo(76, 59)
            ..lineTo(72, 69)
            ..lineTo(68, 59)
            ..lineTo(58, 55)
            ..lineTo(68, 51)
            ..close(),
        );
      case _Glyph.smash:
        // One silhouette keeps the shoulder, waist and knees connected
        // even at the smallest control size.
        c.save();
        c.translate(50, 50);
        c.scale(.54);
        c.translate(-98, -93);
        fill(
          Path()
            ..moveTo(91, 75)
            ..lineTo(88, 71)
            ..cubicTo(79, 66, 85, 54, 92, 57)
            ..quadraticBezierTo(97, 58, 98, 68)
            ..lineTo(97, 73)
            ..quadraticBezierTo(107, 71, 116, 67)
            ..lineTo(131, 61)
            ..lineTo(144, 53)
            ..quadraticBezierTo(151, 52, 149, 56)
            ..lineTo(145, 59)
            ..lineTo(142, 59)
            ..lineTo(119, 74)
            ..lineTo(110, 79)
            ..quadraticBezierTo(118, 94, 116, 103)
            ..lineTo(118, 112)
            ..lineTo(115, 113)
            ..quadraticBezierTo(116, 124, 110, 136)
            ..lineTo(100, 143)
            ..lineTo(99, 154)
            ..quadraticBezierTo(98, 160, 94, 156)
            ..quadraticBezierTo(91, 152, 92, 142)
            ..lineTo(102, 132)
            ..quadraticBezierTo(101, 124, 104, 112)
            ..quadraticBezierTo(97, 117, 90, 127)
            ..quadraticBezierTo(86, 135, 78, 125)
            ..lineTo(74, 130)
            ..quadraticBezierTo(65, 133, 69, 125)
            ..lineTo(76, 117)
            ..quadraticBezierTo(79, 115, 82, 119)
            ..lineTo(91, 104)
            ..lineTo(94, 102)
            ..quadraticBezierTo(91, 84, 82, 86)
            ..quadraticBezierTo(72, 89, 63, 87)
            ..lineTo(51, 74)
            ..quadraticBezierTo(44, 71, 51, 66)
            ..quadraticBezierTo(56, 64, 56, 72)
            ..lineTo(66, 81)
            ..lineTo(79, 78)
            ..close(),
        );
        c.save();
        c.translate(52, 70);
        c.rotate(.57);
        line(0, 3, 0, -19, 2.4);
        line(0, 3, 0, -5, 4);
        const hoop = Rect.fromLTWH(-6.3, -35, 12.6, 16);
        c.drawOval(hoop, Paint()..color = const Color(0x50302e30));
        c.drawOval(
          hoop,
          p
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8,
        );
        c.restore();
        // Taper the flight trail away from the cork.
        fill(
          Path()
            ..moveTo(93, 32)
            ..quadraticBezierTo(113, 27, 136, 40)
            ..quadraticBezierTo(112, 33, 96, 36)
            ..close(),
        );
        fill(
          Path()
            ..moveTo(83, 40)
            ..lineTo(87, 32)
            ..lineTo(93, 39)
            ..close(),
        );
        c.restore();
      case _Glyph.pause:
        line(39, 31, 39, 69, 11);
        line(61, 31, 61, 69, 11);
      case _Glyph.sound:
      case _Glyph.mute:
        fill(
          Path()
            ..moveTo(22, 40)
            ..lineTo(34, 40)
            ..lineTo(51, 26)
            ..lineTo(51, 74)
            ..lineTo(34, 60)
            ..lineTo(22, 60)
            ..close(),
        );
        if (icon == _Glyph.mute) {
          line(61, 42, 76, 58, 5);
          line(61, 58, 76, 42, 5);
        } else {
          for (final r in [18.0, 29.0]) {
            c.drawArc(
              Rect.fromCircle(center: const Offset(46, 50), radius: r),
              -.75,
              1.5,
              false,
              p
                ..style = PaintingStyle.stroke
                ..strokeWidth = 5,
            );
          }
        }
    }
  }

  @override
  bool shouldRepaint(_Disc old) =>
      old.limit != limit ||
      old.power != power ||
      old.risky != risky ||
      old.icon != icon ||
      old.selected != selected ||
      old.hint != hint ||
      old.caption != caption;
}

class _Bottle extends CustomPainter {
  const _Bottle(this.tint);
  final Color tint;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = tint;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(5, 0, 8, 3),
        const Radius.circular(1),
      ),
      paint,
    );
    final bottle = Path()
      ..moveTo(5, 4)
      ..lineTo(13, 4)
      ..lineTo(13, 6)
      ..quadraticBezierTo(17, 8, 17, 11)
      ..lineTo(17, 23)
      ..quadraticBezierTo(17, 26, 14, 26)
      ..lineTo(4, 26)
      ..quadraticBezierTo(1, 26, 1, 23)
      ..lineTo(1, 11)
      ..quadraticBezierTo(1, 8, 5, 6)
      ..close();
    canvas.drawPath(bottle, paint);
    canvas.drawPath(
      Path()
        ..moveTo(10, 9)
        ..lineTo(4, 17)
        ..lineTo(8, 17)
        ..lineTo(7, 23)
        ..lineTo(14, 14)
        ..lineTo(10, 14)
        ..close(),
      paint..color = navy,
    );
  }

  @override
  bool shouldRepaint(_Bottle oldDelegate) => oldDelegate.tint != tint;
}
