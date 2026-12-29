part of 'main.dart';

/// How the Store's shelf is ordered.
enum _Order {
  cheap('Price: low to high', 'Low price', Icons.arrow_upward_rounded),
  dear('Price: high to low', 'High price', Icons.arrow_downward_rounded),
  power('Most power', 'Power', Icons.bolt_rounded),
  accuracy('Most accuracy', 'Accuracy', Icons.gps_fixed_rounded);

  const _Order(this.label, this.short, this.icon);
  final String label, short;
  final IconData icon;
}

/// What a racket is built for.
enum _ShopStyle {
  attack('Attacking', Icons.bolt_rounded),
  control('Precise', Icons.gps_fixed_rounded),
  even('All-round', Icons.balance_rounded);

  const _ShopStyle(this.label, this.icon);
  final String label;
  final IconData icon;

  static _ShopStyle of(RowData item) =>
      switch (item.numAt('power').compareTo(item.numAt('accuracy'))) {
        > 0 => attack,
        < 0 => control,
        _ => even,
      };
}

/// What the Store shows and in which order. Null shows everything.
class _ShopFilter {
  const _ShopFilter({
    this.rarity,
    this.play,
    this.affordable = false,
    this.order = _Order.cheap,
  });
  final String? rarity;
  final _ShopStyle? play;
  final bool affordable;
  final _Order order;

  static const rarities = [
    'Basic', 'Rare', 'Epic', 'Elite', 'Legendary', 'Mythic', 'Immortal', //
  ];

  /// The three plain rarities share one tab.
  static String group(RowData item) =>
      rarities.contains(item['rarity']) ? item.str('rarity') : 'Basic';

  _ShopFilter withRarity(String? rarity) => _ShopFilter(
    rarity: rarity,
    play: play,
    affordable: affordable,
    order: order,
  );
  _ShopFilter withPlay(_ShopStyle? play) => _ShopFilter(
    rarity: rarity,
    play: play,
    affordable: affordable,
    order: order,
  );
  _ShopFilter withOrder(_Order order) => _ShopFilter(
    rarity: rarity,
    play: play,
    affordable: affordable,
    order: order,
  );
  _ShopFilter flipAffordable() => _ShopFilter(
    rarity: rarity,
    play: play,
    affordable: !affordable,
    order: order,
  );

  /// Everything but the rarity, so the tabs can count what they would show.
  List<RowData> loose(List<RowData> items, int money) => [
    for (final i in items)
      if ((play == null ||
              i['category'] != 'Racket' ||
              _ShopStyle.of(i) == play) &&
          (!affordable || i.numAt('owned') > 0 || i.numAt('price') <= money))
        i,
  ];

  List<RowData> sorted(List<RowData> items) {
    num rank(RowData i) => switch (order) {
      _Order.cheap => i.numAt('price'),
      _Order.dear => -i.numAt('price'),
      _Order.power => -i.numAt('power'),
      _Order.accuracy => -i.numAt('accuracy'),
    };
    // Equal ones keep the order of the catalog.
    final keyed = [for (final (n, i) in items.indexed) (rank(i), n, i)]
      ..sort((a, b) {
        final by = a.$1.compareTo(b.$1);
        return by != 0 ? by : a.$2 - b.$2;
      });
    return [for (final k in keyed) k.$3];
  }

  @override
  String toString() => '$rarity/$play/$affordable/$order';
}

/// One dark glass bar that holds filter buttons side by side.
class _FilterBar extends StatelessWidget {
  const _FilterBar(this.children);
  final List<Widget> children;

  static const height = 32.0;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    clipBehavior: Clip.antiAlias,
    decoration: const ShapeDecoration(
      shape: _cut,
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xe6172a45), Color(0xe60a1526)],
      ),
    ),
    foregroundDecoration: ShapeDecoration(
      shape: _cut.copyWith(
        side: const BorderSide(color: Color(0x4d8fb4dc), width: .8),
      ),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: children),
  );
}

