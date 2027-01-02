part of 'main.dart';

/// Red for actions that cost or delete something.
const _danger = Color(0xffff5468);

/// One figure in a confirmation: icon, label, value and its colour.
typedef _Figure = (IconData icon, String label, String value, Color color);

/// A question in a [_GameCase]: its tag and title, an emblem (the event's cup
/// or an icon plate), the figures, what goes and what stays, a warning, and
/// the buttons. With [hold] the player presses and holds to confirm,
/// so a stray tap never deletes anything. Without [cancel] it only tells
/// something. Resolves to true on confirm.
Future<bool> _gameConfirm(
  BuildContext context, {
  required Color accent,
  required IconData icon,
  required String kicker,
  required String title,
  String? subtitle,
  Trophy? trophy,
  bool dimTrophy = false,
  List<_Figure> figures = const [],
  List<String> lose = const [],
  List<String> keep = const [],
  String? warning,
  String? story,
  String? note,
  String? goal,
  required String action,
  bool hold = false,
  bool cancel = true,
}) async =>
    await _showCase<bool>(
      context,
      (_) => _GameDialog(
        accent: accent,
        icon: icon,
        kicker: kicker,
        title: title,
        subtitle: subtitle,
        trophy: trophy,
        dimTrophy: dimTrophy,
        figures: figures,
        lose: lose,
        keep: keep,
        warning: warning,
        story: story,
        note: note,
        goal: goal,
        action: action,
        hold: hold,
        cancel: cancel,
      ),
    ) ??
    false;

class _GameDialog extends StatefulWidget {
  const _GameDialog({
    required this.accent,
    required this.icon,
    required this.kicker,
    required this.title,
    required this.subtitle,
    required this.trophy,
    required this.dimTrophy,
    required this.figures,
    required this.lose,
    required this.keep,
    required this.warning,
    required this.story,
    required this.note,
    required this.goal,
    required this.action,
    required this.hold,
    required this.cancel,
  });
  final Color accent;
  final IconData icon;
  final String kicker, title, action;
  final String? subtitle, warning, story, note, goal;
  final Trophy? trophy;
  final bool dimTrophy, hold, cancel;
  final List<_Figure> figures;
  final List<String> lose, keep;

  @override
  State<_GameDialog> createState() => _GameDialogState();
}

