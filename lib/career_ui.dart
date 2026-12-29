part of 'main.dart';

const _panel = Color(0xff122941), _muted = Color(0xffacbfd4);
Widget _caption(String s, [Color color = lime]) => _T(
  s,
  style: TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.45,
    color: color,
  ),
);
Widget _heading(String text, [double size = 24]) => _T(
  text,
  style: TextStyle(
    fontSize: size,
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w900,
    height: 1.12,
    letterSpacing: -.6,
  ),
);
Widget _box(
  List<Widget> children, {
  Color color = _panel,
  double pad = 16,
  double gap = 9,
}) => Container(
  padding: EdgeInsets.all(pad),
  decoration: ShapeDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [color.withAlpha(247), const Color(0xf209172b)],
    ),
    shape: _cut.copyWith(side: const BorderSide(color: Color(0x554ea8df))),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: gap,
    children: children,
  ),
);
Widget _cta(String title, VoidCallback? action, {bool primary = true}) =>
    FilledButton(
      style: FilledButton.styleFrom(
        shape: _cut,
        elevation: primary ? 5 : 2,
        shadowColor: primary ? lime.withAlpha(96) : Colors.black54,
        side: BorderSide(
          color: primary ? const Color(0xffefffb4) : const Color(0xff377292),
        ),
        backgroundColor: primary ? lime : const Color(0xff24445e),
        foregroundColor: primary ? navy : white,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 19),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          fontSize: 14,
        ),
      ),
      onPressed: action,
      child: _T(title, textAlign: TextAlign.center),
    );

class CareerMenu extends StatefulWidget {
  const CareerMenu({super.key});
  @override
  State<CareerMenu> createState() => _CareerMenuState();
}

class _CareerMenuState extends State<CareerMenu> {
  CareerStore? store;
  List<RowData> slots = [];
  int slotIndex = 0;
  Season? current;
  RowData? saved;
  bool busy = false;
  bool creating = false;
  static const _chosenProfile = 'career.selectedProfile';
  String? error;
  String nation = 'VN', division = 'MS', category = 'Racket';
  final name = TextEditingController();
  int tab = 0;

  /// What the Store shows, and in which order.
  _ShopFilter filter = const _ShopFilter();
  void go(int page, {String? gear}) => setState(() {
    tab = page;
    if (gear != null) category = gear;
  });
  int look = 1;
  double angle = -.28;
  bool zoom = false;
  bool leftHanded = false;
  Body character() => pose(
    blue: true,
    woman: division == 'WS',
    lookId: look,
    time: 1,
    contact: const P(0, 0),
    shot: Shot.clear,
    detail: true,
    // A new player starts in the club's own shirt.
    outfit: {
      'Kit': (
        base: 0x334155,
        trim: 0xe2e8f0,
        shape: 'Raglan',
        detail: 3,
        nation: nation,
        name: '',
        dials: false,
      ),
    },
  ).body;
  late Body model = character();
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  /// Opens straight into the career hub when there is one save. A new
  /// player sees the creator; a legacy install with several saves chooses
  /// one first.
  Future<void> load() => run(_openCareer);

  Future<void> _openCareer() async {
    await _loadProfiles();
    if (!creating && slots.length == 1) await read(slots.single.str('id'));
  }

  Future<void> _loadProfiles() async {
    store ??= await CareerStore.open();
    var profiles = await store!.profiles();
    creating = profiles.isEmpty;
    // Legacy installs can have several saves. Keep them intact and bind
    // the menu to the first one the player chooses to continue.
    if (profiles.length > 1) {
      final id = await SharedPreferencesAsync().getString(_chosenProfile);
      final selected = profiles.where((p) => p['id'] == id).toList();
      if (selected.isNotEmpty) profiles = selected;
    }
    slotIndex = 0;
    slots = profiles;
    if (slots.length == 1) {
      final player = slots.single;
      final appearance = jsonDecode(player.str('appearance')) as RowData;
      division = player.str('division');
      look = appearance['look'] ?? 0;
      leftHanded = appearance['hand'] == 'L';
      model = character();
    }
  }