/// A slanted button in a [_FilterBar], filled with [color] while it is on.
class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.on,
    required this.onPressed,
    required this.colors,
    this.count,
    this.lead,
    this.trail,
  });
  final String label;
  final bool on;
  final VoidCallback? onPressed;

  /// Light, middle and deep, as in [_rarityLook].
  final (Color, Color, Color) colors;
  final int? count;
  final Widget? lead, trail;

  @override
  Widget build(BuildContext context) {
    final (light, middle, deep) = colors;
    final dim = onPressed == null;
    final ink = on
        ? white
        : dim
        ? const Color(0x668fa3bd)
        : const Color(0xffc4d0e0);
    return CustomPaint(
      painter: on ? _TabPainter(light, middle, deep) : null,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, _FilterBar.height),
          fixedSize: const Size.fromHeight(_FilterBar.height),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: const RoundedRectangleBorder(),
          foregroundColor: ink,
          disabledForegroundColor: ink,
          textStyle: _sport(12.5),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (lead != null) ...[
              Opacity(opacity: dim ? .35 : 1, child: lead),
              const SizedBox(width: 6),
            ],
            _T(label),
            if (count != null) ...[
              const SizedBox(width: 6),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 10.5,
                  color: on ? white : (dim ? ink : light.withAlpha(190)),
                ),
              ),
            ],
            if (trail != null) ...[const SizedBox(width: 3), trail!],
          ],
        ),
      ),
    );
  }
}

/// The lit plate of a chosen tab, in the lacquer of the rarity badges.
class _TabPainter extends CustomPainter {
  const _TabPainter(this.light, this.middle, this.deep);
  final Color light, middle, deep;

  @override
  void paint(Canvas canvas, Size size) {
    final (w, h) = (size.width, size.height);
    const lean = 9.0;
    final plate = Path()
      ..addPolygon([
        const Offset(lean / 2, 0),
        Offset(w + lean / 2, 0),
        Offset(w - lean / 2, h),
        Offset(-lean / 2, h),
      ], true);
    canvas
      ..drawPath(
        plate,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), [
            Color.lerp(middle, light, .18)!,
            Color.lerp(middle, deep, .55)!,
          ]),
      )
      ..save()
      ..clipPath(plate)
      ..drawRect(
        Rect.fromLTWH(-lean, 0, w + 2 * lean, h * .48),
        Paint()..color = const Color(0x1fffffff),
      )
      ..drawRect(
        Rect.fromLTWH(-lean, h - 2.5, w + 2 * lean, 2.5),
        Paint()..color = light,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_TabPainter old) =>
      old.light != light || old.middle != middle || old.deep != deep;
}

/// A small slanted blade in the colour of a rarity.
class _Blade extends StatelessWidget {
  const _Blade(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) => Transform(
    transform: Matrix4.skewX(-.32),
    alignment: Alignment.center,
    child: Container(width: 4, height: 12, color: color),
  );
}

extension _ShopFilters on _CareerMenuState {
  // ignore: invalid_use_of_protected_member
  void _filter(_ShopFilter next) => setState(() => filter = next);

