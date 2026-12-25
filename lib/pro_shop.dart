part of 'main.dart';

extension _Shop on _CareerMenuState {
  Widget _shop(Season s) {
    final owned = tab == 2;
    final list = s.items
        .where(
          (i) => i['category'] == category && (!owned || i.numAt('owned') > 0),
        )
        .toList();
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 5,
            children: [
              _nav(
                'Locker',
                Icons.inventory_2_rounded,
                owned,
                () => go(owned ? 3 : 2),
                minor: true,
              ),
              for (final k in _gearIcons.keys)
                ChoiceChip(
                  label: _T(k),
                  selected: k == category,
                  showCheckmark: false,
                  avatar: Icon(
                    _gearIcons[k],
                    size: 16,
                    color: k == category ? lime : _aqua,
                  ),
                  backgroundColor: _panel,
                  selectedColor: const Color(0xff184763),
                  onSelected: (_) => go(tab, gear: k),
                ),
            ],
          ),
        ),
        if (s.event != null && category != 'Drink')
          const _T(
            'Equipment locked during competition',
            style: TextStyle(color: _gold),
          ),
        if (s.chapter >= Season.teamChapter && category == 'Kit')
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const _T('National shirt'),
              Switch(
                value: s.teamKit,
                onChanged: s.event != null
                    ? null
                    : (v) => change(() => s.chooseTeamKit(v)),
              ),
            ],
          ),
        Expanded(
          child: list.isEmpty
              ? Center(child: _cta('Browse gear', () => go(3)))
              : LayoutBuilder(
                  builder: (ctx, c) {
                    final n = max(1, (c.maxWidth / 238).floor());
                    return GridView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      key: ValueKey('$category/$owned'),
                      itemCount: list.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: n,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: 300,
                      ),
                      itemBuilder: (_, i) => _product(s, list[i]),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _product(Season s, RowData item) {
    final drink = category == 'Drink',
        owned = item.numAt('owned') > 0,
        wearing = item['equipped'] != null;
    final accent = switch (item['rarity']) {
      'Mythic' => const Color(0xffff7473),
      'Legendary' => _gold,
      'Epic' || 'Elite' => const Color(0xffc4a4ff),
      'Rare' => _aqua,
      'Uncommon' => lime,
      _ => _ice,
    };
    final buy = drink || !owned;
    final locked =
        (!drink && (s.event != null || wearing)) ||
        (buy && s.money < item.numAt('price'));
    final finish = _outfit(s, preview: item)[category]!;
    return _box([
      _caption(
        "T${item['tier']}   /   ${item['rarity']}   ×${item['owned']}",
        accent,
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
      _T(
        item.str('name'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          fontSize: 18,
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
      Row(
        spacing: 5,
        children: [
          Expanded(
            child: _cta(
              wearing
                  ? 'Equipped'
                  : buy
                  ? "Buy  \$${item['price']}"
                  : 'Equip',
              locked ? null : () => change(() => s.purchase(item)),
            ),
          ),
        ],
      ),
    ], color: Color.lerp(_panel, accent, .12)!);
  }
}

class _ProductMesh extends CustomPainter {
  final String category;
  final Finish finish;
  final Color accent;
  _ProductMesh(this.category, this.finish, this.accent);
  Body _build() {
    final b = Body(true, detail: true, outfit: {category: finish});
    const zero = P(0, 0);
    switch (category) {
      case 'Racket':
        b.racket(zero, const P(-.37, 0, .19), const P(0, 1, 0));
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
    final b = _build();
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
    final ring = Rect.fromCenter(
      center: Offset(rect.center.dx, size.height * .89),
      width: size.width * .74,
      height: size.height * .14,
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
