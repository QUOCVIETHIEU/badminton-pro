part of 'main.dart';

/// The colour of a rarity, on Store cards and in the racket viewer.
Color _rarityColor(Object? rarity) => switch (rarity) {
  'Mythic' => const Color(0xffff7473),
  'Legendary' => _gold,
  'Epic' || 'Elite' => const Color(0xffc4a4ff),
  'Rare' => _aqua,
  'Uncommon' => lime,
  _ => _ice,
};

/// A price in dollars with its thousands parted, as in \$3,650.
String _usd(int n) =>
    '\$${'$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',')}';

/// The Store's classes of gear: the tiers grouped into three filter tabs.
enum _Grade {
  basic('Basic', 0, 2, _ice),
  advanced('Advanced', 3, 4, _aqua),
  premium('Premium', 5, 7, _gold),
  // Rackets start where the others end, so they have two classes of their own.
  fine('Premium', 1, 4, _aqua),
  ultra('Ultra premium', 5, 7, _gold);

  const _Grade(this.label, this.low, this.high, this.color);
  static List<_Grade> of(String category) => category == 'Racket'
      ? const [fine, ultra]
      : const [basic, advanced, premium];

  final String label;
  final int low, high;
  final Color color;
  bool holds(RowData item) =>
      item.numAt('tier') >= low && item.numAt('tier') <= high;
}

extension _Shop on _CareerMenuState {
  Widget _shop(Season s) {
    final owned = tab == 2;
    final all = s.items
        .where(
          // The club's loan racket is never for sale.
          (i) =>
              i['category'] == category &&
              (owned
                  ? i.numAt('owned') > 0
                  : category != 'Racket' || i.numAt('tier') > 0),
        )
        .toList();
    // A class with nothing in it falls back to all gear.
    final grades = _Grade.of(category);
    final chosen = grades.contains(grade) && all.any((i) => grade!.holds(i))
        ? grade
        : null;
    final list = [
      for (final i in all)
        if (chosen?.holds(i) ?? true) i,
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 32,
            child: Row(
              children: [
                _gradeTab(null, chosen == null, all.length),
                for (final g in grades)
                  _gradeTab(g, chosen == g, all.where(g.holds).length),
                const SizedBox(width: 10),
                Expanded(child: _shopNote(s)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: list.isEmpty
                ? Center(child: _cta('Browse gear', () => go(3)))
                : _ShopRail(
                    // Another list starts again from its first card.
                    key: ValueKey('$category/$owned/$chosen'),
                    count: list.length,
                    card: (i) => _product(s, list[i]),
                  ),
          ),
        ],
      ),
    );
  }

