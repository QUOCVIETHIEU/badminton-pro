part of 'main.dart';

/// The frame every close look at gear shares: the item on its [stage], its
/// plate and button at the top left, one bar of controls at the foot.
class _ViewerCase extends StatelessWidget {
  const _ViewerCase({
    required this.tier,
    required this.closeUp,
    required this.stage,
    required this.item,
    required this.style,
    required this.gains,
    required this.effects,
    required this.bar,
    this.onTake,
    this.take,
    this.option,
  });
  final int tier;

  /// Looking at a detail: the plate is out of the way.
  final bool closeUp;
  final Widget Function(Size size) stage;
  final RowData item;
  final String style;
  final List<_Gain> gains;
  final List<(String, String)> effects;
  final Widget bar;

  /// Buys the item, or equips one already owned. Null while it is in use.
  final VoidCallback? onTake;

  /// The words on its button, where the usual ones do not do.
  final String? take;

  /// A choice the player has for this item, under its plate.
  final Widget? option;

  /// Under the plate, which already has the price.
  Widget _takeButton(VoidCallback take, {bool dye = false}) => SizedBox(
    height: 43,
    child: _PrimeButton(
      dye
          ? 'Change colour'
          : this.take ??
                (item.numAt('owned') > 0
                    ? 'Equip'
                    : switch (item['category']) {
                        'Racket' => 'Buy racket',
                        'Shoes' => 'Buy shoes',
                        _ => 'Buy kit',
                      }),
      _classOf(item),
      take,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final tone = _Tone.tier(tier);
    // While a colour not yet paid for is tried on, the button buys that.
    final dye = _Dyer.of(context)?.onBuy;
    final act = dye ?? onTake;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.zero,
      child: SizedBox(
        // Smaller than the screen, so it reads as a display case over the
        // store rather than another page.
        width: min(920, screen.width * .8),
        height: min(540, screen.height * .84),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _CaseFrame(tone)),
            ClipPath(
              clipper: const _CaseClip(),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  LayoutBuilder(builder: (_, box) => stage(box.biggest)),
                  // Out of the way while looking at a detail.
                  Positioned(
                    left: 11,
                    top: 9,
                    child: IgnorePointer(
                      ignoring: closeUp,
                      child: AnimatedOpacity(
                        opacity: closeUp ? 0 : 1,
                        duration: const Duration(milliseconds: 180),
                        child: SizedBox(
                          // Smaller on narrow phones, to stay off the item.
                          width: 289 * min(1, screen.width / 874),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 9,
                            children: [
                              FittedBox(
                                child: _GearPlate(
                                  item: item,
                                  style: style,
                                  gains: gains,
                                  effects: effects,
                                ),
                              ),
                              // Side by side where there is a choice, so the
                              // two stay clear of the controls below.
                              if (option case final option?)
                                FittedBox(
                                  alignment: Alignment.centerLeft,
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    spacing: 6,
                                    children: [
                                      option,
                                      if (act case final take?)
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            minWidth: 150,
                                          ),
                                          child: _takeButton(
                                            take,
                                            dye: dye != null,
                                          ),
                                        ),
                                    ],
                                  ),
                                )
                              else if (act case final take?)
                                // Short of the grip, which lies below.
                                FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: .68,
                                  child: _takeButton(take, dye: dye != null),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 15,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(fit: BoxFit.scaleDown, child: bar),
                    ),
                  ),
                  // The item passes behind the frame, never over it.
                  IgnorePointer(
                    child: CustomPaint(painter: _CaseFrame(tone, front: true)),
                  ),
                ],
              ),
            ),
            Positioned(right: 4, top: 0, child: _CaseClose(tone)),
          ],
        ),
      ),
    );
  }
}

/// A choice of a few words under the plate, for the [_ViewerCase.option].
Widget _optionTabs(
  int tier,
  List<String> labels,
  int lit,
  ValueChanged<int> onPick,
) => DecoratedBox(
  decoration: ShapeDecoration(
    color: const Color(0xff101929),
    shape: _Lean(side: BorderSide(color: _classLight(tier).withAlpha(90))),
  ),
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
    child: _LeanTabs(tier: tier, labels: labels, lit: lit, onPick: onPick),
  ),
);