class _GameDialogState extends State<_GameDialog>
    with TickerProviderStateMixin {
  // The entrance: the cup pops, then each part slides up in turn.
  late final intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..forward();
  // A shine crosses the confirm button now and then.
  late final loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    intro.dispose();
    loop.dispose();
    super.dispose();
  }

  Color get accent => widget.accent;
  late final tone = _Tone.of(accent);

  /// Part [i] of the dialog fades and slides up, a beat after part i - 1.
  Widget _stagger(int i, Widget child) {
    final start = min(.15 + .1 * i, .6);
    final a = CurvedAnimation(
      parent: intro,
      curve: Interval(start, min(start + .4, 1), curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: a,
      builder: (_, c) => Opacity(
        opacity: a.value,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - a.value)),
          child: c,
        ),
      ),
      child: child,
    );
  }

  /// The event's cup, or the icon on a plate that leans like the buttons.
  Widget _emblem() => SizedBox(
    width: 104,
    height: 92,
    child: ScaleTransition(
      scale: CurvedAnimation(
        parent: intro,
        curve: const Interval(0, .55, curve: Curves.easeOutBack),
      ),
      child: Center(
        child: widget.trophy != null
            ? SizedBox(
                width: 86,
                height: 92,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showCup(
                    context,
                    widget.trophy!,
                    widget.title,
                    widget.kicker,
                    won: !widget.dimTrophy,
                  ),
                  child: TrophyView(widget.trophy!, dim: widget.dimTrophy),
                ),
              )
            : SizedBox(
                width: 86,
                height: 58,
                child: CustomPaint(
                  painter: _LeanPainter([tone.fill.$1, tone.fill.$2]),
                  child: Icon(widget.icon, size: 32, color: tone.fill.$3),
                ),
              ),
      ),
    ),
  );

  /// One figure: its name, quiet, over its value in the game's numbers.
  Widget _figure(_Figure f) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            spacing: 5,
            children: [
              Icon(f.$1, size: 12, color: _muted),
              Text(
                _caps(context, f.$2),
                maxLines: 1,
                style: _sport(10.5, _muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: _T(f.$3, maxLines: 1, style: _sport(21, f.$4)),
        ),
      ],
    ),
  );

  Widget _figures() => Row(
    children: [
      for (final (i, f) in widget.figures.indexed) ...[
        if (i > 0)
          SizedBox(
            width: 24,
            height: 32,
            child: CustomPaint(
              painter: _LeanPainter([
                tone.metal[1].withAlpha(190),
                tone.metal[1].withAlpha(70),
              ], blade: 1.8),
            ),
          ),
        if (i > 0) const SizedBox(width: 6),
        _figure(f),
      ],
    ],
  );

  Widget _list(String heading, List<String> items, Color color, bool gone) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 0, 6, 0),
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: color, width: 3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_caps(context, heading), style: _sport(12, color)),
              const SizedBox(height: 5),
              for (final item in items.isEmpty ? ['Nothing'] : items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    children: [
                      Icon(
                        gone ? Icons.close_rounded : Icons.check_rounded,
                        size: 13,
                        color: color,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _T(
                          item,
                          maxLines: 2,
                          style: const TextStyle(fontSize: 12, color: _ice),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );

  /// The warning: a hazard-striped plate, then the words.
  Widget _warning() => Row(
    children: [
      const SizedBox(
        width: 42,
        height: 24,
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: _Lean()),
          child: CustomPaint(
            painter: _Hazard(),
            child: Icon(
              Icons.priority_high_rounded,
              size: 16,
              color: Color(0xff1a1206),
            ),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: _T(
          widget.warning!,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xffffd9a3),
          ),
        ),
      ),
    ],
  );

  /// A short introduction to what is being confirmed, who takes part, and
  /// its goal.
  Widget _story() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (widget.story != null)
        _T(
          widget.story!,
          maxLines: 4,
          style: const TextStyle(fontSize: 12, height: 1.5, color: _ice),
        ),
      for (final (icon, line, color) in [
        (Icons.groups_rounded, widget.note, white),
        (Icons.sports_score_rounded, widget.goal, accent),
      ])
        if (line != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: _T(
                  line,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    fontStyle: FontStyle.italic,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ],
    ],
  );

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    const gap = SizedBox(height: 14);
    final content = Padding(
      // Clear of the close button above and the frame's step below.
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _stagger(
                  0,
                  _CaseHead(
                    tone: tone,
                    tag: widget.kicker,
                    icon: widget.icon,
                    title: widget.title,
                    subtitle: widget.subtitle,
                    lines: 2,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 14, 0),
                child: _emblem(),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.story != null || widget.goal != null) ...[
                  gap,
                  _stagger(1, _story()),
                ],
                if (widget.figures.isNotEmpty) ...[
                  gap,
                  _stagger(2, _figures()),
                ],
                if (widget.lose.isNotEmpty || widget.keep.isNotEmpty) ...[
                  gap,
                  _stagger(
                    2,
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _list('Will be deleted', widget.lose, _danger, true),
                          const SizedBox(width: 12),
                          _list('Will be kept', widget.keep, lime, false),
                        ],
                      ),
                    ),
                  ),
                ],
                if (widget.warning != null) ...[gap, _stagger(3, _warning())],
                const SizedBox(height: 18),
                _stagger(
                  4,
                  SizedBox(
                    height: 40,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.cancel)
                          Expanded(
                            flex: 2,
                            child: _QuietButton(
                              'Cancel',
                              () => Navigator.pop(context, false),
                              icon: Icons.close_rounded,
                            ),
                          ),
                        Expanded(
                          flex: 3,
                          child: widget.hold
                              ? _HoldButton(
                                  label: widget.action,
                                  color: accent,
                                  onDone: () => Navigator.pop(context, true),
                                )
                              : _ConfirmButton(
                                  label: widget.action,
                                  icon: widget.cancel
                                      ? widget.icon
                                      : Icons.check_rounded,
                                  color: accent,
                                  text: tone.fill.$3,
                                  shine: loop,
                                  onTap: () => Navigator.pop(context, true),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return _GameCase(tone: tone, width: 500, child: content);
  }
}

/// Amber and dark diagonal stripes, as on a hazard sign.
class _Hazard extends CustomPainter {
  const _Hazard();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xffffbf68),
    );
    final dark = Paint()
      ..color = const Color(0x40000000)
      ..strokeWidth = 4;
    for (double x = -size.height; x < size.width; x += 9) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), dark);
    }
  }

  @override
  bool shouldRepaint(_Hazard old) => false;
}