  /// What sits right of the filter: the team shirt switch, for kits.
  Widget _shopNote(Season s) {
    if (s.chapter < Season.teamChapter || category != 'Kit') {
      return const SizedBox();
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          const _T('National shirt'),
          Switch(
            value: s.teamKit,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: s.event != null
                ? null
                : (v) => change(() => s.chooseTeamKit(v)),
          ),
        ],
      ),
    );
  }

  /// One filter tab: the class in its colour and how many items it holds.
  Widget _gradeTab(_Grade? g, bool on, int count) {
    final color = g?.color ?? lime;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 32),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          backgroundColor: on ? color.withAlpha(38) : const Color(0x66102338),
          foregroundColor: on ? color : _muted,
          disabledForegroundColor: _muted.withAlpha(90),
          shape: _cut.copyWith(
            side: BorderSide(
              color: on ? color.withAlpha(200) : const Color(0x334ea8df),
            ),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontStyle: FontStyle.italic,
            fontSize: 12.5,
          ),
        ),
        // ignore: invalid_use_of_protected_member
        onPressed: count == 0 ? null : () => setState(() => grade = g),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            _T(g?.label ?? 'All gear'),
            Text('$count', style: const TextStyle(fontSize: 10.5)),
          ],
        ),
      ),
    );
  }

  Widget _product(Season s, RowData item) {
    final drink = category == 'Drink',
        owned = item.numAt('owned') > 0,
        wearing = item['equipped'] != null;
    final accent = _rarityColor(item['rarity']);
    final buy = drink || !owned;
    // Gear cannot change hands during an event: its button says so, and the
    // price moves up to the header line.
    final frozen = !drink && !wearing && s.event != null;
    final locked =
        (!drink && (s.event != null || wearing)) ||
        (buy && s.money < item.numAt('price'));
    final finish = _outfit(s, preview: item)[category]!;
    // Phones: less padding, so the item keeps most of the card.
    final tight = MediaQuery.sizeOf(context).height < 500;
    return _box(
      [
        _fit(
          _caption(
            "T${item['tier']}   /   ${item['rarity']}"
            "${owned ? '   ×${item['owned']}' : ''}"
            "${frozen && buy ? '   ${_usd(item.numAt('price'))}' : ''}",
            accent,
          ),
        ),
        Expanded(
          child: InkWell(
            onTap: drink ? null : () => _tryItem(s, item),
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _ProductMesh(category, finish, accent),
                  ),
                ),
                if (!drink)
                  const Align(
                    alignment: Alignment.topRight,
                    child: Icon(Icons.threed_rotation, color: _ice, size: 17),
                  ),
              ],
            ),
          ),
        ),
        _fit(
          _T(
            item.str('name'),
            maxLines: 1,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              fontSize: tight ? 16 : 18,
            ),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: _T(
            _itemStats(item),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        SizedBox(
          height: tight ? 36 : 44,
          child: FilledButton(
            style: FilledButton.styleFrom(
              shape: _cut,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              backgroundColor: lime,
              foregroundColor: navy,
              textStyle: const TextStyle(
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                fontSize: 14,
              ),
            ),
            onPressed: locked ? null : () => change(() => s.purchase(item)),
            // One line always: a long price shrinks instead of wrapping.
            child: _fit(
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  if (frozen)
                    const Icon(Icons.lock_rounded, size: 14, color: _gold),
                  _T(
                    frozen
                        ? 'Locked for the event'
                        : wearing
                        ? 'Equipped'
                        : buy
                        ? 'Buy  ${_usd(item.numAt('price'))}'
                        : 'Equip',
                    style: frozen
                        ? const TextStyle(color: _gold, fontSize: 12.5)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
      color: Color.lerp(_panel, accent, .12)!,
      pad: tight ? 11 : 16,
      gap: tight ? 5 : 9,
    );
  }
}

/// The Store's shelf: a horizontal rail with four full-height cards on
/// screen, turned by whole cards like the Calendar.
class _ShopRail extends StatefulWidget {
  const _ShopRail({super.key, required this.count, required this.card});
  final int count;
  final Widget Function(int index) card;
  @override
  State<_ShopRail> createState() => _ShopRailState();
}

class _ShopRailState extends State<_ShopRail> {
  static const perPage = 4, gap = 10.0;
  final scroll = ScrollController();
  bool before = false, after = false;
  double step = 200;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  bool track(ScrollMetrics m) {
    final b = m.extentBefore > 1, a = m.extentAfter > 1;
    if (b == before && a == after) return false;
    before = b;
    after = a;
    // Metrics can change during layout; rebuild after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
    return false;
  }

  void slide(int direction) {
    if (!scroll.hasClients) return;
    final p = scroll.position;
    final card = (p.pixels / step).round() + direction * perPage;
    scroll.animateTo(
      (card * step).clamp(0, p.maxScrollExtent),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final width = (c.maxWidth - gap * (perPage - 1)) / perPage;
      step = width + gap;
      return NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => track(n.metrics),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) => track(n.metrics),
          child: Stack(
            children: [
              ListView.separated(
                controller: scroll,
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                itemCount: widget.count,
                separatorBuilder: (_, _) => const SizedBox(width: gap),
                itemBuilder: (_, i) =>
                    SizedBox(width: width, child: widget.card(i)),
              ),
              if (before) ..._railEdge(-1, slide),
              if (after) ..._railEdge(1, slide),
            ],
          ),
        ),
      );
    },
  );
}