  Future<void> run(Future<void> Function() fn) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await fn();
    } catch (e, stack) {
      debugPrint('$e\n$stack');
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// The player as they stand on the home page.
  static Body _standing(Season s) => pose(
    blue: true,
    woman: s.woman,
    lookId: s.lookId,
    time: 1,
    contact: const P(0, 0),
    shot: Shot.clear,
    detail: true,
    outfit: _outfit(s),
  ).body;

  Future<void> read(String owner) async {
    final s = await store!.load(owner);
    final checkpoint = s.event == null ? null : await s.checkpoint();
    if (current == null && slots.length > 1) {
      await SharedPreferencesAsync().setString(_chosenProfile, owner);
    }
    if (!mounted) return;
    model = _standing(s);
    setState(() {
      current = s;
      saved = checkpoint;
    });
  }

  Future<void> change(Future<void> Function() fn, {bool home = false}) =>
      run(() async {
        final owner = current!.id;
        await fn();
        await read(owner);
        if (home) tab = 0;
      });
  void play(Season s) => run(() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Game(season: s, saved: saved),
      ),
    );
    if (!mounted) return;
    await read(s.id);
    if (mounted && current!.week != s.week) {
      tab = 0;
      await _podium(s, current!);
    }
  });

  /// Matches to win [e]: one per knockout round, plus three group games
  /// before a knockout of the group's top two.
  static int _matchesToWin(RowData e) {
    final rounds = (log(e.numAt('draw')) / ln2).round();
    return e['format'] == 'KO' ? rounds : 3 + rounds - 1;
  }

  /// What winning the next milestone event leads to.
  static String _milestoneGoal(Season s) {
    final id = s.chapter + 1;
    final target = _goals[s.goal['target']] ?? 'Win the title';
    return id >= _lastChapter
        ? '$target to finish the road'
        : '$target to unlock milestone ${id + 1}';
  }

  /// A few words on what kind of event [tier] is and where it leads.
  static String? _eventStory(String tier) => switch (tier) {
    'Club' =>
      'This is a grassroots club event, where the dreams of so many legends first took root. Give it everything you have, because every great badminton career starts with matches like these.',
    'District' =>
      'This is the district championship, where the best grassroots players of the area meet. Prove yourself here and become the name everyone in the area talks about.',
    'Province' =>
      'This is the provincial championship, where the strongest players of the region meet and the selectors look for new talent. Play with conviction and open the door to the national stage.',
    'ClubNationals' =>
      'This is the national club championship, bringing together the finest talents from every corner of the country. Show them who you are, because this is your first step from local hero to national star.',
    'JuniorU17' =>
      'This is the national under-17 championship, where the country discovers and nurtures the future stars of badminton. Play your heart out and earn your place in the national junior team.',
    'JuniorU19' =>
      'This is the last junior event before the senior game, where the finest young talents compete one final time. Close your junior years with a title and step confidently into the senior ranks.',
    'National' =>
      'This is the national championship, the most prestigious stage in the country, where the very best fight for a single title. Fight for glory, for the winner earns the honour of wearing the national team shirt.',
    'NationalGames' =>
      'These are the National Games, a great festival of sport bringing together athletes from every province. Compete for the pride of your home region, for a gold medal here is the finest gift to everyone who has supported you.',
    'Future' =>
      'This is the first level of the international tour, where hungry young players from many countries chase their chance. Stay patient and determined, because every point here builds the foundation of your climb up the world ranking.',
    'Series' =>
      'This is an international series event, where you will face many different styles from around the world. Learn and adapt, and prove that you belong on this stage.',
    'Challenge' =>
      'This is the top challenger event, the last gate before the world tour. Overcome this test and earn the ranking to play in the famous Open events.',
    'Lift100' =>
      'This is an Open 100, your first step onto the world tour alongside seasoned professionals. Savour the moment and give everything, because every win brings you closer to the top.',
    'Lift300' =>
      'This is an Open 300, gathering ranked players from all five continents. Play with courage, because strong results here bring you closer to the prestigious Masters events.',
    'Lift500' =>
      'This is a Masters 500, where the top players in the world compete in front of packed stands. Shine here and the whole world will start to know your name.',
    'Lift750' =>
      'This is a Masters 750, where almost every top star of the game takes part. Keep a will of steel, for only the very best last until the final day.',
    'Crown' =>
      'This is a Masters 1000, one of the crown jewels of world badminton. Conquer it, for this title becomes the mark that defines your whole career.',
    'Finals' =>
      'These are the Tour Finals, closing the season for only the eight best players of the year. Prove that a whole season of hard work deserves the highest crown.',
    'Continental' =>
      'This is the continental championship, where you play for your flag against the strongest rivals of the region. Fight for the pride of your nation and carry your country to the top of the continent.',
    'Intercontinental' =>
      'This is the intercontinental event, where champions from all five continents meet to decide who is the strongest. Make history with a rare title that very few players have ever touched.',
    'World' =>
      'This is the world championship, the summit every player dreams of conquering in their lifetime. Pour your heart into every shot and become champion of the world.',
    'Games' =>
      'These are the World Games, the greatest sporting event on the planet, held only once every four years. Compete for your country, for a gold medal here carves your name into history forever.',
    _ => null,
  };

  Future<void> _enter(Season s, RowData e) async {
    final cost = s.cost(e);
    final milestone = s.goalEvent?['id'] == e['id'];
    final bonus = milestone ? s.goal.numAt('bonus') : 0;
    final points = e.numAt('points');
    final ok = await _gameConfirm(
      context,
      accent: lime,
      icon: Icons.how_to_reg_rounded,
      kicker: 'Confirm entry',
      title: e.str('name'),
      subtitle: milestone
          ? '${_tierLabel(e.str('tier'))}   ·   Milestone ${s.chapter + 1}'
          : _tierLabel(e.str('tier')),
      trophy: Trophy.of(e.str('id'), e.str('tier')),
      story: _eventStory(e.str('tier')),
      goal: milestone ? _milestoneGoal(s) : null,
      figures: [
        (
          Icons.payments_rounded,
          'Total cost',
          cost == 0 ? 'Free' : '-${usd(cost)}',
          cost == 0 ? lime : const Color(0xffffbf68),
        ),
        (
          Icons.sports_tennis_rounded,
          'Matches to win',
          '${_matchesToWin(e)}',
          _aqua,
        ),
        (
          Icons.emoji_events_rounded,
          'Prize',
          bonus > 0 ? '${usd(e['prize'])} + ${usd(bonus)}' : usd(e['prize']),
          _gold,
        ),
        if (points > 0)
          (
            Icons.leaderboard_rounded,
            'Ranking points',
            '+${parted(points)}',
            _aqua,
          ),
      ],
      action: 'Register now',
    );
    // Stay on the page: its card turns into the match button.
    if (ok && mounted) await change(() => s.enter(e));
  }

  /// Settings: start the road again, keeping the player, money, bought
  /// items and training. True once done.
  Future<bool> resetTournaments() async {
    final s = current;
    if (s == null || busy) return false;
    final ok = await _gameConfirm(
      context,
      accent: const Color(0xffff8a3d),
      icon: Icons.restart_alt_rounded,
      kicker: 'Reset tournament data',
      title: 'Start the road again?',
      subtitle: s.p.str('display_name'),
      figures: [
        (
          Icons.flag_rounded,
          'Road milestones',
          '${s.chapter}/${s.lastChapter}',
          _gold,
        ),
        (
          Icons.leaderboard_rounded,
          'World ranking',
          '#${s.p['world_rank']}',
          _aqua,
        ),
        (Icons.savings_rounded, 'Money on hand', usd(s.money), lime),
      ],
      lose: const [
        'Road milestones',
        'Cups and medals',
        'Results and ranking points',
        'Items won at events',
        'Calendar and season',
      ],
      keep: const [
        'Your player and appearance',
        'Every item bought in the store',
        'Money on hand',
        'Training progress',
      ],
      warning: 'This cannot be undone. Think it over before you decide.',
      action: 'Hold to reset',
      hold: true,
    );
    if (!ok || !mounted) return false;
    await run(() async {
      final fresh = await store!.restart(s.id);
      await SharedPreferencesAsync().setString(_chosenProfile, fresh);
      current = null;
      saved = null;
      tab = 0;
      await _loadProfiles();
      await read(fresh);
    });
    return true;
  }

  /// Settings: delete every career and every preference. True once done.
  Future<bool> wipeAll() async {
    if (busy) return false;
    final ok = await _gameConfirm(
      context,
      accent: _danger,
      icon: Icons.delete_forever_rounded,
      kicker: 'Delete all data',
      title: 'Erase everything?',
      subtitle: 'Rally Court goes back to a fresh install.',
      lose: const [
        'Your player profile',
        'All career progress',
        'All items and money',
        'App settings',
      ],
      warning: 'This cannot be undone. Think it over before you decide.',
      action: 'Hold to delete',
      hold: true,
    );
    if (!ok || !mounted) return false;
    await run(() async {
      await CareerStore.wipe(store);
      store = null;
      current = null;
      saved = null;
      slots = [];
      tab = 0;
      await SharedPreferencesAsync().clear();
      await _Prefs.load();
      _language.value = 'auto';
      await _loadProfiles();
    });
    return true;
  }

  Future<void> advanceTo(Season s, RowData event, int week) async {
    if (busy || s.event != null || week <= s.week) return;
    final ok = await _gameConfirm(
      context,
      accent: _aqua,
      icon: Icons.fast_forward_rounded,
      kicker: 'Skip ahead',
      title: event.str('name'),
      subtitle: 'Year ${(week - 1) ~/ 52 + 1}   ·   Week ${event['week']}',
      trophy: Trophy.of(event.str('id'), event.str('tier')),
      figures: [
        (Icons.event_rounded, 'Weeks to skip', '${week - s.week}', _aqua),
      ],
      warning:
          'No prize money or points while you skip. Eligibility is checked on arrival.',
      action: 'Advance to event',
    );
    if (!mounted || !ok || current != s) return;
    await run(() async {
      var cur = s;
      while (cur.week < week && mounted) {
        await cur.skipWeek();
        cur = await store!.load(s.id);
      }
      if (mounted) {
        await read(s.id);
        tab = 1;
      }
    });
  }

  void prepareFor(String key) {
    setState(() {
      final gear = _gearCategory[key];
      if (gear != null) category = gear;
      tab = gear != null
          ? 3
          : switch (key) {
              'chapter' => 6,
              'rank' || 'race' => 4,
              _ => 0,
            };
    });
  }

  void back() {
    if (busy) return;
    if (tab != 0) {
      go(0);
      return;
    }
    // Only a legacy install with several saves has a chooser to return to.
    if (current != null && slots.length > 1) {
      setState(() {
        current = null;
        tab = 0;
      });
      load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = current;
    // The safe area already clears the notch; add no extra side margin.
    final insets = MediaQuery.paddingOf(context);
    final side = insets.left > 0 || insets.right > 0 ? 0.0 : 12.0;
    return PopScope(
      canPop: s != null && tab == 0 && slots.length <= 1,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) back();
      },
      child: Scaffold(
        backgroundColor: navy,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const RepaintBoundary(
              child: CustomPaint(painter: _Stadium(), isComplex: true),
            ),
            // Sides and top avoid the notch. The bottom keeps only part of
            // the home-indicator inset, enough to stay clear of the swipe.
            SafeArea(
              bottom: false,
              minimum: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom * .4,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Column(
                    children: [
                      if (!creating ||
                          MediaQuery.viewInsetsOf(context).bottom == 0)
                        Container(
                          margin: EdgeInsets.fromLTRB(side, 4, side, 2),
                          padding: const EdgeInsets.fromLTRB(6, 4, 8, 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xf2183656), Color(0xf00a1a2d)],
                            ),
                            border: Border.all(color: const Color(0x554ea8df)),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x88000000),
                                blurRadius: 14,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              if (s != null && (tab != 0 || slots.length > 1))
                                IconButton(
                                  onPressed: back,
                                  icon: const Icon(Icons.arrow_back_rounded),
                                ),
                              if (s == null) ...[
                                const _BrandLogo(17),
                                const Spacer(),
                                TextButton.icon(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const Game(),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.sports_esports_rounded,
                                  ),
                                  label: const _T('Quick Match'),
                                ),
                              ] else if (_section case (
                                final icon,
                                final title,
                              )) ...[
                                // Its own screen: title, its pages, and the
                                // arrow back to the main menu.
                                Icon(icon, color: lime),
                                const SizedBox(width: 8),
                                _heading(title, 21),
                                // A breadcrumb chevron: the pages belong to
                                // the title.
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 6),
                                  child: Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0x99d4ff3f),
                                    size: 22,
                                  ),
                                ),
                                Expanded(child: _navigation()),
                                if (tab == 3) ...[
                                  const SizedBox(width: 8),
                                  _moneyChip(s.money),
                                  const SizedBox(width: 4),
                                ],
                              ] else ...[
                                Expanded(child: _navigation()),
                                const SizedBox(width: 8),
                                _moneyChip(s.money),
                                const SizedBox(width: 8),
                                _headerIcon(
                                  Icons.sports_esports_rounded,
                                  _tr('Quick Match'),
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          Game(me: _quickProfile(s)),
                                    ),
                                  ),
                                  accent: lime,
                                ),
                                const SizedBox(width: 6),
                              ],
                              if (_section == null || s == null)
                                _headerIcon(
                                  Icons.settings_rounded,
                                  _tr('Settings'),
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => _SettingsPage(menu: this),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      if (busy)
                        const LinearProgressIndicator(
                          minHeight: 2,
                          color: lime,
                        ),
                      if (error != null)
                        MaterialBanner(
                          content: _T(error!, maxLines: 2),
                          actions: [
                            TextButton(
                              onPressed: () => run(() async {
                                if (current != null) {
                                  await read(current!.id);
                                } else {
                                  await _openCareer();
                                }
                              }),
                              child: const _T('Retry'),
                            ),
                          ],
                        ),
                      Expanded(
                        child: AbsorbPointer(
                          absorbing: busy,
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: side),
                            child: s == null ? _start() : _content(s),
                          ),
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
    );
  }

  Widget _start() => LayoutBuilder(
    builder: (context, c) {
      final portrait = c.maxWidth < 470 && c.maxHeight > c.maxWidth;
      // While the single save opens, show only the progress bar.
      if (!creating && slots.length <= 1) return const SizedBox.shrink();
      final form = creating ? _creationForm() : _resumeForm();
      final title = name.text.trim().isEmpty
          ? _tr('New player')
          : name.text.trim();
      final preview = DecoratedBox(
        decoration: ShapeDecoration(
          shape: _cut.copyWith(
            side: BorderSide(
              color: creating
                  ? const Color(0x9958ebff)
                  : const Color(0x444ea8df),
              width: 1.4,
            ),
          ),
          shadows: const [BoxShadow(color: Color(0x5558ebff), blurRadius: 28)],
        ),
        child: Material(
          shape: _cut,
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                onHorizontalDragUpdate: (d) =>
                    setState(() => angle += d.delta.dx * .015),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: Studio(
                    model,
                    angle,
                    creating && zoom,
                    mirrored: leftHanded,
                  ),
                ),
              ),
              if (creating) ...[
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, .3, .78, 1],
                        colors: [
                          Color(0xcc071426),
                          Color(0x00071426),
                          Color(0x00071426),
                          Color(0xcc071426),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  top: 12,
                  right: 56,
                  child: IgnorePointer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _fit(
                          Text(
                            title.toUpperCase(),
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              letterSpacing: .4,
                              color: name.text.trim().isEmpty
                                  ? const Color(0x88e6eff9)
                                  : _ice,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Identity tags sit in a narrow column on the right edge,
                // clear of the player and the racket.
                Positioned(
                  right: 10,
                  top: 58,
                  child: IgnorePointer(
                    child: IntrinsicWidth(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 4,
                        children: [
                          for (final (icon, tag) in [
                            (
                              Text(
                                _flag(nation),
                                style: const TextStyle(fontSize: 11),
                              ),
                              nation,
                            ),
                            (
                              Icon(
                                division == 'MS'
                                    ? Icons.male_rounded
                                    : Icons.female_rounded,
                                size: 13,
                                color: lime,
                              ),
                              _tr(division == 'MS' ? 'MEN' : 'WOMEN'),
                            ),
                            (
                              Transform.flip(
                                flipX: leftHanded,
                                child: const Icon(
                                  Icons.sports_tennis_rounded,
                                  size: 12,
                                  color: lime,
                                ),
                              ),
                              _tr(leftHanded ? 'LEFT' : 'RIGHT'),
                            ),
                          ])
                            DecoratedBox(
                              decoration: ShapeDecoration(
                                shape: _cut.copyWith(
                                  side: const BorderSide(
                                    color: Color(0x6658ebff),
                                  ),
                                ),
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xcc0b1d33),
                                    Color(0xaa071426),
                                  ],
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(6, 2, 7, 2),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 14,
                                      child: Center(child: icon),
                                    ),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        tag,
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: .9,
                                          color: _aqua,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 6,
                  top: 6,
                  child: IconButton(
                    tooltip: _tr(zoom ? 'Full body' : 'Close-up'),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0x66071426),
                    ),
                    onPressed: () => setState(() => zoom = !zoom),
                    icon: Icon(
                      zoom ? Icons.zoom_out_rounded : Icons.zoom_in_rounded,
                      color: _ice,
                    ),
                  ),
                ),
                if (c.maxHeight > 260)
                  Positioned(
                    left: 12,
                    bottom: 8,
                    child: IgnorePointer(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.threed_rotation_rounded,
                            size: 11,
                            color: Color(0xaaacbfd4),
                          ),
                          const SizedBox(width: 4),
                          _T(
                            'DRAG TO ROTATE',
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                              color: Color(0xaaacbfd4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: portrait ? 900 : 510,
            maxWidth: 980,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: c.maxHeight < 310 ? 4 : 10),
            child: Flex(
              direction: portrait ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: c.maxWidth < 710 ? 12 : 26,
              children: [
                Expanded(flex: 55, child: form),
                Expanded(flex: 45, child: preview),
              ],
            ),
          ),
        ),
      );
    },
  );

  void _cycleLook(int delta) => setState(() {
    look = (look - 1 + delta) % 12 + 1;
    model = character();
  });

  Widget _creationForm() => LayoutBuilder(
    builder: (context, c) {
      final short = c.maxHeight < 320;
      final typing =
          MediaQuery.viewInsetsOf(context).bottom > 0 && c.maxHeight < 220;
      final ready = name.text.trim().isNotEmpty;
      final gap = short ? 6.0 : 10.0;
      final nameField = _Field(
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Icon(
                Icons.badge_outlined,
                size: short ? 18 : 22,
                color: ready ? lime : _aqua,
              ),
            ),
            Expanded(
              child: TextField(
                key: const ValueKey('playerName'),
                controller: name,
                maxLength: 18,
                textInputAction: TextInputAction.done,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                cursorColor: lime,
                style: TextStyle(
                  fontSize: short ? 16 : 20,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  letterSpacing: .3,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: _tr('Player name'),
                  hintStyle: const TextStyle(
                    color: Color(0x99acbfd4),
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w700,
                  ),
                  counterText: '',
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 14, left: 6),
              child: Text(
                '${name.text.characters.length}/18',
                style: const TextStyle(fontSize: 11, color: _muted),
              ),
            ),
          ],
        ),
      );
      final nationField = _Field(
        child: InkWell(
          key: const ValueKey('nationPicker'),
          customBorder: _cut,
          onTap: () async {
            final code = await _pickNation(context, nation);
            if (code != null && mounted) {
              setState(() {
                nation = code;
                model = character();
              });
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Text(_flag(nation), style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _country(nation),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const Icon(Icons.expand_more_rounded, color: _aqua),
              ],
            ),
          ),
        ),
      );
      final lookField = _Field(
        child: Row(
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => _cycleLook(-1),
              icon: const Icon(Icons.chevron_left_rounded, color: _aqua),
            ),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${look.toString().padLeft(2, '0')}  /  12',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => _cycleLook(1),
              icon: const Icon(Icons.chevron_right_rounded, color: _aqua),
            ),
          ],
        ),
      );
      Widget row(List<Widget> cells) => Expanded(
        flex: 30,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: [for (final cell in cells) Expanded(child: cell)],
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!typing) ...[
            Expanded(
              flex: 10,
              child: _fit(
                Row(
                  children: [
                    Container(width: 18, height: 3, color: lime),
                    const SizedBox(width: 8),
                    _caption('CREATE PLAYER   ·   SINGLES'),
                  ],
                ),
              ),
            ),
            _slot(22, _heading('Your player', 40)),
            SizedBox(height: gap / 2),
            Expanded(
              flex: 15,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: const [
                  _StatTile(Icons.leaderboard_rounded, 'World rank', '#500'),
                  _StatTile(Icons.payments_outlined, 'Purse', '\$100'),
                  _StatTile(Icons.route_rounded, 'Milestones', '$_lastChapter'),
                ],
              ),
            ),
            SizedBox(height: gap * 1.4),
          ],
          Expanded(
            flex: 31,
            child: _Labeled('Player name', nameField, hide: typing),
          ),
          if (!typing) ...[
            SizedBox(height: gap),
            row([
              _Labeled('Nation', nationField),
              _Labeled(
                'Division',
                _Segments(
                  [
                    ('Men', Icons.male_rounded),
                    ('Women', Icons.female_rounded),
                  ],
                  division == 'MS' ? 0 : 1,
                  (i) => setState(() {
                    division = i == 0 ? 'MS' : 'WS';
                    model = character();
                  }),
                ),
              ),
            ]),
            SizedBox(height: gap),
            row([
              _Labeled(
                'Racket hand',
                _Segments(
                  [('Right', null), ('Left', null)],
                  leftHanded ? 1 : 0,
                  (i) => setState(() {
                    final left = i == 1;
                    if (leftHanded != left) angle = -angle;
                    leftHanded = left;
                  }),
                ),
              ),
              _Labeled('Look', lookField),
            ]),
            SizedBox(height: gap * 1.4),
            Expanded(
              flex: 25,
              child: _BeginButton(
                ready,
                () => run(() async {
                  final owner = await store!.create(
                    name.text,
                    nation,
                    _countries[nation]!,
                    division,
                    look,
                    leftHanded: leftHanded,
                  );
                  creating = false;
                  await _loadProfiles();
                  await read(owner);
                  name.clear();
                }),
              ),
            ),
          ] else
            Expanded(
              flex: 40,
              child: Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  onPressed: () => FocusScope.of(context).unfocus(),
                  icon: const Icon(Icons.keyboard_hide),
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget _resumeForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 10,
    children: [
      _fit(_caption('OFFLINE CAREER   /   01')),
      _fit(const _BrandLogo(34)),
      if (slots.length > 1) ...[
        const _T('Choose one player to keep using for your career.'),
        DropdownButton<String>(
          isExpanded: true,
          value: slots[slotIndex].str('id'),
          items: [
            for (final slot in slots)
              DropdownMenuItem(
                value: slot.str('id'),
                child: _playerName(slot.str('display_name')),
              ),
          ],
          onChanged: (id) => setState(
            () => slotIndex = slots.indexWhere((r) => r['id'] == id),
          ),
        ),
      ],
      if (slots.isNotEmpty)
        _box([
          _caption(
            "${slots[slotIndex]['nation']}   /   ${slots[slotIndex]['division']}     •     #${slots[slotIndex]['world_rank']}",
          ),
          if (slots.length == 1) _playerName(slots.single.str('display_name')),
          _cta(
            "Continue   ·   Week ${slots[slotIndex]['week_no']}",
            () => run(() => read(slots[slotIndex].str('id'))),
          ),
        ]),
    ],
  );

  // Inside the career road the header holds its own pages; the back arrow
  // returns to the main menu.
  static const _roadPages = {6, 1, 7, 5};
  // Rankings has two pages: the world ranking and the event in progress.
  static const _rankPages = {4, 8};

  /// The section the open page belongs to, or null on the main menu.
  (IconData, String)? get _section => _roadPages.contains(tab)
      ? (Icons.route_rounded, 'Road')
      : _rankPages.contains(tab)
      ? (Icons.leaderboard_rounded, 'Rankings')
      : tab == 3
      ? (Icons.shopping_bag_rounded, 'Store')
      : null;

  /// The store's tray: a page for each kind of gear. On a phone only the
  /// open page keeps its icon, so all fit.
  Widget _shopTray() {
    return LayoutBuilder(
      builder: (context, box) {
        final roomy = box.maxWidth > 590;
        return Align(
          alignment: Alignment.centerLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: _trayBox([
              for (final k in _gearIcons.keys)
                _subNav(
                  k,
                  _gearIcons[k]!,
                  k == category,
                  () => go(3, gear: k),
                  glyph: _GearIcon(
                    k,
                    size: 15,
                    color: k == category ? _aqua : _muted,
                  ),
                  compact: !roomy,
                ),
            ]),
          ),
        );
      },
    );
  }

  Widget _navigation() {
    if (tab == 3) return _shopTray();
    if (_rankPages.contains(tab)) {
      return _tray([
        (4, 'World ranking', Icons.public_rounded),
        (8, 'Event standings', Icons.emoji_events_rounded),
      ]);
    }
    if (_roadPages.contains(tab)) {
      // Road's pages sit together in one small tray, a level below the
      // title, rather than as top-level tabs.
      return _tray([
        (6, 'Tour map', Icons.map_rounded),
        (1, 'Calendar', Icons.calendar_month),
        (7, 'Completed', Icons.military_tech_rounded),
        (5, 'Journal', Icons.emoji_events_rounded),
      ]);
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 4,
        children: [
          for (final (i, label, icon) in [
            (0, 'Home', Icons.person_rounded),
            (6, 'Road', Icons.route_rounded),
            (3, 'Store', Icons.shopping_bag_rounded),
            (4, 'Rankings', Icons.leaderboard_rounded),
          ])
            _nav(label, icon, tab == i, () => go(i)),
        ],
      ),
    );
  }

  static const _moneyStyle = TextStyle(
    color: white,
    fontSize: 14,
    fontWeight: FontWeight.w900,
    letterSpacing: .4,
    fontFeatures: [ui.FontFeature.tabularFigures()],
  );

  /// The width of a six-digit amount in the money chip.
  static final double _sixDigits = (TextPainter(
    text: const TextSpan(text: '000,000', style: _moneyStyle),
    textDirection: TextDirection.ltr,
  )..layout()).width.ceilToDouble();

  Widget _moneyChip(int money) => Container(
    height: 32,
    padding: const EdgeInsets.fromLTRB(6, 0, 11, 0),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      color: const Color(0xcc06111f),
      border: Border.all(color: lime.withAlpha(90)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: lime,
            boxShadow: [BoxShadow(color: lime.withAlpha(120), blurRadius: 6)],
          ),
          child: const Text(
            '\$',
            style: TextStyle(
              color: navy,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 7),
        // Grows with the amount up to six digits; past that the figure
        // shrinks to stay inside that width.
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: _sixDigits),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(parted(money), style: _moneyStyle),
          ),
        ),
      ],
    ),
  );

  Widget _headerIcon(
    IconData icon,
    String tooltip,
    VoidCallback tap, {
    Color accent = _aqua,
  }) => Tooltip(
    message: tooltip,
    child: Material(
      color: accent.withAlpha(30),
      shape: CircleBorder(side: BorderSide(color: accent.withAlpha(110))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: tap,
        child: SizedBox.square(
          dimension: 34,
          child: Icon(icon, size: 20, color: accent),
        ),
      ),
    ),
  );

  Widget _trayBox(List<Widget> pages) => Container(
    padding: const EdgeInsets.all(3),
    decoration: ShapeDecoration(
      color: const Color(0x99061120),
      shape: _cut.copyWith(side: const BorderSide(color: Color(0x404ea8df))),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, spacing: 2, children: pages),
  );

  /// A page's sub-pages in one small tray, as Road and Rankings use.
  Widget _tray(List<(int, String, IconData)> pages) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: _trayBox([
      for (final (i, label, icon) in pages)
        _subNav(label, icon, tab == i, () => go(i)),
    ]),
  );

  /// A page inside a tray: smaller than a main tab. When [compact] only the
  /// open page shows its icon.
  Widget _subNav(
    String title,
    IconData icon,
    bool on,
    VoidCallback tap, {
    Widget? glyph,
    bool compact = false,
  }) => TextButton.icon(
    style: TextButton.styleFrom(
      minimumSize: const Size(0, 28),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: on ? const Color(0xff1f5f88) : Colors.transparent,
      foregroundColor: on ? white : _muted,
      shape: on
          ? _cut.copyWith(side: const BorderSide(color: Color(0x997fd6ff)))
          : _cut,
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: 5),
      textStyle: const TextStyle(
        fontWeight: FontWeight.w800,
        fontStyle: FontStyle.italic,
        fontSize: 12.5,
      ),
    ),
    icon: compact && !on
        ? null
        : glyph ??
              Icon(
                icon,
                // The medal glyph is narrow, so it is drawn larger to match.
                size: icon == Icons.military_tech_rounded ? 16 : 14,
                color: on ? _aqua : null,
              ),
    label: _T(title),
    onPressed: tap,
  );

  Widget _nav(String title, IconData icon, bool on, VoidCallback tap) =>
      TextButton.icon(
        style: TextButton.styleFrom(
          backgroundColor: on ? const Color(0xff1a557b) : Colors.transparent,
          foregroundColor: on ? white : _muted,
          shadowColor: _aqua,
          elevation: on ? 3 : 0,
          shape: on
              ? _cut.copyWith(side: const BorderSide(color: Color(0x997fd6ff)))
              : _cut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            fontSize: 15,
          ),
        ),
        icon: Icon(icon, size: 17),
        label: _T(title),
        onPressed: tap,
      );

  Widget _content(Season s) {
    if (tab == 0) return _home(s);
    if (tab == 3) return _shop(s);
    return Column(
      children: [
        Expanded(
          child: switch (tab) {
            1 => _Calendar(key: ValueKey(s.week), menu: this, season: s),
            7 => _Calendar(
              key: ValueKey(-s.week),
              menu: this,
              season: s,
              done: true,
            ),
            4 => _Rankings(s),
            8 => _EventStandings(s),

            6 => CareerRoadMap(
              s,
              key: ValueKey('road${s.week}'),
              action: (id) => _milestoneButton(this, s, id),
            ),
            _ => _History(s),
          },
        ),
      ],
    );
  }

  Future<void> _withdraw(Season s, RowData e) async {
    final cost = s.withdrawal;
    final ok = await _gameConfirm(
      context,
      accent: _danger,
      icon: Icons.logout_rounded,
      kicker: 'Withdraw from event',
      title: e.str('name'),
      subtitle: '${s.round}   ·   ${s.rival['alias']}',
      trophy: Trophy.of(e.str('id'), e.str('tier')),
      dimTrophy: true,
      figures: [
        (
          Icons.money_off_rounded,
          'Fee not refunded',
          '-${usd(cost.fee)}',
          const Color(0xffffbf68),
        ),
        (Icons.gavel_rounded, 'Withdrawal fine', '-${usd(cost.fine)}', _danger),
        (
          Icons.trending_down_rounded,
          'Ranking points',
          '-${parted(cost.points)}',
          _danger,
        ),
      ],
      warning:
          'The event stays open: you can enter again from the first round.',
      action: 'Hold to withdraw',
      hold: true,
    );
    if (ok && mounted) await change(s.withdraw, home: true);
  }

  Future<void> weeklyTraining() async {
    if (!mounted) return;
    final s = current!;
    final progress = s.training, free = s.freeCourts > 0;
    final next = _Drill.values
        .where((d) => !s.mastered.contains(d.name))
        .firstOrNull;
    final choice = await _showCase<_Drill>(
      context,
      (ctx) => _GameCase(
        tone: _Tone.go,
        width: 560,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 20, 0, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CaseHead(
                tone: _Tone.go,
                tag: 'Weekly training',
                icon: Icons.fitness_center_rounded,
                title:
                    'Stamina ${s.stamina} → ${s.staminaAfterTraining(free: free)}',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
                child: _T(
                  "Finish five feeds to spend one week${free ? ' on your free court, which doubles the gain' : ''}. Each week adds Stamina, and it never fades. Paused drills expire at the end of this week.",
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: _ice,
                  ),
                ),
              ),
              for (final drill in _Drill.values)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 7),
                  child: _drillRow(
                    drill,
                    progress[drill.name]?.length ?? 0,
                    drill == next,
                    () => Navigator.pop(ctx, drill),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => Game._practiceGame(s, choice, true)),
    );
    if (!mounted) return;
    await read(s.id);
  }

  /// A drill to pick: its name and how to play it, then how far it is.
  Widget _drillRow(_Drill drill, int count, bool on, VoidCallback tap) =>
      _CaseRow(
        tone: _Tone.go,
        on: on,
        onTap: tap,
        height: 54,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(26, 0, 24, 0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _T(drill.title, style: _sport(16)),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _T(
                        drill.tip,
                        maxLines: 1,
                        style: const TextStyle(fontSize: 11.5, color: _muted),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              _T(
                count > 0 && count < 5
                    ? 'Resume  ·  $count/5 played'
                    : 'Goal  ${drill.target} of 5',
                maxLines: 1,
                style: _sport(13, on ? lime : _ice),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: on ? lime : _muted,
              ),
            ],
          ),
        ),
      );

  /// Shown at once, and saved behind it, so quick taps are never lost.
  Future<void> _chooseDials(Season s, RowData i, bool on) async {
    try {
      final saved = s.chooseDials(i.str('id'), on);
      setState(() {
        if (i['equipped'] != null) model = _standing(s);
      });
      await saved;
    } catch (e, stack) {
      debugPrint('$e\n$stack');
      if (mounted) setState(() => error = e.toString());
    }
  }

  void _tryItem(Season s, RowData i) {
    final outfit = _outfit(s, preview: i);
    if (i['category'] == 'Racket') {
      final finish = outfit['Racket']!;
      showDialog<void>(
        context: context,
        barrierColor: const Color(0xd9020811),
        builder: (viewer) {
          final all = s.items.where((r) => r['category'] == 'Racket');
          return _RacketViewer(
            i,
            _Gear.closeUp(finish),
            finish,
            worn: all.where((r) => r['equipped'] != null).firstOrNull,
            best: all.fold(
              0,
              (m, r) => max(m, max(r.numAt('power'), r.numAt('accuracy'))),
            ),
            // Stays open behind the purchase dialog until the player buys.
            onTake: i['equipped'] != null
                ? null
                : () => _acquire(s, i, before: () => Navigator.pop(viewer)),
          );
        },
      );
      return;
    }
    if (i['category'] == 'Kit') {
      showDialog<void>(
        context: context,
        barrierColor: const Color(0xd9020811),
        builder: (viewer) {
          final all = s.items.where((r) => r['category'] == 'Kit');
          return _KitViewer(
            i,
            portrait(true, woman: s.woman, lookId: s.lookId, outfit: outfit),
            mirrored: s.leftHanded,
            worn: all.where((r) => r['equipped'] != null).firstOrNull,
            best: all.fold(1, (m, r) => max(m, r.numAt('endurance'))),
            reach: s.roadEvents
                .takeWhile((e) => (e?.numAt('kit') ?? 0) <= i.numAt('tier'))
                .length,
            road: s.roadEvents.length,
            onTake: i['equipped'] != null
                ? null
                : () => _acquire(s, i, before: () => Navigator.pop(viewer)),
          );
        },
      );
      return;
    }
    if (i['category'] == 'Shoes') {
      showDialog<void>(
        context: context,
        barrierColor: const Color(0xd9020811),
        builder: (viewer) {
          final all = s.items.where((r) => r['category'] == 'Shoes');
          return _ShoeViewer(
            i,
            outfit['Shoes']!,
            onDials: (on) => _chooseDials(s, i, on),
            worn: all.where((r) => r['equipped'] != null).firstOrNull,
            best: all.fold(1, (m, r) => max(m, r.numAt('speed'))),
            reach: s.roadEvents
                .takeWhile((e) => (e?.numAt('shoes') ?? 0) <= i.numAt('tier'))
                .length,
            road: s.roadEvents.length,
            onTake: i['equipped'] != null
                ? null
                : () => _acquire(s, i, before: () => Navigator.pop(viewer)),
          );
        },
      );
      return;
    }
    final body = pose(
      blue: true,
      time: 1,
      contact: const P(0, 0),
      shot: Shot.clear,
      detail: true,
      woman: s.woman,
      lookId: s.lookId,
      outfit: outfit,
    ).body;
    var angle = s.leftHanded ? .28 : -.28;
    final tier = i.numAt('tier').toInt(), tone = _Tone.tier(tier);
    _showCase<void>(
      context,
      (ctx) => _GameCase(
        tone: tone,
        width: 560,
        height: 336,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 290,
              child: StatefulBuilder(
                builder: (_, refresh) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (d) =>
                      refresh(() => angle += d.delta.dx * .015),
                  child: CustomPaint(
                    painter: Studio(body, angle, false, mirrored: s.leftHanded),
                  ),
                ),
              ),
            ),
            SizedBox(width: 3, child: ColoredBox(color: tone.light)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 46, 22, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _RarityBadge(i.str('rarity'), size: 11.5, inset: 20),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              i.str('name').toUpperCase(),
                              maxLines: 2,
                              style: _sport(26),
                            ),
                            const SizedBox(height: 8),
                            _T(_itemStats(i), style: _sport(14, tone.light)),
                            const Spacer(),
                            Row(
                              spacing: 7,
                              children: [
                                const Icon(
                                  Icons.threesixty,
                                  size: 17,
                                  color: _muted,
                                ),
                                _T('Drag to rotate', style: _sport(12, _muted)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A bevelled input plate used by the player creator.
class _Field extends StatelessWidget {
  const _Field({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      shape: _cut.copyWith(side: const BorderSide(color: Color(0x554ea8df))),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xf0163453), Color(0xf00b1c31)],
      ),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Center(child: child),
    ),
  );
}

/// Small caption above a creator control.
class _Labeled extends StatelessWidget {
  const _Labeled(this.label, this.child, {this.hide = false});
  final String label;
  final Widget child;
  final bool hide;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (!hide)
        Expanded(
          flex: 3,
          child: Align(
            alignment: Alignment.bottomLeft,
            child: _fit(
              Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 3),
                child: _caption(label.toUpperCase(), _muted),
              ),
            ),
          ),
        ),
      Expanded(flex: 7, child: child),
    ],
  );
}

