part of 'main.dart';

/// The colour of a rarity, on Store cards and in the racket viewer.
Color _rarityColor(Object? rarity) => switch (rarity) {
  'Immortal' => const Color(0xfffff1cf),
  'Mythic' => const Color(0xffff7473),
  'Legendary' => _gold,
  'Epic' || 'Elite' => const Color(0xffc4a4ff),
  'Rare' => _aqua,
  'Uncommon' => lime,
  _ => _ice,
};

extension _Shop on _CareerMenuState {
  Widget _shop(Season s) {
    final all = s.items.where((i) => i['category'] == category).toList();
    final loose = filter.loose(all, s.money);
    // A group this kind of gear does not have falls back to all of it.
    final group = filter.group;
    final known = all.any((i) => _ShopFilter.groupOf(i) == group);
    final list = filter.withOrder(_order).sorted([
      for (final i in loose)
        if (!known || _ShopFilter.groupOf(i) == group) i,
    ]);
    if (category == 'Racket') {
      // Ready before the shelf slides to them.
      for (final item in list) {
        _Gear.prepare(_outfit(s, preview: item)[category]!);
      }
    }
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: _FilterBar.height, child: _filters(s, all, loose)),
          const SizedBox(height: 8),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 12,
                      children: [
                        _T(
                          filter.affordable
                              ? 'Nothing here fits your money yet'
                              : 'Nothing matches these filters',
                          style: _sport(16),
                        ),
                        _cta(
                          'Clear filters',
                          () => _filter(const _ShopFilter()),
                        ),
                      ],
                    ),
                  )
                : _ShopRail(
                    // Another list starts again from its first card.
                    key: ValueKey('$category/$filter'),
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

  Widget _product(Season s, RowData item) {
    final drink = category == 'Drink',
        owned = item.numAt('owned') > 0,
        wearing = item['equipped'] != null;
    final accent = _rarityColor(item['rarity']);
    final buy = drink || !owned;
    final extra = category == 'Accessory';
    // Nothing more to do with one that is not worn.
    final idle = wearing || extra && owned && _kindOf(item).slot == null;
    final finish = _outfit(s, preview: item)[category]!;
    // Phones: less padding, so the item keeps most of the card.
    final tight = MediaQuery.sizeOf(context).height < 500;
    final note = owned ? '   ×${item['owned']}' : '';
    final button = FilledButton(
      style: _classButton(
        extra && owned && s.wears(item) && !idle ? 0 : _classOf(item),
      ),
      onPressed: idle ? null : () => _acquire(s, item),
      // One line always: a long price shrinks instead of wrapping.
      child: _fit(
        _T(
          wearing
              ? 'Equipped'
              : buy
              ? 'Buy  ${usd(item.numAt('price'))}'
              : extra
              ? _accessoryAct(s, item)
              : 'Equip',
        ),
      ),
    );
    if (!drink) {
      return _RacketCard(
        key: ValueKey(item.str('name')),
        item: item,
        finish: finish,
        open: () => _tryItem(s, item),
        onDials: category == 'Shoes'
            ? () => _chooseDials(s, item, !finish.dials)
            : null,
        button: button,
        tight: tight,
      );
    }
    return _box(
      [
        _fit(_caption("T${item['tier']}   /   ${item['rarity']}$note", accent)),
        Expanded(
          child: RepaintBoundary(
            child: CustomPaint(painter: _ProductMesh(category, finish, accent)),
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
        SizedBox(height: tight ? 36 : 44, child: button),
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
  _ProductMesh(this.category, this.finish, this.accent)
    : super(repaint: category == 'Kit' ? _FlagArt.arrivals : null);
  Body _build() {
    final b = Body(true, detail: true, outfit: {category: finish});
    const zero = P(0, 0);
    switch (category) {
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
    if (category == 'Racket') {
      // The small tiles; the Store shows rackets in a [_RacketCard].
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [accent.withAlpha(76), Colors.transparent],
            radius: .66,
          ).createShader(rect),
      );
      _paintRacket(
        canvas,
        _Gear.closeUp(finish),
        finish,
        rect.deflate(size.shortestSide * .05),
        spin: .30,
      );
      return;
    }
    if (category == 'Kit' || category == 'Shoes') {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [accent.withAlpha(76), Colors.transparent],
            radius: .66,
          ).createShader(rect),
      );
      final area = rect.deflate(size.shortestSide * .04);
      category == 'Kit'
          ? _paintGarment(canvas, finish, area, bottoms: false)
          : _paintShoes(canvas, finish, area, pair: false);
      return;
    }
    if (category == 'Accessory') {
      _paintProp(
        canvas,
        finish,
        rect.deflate(size.shortestSide * .06),
        sheet: _KitPrint.court,
      );
      return;
    }
    final b = _build();
    const turn = .28;
    const tilt = .16;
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

/// The class whose metal and buttons an item wears. Accessories are not
/// ranked, so all of them share the finest.
int _classOf(RowData item) =>
    item['category'] == 'Accessory' ? 7 : item.numAt('tier').toInt();

/// The word on an item's badge: its rarity, or what an accessory is for.
String _badgeOf(RowData item) => item['category'] == 'Accessory'
    ? _GearUse.of(item).label
    : item.str('rarity');

_Kind _kindOf(RowData item) => _Kind.of(item.str('shape'));

/// What the button of an accessory does once it is owned.
String _accessoryAct(Season s, RowData item) => item.numAt('owned') == 0
    ? 'Buy now'
    : _kindOf(item).slot == null
    ? 'Already owned'
    : s.wears(item)
    ? 'Take off'
    : 'Equip';

/// The name on a card. An accessory says what it is in the player's own
/// language, after the name of its design.
String _gearName(RowData item) {
  final name = item.str('name');
  if (item['category'] != 'Accessory') return name;
  return '${name.split(' ').first} ${_tr(_kindOf(item).label)}';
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