class _ProductMesh extends CustomPainter {
  final String category;
  final Finish finish;
  final Color accent;
  _ProductMesh(this.category, this.finish, this.accent);
  Body _build(bool tall) {
    final b = Body(true, detail: true, outfit: {category: finish});
    const zero = P(0, 0);
    switch (category) {
      case 'Racket':
        // A tall card stands the racket up, so it fills the height.
        b.racket(
          zero,
          tall ? const P(-.25, 0, .33) : const P(-.37, 0, .19),
          const P(0, 1, 0),
        );
      case 'Shoes':
        b.shoeMesh(zero, 1, 1, 1.08, 0);
      case 'Kit':
        b.torso(
          zero,
          const P(0, 0, .49),
          const P(0, 0, .7),
          1,
          0,
          shirtOnly: true,
        );
        for (final side in [-1, 1]) {
          b.bone(
            P(side * .175, 0, .445),
            P(side * .31, 0, .30),
            const [
              (-.09, .035, .04),
              (.14, .082, .081),
              (.75, .083, .078),
              (.83, .083, .078),
              (.86, .073, .07),
            ],
            finish.base,
            paint: (j, t) => j == 2 ? finish.trim : finish.base,
          );
        }
      case 'Accessory':
        b.wristwear(zero, const P(-.09, 0, .27), 1);
      case 'Drink':
        b.bone(
          zero,
          Body.up,
          const [
            (0, .04, .04),
            (.008, .046, .046),
            (.035, .046, .046),
            (.041, .043, .043),
            (.105, .043, .043),
            (.11, .046, .046),
            (.15, .046, .046),
            (.17, .028, .028),
            (.175, .028, .028),
            (.18, .031, .031),
            (.20, .031, .031),
            (.202, .007, .007),
          ],
          finish.base,
          segments: 32,
          paint: (j, t) =>
              j == 3 || j == 5 || j >= 8 || j == 4 && cos(3 * t) > .6
              ? finish.trim
              : finish.base,
        );
    }
    return b;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final art = category == 'Racket' ? _Gear.racket(finish) : null;
    if (art != null) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [accent.withAlpha(76), Colors.transparent],
            radius: .66,
          ).createShader(rect),
      );
      final wide = size.width > size.height * 1.15;
      _paintRacket(
        canvas,
        art,
        finish,
        rect.deflate(size.shortestSide * .05),
        spin: .30,
        roll: wide ? 1.12 : .72,
      );
      return;
    }
    final b = _build(size.height > size.width * 1.15);
    final turn = category == 'Racket' ? -.16 : .28;
    final tilt = category == 'Shoes' ? .34 : .16;
    Offset project(P p) {
      final a = p.yaw(turn);
      return Offset(-a.x, tilt * a.y - a.z);
    }

    var bounds = Rect.fromPoints(
      project(b.points.first),
      project(b.points.last),
    );
    for (final p in b.points) {
      final q = project(p);
      bounds = bounds.expandToInclude(Rect.fromPoints(q, q));
    }
    final scale = min(
      .91 * size.width / bounds.width,
      .84 * size.height / bounds.height,
    );
    final middle = rect.center - Offset(0, .04 * size.height);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [accent.withAlpha(76), Colors.transparent],
        radius: .66,
      ).createShader(rect);
    canvas.drawRect(rect, paint);
    // The floor ring sits right under the item, however tall the card.
    final depth = min(size.height * .14, size.width * .16);
    final ring = Rect.fromCenter(
      center: Offset(
        rect.center.dx,
        min(
          size.height * .89,
          middle.dy + bounds.height * scale / 2 + depth * .4,
        ),
      ),
      width: size.width * .74,
      height: depth,
    );
    canvas.drawOval(
      ring,
      paint
        ..shader = null
        ..color = Colors.black38,
    );
    canvas.drawArc(
      ring,
      .15,
      pi - .3,
      false,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = accent,
    );
    drawBody(
      canvas,
      b,
      (p) => middle + (project(p) - bounds.center) * scale,
      P(0, 1, tilt).yaw(-turn).unit,
      bright: true,
    );
  }

  @override
  bool shouldRepaint(_ProductMesh old) =>
      old.category != category || old.finish != finish || old.accent != accent;
}

/// What an item does, by category: rackets give power and accuracy, shoes
/// speed, kits stamina and drinks energy during a match.
String _itemStats(RowData item) => switch (item['category']) {
  'Racket' => "Power +${item['power']}   Accuracy +${item['accuracy']}",
  'Shoes' => "Speed +${item['speed']}",
  'Kit' => "Stamina +${2 * (item['endurance'] as int)}",
  'Drink' => "Match energy +${item['recovery']}  ·  owned ${item['owned']}",
  _ => 'Style only',
};
