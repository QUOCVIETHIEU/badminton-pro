part of 'main.dart';

/// Red for actions that cost or delete something.
const _danger = Color(0xffff5468);

/// One figure in a confirmation: icon, label, value and its colour.
typedef _Figure = (IconData icon, String label, String value, Color color);

/// A game-style confirmation: an emblem (the event's cup or an icon badge),
/// a kicker and title, figure tiles, what goes and what stays, a warning,
/// and the buttons. With [hold] the player presses and holds to confirm,
/// so a stray tap never deletes anything. Resolves to true on confirm.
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
  String? goal,
  required String action,
  bool hold = false,
}) async =>
    await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: _tr('Cancel'),
      barrierColor: const Color(0xd9020811),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, _, _) => _GameDialog(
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
        goal: goal,
        action: action,
        hold: hold,
      ),
      transitionBuilder: (_, a, _, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(
            begin: .88,
            end: 1.0,
          ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
          child: child,
        ),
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
    required this.goal,
    required this.action,
    required this.hold,
  });
  final Color accent;
  final IconData icon;
  final String kicker, title, action;
  final String? subtitle, warning, story, goal;
  final Trophy? trophy;
  final bool dimTrophy, hold;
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
  // The ambient loop: rays turn, the edge breathes, a shine crosses the
  // confirm button.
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

  static const _shape = BeveledRectangleBorder(
    borderRadius: BorderRadius.only(
      topLeft: Radius.circular(20),
      bottomRight: Radius.circular(20),
    ),
  );

  Color get accent => widget.accent;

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

  Widget _emblem() => SizedBox(
    width: 92,
    height: 96,
    child: Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        // Light rays turning slowly behind the emblem.
        AnimatedBuilder(
          animation: loop,
          builder: (_, _) => Transform.rotate(
            angle: loop.value * 2 * pi / 3,
            child: CustomPaint(
              size: const Size.square(150),
              painter: _Rays(accent),
            ),
          ),
        ),
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [accent.withAlpha(120), accent.withAlpha(0)],
            ),
          ),
        ),
        ScaleTransition(
          scale: CurvedAnimation(
            parent: intro,
            curve: const Interval(0, .55, curve: Curves.easeOutBack),
          ),
          child: widget.trophy != null
              ? SizedBox(
                  width: 88,
                  height: 94,
                  child: TrophyView(widget.trophy!, dim: widget.dimTrophy),
                )
              : SizedBox(
                  width: 56,
                  height: 62,
                  child: CustomPaint(
                    painter: _HexPainter(
                      fill: [
                        Color.lerp(accent, white, .45)!,
                        accent,
                        Color.lerp(accent, Colors.black, .55)!,
                      ],
                      edge: white.withAlpha(180),
                      glow: accent,
                      selected: false,
                    ),
                    child: Icon(
                      widget.icon,
                      size: 26,
                      color: const Color(0xff0b1522),
                    ),
                  ),
                ),
        ),
      ],
    ),
  );

  Widget _heading(Color onAccent) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // The kicker as a solid tag in the accent colour.
      Container(
        padding: const EdgeInsets.fromLTRB(7, 3, 10, 3),
        decoration: ShapeDecoration(
          gradient: LinearGradient(
            colors: [accent, Color.lerp(accent, white, .2)!],
          ),
          shape: const BeveledRectangleBorder(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(6),
              bottomRight: Radius.circular(6),
            ),
          ),
          shadows: [BoxShadow(color: accent.withAlpha(90), blurRadius: 10)],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(widget.icon, size: 12, color: onAccent),
            const SizedBox(width: 5),
            _T(
              widget.kicker.toUpperCase(),
              maxLines: 1,
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
                color: onAccent,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 5),
      _T(
        widget.title,
        maxLines: 2,
        style: TextStyle(
          fontSize: 22,
          height: 1.05,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          letterSpacing: -.5,
          color: white,
          shadows: [
            Shadow(color: accent.withAlpha(110), blurRadius: 18),
            const Shadow(color: Colors.black54, offset: Offset(0, 2)),
          ],
        ),
      ),
      if (widget.subtitle != null) ...[
        const SizedBox(height: 6),
        Row(
          children: [
            Container(width: 18, height: 2, color: accent.withAlpha(180)),
            const SizedBox(width: 7),
            Flexible(
              child: _T(
                widget.subtitle!,
                maxLines: 2,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .3,
                  color: _ice,
                ),
              ),
            ),
          ],
        ),
      ],
    ],
  );

  /// A glowing rule that fades out at both ends.
  Widget _rule() => Container(
    height: 1.5,
    margin: const EdgeInsets.symmetric(vertical: 9),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          accent.withAlpha(0),
          accent.withAlpha(210),
          accent.withAlpha(0),
        ],
      ),
      boxShadow: [BoxShadow(color: accent.withAlpha(110), blurRadius: 8)],
    ),
  );

  Widget _figure(_Figure f) => Expanded(
    child: Container(
      padding: const EdgeInsets.fromLTRB(9, 6, 7, 7),
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [f.$4.withAlpha(42), f.$4.withAlpha(6)],
        ),
        shape: BeveledRectangleBorder(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(9),
            bottomRight: Radius.circular(9),
          ),
          side: BorderSide(color: f.$4.withAlpha(95)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 17,
                height: 17,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: f.$4.withAlpha(36),
                  border: Border.all(color: f.$4.withAlpha(130)),
                ),
                child: Icon(f.$1, size: 10, color: f.$4),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: _T(
                  f.$2,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  style: const TextStyle(fontSize: 9.5, color: _muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          _T(
            f.$3,
            maxLines: 1,
            overflow: TextOverflow.fade,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              color: f.$4,
              shadows: [Shadow(color: f.$4.withAlpha(120), blurRadius: 12)],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _list(String heading, List<String> items, Color color, bool gone) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
          decoration: BoxDecoration(
            color: color.withAlpha(16),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: color.withAlpha(70)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _T(
                heading.toUpperCase(),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.3,
                  color: color,
                ),
              ),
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

  /// The warning as a slim strip with a hazard-striped tab.
  Widget _warning() => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: const Color(0x14ffbf68),
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: const Color(0x55ffbf68)),
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(
            width: 30,
            child: CustomPaint(
              painter: _Hazard(),
              child: Center(
                child: Icon(
                  Icons.priority_high_rounded,
                  size: 16,
                  color: Color(0xff1a1206),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: _T(
                widget.warning!,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xffffd9a3),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  /// Cancel: a quiet outlined button, sized to its word.
  Widget _cancel() => Material(
    color: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(7),
      side: const BorderSide(color: Color(0x554ea8df)),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: () => Navigator.pop(context, false),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Center(
          widthFactor: 1,
          child: _T(
            'Cancel',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: .3,
              color: _ice,
            ),
          ),
        ),
      ),
    ),
  );

  /// A short introduction to what is being confirmed, and its goal.
  Widget _story() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (widget.story != null)
        _T(
          widget.story!,
          maxLines: 4,
          style: const TextStyle(fontSize: 12, height: 1.5, color: _ice),
        ),
      if (widget.goal != null) ...[
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(Icons.sports_score_rounded, size: 13, color: accent),
            const SizedBox(width: 6),
            Flexible(
              child: _T(
                widget.goal!,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  fontStyle: FontStyle.italic,
                  color: accent,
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
    final onAccent = accent.computeLuminance() > .5 ? navy : white;
    final body = Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.story != null || widget.goal != null) ...[
            _stagger(1, _story()),
            const SizedBox(height: 12),
          ],
          if (widget.figures.isNotEmpty)
            _stagger(
              2,
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 7,
                  children: [for (final f in widget.figures) _figure(f)],
                ),
              ),
            ),
          if (widget.lose.isNotEmpty || widget.keep.isNotEmpty) ...[
            const SizedBox(height: 10),
            _stagger(
              2,
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _list('Will be deleted', widget.lose, _danger, true),
                    const SizedBox(width: 8),
                    _list('Will be kept', widget.keep, lime, false),
                  ],
                ),
              ),
            ),
          ],
          if (widget.warning != null) ...[
            const SizedBox(height: 10),
            _stagger(3, _warning()),
          ],
        ],
      ),
    );
    // The footer: a darker strip, the buttons sized to their words.
    final footer = Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 11),
      decoration: const BoxDecoration(
        color: Color(0x80040b16),
        border: Border(top: BorderSide(color: Color(0x264ea8df))),
      ),
      child: _stagger(
        4,
        SizedBox(
          height: 36,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _cancel(),
              const SizedBox(width: 8),
              widget.hold
                  ? SizedBox(
                      width: 210,
                      child: _HoldButton(
                        label: widget.action,
                        color: accent,
                        onDone: () => Navigator.pop(context, true),
                      ),
                    )
                  : _ConfirmButton(
                      label: widget.action,
                      color: accent,
                      text: onAccent,
                      shine: loop,
                      onTap: () => Navigator.pop(context, true),
                    ),
            ],
          ),
        ),
      ),
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The header, lit by the cup.
        CustomPaint(
          painter: _DialogFrame(accent),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 16, 0),
            child: Row(
              children: [
                _emblem(),
                const SizedBox(width: 12),
                Expanded(child: _stagger(0, _heading(onAccent))),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _stagger(1, _rule()),
        ),
        body,
        footer,
      ],
    );
    // The edge breathes with the loop; the content is built once.
    final card = AnimatedBuilder(
      animation: loop,
      builder: (_, child) {
        final pulse = .5 + .5 * sin(loop.value * 6 * pi);
        return Container(
          width: 480,
          clipBehavior: Clip.antiAlias,
          decoration: ShapeDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xfc173556), Color(0xfc0b1a31), Color(0xfc060f1f)],
              stops: [0, .55, 1],
            ),
            shape: _shape.copyWith(
              side: BorderSide(
                color: Color.lerp(accent.withAlpha(170), accent, pulse)!,
                width: 1.5,
              ),
            ),
            shadows: [
              BoxShadow(
                color: accent.withAlpha(50 + (40 * pulse).round()),
                blurRadius: 26 + 10 * pulse,
              ),
              const BoxShadow(color: Colors.black54, blurRadius: 24),
            ],
          ),
          child: child,
        );
      },
      child: content,
    );
    // One screen, never scrolled: shrink on short phones (see DESIGN.md).
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Center(
          child: Material(
            type: MaterialType.transparency,
            child: FittedBox(fit: BoxFit.scaleDown, child: card),
          ),
        ),
      ),
    );
  }
}

