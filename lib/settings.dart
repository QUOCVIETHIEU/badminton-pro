part of 'main.dart';

/// Device-wide preferences, loaded once at start-up and saved on change.
abstract final class _Prefs {
  static bool sound = true, haptics = true, pointBanner = true;
  static double hud = 1;
  static const hudSizes = [.88, 1.0, 1.12];

  static Future<void> load() async {
    try {
      final p = SharedPreferencesAsync();
      sound = await p.getBool('sound_enabled') ?? true;
      haptics = await p.getBool('haptics') ?? true;
      pointBanner = await p.getBool('point_banner') ?? true;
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
  const _SettingsPage();
  @override
  State<_SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<_SettingsPage> {
  void change(VoidCallback edit) => setState(edit);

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
      const SizedBox(height: 2),
      _T(
        detail,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: _muted, fontSize: 11.5, height: 1.25),
      ),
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

  Widget _section(String title, List<Widget> children) => Container(
    padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
    decoration: ShapeDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_panel.withAlpha(247), const Color(0xf209172b)],
      ),
      shape: _cut.copyWith(side: const BorderSide(color: Color(0x554ea8df))),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 7,
      children: [_caption(title.toUpperCase(), _aqua), ...children],
    ),
  );

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final languages = ['auto', 'vi', 'en'];
    final insets = MediaQuery.paddingOf(context);
    final side = insets.left > 0 || insets.right > 0 ? 0.0 : 12.0;
    final hud = _Prefs.hudSizes.indexWhere((v) => (v - _Prefs.hud).abs() < .01);
    final left = [
      _section('Language', [
        _picker(
          Icons.translate_rounded,
          'Menu language',
          'Matches always stay in English',
          [_tr('Auto'), 'Tiếng Việt', 'English'],
          max(0, languages.indexOf(_language.value)),
          (i) => _Prefs.language = languages[i],
        ),
      ]),
      _section('Display', [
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
      ]),
    ];
    final right = [
      _section('Sound', [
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
      ]),
      _section('Controls', [
        _toggle(
          Icons.vibration_rounded,
          'Vibration',
          'Light buzz when your aim goes out',
          _Prefs.haptics,
          (v) => _Prefs.hapticsOn = v,
        ),
      ]),
    ];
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
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(side, 2, side, 4),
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
                      const SizedBox(height: 4),
                      // One screen, never scrolled: shrink to fit short
                      // phones instead (see DESIGN.md).
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, box) => FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                              width: box.maxWidth,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 10,
                                children: [
                                  Expanded(
                                    child: Column(spacing: 10, children: left),
                                  ),
                                  Expanded(
                                    child: Column(spacing: 10, children: right),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Center(
                        child: _T(
                          'Rally Court   ·   Sound effects by freesfx.co.uk',
                          style: const TextStyle(
                            color: Color(0x99acbfd4),
                            fontSize: 11,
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
