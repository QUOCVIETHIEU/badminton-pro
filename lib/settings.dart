part of 'main.dart';

/// Device-wide preferences, loaded once at start-up and saved on change.
abstract final class _Prefs {
  static bool sound = true, haptics = true, pointBanner = true;

  /// Keep a released shot and direction until contact. Off by default:
  /// releasing a button then forgets it.
  static bool rememberInputs = false;
  static double hud = 1;
  static const hudSizes = [.88, 1.0, 1.12];

  static Future<void> load() async {
    try {
      final p = SharedPreferencesAsync();
      sound = await p.getBool('sound_enabled') ?? true;
      haptics = await p.getBool('haptics') ?? true;
      pointBanner = await p.getBool('point_banner') ?? true;
      rememberInputs = await p.getBool('remember_inputs') ?? false;
      hud = await p.getDouble('hud_size') ?? 1;
      _CareerMatch.crowdMuted = await p.getBool('crowd_muted') ?? false;
    } catch (error) {
      debugPrint('Unable to load settings: $error');
    }
  }

  static void _save(Future<void> Function(SharedPreferencesAsync) write) =>
      write(SharedPreferencesAsync()).catchError(
        (Object error) => debugPrint('Unable to save settings: $error'),
      );

  static set soundOn(bool v) {
    sound = v;
    _save((p) => p.setBool('sound_enabled', v));
  }

  static set hapticsOn(bool v) {
    haptics = v;
    _save((p) => p.setBool('haptics', v));
  }

  static set rememberOn(bool v) {
    rememberInputs = v;
    _save((p) => p.setBool('remember_inputs', v));
  }

  static set bannerOn(bool v) {
    pointBanner = v;
    _save((p) => p.setBool('point_banner', v));
  }

  static set crowdOn(bool v) {
    _CareerMatch.crowdMuted = !v;
    _save((p) => p.setBool('crowd_muted', !v));
  }

  static set hudSize(double v) {
    hud = v;
    _save((p) => p.setDouble('hud_size', v));
  }

  static set language(String v) {
    _language.value = v;
    _save((p) => p.setString('language', v));
  }
}

class _SettingsPage extends StatefulWidget {
  const _SettingsPage({this.menu});

