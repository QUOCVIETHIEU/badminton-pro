part of 'main.dart';

/// The colours of a class's filled button, from its top edge to its foot,
/// and of the words on it. The top classes are poured in metal.
(Color, Color, Color) _classFill(int tier) => switch (tier) {
  1 => (const Color(0xff1b8f6d), const Color(0xff0b5641), white),
  2 => (const Color(0xffcd6417), const Color(0xff8a3b0a), white),
  3 => (const Color(0xffc62c47), const Color(0xff7f1029), white),
  4 => (const Color(0xff2279cd), const Color(0xff10468e), white),
  5 => (
    const Color(0xffffdf8a),
    const Color(0xffcd9128),
    const Color(0xff2a1a04),
  ),
  6 => (
    const Color(0xffffd9ca),
    const Color(0xffc47f68),
    const Color(0xff2b110b),
  ),
  7 => (
    const Color(0xfffff0bd),
    const Color(0xffdcae46),
    const Color(0xff241a05),
  ),
  8 => (
    const Color(0xffffffff),
    const Color(0xffe9d3a0),
    const Color(0xff0b0a08),
  ),
  _ => (const Color(0xff4a6485), const Color(0xff2b3e58), white),
};

/// A button filled with the colours of its class. Disabled is
/// the resting look, for what is already worn.
ButtonStyle _classButton(int tier, {OutlinedBorder shape = _cut}) {
  final (top, foot, ink) = _classFill(tier);
  return FilledButton.styleFrom(
    shape: shape,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    backgroundColor: foot,
    foregroundColor: ink,
    disabledBackgroundColor: const Color(0x80050911),
    disabledForegroundColor: _classMetal(tier)[2],
    textStyle: const TextStyle(
      fontWeight: FontWeight.w800,
      fontSize: 13.5,
      letterSpacing: .3,
    ),
    backgroundBuilder: (_, states, child) =>
        states.contains(WidgetState.disabled)
        ? DecoratedBox(
            decoration: ShapeDecoration(
              shape: shape.copyWith(
                side: BorderSide(
                  color: _classMetal(tier)[1].withAlpha(110),
                  width: .8,
                ),
              ),
            ),
            child: child,
          )
        : DecoratedBox(
            decoration: ShapeDecoration(
              shape: shape.copyWith(
                side: BorderSide(color: white.withAlpha(70), width: .8),
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [top, foot],
              ),
            ),
            child: child,
          ),
  );
}

/// Before an item is bought: the item in its case on the left, what it does
/// and what it costs on the right. True once the player says yes; short of
/// money it only tells how much is missing.
class _PurchaseDialog extends StatelessWidget {
  const _PurchaseDialog({
    required this.item,
    required this.finish,
    required this.money,
    required this.effects,
    required this.price,
    this.recolour = false,
  });
  final RowData item;

  /// All there is to pay, and whether that is for a new colour alone.
  final int price;
  final bool recolour;
  final Finish finish;
  final int money;

  final List<_Gain> effects;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final tier = _classOf(item), metal = _classMetal(max(1, tier));
    final extra = item['category'] == 'Accessory';
    final drawn = item['category'] != 'Drink';
    final name = _gearName(item);
    final left = money - price;
    final dye = dyes.where((d) => d.$2 == finish.dye).firstOrNull;
    final short = left < 0;
    final light = _classLight(tier);
    final cut = name.indexOf(' ');
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          // The close button rides on the frame beside the name.
          padding: const EdgeInsets.only(right: 76),
          child: _fit(
            Text(
              (cut < 0 ? name : name.substring(0, cut)).toUpperCase(),
              style: _sport(34).copyWith(height: 1.05),
            ),
          ),
        ),
        if (cut > 0)
          Text(
            name.substring(cut + 1).toUpperCase(),
            maxLines: 1,
            style: _sport(13, light).copyWith(letterSpacing: .6),
          ),
        if (dye != null) ...[
          const SizedBox(height: 7),
          Row(
            spacing: 8,
            children: [
              SizedBox(
                width: 24,
                height: 13,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: const _Lean(),
                    color: Color(0xff000000 | dye.$2),
                  ),
                ),
              ),
              _T(dye.$1, style: _sport(13)),
            ],
          ),
        ],
        const Spacer(),
        if (extra)
          for (final (i, fact) in [
            _kindOf(item).made,
            _kindOf(item).does,
            _kindOf(item).use,
          ].indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 9),
              child: Row(
                spacing: 11,
                children: [
                  SizedBox(
                    width: 13,
                    height: 13,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: const _Lean(),
                        color: light,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _fit(_T(fact, style: _sport(15, white))),
                    ),
                  ),
                ],
              ),
            )
        else if (effects.isEmpty)
          _T(_itemStats(item), style: _sport(14, _ice)),
        for (final (i, e) in effects.indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          _GainBar(e, light),
        ],
        const Spacer(),
        SizedBox(
          height: 50,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PriceBlock(usd(price), light),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 4,
                  children: [
                    // The player's money leads, with the header's coin.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: lime,
                            ),
                            child: Text(
                              r'$',
                              style: _sport(
                                12,
                                navy,
                              ).copyWith(fontStyle: FontStyle.normal),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _T(_tr('You have').toUpperCase(), style: _sport(13)),
                          const SizedBox(width: 6),
                          Text(usd(money), style: _sport(22)),
                        ],
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _T(
                        '${_tr(short ? 'Still missing' : 'Money left')} ${usd(left.abs())}'
                            .toUpperCase(),
                        maxLines: 1,
                        style: _sport(12, short ? _danger : lime),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 11),
        SizedBox(
          height: 42,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!short) ...[
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xffc9ced8),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: const _Lean(),
                    textStyle: _sport(13),
                  ),
                  onPressed: () => Navigator.pop(context, false),
                  child: const _T('Not now'),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: short
                    ? FilledButton(
                        style: _classButton(tier, shape: const _Lean())
                            .copyWith(
                              textStyle: WidgetStatePropertyAll(_sport(15)),
                            ),
                        onPressed: () => Navigator.pop(context, false),
                        child: _fit(const _T('Got it')),
                      )
                    : _PrimeButton(
                        recolour
                            ? 'Change colour'
                            : extra && _kindOf(item).slot == null
                            ? 'Buy now'
                            : 'Buy and equip',
                        tier,
                        () => Navigator.pop(context, true),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
    final card = _GameCase(
      tone: _Tone.tier(tier),
      width: 624,
      height: 344,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 262,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: drawn
                      ? CustomPaint(
                          painter: _CasePainter(
                            finish,
                            tier,
                            true,
                            bare: true,
                            slot: item.str('category'),
                          ),
                        )
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              radius: .95,
                              colors: [
                                _classFill(tier).$2,
                                Color.lerp(
                                  _classFill(tier).$2,
                                  const Color(0xff05080f),
                                  .82,
                                )!,
                              ],
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: CustomPaint(
                              painter: _ProductMesh(
                                item.str('category'),
                                finish,
                                metal[2],
                              ),
                            ),
                          ),
                        ),
                ),
                Positioned(
                  left: 1,
                  top: 24,
                  child: _RarityBadge(_badgeOf(item), size: 11.5, inset: 18),
                ),
              ],
            ),
          ),
          SizedBox(width: 3, child: ColoredBox(color: light)),
          Expanded(
            child: CustomPaint(
              painter: _WallPainter(tier),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 24, 24),
                child: words,
              ),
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

