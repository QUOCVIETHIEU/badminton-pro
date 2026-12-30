part of 'main.dart';

extension _Shop on _CareerMenuState {
  /// Everything of a [category], what the switches let through, and what the
  /// shelf shows, in its order.
  (List<RowData>, List<RowData>, List<RowData>) _listed(
    Season s,
    String category,
  ) {
    final all = s.items.where((i) => i['category'] == category).toList();
    final loose = filter.loose(all, s.money);
    // A group this kind of gear does not have falls back to all of it.
    final group = filter.group;
    final known = all.any((i) => _ShopFilter.groupOf(i) == group);
    final list = filter.withOrder(_order).sorted([
      for (final i in loose)
        if (!known || _ShopFilter.groupOf(i) == group) i,
    ]);
    return (all, loose, list);
  }

  /// Has the rest of the shelf drawn while the player looks at its start,
  /// then what the other pages open with.
  void _stock(Season s, Object shelf, Size card) {
    final tight = MediaQuery.sizeOf(context).height < 500;
    final sharp = MediaQuery.devicePixelRatioOf(context);
    _CaseArt art(String slot, RowData item) => _CaseArt(
      _outfit(s, preview: item)[slot]!,
      _classOf(item),
      tight,
      size: card,
      sharp: sharp,
      slot: slot,
    );
    _Cases.ahead(shelf, [
      for (final item in _listed(s, category).$3) art(category, item),
      for (final slot in _gearIcons.keys)
        if (slot != category)
          for (final item in _listed(s, slot).$3.take(_ShopRailState.perPage))
            art(slot, item),
    ]);
  }

  Widget _shop(Season s) {
    final (all, loose, list) = _listed(s, category);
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
                          Icons.filter_alt_off_rounded,
                          () => _filter(const _ShopFilter()),
                        ),
                      ],
                    ),
                  )
                : _ShopRail(
                    // Another list starts again from its first card.
                    key: ValueKey('$category/$filter'),
                    count: list.length,
                    stock: (shelf, card) => _stock(s, shelf, card),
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
    final buy = drink || !owned;
    final extra = category == 'Accessory';
    // Nothing more to do with one that is not worn.
    final idle = wearing || extra && owned && _kindOf(item).slot == null;
    final finish = _outfit(s, preview: item)[category]!;
    // Phones: less padding, so the item keeps most of the card.
    final tight = MediaQuery.sizeOf(context).height < 500;
    final button = FilledButton(
      style: _classButton(
        extra && owned && s.wears(item) && !idle ? 0 : _classOf(item),
      ),
      onPressed: idle ? null : () => _acquire(s, item),
      // One line always: a long price shrinks instead of wrapping.
      child: _fit(
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(
              wearing
                  ? Icons.check_rounded
                  : buy
                  ? Icons.shopping_bag_rounded
                  : Icons.swap_horiz_rounded,
              size: 16,
            ),
            _T(
              wearing
                  ? 'Equipped'
                  : buy
                  ? 'Buy  ${usd(item.numAt('price'))}'
                  : extra
                  ? _accessoryAct(s, item)
                  : 'Equip',
            ),
          ],
        ),
      ),
    );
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
}

/// The Store's shelf: a horizontal rail with four full-height cards on
/// screen, turned by whole cards like the Calendar.
class _ShopRail extends StatefulWidget {
  const _ShopRail({
    super.key,
    required this.count,
    required this.card,
    required this.stock,
  });
  final int count;

  /// Told how large a card is once that is known.
  final void Function(Object shelf, Size card) stock;
  final Widget Function(int index) card;
  @override
  State<_ShopRail> createState() => _ShopRailState();
}

class _ShopRailState extends State<_ShopRail> {
  static const perPage = 4, gap = 10.0;
  final scroll = ScrollController();
  bool before = false, after = false;
  double step = 200;
  Size? stocked;

  @override
  void dispose() {
    _Cases.leave(this);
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
      final size = Size(width, c.maxHeight);
      if (size != stocked) {
        stocked = size;
        widget.stock(this, size);
      }
      return NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => track(n.metrics),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n is ScrollStartNotification) _Cases.moving = true;
            if (n is ScrollEndNotification) _Cases.moving = false;
            return track(n.metrics);
          },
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
  @override
  void paint(Canvas canvas, Size size) {
    if (category == 'Kit' && !_FlagArt.ready(finish.nation)) {
      return _draw(canvas, size);
    }
    _Stills.paint(
      canvas,
      size,
      'gear',
      (category, finish, accent),
      (c) => _draw(c, size),
      most: 24,
      fine: 2,
    );
  }

  void _draw(Canvas canvas, Size size) {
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
    if (category == 'Accessory' || category == 'Drink') {
      _paintProp(
        canvas,
        finish,
        rect.deflate(size.shortestSide * .06),
        sheet: _KitPrint.court,
      );
      return;
    }
  }

  @override
  bool shouldRepaint(_ProductMesh old) =>
      old.category != category || old.finish != finish || old.accent != accent;
}

/// Accessories and drinks: each a kind of its own, none ranked.
bool _isKind(RowData item) =>
    item['category'] == 'Accessory' || item['category'] == 'Drink';

/// The class whose metal and buttons an item wears. Accessories are not
/// ranked, so all of them share the finest.
int _classOf(RowData item) => _isKind(item) ? 7 : item.numAt('tier').toInt();

/// The word on an item's badge: its rarity, what an accessory is for, or how
/// strong a drink is.
String _badgeOf(RowData item) =>
    _isKind(item) ? _GearUse.of(item).label : item.str('rarity');

_Kind _kindOf(RowData item) => _Kind.of(item.str('shape'));

/// What the button of an accessory does once it is owned.
String _accessoryAct(Season s, RowData item) =>
    item.numAt('owned') == 0 || item['category'] == 'Drink'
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
  'Drink' => "Energy +${item['recovery']}",
  _ => 'Style only',
};
