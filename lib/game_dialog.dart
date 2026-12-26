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

class _GameDialog extends StatelessWidget {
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
    required this.action,
    required this.hold,
  });
  final Color accent;
  final IconData icon;
  final String kicker, title, action;
  final String? subtitle, warning;
  final Trophy? trophy;
  final bool dimTrophy, hold;
  final List<_Figure> figures;
  final List<String> lose, keep;

  static const _shape = BeveledRectangleBorder(
    borderRadius: BorderRadius.only(
      topLeft: Radius.circular(20),
      bottomRight: Radius.circular(20),
    ),
  );

  Widget _emblem() => SizedBox(
    width: 96,
    height: 108,
    child: Stack(
      alignment: Alignment.center,
      children: [
        // A lit ring behind the emblem.
        Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [accent.withAlpha(80), accent.withAlpha(0)],
            ),
          ),
        ),
        if (trophy != null)
          Positioned.fill(
            top: 4,
            bottom: 4,
            child: TrophyView(trophy!, dim: dimTrophy),
          )
        else
          SizedBox(
            width: 64,
            height: 70,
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
              child: Icon(icon, size: 30, color: const Color(0xff0b1522)),
            ),
          ),
      ],
    ),
  );

  Widget _figure(_Figure f) => Expanded(
    child: Container(
      padding: const EdgeInsets.fromLTRB(9, 6, 8, 7),
      decoration: BoxDecoration(
        color: const Color(0x4d061120),
        border: Border(
          left: BorderSide(color: f.$4, width: 2.5),
          top: const BorderSide(color: Color(0x264ea8df)),
          right: const BorderSide(color: Color(0x264ea8df)),
          bottom: const BorderSide(color: Color(0x264ea8df)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(f.$1, size: 11, color: f.$4.withAlpha(220)),
              const SizedBox(width: 4),
              Flexible(
                child: _T(
                  f.$2,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  style: const TextStyle(fontSize: 10, color: _muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          _T(
            f.$3,
            maxLines: 1,
            overflow: TextOverflow.fade,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              color: f.$4,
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
                          maxLines: 1,
                          overflow: TextOverflow.fade,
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

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final onAccent = accent.computeLuminance() > .5 ? navy : white;
    final card = Container(
      width: 560,
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xfa16324f), Color(0xfa08152a)],
        ),
        shape: _shape.copyWith(
          side: BorderSide(color: accent.withAlpha(200), width: 1.5),
        ),
        shadows: [
          BoxShadow(color: accent.withAlpha(70), blurRadius: 30),
          const BoxShadow(color: Colors.black54, blurRadius: 24),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _DialogFrame(accent)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _emblem(),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(width: 14, height: 2, color: accent),
                              const SizedBox(width: 6),
                              Flexible(
                                child: _T(
                                  kicker.toUpperCase(),
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 2,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          _T(
                            title,
                            maxLines: 2,
                            style: const TextStyle(
                              fontSize: 24,
                              height: 1.08,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              letterSpacing: -.4,
                              color: white,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 4),
                            _T(
                              subtitle!,
                              maxLines: 2,
                              style: const TextStyle(
                                fontSize: 12,
                                color: _muted,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (figures.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 6,
                      children: [for (final f in figures) _figure(f)],
                    ),
                  ),
                ],
                if (lose.isNotEmpty || keep.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _list('Will be deleted', lose, _danger, true),
                        const SizedBox(width: 8),
                        _list('Will be kept', keep, lime, false),
                      ],
                    ),
                  ),
                ],
                if (warning != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x1fffbf68),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0x66ffbf68)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 17,
                          color: Color(0xffffbf68),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _T(
                            warning!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xffffd9a3),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  height: 50,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _hubButton(
                          'Cancel',
                          () => Navigator.pop(context, false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: hold
                            ? _HoldButton(
                                label: action,
                                color: accent,
                                onDone: () => Navigator.pop(context, true),
                              )
                            : _ConfirmButton(
                                label: action,
                                color: accent,
                                text: onAccent,
                                onTap: () => Navigator.pop(context, true),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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

/// Corner brackets and a striped band in the dialog's accent.
class _DialogFrame extends CustomPainter {
  const _DialogFrame(this.accent);
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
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
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = accent;
    canvas.drawPath(
      Path()
        ..moveTo(w - 40, 8)
        ..lineTo(w - 8, 8)
        ..lineTo(w - 8, 40),
      line,
    );
    canvas.drawPath(
      Path()
        ..moveTo(8, h - 40)
        ..lineTo(8, h - 8)
        ..lineTo(40, h - 8),
      line,
    );
  }

  @override
  bool shouldRepaint(_DialogFrame old) => old.accent != accent;
}

/// The confirm button: the accent fill, an italic label and a double arrow.
class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton({
    required this.label,
    required this.color,
    required this.text,
    required this.onTap,
  });
  final String label;
  final Color color, text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    shape: _cut,
    elevation: 6,
    shadowColor: color.withAlpha(120),
    child: InkWell(
      customBorder: _cut,
      onTap: onTap,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _T(
                  label,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    color: text,
                  ),
                ),
                const SizedBox(width: 10),
                Icon(Icons.double_arrow_rounded, size: 22, color: text),
              ],
            ),
          ),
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
                          size: 20,
                          color: white,
                        ),
                        const SizedBox(width: 8),
                        _T(
                          widget.label,
                          style: const TextStyle(
                            fontSize: 17,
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