extension _Purchase on _CareerMenuState {
  /// Buys or equips [item], at any time. A purchase of gear is confirmed
  /// first; short of money, the dialog says how much is missing. [before]
  /// runs once the player has said yes.
  Future<void> _acquire(
    Season s,
    RowData item, {
    int dye = 0,
    VoidCallback? before,
  }) async {
    final drink = item['category'] == 'Drink';
    final buy = drink || item.numAt('owned') == 0;
    if (buy && (!drink || s.money < item.numAt('price'))) {
      final ok = await _askPurchase(s, item, dye: dye);
      if (!ok || !mounted) return;
    }
    before?.call();
    if (item['category'] == 'Accessory' && !buy) {
      return _wearAccessory(s, item, !s.wears(item));
    }
    await change(() => s.purchase(item, dye: dye));
  }

  /// Asks before [item] is paid for in main colour [dye], or only that
  /// colour when the item is owned.
  Future<bool> _askPurchase(Season s, RowData item, {int dye = 0}) async {
    final recolour = item['category'] != 'Drink' && item.numAt('owned') > 0;
    final slot = item.str('category'), need = slot.toLowerCase();
    final worn = s.items
        .where((i) => i['category'] == slot && i['equipped'] != null)
        .firstOrNull;
    // What the worn item gives now, what this one would, and the best there is.
    _Gain gain(String label, String key, [int times = 1]) => (
      label: label,
      had: times * (worn?.numAt(key) ?? 0).toInt(),
      now: times * item.numAt(key).toInt(),
      top: s.items
          .where((i) => i['category'] == slot)
          .fold(1, (m, i) => max(m, times * i.numAt(key).toInt())),
      share: false,
    );

    // The last milestone this tier is good enough for.
    final reach = const ['racket', 'shoes', 'kit'].contains(need)
        ? s.roadEvents
              .takeWhile((e) => (e?.numAt(need) ?? 0) <= item.numAt('tier'))
              .length
        : 0;
    return await showGeneralDialog<bool>(
          context: context,
          barrierDismissible: true,
          barrierLabel: _tr('Close'),
          barrierColor: const Color(0xe0020610),
          transitionDuration: const Duration(milliseconds: 260),
          pageBuilder: (_, _, _) => _PurchaseDialog(
            item: item,
            finish: _outfit(s, preview: item, dye: dye)[slot]!,
            money: s.money,
            price: (recolour ? 0 : item.numAt('price')) + s.dyeCost(item, dye),
            recolour: recolour,
            effects: [
              if (slot == 'Racket') ...[
                gain('Power', 'power'),
                gain('Accuracy', 'accuracy'),
              ],
              if (slot == 'Shoes') gain('Speed', 'speed'),
              if (slot == 'Kit') gain('Stamina', 'endurance', 2),
              if (slot == 'Drink') gain('Match energy', 'recovery'),
              if (reach > 0)
                (
                  label: 'Good up to milestone',
                  had: 0,
                  now: reach,
                  top: s.roadEvents.length,
                  share: true,
                ),
            ],
          ),
          transitionBuilder: (_, a, _, child) {
            final t = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
            return FadeTransition(
              opacity: t,
              child: ScaleTransition(
                scale: Tween(begin: .96, end: 1.0).animate(t),
                child: child,
              ),
            );
          },
        ) ??
        false;
  }
}