/// Soft light rays fanning out from the centre, fading with distance.
class _Rays extends CustomPainter {
  const _Rays(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withAlpha(70), color.withAlpha(0)],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    const rays = 12;
    for (var i = 0; i < rays; i++) {
      final a = i * 2 * pi / rays, w = pi / rays * .55;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(c.dx + r * cos(a - w), c.dy + r * sin(a - w))
          ..lineTo(c.dx + r * cos(a + w), c.dy + r * sin(a + w))
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Rays old) => old.color != color;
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

/// The header's light: an accent wash and a striped band, top right.
class _DialogFrame extends CustomPainter {
  const _DialogFrame(this.accent);
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // A wash of the accent behind the emblem, as if lit by the cup.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: Alignment.topLeft,
          radius: 1.1,
          colors: [accent.withAlpha(48), accent.withAlpha(0)],
        ).createShader(Rect.fromLTWH(0, 0, w * .8, h)),
    );
    // Diagonal stripes fading out from the top right, on their own layer
    // so the fade only erases the stripes.
    canvas.saveLayer(Rect.fromLTWH(w * .5, 0, w * .5, 64), Paint());
    final stripe = Paint()
      ..color = accent.withAlpha(14)
      ..strokeWidth = 7;
    for (double x = w * .55; x < w + h; x += 16) {
      canvas.drawLine(Offset(x, 0), Offset(x - 60, 60), stripe);
    }
    canvas.drawRect(
      Rect.fromLTWH(w * .5, 0, w * .5, 64),
      Paint()
        ..blendMode = BlendMode.dstOut
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0xff000000)],
        ).createShader(Rect.fromLTWH(w * .5, 0, w * .5, 64)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DialogFrame old) => old.accent != accent;
}

/// The confirm button: the accent fill with a top gloss, an italic label,
/// a double arrow and a shine that sweeps across now and then.
class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton({
    required this.label,
    required this.color,
    required this.text,
    required this.onTap,
    this.shine,
  });
  final String label;
  final Color color, text;
  final VoidCallback onTap;
  final Animation<double>? shine;

  static const _shape = BeveledRectangleBorder(
    borderRadius: BorderRadius.only(
      topLeft: Radius.circular(8),
      bottomRight: Radius.circular(8),
    ),
  );

  @override
  Widget build(BuildContext context) => Material(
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
            padding: const EdgeInsets.fromLTRB(18, 0, 14, 0),
            child: Center(
              widthFactor: 1,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _T(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      letterSpacing: .2,
                      color: text,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.double_arrow_rounded, size: 15, color: text),
                ],
              ),
            ),
          ),
        ],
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
            shape: _cut.copyWith(side: BorderSide(color: c, width: 1.5)),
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
