part of 'main.dart';

enum _Glyph { left, right, clear, drop, smash, pause, sound, mute }

class SetIndicator extends StatelessWidget {
  const SetIndicator({super.key, required this.game, required this.scale});
  final Match game;
  final double scale;

  @override
  Widget build(BuildContext context) {
    Widget wins(int count, Color team) => Container(
      width: 34,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: team.withAlpha(68),
        border: Border(bottom: BorderSide(color: team, width: 3)),
      ),
      child: Text(
        '$count',
        textScaler: TextScaler.noScaling,
        style: const TextStyle(
          color: white,
          fontWeight: FontWeight.w900,
          fontSize: 18,
        ),
      ),
    );
    return IgnorePointer(
      child: SafeArea(
        bottom: false,
        left: false,
        right: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.only(top: 6 * scale),
            child: Semantics(
              label:
                  '${game.setLabel}. Sets won: you ${game.setsWon}, opponent ${game.setsLost}',
              excludeSemantics: true,
              child: SizedBox(
                width: 152 * scale,
                height: 32 * scale,
                child: FittedBox(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ColoredBox(
                      color: const Color(0xf2091827),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          wins(game.setsWon, Colors.blueAccent),
                          SizedBox(
                            width: 84,
                            child: Text(
                              game.setLabel,
                              textAlign: TextAlign.center,
                              textScaler: TextScaler.noScaling,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                                color: lime,
                              ),
                            ),
                          ),
                          wins(game.setsLost, Colors.redAccent),
                        ],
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

  static const _scoreWidth = 246.0, _rowHeight = 44.0;

  Widget _score(bool human) {
    final energy = (human ? game.me : game.cpu).stamina;
    final percent = '${energy.round()}%';
    final serving = human == game.serving;
    final color = energy > 50
        ? const Color(0xff51edb4)
        : energy > 25
        ? const Color(0xffffcc55)
        : const Color(0xffff6654);
    return Container(
      width: _scoreWidth,
      height: _rowHeight,
      color: const Color(0xf2091827),
      child: Row(
        children: [
          Container(
            width: 5,
            color: human ? Colors.blueAccent : Colors.redAccent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Text(
                      human ? 'YOU' : 'OPPONENT',
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        color: white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .4,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (serving)
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: lime,
                        ),
                      ),
                    const Spacer(),
                    Text(
                      percent,
                      semanticsLabel: 'Stamina $percent',
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        color: color,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [ui.FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: Container(
                      height: 7,
                      color: Colors.white24,
                      alignment: Alignment.centerLeft,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: energy / 100),
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOut,
                        builder: (_, fill, _) => FractionallySizedBox(
                          widthFactor: fill,
                          child: ColoredBox(
                            color: color,
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 40,
            color: serving ? lime : Colors.white12,
            alignment: Alignment.center,
            child: Text(
              '${human ? game.a : game.b}',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: serving ? navy : white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _drinkButton() {
    final enabled = game.canDrink && onDrink != null;
    final tint = enabled ? lime : const Color(0xffa3b0c2);
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Drink to restore 30 stamina, ${game.bottles} bottles left',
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
                Text(
                  '×${game.bottles}',
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    color: white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final g = game;
      final base = min(
        bounds.maxHeight * .192,
        bounds.maxWidth * .084,
      ).clamp(48.0, 96.0);
      final moveSize = base * 1.42025;
      final compact = bounds.maxWidth < 12 * base;
      final movePadding = base * (compact ? .06 : .09);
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
      final smashRight = (lowerPitch + d - smashSize) / 2;

      final panelWidth = min(_scoreWidth * hudScale, bounds.maxWidth * .29);
      final panelHeight = (2 * _rowHeight + 1) * panelWidth / _scoreWidth;
      final drinkHeight = max(44.0, 40 * hudScale);
      final drinkTop = panelHeight + 16 * hudScale;
      final serving = g.phase == Phase.ready && g.serving;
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
        bool selected = false,
        bool hint = false,
        String? caption,
        Shot? shot,
        double? direction,
      }) => Positioned(
        key: ValueKey(name),
        left: left,
        right: right,
        bottom: bottom,
        top: top,
        child: _Pad(
          icon: icon,
          name: name,
          diameter: diameter ?? d,
          hitPadding: hitPadding,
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
          power: direction != null
              ? (selected ? g.aimCharge : null)
              : shot != null && g.queued == shot
              ? g.charge
              : null,
          limit: direction != null
              ? g.sidelines.limit
              : shot == Shot.clear
              ? Match.longClear
              : null,
          risky: direction != null ? g.wide : g.risky,
        ),
      );
      Widget stroke(Shot s, _Glyph glyph, double right, double bottom) => key(
        glyph,
        labels[s.index],
        () {
          if (g.canReturn) g.play(s);
        },
        diameter: s == Shot.smash ? smashSize : d,
        right: right,
        bottom: bottom + shotBottom,
        hitPadding: shotPadding,
        shot: s,
        selected: g.queued == s,
        hint: s == Shot.smash && g.smashReady,
      );
      return Stack(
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
          Positioned(
            left: 0,
            top: 0,
            width: panelWidth,
            child: FittedBox(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _score(true),
                    const SizedBox(height: 1),
                    _score(false),
                  ],
                ),
              ),
            ),
          ),
          if (g.phase != Phase.over)
            Positioned(
              top: drinkTop,
              left: 0,
              height: drinkHeight,
              width: min(panelWidth, max(94.0, 125 * hudScale)),
              child: _drinkButton(),
            ),
          if (g.live || g.phase == Phase.point)
            Positioned(
              top: drinkTop + drinkHeight + 3,
              left: 0,
              width: min(bounds.maxWidth * .215, 182 * hudScale),
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: navy.withAlpha(215),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: Text(
                      g.live ? '${g.hits}   /   ${g.info}' : g.info,
                      style: TextStyle(
                        fontSize: 11,
                        color: g.live
                            ? white
                            : g.serving
                            ? lime
                            : const Color(0xffffbb83),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (!g.setFinished) ...[
            key(
              _Glyph.left,
              'Aim left',
              () => g.selectAim(-1),
              diameter: moveSize,
              hitPadding: movePadding,
              left: 0,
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
              left: moveSize + base * (compact ? .22 : .37),
              bottom: 0,
              direction: 1,
              selected: g.aim == 1,
            ),
            // Serve prompts occupy the same slots as drop and clear.
            if (!serving) stroke(Shot.drop, _Glyph.drop, lowerPitch, 0),
            if (!serving) stroke(Shot.clear, _Glyph.clear, 0, 0),
            stroke(Shot.smash, _Glyph.smash, smashRight, upperRow),
            if (g.smashReady)
              Positioned(
                right: 0,
                width: lowerPitch + d + 2 * shotPadding,
                bottom: raise + upperRow + smashSize + 5,
                child: IgnorePointer(
                  child: Text(
                    'SMASH NOW',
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
    },
  );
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
          padding: EdgeInsets.all(widget.hitPadding),
          child: AnimatedScale(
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
                        alignment: const Alignment(0, .57),
                        child: ExcludeSemantics(
                          child: Text(
                            widget.caption!,
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              fontSize: d * .132,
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

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 100);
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
      case _Glyph.smash:
        c.drawCircle(const Offset(47, 38), 7.5, p..style = PaintingStyle.fill);
        fill(
          Path()
            ..moveTo(35, 47)
            ..quadraticBezierTo(46, 41, 56, 45)
            ..lineTo(62, 61)
            ..lineTo(69, 69)
            ..lineTo(49, 77)
            ..lineTo(45, 62)
            ..close(),
        );
        line(39, 50, 26, 59, 7);
        line(26, 59, 32, 40, 5);
        line(54, 48, 67, 41, 7);
        line(67, 41, 77, 29, 5);
        line(53, 72, 43, 81, 9);
        line(62, 69, 73, 75, 8);
        // Anchor the grip at the original hand and align the shaft to the hoop.
        c.save();
        c.translate(32, 40);
        c.rotate(-.32);
        line(0, -7, 0, 0, 1.9);
        line(0, -1.9, 0, 2.2, 3.1);
        c.drawOval(
          const Rect.fromLTWH(-4.8, -21, 9.6, 14),
          p
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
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