/// The item's plate, in the style of the purchase dialog: its rarity and
/// price, its name, its figures as bars of blocks and, on one quiet
/// line, what those do in a match. Its last row chooses the main colour.
/// Nothing is said twice.
class _GearPlate extends StatelessWidget {
  const _GearPlate({
    required this.item,
    required this.style,
    required this.gains,
    required this.effects,
  });
  final RowData item;
  final String style;
  final List<_Gain> gains;
  final List<(String, String)> effects;

  @override
  Widget build(BuildContext context) {
    final name = _gearName(item), cut = name.indexOf(' ');
    final tier = _classOf(item), light = _classLight(tier);
    Widget effect(String label, String value) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        _T(label.toUpperCase(), style: _sport(10, const Color(0xff93a3b8))),
        Text(value, style: _sport(12, light)),
      ],
    );
    final price = _sport(19);
    final dyer = _Dyer.of(context);
    final plate = Container(
      width: 304,
      clipBehavior: Clip.antiAlias,
      decoration: const ShapeDecoration(shape: _cut),
      foregroundDecoration: ShapeDecoration(
        shape: _cut.copyWith(
          side: BorderSide(color: light.withAlpha(70), width: .8),
        ),
      ),
      child: CustomPaint(
        painter: _WallPainter(tier),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            0,
            13,
            16,
            dyer == null ? 13 : 20 + _DyeRow.height,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _RarityBadge(_badgeOf(item), size: 10, inset: 16),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: item['equipped'] != null
                            ? _T('Equipped', style: _sport(13, lime))
                            : item['category'] != 'Drink' &&
                                  item.numAt('owned') > 0
                            ? _T('Already owned', style: _sport(13, lime))
                            : Text(
                                usd(item.numAt('price') + (dyer?.cost ?? 0)),
                                style: price,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 5),
                    // The name, and beside it the model and how it plays.
                    _fit(
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            (cut < 0 ? name : name.substring(0, cut))
                                .toUpperCase(),
                            style: _sport(27).copyWith(height: 1.1),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (cut > 0)
                                Text(
                                  name.substring(cut + 1).toUpperCase(),
                                  style: _sport(11, light),
                                ),
                              _T(
                                style.toUpperCase(),
                                style: _sport(10, const Color(0xff93a3b8)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 9),
                    // Laid out wider and shrunk to fit: all of it is 15%
                    // smaller, and still ends in line with the price.
                    FittedBox(
                      child: SizedBox(
                        width: 272 / .85,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (i, g) in gains.indexed) ...[
                              if (i > 0) const SizedBox(height: 8),
                              _GainBar(g, light),
                            ],
                            if (gains.isNotEmpty) const SizedBox(height: 11),
                            _fit(
                              Row(
                                spacing: 18,
                                children: [
                                  for (final (label, value) in effects)
                                    effect(label, value),
                                ],
                              ),
                            ),
                            if (item['category'] == 'Drink') ...[
                              const SizedBox(height: 9),
                              _T(
                                'In an event match, tap the bottle button to drink. It also lifts every rally until the set ends.',
                                maxLines: 3,
                                style: _sport(12, _ice).copyWith(height: 1.3),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    // The item can be turned through the plate, but not through the colours.
    final still = IgnorePointer(child: plate);
    if (dyer == null) return still;
    return Stack(
      children: [
        still,
        Positioned(left: 16, right: 16, bottom: 9, child: _DyeRow(dyer, light)),
      ],
    );
  }
}

/// One bar for the whole view: the quick views, then turning and zoom.
class _ViewBar extends StatefulWidget {
  const _ViewBar({
    required this.tier,
    required this.labels,
    required this.lit,
    required this.onView,
    required this.auto,
    required this.onAuto,
    required this.zoom,
    required this.onOut,
    required this.onIn,
  });
  final int tier;

  /// The quick views, the first of which is also the way back, and the one
  /// on show, if any.
  final List<String> labels;
  final int? lit;
  final ValueChanged<int> onView;
  final bool auto;
  final VoidCallback onAuto;
  final double zoom;
  final VoidCallback? onOut, onIn;

  @override
  State<_ViewBar> createState() => _ViewBarState();
}

class _ViewBarState extends State<_ViewBar> {
  Widget _control(
    IconData icon,
    String tip,
    VoidCallback? tap, {
    bool on = false,
  }) => IconButton(
    onPressed: tap,
    tooltip: _tr(tip),
    icon: Icon(icon, size: 17),
    color: on ? lime : _ice,
    disabledColor: const Color(0x44acbfd4),
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 36, height: 36),
    style: IconButton.styleFrom(
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final metal = _classMetal(widget.tier);
    // A blade of the frame's metal between the groups.
    final rule = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: SizedBox(
        width: 9,
        height: 17,
        child: CustomPaint(
          painter: _LeanPainter([
            metal[1].withAlpha(170),
            metal[1].withAlpha(90),
          ], blade: 1.8),
        ),
      ),
    );
    return DecoratedBox(
      // Solid, so the racket passing behind never shows through the labels.
      decoration: ShapeDecoration(
        shape: _cut.copyWith(
          side: BorderSide(
            color: Color.lerp(metal[1], const Color(0xff0a101b), .35)!,
            width: 1.2,
          ),
        ),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff152033), Color(0xff0a111d)],
        ),
        shadows: const [
          BoxShadow(
            color: Color(0x80000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(7, 4, 0, 4),
              child: _LeanTabs(
                tier: widget.tier,
                labels: widget.labels,
                lit: widget.lit,
                onPick: widget.onView,
              ),
            ),
            rule,
            _control(
              widget.auto ? Icons.pause_sharp : Icons.play_arrow_sharp,
              widget.auto ? 'Stop turning' : 'Turn by itself',
              widget.onAuto,
              on: widget.auto,
            ),
            rule,
            _control(Icons.remove_sharp, 'Zoom out', widget.onOut),
            SizedBox(
              width: 38,
              child: Text(
                '${widget.zoom.toStringAsFixed(1)}×',
                textAlign: TextAlign.center,
                style: _sport(13),
              ),
            ),
            _control(Icons.add_sharp, 'Zoom in', widget.onIn),
            rule,
            _control(
              Icons.restart_alt_sharp,
              'Reset view',
              () => widget.onView(0),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

/// A segmented control: a slanted plate in the colours of the close button
/// glides to what is [lit], and fades while nothing is.
class _LeanTabs extends StatefulWidget {
  const _LeanTabs({
    required this.tier,
    required this.labels,
    required this.lit,
    required this.onPick,
  });
  final int tier;
  final List<String> labels;
  final int? lit;
  final ValueChanged<int> onPick;

  @override
  State<_LeanTabs> createState() => _LeanTabsState();
}

class _LeanTabsState extends State<_LeanTabs> {
  // The segment last lit, where the marker waits.
  int _segment = 0;

  @override
  Widget build(BuildContext context) {
    const height = 28.0;
    final all = widget.labels, lit = widget.lit;
    _segment = lit ?? _segment;
    final (top, foot, ink) = _classFill(widget.tier);
    final style = Theme.of(context).textTheme.labelLarge!.merge(_sport(11.5));
    // Each segment is as wide as its word, so the gaps are even.
    final widths = [
      for (final v in all)
        19 +
            (TextPainter(
              text: TextSpan(text: _tr(v), style: style),
              textDirection: TextDirection.ltr,
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
            )..layout()).width.ceilToDouble(),
    ];
    const glide = Duration(milliseconds: 380);
    return SizedBox(
      width: widths.fold(0, (sum, w) => sum! + w),
      height: height,
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: glide,
            curve: Curves.easeOutCubic,
            left: widths.take(_segment).fold(0, (sum, w) => sum! + w),
            width: widths[_segment],
            top: 0,
            bottom: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 220),
              opacity: lit == null ? 0 : 1,
              child: CustomPaint(painter: _LeanPainter([top, foot])),
            ),
          ),
          Row(
            children: [
              for (final (i, v) in all.indexed)
                SizedBox(
                  width: widths[i],
                  height: height,
                  child: TextButton(
                    onPressed: () => widget.onPick(i),
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: i == lit ? ink : const Color(0xffa9bad0),
                      shape: const RoundedRectangleBorder(),
                      textStyle: style,
                    ),
                    child: _T(v, maxLines: 1),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