  /// The rarities on the left; on the right the style, what the money
  /// reaches and the order. Shrinks as one on narrow phones.
  Widget _filters(Season s, List<RowData> all, List<RowData> loose) {
    final racket = category == 'Racket';
    const plain = (Color(0xffd6ecff), Color(0xff2f7fb8), Color(0xff123b63));
    const sum = (Color(0xffefffb4), Color(0xff8fbf1f), Color(0xff3f5c06));
    final groups = [
      for (final r in _ShopFilter.rarities)
        if (all.any((i) => _ShopFilter.group(i) == r)) r,
    ];
    return LayoutBuilder(
      builder: (_, c) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: c.maxWidth),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _FilterBar([
                _FilterTab(
                  label: 'All gear',
                  count: loose.length,
                  on: filter.rarity == null || !groups.contains(filter.rarity),
                  colors: plain,
                  onPressed: () => _filter(filter.withRarity(null)),
                ),
                for (final r in groups)
                  () {
                    final (rank, light, middle, deep) = _rarityLook(r);
                    final count = loose
                        .where((i) => _ShopFilter.group(i) == r)
                        .length;
                    return _FilterTab(
                      label: r,
                      count: count,
                      lead: _Blade(
                        filter.rarity == r
                            ? white
                            : rank == 6
                            ? light
                            : middle,
                      ),
                      on: filter.rarity == r,
                      colors: (light, middle, deep),
                      onPressed: count == 0 && filter.rarity != r
                          ? null
                          : () => _filter(filter.withRarity(r)),
                    );
                  }(),
              ]),
              const SizedBox(width: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  _shopNote(s),
                  _FilterBar([
                    if (racket)
                      _menu<_ShopStyle?>(
                        label: filter.play?.label ?? 'Style',
                        icon: filter.play?.icon ?? Icons.tune_rounded,
                        on: filter.play != null,
                        value: filter.play,
                        colors: plain,
                        options: [
                          (null, 'Every style', Icons.apps_rounded),
                          for (final p in _ShopStyle.values)
                            (p, p.label, p.icon),
                        ],
                        pick: (p) => _filter(filter.withPlay(p)),
                      ),
                    _FilterTab(
                      label: 'Affordable',
                      on: filter.affordable,
                      colors: sum,
                      lead: Icon(
                        Icons.monetization_on_rounded,
                        size: 15,
                        color: filter.affordable ? white : lime,
                      ),
                      onPressed: () => _filter(filter.flipAffordable()),
                    ),
                    _menu<_Order>(
                      label: _order.short,
                      icon: _order.icon,
                      on: _order != _Order.cheap,
                      value: _order,
                      colors: plain,
                      options: [
                        for (final o in _Order.values)
                          if (racket || o.index < 2) (o, o.label, o.icon),
                      ],
                      pick: (o) => _filter(filter.withOrder(o)),
                    ),
                  ]),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Only rackets can be ordered by power or accuracy.
  _Order get _order => category == 'Racket' || filter.order.index < 2
      ? filter.order
      : _Order.cheap;

  /// A tab that opens a short list of choices below it.
  Widget _menu<T>({
    required String label,
    required IconData icon,
    required bool on,
    required T value,
    required (Color, Color, Color) colors,
    required List<(T, String, IconData)> options,
    required ValueChanged<T> pick,
  }) => Builder(
    builder: (context) => _FilterTab(
      label: label,
      on: on,
      colors: colors,
      lead: Icon(icon, size: 14, color: on ? white : _aqua),
      trail: const Icon(Icons.expand_more_rounded, size: 15),
      onPressed: () async {
        final box = context.findRenderObject()! as RenderBox;
        final over =
            Navigator.of(context).overlay!.context.findRenderObject()!
                as RenderBox;
        // Under the button, their right edges in line.
        final at = box.localToGlobal(
          box.size.bottomLeft(const Offset(0, 5)),
          ancestor: over,
        );
        final end = box.localToGlobal(
          box.size.bottomRight(Offset.zero),
          ancestor: over,
        );
        // An index, as null both means every style and a closed menu.
        final picked = await showMenu<int>(
          context: context,
          position: RelativeRect.fromLTRB(
            at.dx,
            at.dy,
            over.size.width - end.dx,
            0,
          ),
          color: const Color(0xfa0d1a2e),
          elevation: 14,
          menuPadding: const EdgeInsets.symmetric(vertical: 5),
          shape: _cut.copyWith(
            side: const BorderSide(color: Color(0x808fb4dc), width: .8),
          ),
          items: [
            for (final (n, (option, name, sign)) in options.indexed)
              PopupMenuItem(
                value: n,
                height: 36,
                child: Row(
                  children: [
                    Icon(sign, size: 16, color: option == value ? lime : _aqua),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _T(
                        name,
                        style: _sport(13, option == value ? lime : white),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: option == value ? lime : Colors.transparent,
                    ),
                  ],
                ),
              ),
          ],
        );
        if (picked != null && mounted) pick(options[picked].$1);
      },
    ),
  );
}