/// Two-option segmented control with a sliding highlight.
class _Segments extends StatelessWidget {
  const _Segments(this.options, this.selected, this.onSelect);
  final List<(String, IconData?)> options;
  final int selected;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => _Field(
    child: Padding(
      padding: const EdgeInsets.all(3),
      child: LayoutBuilder(
        builder: (context, c) {
          final width = c.maxWidth / options.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                left: width * selected,
                top: 0,
                bottom: 0,
                width: width,
                child: const DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: _cut,
                    gradient: LinearGradient(
                      colors: [Color(0xff7af2ff), _aqua],
                    ),
                    shadows: [
                      BoxShadow(color: Color(0x6658ebff), blurRadius: 12),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (i, (label, icon)) in options.indexed)
                    Expanded(
                      child: InkWell(
                        customBorder: _cut,
                        onTap: () => onSelect(i),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (icon != null) ...[
                                    Icon(
                                      icon,
                                      size: 17,
                                      color: i == selected ? navy : _muted,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  _T(
                                    label,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      color: i == selected ? navy : _ice,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// Starting numbers shown as broadcast-style tiles.
class _StatTile extends StatelessWidget {
  const _StatTile(this.icon, this.label, this.value);
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Expanded(
    child: DecoratedBox(
      decoration: const ShapeDecoration(
        shape: _cut,
        gradient: LinearGradient(
          colors: [Color(0xaa16314f), Color(0x660b1c31)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: _fit(
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: lime),
              const SizedBox(width: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(width: 7),
              _T(
                label.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: _muted,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The creator's call to action. Without a name it says what is missing.
class _BeginButton extends StatelessWidget {
  const _BeginButton(this.ready, this.onPressed);
  final bool ready;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Container(
    decoration: ShapeDecoration(
      shape: _cut.copyWith(
        side: ready
            ? BorderSide.none
            : const BorderSide(color: Color(0x55d8ff3e)),
      ),
      gradient: ready
          ? const LinearGradient(colors: [Color(0xffe4ff5c), lime])
          : const LinearGradient(
              colors: [Color(0xff142c44), Color(0xff0e2137)],
            ),
      shadows: ready
          ? const [BoxShadow(color: Color(0x66d8ff3e), blurRadius: 22)]
          : const [],
    ),
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        customBorder: _cut,
        onTap: ready ? onPressed : null,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!ready) ...[
                    const Icon(Icons.edit_outlined, size: 18, color: _muted),
                    const SizedBox(width: 10),
                  ],
                  _T(
                    ready ? 'Begin career' : 'Enter a name to begin',
                    style: TextStyle(
                      fontSize: ready ? 22 : 15,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      color: ready ? navy : _muted,
                    ),
                  ),
                  if (ready) ...[
                    const SizedBox(width: 14),
                    const Icon(
                      Icons.double_arrow_rounded,
                      size: 24,
                      color: navy,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The career player as the Quick Match setup shows them.
QuickProfile _quickProfile(Season s) {
  final row = s.table.where((r) => r['athlete'] == 'SELF').firstOrNull;
  return (
    name: s.p.str('display_name'),
    nation: s.p.str('nation'),
    rank: s.p.numAt('world_rank'),
    best: s.p.numAt('best_rank'),
    points: row?.numAt('points') ?? 0,
    left: s.leftHanded,
  );
}
