part of 'main.dart';

/// Exhibition loadout, independent of any save slot or shop purchases.
class _QuickMatch extends Match {
  _QuickMatch(super.sound);

  // Tier 7 Solstice: Aero Force, Glide Endure, Chevron Endure, Wrap Endure.
  // Keep this preset usable on web, where the career database isn't loaded.
  static const Outfit outfit = {
    'Racket': (base: 0x101522, trim: 0xd8fe50, shape: 'Aero', detail: 4),
    'Shoes': (base: 0x101522, trim: 0xd8fe50, shape: 'Glide', detail: 7),
    'Kit': (base: 0x101522, trim: 0xd8fe50, shape: 'Chevron', detail: 8),
    'Accessory': (base: 0x101522, trim: 0xd8fe50, shape: 'Wrap', detail: 9),
  };

  @override
  int get _powerBonus => 13;
  @override
  int get _accuracyBonus => 13;
  @override
  int get bottleRecovery => 50;

  @override
  void setup() {
    super.setup();
    // Max training and endurance give 100 stamina. Fatigue within the
    // rally still applies, including the normal cost of consecutive jumps.
    me.effortScale = 1 - .007 * 50;
    me.speedScale = 1 + .007 * 12;
  }

  @override
  double openingEnergy(Player p, int played) =>
      p == me ? 100 : super.openingEnergy(p, played);
}

class _QuickSetup extends StatelessWidget {
  const _QuickSetup({
    required this.level,
    required this.mode,
    required this.woman,
    required this.onLevel,
    required this.onMode,
    required this.onWoman,
    required this.start,
    required this.exit,
  });

  final int level;
  final MatchMode mode;
  final bool woman;
  final ValueChanged<int> onLevel;
  final ValueChanged<MatchMode> onMode;
  final ValueChanged<bool> onWoman;
  final VoidCallback start, exit;

  Widget choices(List<String> names, int selected, ValueChanged<int> pick) =>
      Row(
        spacing: 6,
        children: [
          for (var i = 0; i < names.length; i++)
            Expanded(
              child: Semantics(
                selected: selected == i,
                child: _cta(names[i], () => pick(i), primary: selected == i),
              ),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0x99020b19),
    child: SafeArea(
      minimum: const EdgeInsets.all(8),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 510,
            child: _box([
              Row(
                children: [
                  const Icon(
                    Icons.sports_esports_rounded,
                    color: lime,
                    size: 32,
                  ),
                  _heading('QUICK MATCH', 27),
                  const Spacer(),
                  _caption('OFFLINE', _aqua),
                ],
              ),
              _caption('MAX FORM   /   100 STAMINA   /   MYTHIC GEAR'),
              _caption('OPPONENT', _aqua),
              choices([for (final d in difficulties) d.name], level, onLevel),
              _caption('SINGLES   /   DOUBLES', _aqua),
              choices(
                ['Singles', 'Men’s', 'Women’s', 'Mixed'],
                mode.index,
                (i) => onMode(MatchMode.values[i]),
              ),
              if (mode == MatchMode.mixed)
                choices(
                  ['Play as man', 'Play as woman'],
                  woman ? 1 : 0,
                  (i) => onWoman(i == 1),
                ),
              const SizedBox(height: 2),
              Row(
                spacing: 8,
                children: [
                  if (!kIsWeb) _cta('Main menu', exit, primary: false),
                  Expanded(child: _cta('Start Match', start)),
                ],
              ),
            ]),
          ),
        ),
      ),
    ),
  );
}