/// No button is lower than this unless its place says so: left to themselves
/// they would close up around their words.
const _buttonHeight = 34.0;

/// The second choice beside a confirm button: the same plate, unlit.
class _QuietButton extends StatelessWidget {
  const _QuietButton(this.label, this.onTap, {required this.icon});
  final String label;
  final VoidCallback? onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: _buttonHeight),
    child: Material(
      color: const Color(0x24a9c4e4),
      clipBehavior: Clip.antiAlias,
      shape: const _Lean(side: BorderSide(color: Color(0x59a9c4e4))),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              spacing: 7,
              children: [
                Icon(icon, size: 16, color: _ice),
                _T(label, maxLines: 1, style: _sport(13.5, _ice)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The confirm button: the accent fill with a top gloss, an italic label,
/// a double arrow and a shine that sweeps across now and then.
class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton({
    required this.label,
    required this.color,
    required this.text,
    required this.onTap,
    required this.icon,
    this.arrow = true,
    this.shine,
  });
  final String label;
  final Color color, text;

  /// Says what the button does, before its label.
  final IconData icon;

  /// Whether a double arrow follows the label. Without it the icon and the
  /// words are larger: for closing, and for the one act of a game.
  final bool arrow;
  final VoidCallback onTap;
  final Animation<double>? shine;

  static const _shape = _Lean();

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: _buttonHeight),
    child: Material(
      color: color,
      shape: _shape,

      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: _shape,
        onTap: onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [white.withAlpha(90), white.withAlpha(0)],
                      stops: const [0, .6],
                    ),
                  ),
                ),
              ),
            ),
            if (shine != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: shine!,
                    builder: (_, _) {
                      // One sweep every two seconds, then a rest.
                      final t = (shine!.value * 3) % 1 * 2;
                      if (t > .999) return const SizedBox.shrink();
                      return FractionalTranslation(
                        translation: Offset(-1 + 2 * t, 0),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: const Alignment(-1, -.4),
                              end: const Alignment(1, .4),
                              colors: [
                                white.withAlpha(0),
                                white.withAlpha(130),
                                white.withAlpha(0),
                              ],
                              stops: const [.38, .5, .62],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: arrow ? 17 : 25, color: text),
                    SizedBox(width: arrow ? 6 : 9),
                    _T(
                      label,
                      style: TextStyle(
                        fontSize: arrow ? 13.5 : 17,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        letterSpacing: .2,
                        color: text,
                      ),
                    ),
                    if (arrow) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.double_arrow_rounded, size: 15, color: text),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Press and hold to confirm: the bar fills over a second and a half and
/// drains again if the finger lifts early.
class _HoldButton extends StatefulWidget {
  const _HoldButton({
    required this.label,
    required this.color,
    required this.onDone,
  });
  final String label;
  final Color color;
  final VoidCallback onDone;

  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton>
    with SingleTickerProviderStateMixin {
  late final fill =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1500),
        reverseDuration: const Duration(milliseconds: 300),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          HapticFeedback.heavyImpact();
          widget.onDone();
        }
      });

  @override
  void dispose() {
    fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.color;
    return GestureDetector(
      onTapDown: (_) => fill.forward(),
      onTapUp: (_) => fill.reverse(),
      onTapCancel: fill.reverse,
      child: AnimatedBuilder(
        animation: fill,
        builder: (_, _) => Container(
          clipBehavior: Clip.antiAlias,
          decoration: ShapeDecoration(
            color: Color.lerp(const Color(0xff2a1420), c, .18),
            shape: _Lean(side: BorderSide(color: c, width: 1.5)),
            shadows: [
              BoxShadow(
                color: c.withAlpha(40 + (fill.value * 120).round()),
                blurRadius: 16,
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: fill.value,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [c.withAlpha(150), c]),
                  ),
                ),
              ),
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.touch_app_rounded,
                          size: 16,
                          color: white,
                        ),
                        const SizedBox(width: 8),
                        _T(
                          widget.label,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            color: white,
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
      ),
    );
  }
}