  /// The career menu, for the save data actions.
  final _CareerMenuState? menu;
  @override
  State<_SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<_SettingsPage> {
  void change(VoidCallback edit) => setState(edit);

  /// The open tab.
  int page = 0;

  Widget _choices(List<String> labels, int selected, ValueChanged<int> pick) =>
      Row(
        spacing: 6,
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                child: Material(
                  color: i == selected ? lime : const Color(0xff1b3550),
                  shape: _cut.copyWith(
                    side: BorderSide(
                      color: i == selected
                          ? const Color(0xffefffb4)
                          : const Color(0x664ea8df),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  elevation: i == selected ? 4 : 0,
                  shadowColor: lime.withAlpha(90),
                  child: InkWell(
                    onTap: () => pick(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        labels[i],
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: i == selected ? navy : white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );

  Widget _icon(IconData icon, Color color) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color.withAlpha(30),
      border: Border.all(color: color.withAlpha(110)),
    ),
    child: Icon(icon, size: 18, color: color),
  );

  Widget _label(String title, String detail) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      _T(
        title,
        maxLines: 1,
        style: const TextStyle(
          color: white,
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
      if (detail.isNotEmpty) ...[
        const SizedBox(height: 2),
        _T(
          detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _muted, fontSize: 11.5, height: 1.25),
        ),
      ],
    ],
  );

  Widget _toggle(
    IconData icon,
    String title,
    String detail,
    bool value,
    ValueChanged<bool> set, {
    Color color = _aqua,
  }) => MergeSemantics(
    child: InkWell(
      onTap: () => change(() => set(!value)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            _icon(icon, color),
            const SizedBox(width: 11),
            Expanded(child: _label(title, detail)),
            const SizedBox(width: 8),
            Switch(
              value: value,
              onChanged: (v) => change(() => set(v)),
              activeTrackColor: lime,
              thumbColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? navy
                    : const Color(0xffa9bccf),
              ),
              inactiveTrackColor: const Color(0xff1b3550),
              trackOutlineColor: const WidgetStatePropertyAll(
                Color(0x664ea8df),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _picker(
    IconData icon,
    String title,
    String detail,
    List<String> labels,
    int selected,
    ValueChanged<int> pick,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 7,
    children: [
      Row(
        children: [
          _icon(icon, _aqua),
          const SizedBox(width: 11),
          Expanded(child: _label(title, detail)),
        ],
      ),
      _choices(labels, selected, (i) => change(() => pick(i))),
    ],
  );

  /// A save data action: icon, label and a red button that opens the
  /// confirmation.
  Widget _erase(
    IconData icon,
    String title,
    String detail,
    String button,
    Future<bool> Function()? run, {
    String? kept,
  }) => Row(
    children: [
      _icon(icon, _danger),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label(title, detail),
            // What survives, in lime so it reads as safe.
            if (kept != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.verified_rounded, size: 14, color: lime),
                  const SizedBox(width: 5),
                  Flexible(
                    child: _T(
                      kept,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: lime,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      const SizedBox(width: 8),
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          shape: _cut,
          foregroundColor: _danger,
          side: BorderSide(color: _danger.withAlpha(run == null ? 50 : 170)),
          backgroundColor: _danger.withAlpha(18),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            fontSize: 13,
          ),
        ),
        onPressed: run == null
            ? null
            : () async {
                final done = await run();
                if (done && mounted) Navigator.pop(context);
              },
        child: _T(button),
      ),
    ],
  );

  /// One tab in the left rail: icon and title, lit when open.
  Widget _tab(int i, IconData icon, String title, {bool danger = false}) {
    final on = i == page;
    final tint = danger ? _danger : lime;
    return Semantics(
      selected: on,
      button: true,
      child: Material(
        color: on ? const Color(0xff1f5f88) : Colors.transparent,
        shape: _cut.copyWith(
          side: BorderSide(
            color: on ? const Color(0x997fd6ff) : Colors.transparent,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => change(() => page = i),
          child: SizedBox.expand(
            child: Row(
              children: [
                // A lit bar marks the open tab.
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 3,
                  height: on ? 24 : 0,
                  margin: const EdgeInsets.only(left: 6, right: 9),
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: [
                      BoxShadow(color: tint.withAlpha(160), blurRadius: 6),
                    ],
                  ),
                ),
                Icon(
                  icon,
                  size: 19,
                  color: on ? (danger ? _danger : _aqua) : _muted,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _T(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    style: TextStyle(
                      color: on ? white : _muted,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                if (on)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: tint,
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
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final languages = ['auto', 'vi', 'en'];
    final insets = MediaQuery.paddingOf(context);
    final side = insets.left > 0 || insets.right > 0 ? 0.0 : 12.0;
    final hud = _Prefs.hudSizes.indexWhere((v) => (v - _Prefs.hud).abs() < .01);
    final menu = widget.menu;
    // Tabs: icon, title, items, and whether the tab is a danger zone.
    final tabs = <(IconData, String, List<Widget>, bool)>[
      (
        Icons.translate_rounded,
        'Language',
        [
          _picker(
            Icons.translate_rounded,
            'Menu language',
            '',
            [_tr('Auto'), 'Tiếng Việt', 'English'],
            max(0, languages.indexOf(_language.value)),
            (i) => _Prefs.language = languages[i],
          ),
        ],
        false,
      ),
      (
        Icons.tune_rounded,
        'Display',
        [
          _picker(
            Icons.open_in_full_rounded,
            'Match controls size',
            'Scoreboard and buttons during matches',
            [_tr('Compact'), _tr('Standard'), _tr('Large')],
            hud < 0 ? 1 : hud,
            (i) => _Prefs.hudSize = _Prefs.hudSizes[i],
          ),
          _toggle(
            Icons.campaign_rounded,
            'Point banner',
            'Rally result over the court',
            _Prefs.pointBanner,
            (v) => _Prefs.bannerOn = v,
          ),
        ],
        false,
      ),
      (
        Icons.volume_up_rounded,
        'Sound',
        [
          _toggle(
            Icons.volume_up_rounded,
            'Sound effects',
            'Shots, footsteps and crowd',
            _Prefs.sound,
            (v) => _Prefs.soundOn = v,
            color: lime,
          ),
          _toggle(
            Icons.groups_rounded,
            'Crowd chants',
            'Chants and claps in career',
            !_CareerMatch.crowdMuted,
            (v) => _Prefs.crowdOn = v,
            color: lime,
          ),
        ],
        false,
      ),
      (
        Icons.sports_esports_rounded,
        'Controls',
        [
          _toggle(
            Icons.vibration_rounded,
            'Vibration',
            'Light buzz when your aim goes out',
            _Prefs.haptics,
            (v) => _Prefs.hapticsOn = v,
          ),
          _toggle(
            Icons.touch_app_rounded,
            'Remember controls',
            'A released shot and direction stay set until contact',
            _Prefs.rememberInputs,
            (v) => _Prefs.rememberOn = v,
          ),
        ],
        false,
      ),
      if (menu != null)
        (
          Icons.storage_rounded,
          'Save data',
          [
            _erase(
              Icons.restart_alt_rounded,
              'Reset tournament data',
              'Cups, medals, results and event rewards',
              'Reset',
              menu.current == null ? null : menu.resetTournaments,
              kept: 'Items bought in the store are never deleted',
            ),
            _erase(
              Icons.delete_forever_rounded,
              'Delete all data',
              'Everything, back to a fresh install',
              'Delete',
              menu.wipeAll,
            ),
          ],
          true,
        ),
    ];
    final open = tabs[min(page, tabs.length - 1)];
    final rail = Container(
      padding: const EdgeInsets.all(6),
      decoration: ShapeDecoration(
        color: const Color(0xb3061120),
        shape: _cut.copyWith(side: const BorderSide(color: Color(0x404ea8df))),
      ),
      // Tabs share the rail's height so it reaches the bottom.
      child: Column(
        spacing: 4,
        children: [
          for (final (i, (icon, title, _, danger)) in tabs.indexed)
            Expanded(child: _tab(i, icon, title, danger: danger)),
        ],
      ),
    );
    final panel = Container(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 10),
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_panel.withAlpha(247), const Color(0xf209172b)],
        ),
        shape: _cut.copyWith(
          side: BorderSide(
            color: open.$4 ? _danger.withAlpha(120) : const Color(0x554ea8df),
          ),
        ),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topLeft,
          children: [...previous, ?current],
        ),
        child: Column(
          key: ValueKey(open.$2),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(open.$1, size: 18, color: open.$4 ? _danger : _aqua),
                const SizedBox(width: 8),
                _caption(open.$2.toUpperCase(), open.$4 ? _danger : _aqua),
              ],
            ),
            Container(
              height: 1.5,
              margin: const EdgeInsets.only(top: 8, bottom: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    (open.$4 ? _danger : _aqua).withAlpha(160),
                    const Color(0x00000000),
                  ],
                ),
              ),
            ),
            // Shrink, never scroll, if a group outgrows a short phone.
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: box.maxWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, item) in open.$3.indexed) ...[
                          if (i > 0)
                            const Divider(
                              height: 28,
                              thickness: 1,
                              color: Color(0x1f7fd6ff),
                            ),
                          item,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: _T(
                'Rally Court   ·   Sound effects by freesfx.co.uk',
                style: const TextStyle(
                  color: Color(0x80acbfd4),
                  fontSize: 10.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Scaffold(
      backgroundColor: navy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(
            child: CustomPaint(painter: _Stadium(), isComplex: true),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1400),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(side, 2, side, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: _tr('Back'),
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.settings_rounded, color: lime),
                          const SizedBox(width: 10),
                          _heading('Settings', 24),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Rail and panel fill the rest of the screen.
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, box) => Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: (box.maxWidth * .28).clamp(200, 300),
                                child: rail,
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: panel),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
