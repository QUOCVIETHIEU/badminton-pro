part of 'main.dart';

const _mineSide = Color(0xff4d9bff), _rivalSide = Color(0xffff5a66);

/// One side of the pause dialog's comparison.
typedef _Corner = ({
  String name,
  String nation,
  int? rank,
  bool left,
  Body body,
});

/// The pause dialog, the same for Career and Quick Match: both players face
/// to face with their portraits, the score so far, and a table comparing
/// them. The figures are the ones the match engine plays with.
class _PauseDialog extends StatefulWidget {
  const _PauseDialog({
    required this.game,
    required this.kicker,
    required this.leave,
    required this.onLeave,
    this.next,
    this.onNext,
    this.season,
    this.me,
    this.error,
    this.credit,
  });
  final Match game;
  final String kicker, leave;
  final VoidCallback onLeave;

  /// The lime button. Without it, leaving is the only way on.
  final String? next;
  final VoidCallback? onNext;
  final Season? season;
  final QuickProfile? me;
  final String? error, credit;

  @override
  State<_PauseDialog> createState() => _PauseDialogState();
}

class _PauseDialogState extends State<_PauseDialog>
    with TickerProviderStateMixin {
  late final intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();
  // The first sweep of the loop the button knows. Between two of them the
  // whole screen stands still and nothing has to be drawn.
  late final shine = AnimationController(
    vsync: this,
    upperBound: 1 / 6,
    duration: const Duration(seconds: 1),
  )..forward();
  late final Timer _again = Timer.periodic(
    const Duration(seconds: 4),
    (_) => shine.forward(from: 0),
  );

  @override
  void initState() {
    super.initState();
    _again;
  }

  // Portraits are detailed meshes: build them once, not on every frame.
  late final mine = _mine(), rival = _rival();

  Match get g => widget.game;

  _Corner _mine() {
    final s = widget.season, me = widget.me;
    return (
      name: s?.p.str('display_name') ?? me?.name ?? 'You',
      nation: s?.p.str('nation') ?? me?.nation ?? '',
      rank: s?.p.numAt('world_rank') ?? me?.rank,
      left: g.me.leftHanded,
      body: portrait(
        true,
        woman: g.isWoman(g.me),
        outfit: s == null ? _QuickMatch.outfit : _outfit(s),
        lookId: s?.lookId ?? 0,
      ),
    );
  }

  _Corner _rival() {
    final s = widget.season;
    final woman = g.isWoman(g.cpu);
    if (s != null) {
      final r = s.rival;
      return (
        name: r.str('alias'),
        nation: r.str('nation'),
        rank: s.table
            .where((row) => row['athlete'] == r['id'])
            .firstOrNull
            ?.numAt('rank'),
        left: g.cpu.leftHanded,
        body: portrait(
          false,
          woman: woman,
          outfit: const {},
          lookId: r['face_seed'] as int? ?? 0,
        ),
      );
    }
    final r = _QuickSetup._rivals[g.mode == MatchMode.women]![g.level];
    return (
      name: r.name,
      nation: r.nation,
      rank: r.rank,
      left: g.cpu.leftHanded,
      body: portrait(false, woman: woman),
    );
  }

  @override
  void dispose() {
    intro.dispose();
    _again.cancel();
    shine.dispose();
    super.dispose();
  }

  static const _frame = BeveledRectangleBorder(
    borderRadius: BorderRadius.only(
      topLeft: Radius.circular(22),
      bottomRight: Radius.circular(22),
    ),
  );

  /// Name, both figures as shown, and the scale the bars are drawn on.
  List<(String, double, double, double, double, String Function(double))>
  get _rows {
    String whole(double v) => '${v.round()}';
    final s = widget.season;
    return [
      if (s != null)
        (
          'RATING',
          s.rating.toDouble(),
          s.rival.numAt('rating').toDouble(),
          20,
          100,
          whole,
        ),
      (
        'SPEED',
        Match._playerSpeed * g.me.speedScale,
        g._skill.speed * g.cpu.speedScale,
        5,
        8.6,
        (v) => v.toStringAsFixed(1),
      ),
      // Pace of a full smash, 100 being an ungeared swing.
      (
        'SMASH',
        100 * (1 + min(.08, .003 * g._powerBonus)),
        100 / g._skill.pace,
        70,
        145,
        whole,
      ),
      // How far the same energy goes, 100 being an untrained athlete.
      (
        'ENDURANCE',
        100 / g.me.effortScale,
        100 / g.cpu.effortScale,
        50,
        160,
        whole,
      ),
      ('ENERGY', g.me.rallyEnergy, g.cpu.rallyEnergy, 0, 100, whole),
    ];
  }

  Widget _bar(double share, Color color, bool ahead, bool right) => SizedBox(
    height: 8,
    child: Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: ShapeDecoration(
            color: Color(0x1f8fc4ff),
            shape: BeveledRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(3)),
            ),
          ),
        ),
        // Both bars grow outward from the middle of the table.
        AnimatedBuilder(
          animation: intro,
          builder: (_, child) => FractionallySizedBox(
            alignment: right ? Alignment.centerLeft : Alignment.centerRight,
            widthFactor:
                share *
                const Interval(
                  .3,
                  1,
                  curve: Curves.easeOutCubic,
                ).transform(intro.value),
            child: child,
          ),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              gradient: LinearGradient(
                begin: right ? Alignment.centerLeft : Alignment.centerRight,
                end: right ? Alignment.centerRight : Alignment.centerLeft,
                colors: ahead
                    ? [color, Color.lerp(color, white, .45)!]
                    : [color.withAlpha(90), color.withAlpha(150)],
              ),
              shape: const BeveledRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(3)),
              ),
              shadows: [
                if (ahead)
                  BoxShadow(color: color.withAlpha(130), blurRadius: 9),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _row(
    (String, double, double, double, double, String Function(double)) row,
  ) {
    final (label, a, b, low, high, show) = row;
    // Compare what is shown, so equal figures never pick a winner.
    final mineText = show(a), rivalText = show(b);
    final level = mineText == rivalText;
    double share(double v) => ((v - low) / (high - low)).clamp(.05, 1.0);
    Widget value(String text, bool ahead, Color color) => SizedBox(
      width: 44,
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        style: TextStyle(
          fontSize: 15,
          height: 1.1,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          color: ahead ? white : _muted,
          fontFeatures: const [ui.FontFeature.tabularFigures()],
          shadows: [if (ahead) Shadow(color: color, blurRadius: 12)],
        ),
      ),
    );
    return Row(
      children: [
        value(mineText, a > b || level, _mineSide),
        Expanded(child: _bar(share(a), _mineSide, a > b || level, false)),
        SizedBox(
          width: 82,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: _ice,
            ),
          ),
        ),
        Expanded(child: _bar(share(b), _rivalSide, b > a || level, true)),
        value(rivalText, b > a || level, _rivalSide),
      ],
    );
  }

  /// A player's card: the portrait lit in the side's colour, with rank and
  /// name on a plate across the foot.
  Widget _card(_Corner p, Color color, bool right) {
    final shape = BeveledRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(right ? 0 : 14),
        topRight: Radius.circular(right ? 14 : 0),
        bottomLeft: Radius.circular(right ? 14 : 0),
        bottomRight: Radius.circular(right ? 0 : 14),
      ),
      side: BorderSide(color: color.withAlpha(170), width: 1.2),
    );
    return AnimatedBuilder(
      animation: intro,
      builder: (_, child) => Transform.translate(
        offset: Offset(
          (right ? 34 : -34) * (1 - Curves.easeOutCubic.transform(intro.value)),
          0,
        ),
        child: child,
      ),
      child: Container(
        width: 128,
        clipBehavior: Clip.antiAlias,
        decoration: ShapeDecoration(
          shape: shape,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(const Color(0xff0b1a2e), color, .5)!,
              const Color(0xff0b1a2e),
            ],
          ),
          shadows: [BoxShadow(color: color.withAlpha(60), blurRadius: 16)],
        ),
        foregroundDecoration: ShapeDecoration(shape: shape),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _Slashes(color, right)),
            Positioned(
              left: -14,
              right: -14,
              top: -2,
              height: 136,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: Studio(
                    p.body,
                    // Each player looks in at the other.
                    (right ? .42 : -.42) * (p.left ? -1 : 1),
                    true,
                    mirrored: p.left,
                    stage: true,
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                height: 62,
                padding: const EdgeInsets.fromLTRB(10, 16, 10, 7),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00081423), Color(0xff081423)],
                    stops: [0, .42],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        p.name.toUpperCase(),
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.1,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          letterSpacing: .3,
                          color: white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        [
                          if (p.nation.isNotEmpty) _flag(p.nation),
                          p.rank == null ? 'GUEST' : 'WORLD #${p.rank}',
                        ].join('  '),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.2,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .8,
                          color: p.rank == 1
                              ? _gold
                              : Color.lerp(color, white, .45),
                        ),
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

  /// The set in play and its score, over a rule in both colours.
  Widget _score() {
    Widget points(int n, Color color) => SizedBox(
      width: 50,
      child: Text(
        '$n',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 32,
          height: 1,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          color: white,
          fontFeatures: const [ui.FontFeature.tabularFigures()],
          shadows: [Shadow(color: color, blurRadius: 16)],
        ),
      ),
    );
    Widget sets(int won, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        for (var i = 0; i < 2; i++)
          Transform.rotate(
            angle: pi / 4,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: i < won ? color : null,
                border: Border.all(color: color.withAlpha(i < won ? 255 : 120)),
              ),
            ),
          ),
      ],
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        sets(g.setsWon, _mineSide),
        const SizedBox(width: 8),
        points(g.a, _mineSide),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: const ShapeDecoration(
            color: Color(0xff1b3a58),
            shape: BeveledRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(5)),
              side: BorderSide(color: Color(0x774ea8df)),
            ),
          ),
          child: Text(
            g.setLabel,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
              color: _gold,
            ),
          ),
        ),
        points(g.b, _rivalSide),
        const SizedBox(width: 8),
        sets(g.setsLost, _rivalSide),
      ],
    );
  }

  Widget _header() => Row(
    children: [
      Container(
        width: 5,
        height: 27,
        decoration: BoxDecoration(
          color: lime,
          boxShadow: [BoxShadow(color: lime.withAlpha(150), blurRadius: 10)],
        ),
      ),
      const SizedBox(width: 11),
      Text(
        g.phase == Phase.over ? 'MATCH FINISHED' : 'PAUSED',
        style: const TextStyle(
          fontSize: 27,
          height: 1,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          letterSpacing: .4,
          color: white,
          shadows: [Shadow(color: Colors.black54, offset: Offset(0, 2))],
        ),
      ),
      const SizedBox(width: 20),
      Expanded(
        child: Text(
          widget.kicker.toUpperCase(),
          textAlign: TextAlign.right,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.45,
            color: lime,
          ),
        ),
      ),
      const SizedBox(width: 6),
    ],
  );

  Widget _leaveButton() => Material(
    color: const Color(0xff17304a),
    clipBehavior: Clip.antiAlias,
    shape: _ConfirmButton._shape.copyWith(
      side: const BorderSide(color: Color(0xff377292)),
    ),
    child: InkWell(
      onTap: widget.onLeave,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          const Icon(Icons.logout_rounded, size: 16, color: _aqua),
          Text(
            widget.leave,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              color: _ice,
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: CurvedAnimation(parent: intro, curve: const Interval(0, .4)),
    child: Container(
      width: 660,
      decoration: ShapeDecoration(
        shape: _frame.copyWith(
          side: const BorderSide(color: Color(0x994ea8df), width: 1.2),
        ),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xfa18375a), Color(0xfa0a1a2f), Color(0xfa081322)],
          stops: [0, .5, 1],
        ),
        shadows: const [BoxShadow(color: Color(0xaa000000), blurRadius: 34)],
      ),
      child: ClipPath(
        clipper: const ShapeBorderClipper(shape: _frame),
        child: CustomPaint(
          painter: const _DialogFrame(_aqua),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 15, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(),
                const SizedBox(height: 13),
                SizedBox(
                  height: 184,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _card(mine, _mineSide, false),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          children: [
                            _score(),
                            Container(
                              height: 1.5,
                              margin: const EdgeInsets.only(top: 9),
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0x004d9bff),
                                    _mineSide,
                                    _rivalSide,
                                    Color(0x00ff5a66),
                                  ],
                                ),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [for (final r in _rows) _row(r)],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _card(rival, _rivalSide, true),
                    ],
                  ),
                ),
                if (widget.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 9),
                    child: Text(
                      widget.error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xffffbf68),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 44,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      if (widget.next == null)
                        Expanded(
                          child: _ConfirmButton(
                            label: widget.leave,
                            color: lime,
                            text: navy,
                            onTap: widget.onLeave,
                            shine: shine,
                          ),
                        )
                      else ...[
                        Expanded(flex: 2, child: _leaveButton()),
                        Expanded(
                          flex: 3,
                          child: _ConfirmButton(
                            label: widget.next!,
                            color: lime,
                            text: navy,
                            onTap: widget.onNext!,
                            shine: shine,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (widget.credit != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      widget.credit!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _muted, fontSize: 10),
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

/// Slanted light behind a portrait, leaning toward the opponent.
class _Slashes extends CustomPainter {
  const _Slashes(this.color, this.flip);
  final Color color;
  final bool flip;

  @override
  void paint(Canvas canvas, Size size) {
    if (flip) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final w = size.width, h = size.height;
    for (final (start, width, alpha) in [
      (.15, .34, 60),
      (.62, .12, 85),
      (.84, .05, 120),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(w * (start + .35), 0)
          ..relativeLineTo(w * width, 0)
          ..relativeLineTo(-w * .6, h)
          ..relativeLineTo(-w * width, 0)
          ..close(),
        Paint()..color = color.withAlpha(alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_Slashes old) => old.color != color || old.flip != flip;
}
