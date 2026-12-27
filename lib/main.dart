import 'dart:math';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'dart:convert';
import 'career_store.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'model.dart';
import 'motion.dart';
import 'camera.dart';
import 'flight.dart';
import 'equipment.dart';
part 'mesh_view.dart';
part 'broadcast.dart';
part 'stadium.dart';
part 'strings.dart';
part 'story_vi.dart';
part 'match.dart';
part 'quick_match.dart';
part 'settings.dart';
part 'ceremony.dart';
part 'career_ui.dart';
part 'countries.dart';
part 'career_hub.dart';
part 'pro_shop.dart';
part 'career_calendar.dart';
part 'career_road.dart';
part 'trophy.dart';
part 'game_dialog.dart';
part 'career_match.dart';
part 'first_night.dart';
part 'doubles.dart';
part 'court_audio.dart';
part 'arena.dart';
part 'crowd.dart';
part 'venue_art.dart';
part 'officials.dart';
part 'match_controls.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Body.loadAthletes(await rootBundle.load('assets/athletes.bin'));
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  _language.value =
      await SharedPreferencesAsync().getString('language') ?? 'auto';
  await _Prefs.load();
  runApp(
    ValueListenableBuilder<String>(
      valueListenable: _language,
      builder: (_, choice, child) => MaterialApp(
        title: 'Rally Court',
        locale: choice == 'auto' ? null : Locale(choice),
        localeListResolutionCallback: (languages, supported) =>
            Locale(languages?.firstOrNull?.languageCode == 'vi' ? 'vi' : 'en'),
        supportedLocales: const [Locale('en'), Locale('vi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: lime,
            secondary: _aqua,
            surface: _panel,
          ),
          dialogTheme: const DialogThemeData(
            shape: _cut,
            backgroundColor: navy,
          ),
          chipTheme: const ChipThemeData(
            shape: _cut,
            selectedColor: Color(0xff196384),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(shape: _cut, foregroundColor: _aqua),
          ),
        ),
        home: kIsWeb ? const Game() : const CareerMenu(),
      ),
    ),
  );
}

class Game extends StatefulWidget {
  final Season? season;
  final RowData? saved;
  final _Drill? _practice;
  final bool _weekly;
  // The career player shown on the Quick Match setup, when there is one.
  final QuickProfile? me;
  const Game({super.key, this.season, this.saved, this.me})
    : _practice = null,
      _weekly = false;
  const Game._practiceGame(Season owner, _Drill drill, this._weekly)
    : season = owner,
      _practice = drill,
      saved = null,
      me = null;
  @override
  State<Game> createState() => _GameState();
}

class _GameState extends State<Game>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker ticker;
  late final Match g;
  final sounds = CourtAudio();
  final frames = ValueNotifier<int>(0);
  Object? hud;
  int last = 0;
  static const bottleKey = 'energyBottles';
  final inventory = SharedPreferencesAsync();
  bool inventoryReady = false;
  double debt = 0, countdown = 0;
  void freeze() {
    countdown = 0;
    final match = g;
    if (match is _CareerMatch) match.lockInputs();
    if (match is _Practice) {
      for (final key in [
        match._holding,
        match._aimPointer,
      ].whereType<Object>()) {
        match.release(key);
      }
    }
    g.paused = true;
  }

  Future<void> writes = Future.value();
  bool leaving = false;
  String? saveError;
  void save() {
    final match = g;
    if (match is! _CareerMatch || leaving) return;
    final data = match.snapshot();
    writes = writes.then((_) async {
      try {
        await match.season.save(data);
        saveError = null;
      } catch (e) {
        saveError = e.toString();
        if (mounted) setState(freeze);
      }
    });
  }

  Future<void> exitGame() async {
    if (leaving) return;
    final match = g;
    if (match is _CareerMatch) {
      save();
      leaving = true;
      try {
        await writes;
        if (saveError != null) throw StateError(saveError!);
        if (match.phase == Phase.over) {
          await match.season.finish(
            match.setScores,
            match.longRally,
            match.lostPoints,
            memory: match.memory,
          );
        }
      } catch (e) {
        leaving = false;
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Unable to save: $e')));
        }
        return;
      }
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> loadBottles() async {
    try {
      final count = await inventory.getInt(bottleKey);
      if (mounted) {
        setState(() {
          g.bottles = max(0, count ?? Match.initialBottles);
          inventoryReady = true;
        });
      }
    } catch (error) {
      debugPrint('Unable to load energy bottles: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Cannot load energy bottles.'),
            action: SnackBarAction(label: 'Retry', onPressed: loadBottles),
          ),
        );
      }
    }
  }

  Future<void> drink() async {
    // Career drinks come from the career inventory and save themselves.
    if (widget.season != null) {
      if (g.drink()) setState(() {});
      return;
    }
    if (!inventoryReady || !g.drink()) return;
    setState(() => inventoryReady = false);
    try {
      await inventory.setInt(bottleKey, g.bottles);
    } catch (error) {
      debugPrint('Unable to save energy bottles: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bottle count could not be saved.')),
        );
      }
    } finally {
      if (mounted) setState(() => inventoryReady = true);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(key);
    bool ready = false;
    g = widget._practice != null
        ? _Practice(
            widget.season!,
            widget._practice!,
            sounds.play,
            widget._weekly,
            () {
              if (mounted && g.paused) setState(() {});
            },
          )
        : widget.season == null
        ? _QuickMatch(sounds.play)
        : _CareerMatch(widget.season!, widget.saved, (cue) {
            if (ready) sounds.play(cue);
          });
    _choosing = g is _QuickMatch;
    if (_choosing) g.paused = true;
    ready = true;
    sounds.enabled = _Prefs.sound;
    sounds.warmUp();
    if (widget.season == null) loadBottles();
    ticker = createTicker((t) {
      final now = t.inMicroseconds;
      final frameSeconds = min(.055, (now - last) / 1e6);
      var dt = frameSeconds;
      last = now;
      if (countdown > 0) {
        final old = countdown.ceil();
        countdown = max(0.0, countdown - dt);
        if (countdown == 0) g.paused = false;
        if (old != countdown.ceil()) setState(() {});
        return;
      }
      if (g.paused) return;
      final practice = g;
      if (practice is _Practice &&
          !practice.saving &&
          (practice.failure != null ||
              practice.done && practice.elapsed >= 1.1)) {
        setState(freeze);
        return;
      }
      final match = g;
      if (g.phase == Phase.over) {
        // Presentation only. Keep the final replay frame and result immutable.
        if (g.elapsed > _Farewell.victoryAt(g.doubles) + 2.6) return;
        if (dt > 0) g.tick(dt);
        frames.value++;
        return;
      }
      if (match is _CareerMatch) {
        debt += dt;
        final before = (g.phase, g.hits, g.pendingServe, match.frame ~/ 125);
        while (debt >= .008 && g.phase != Phase.over) {
          match.step();
          debt -= .008;
        }
        match.frameRemainder = debt;
        if (before != (g.phase, g.hits, g.pendingServe, match.frame ~/ 125)) {
          save();
        }
      } else {
        while (dt > 0) {
          final step = min(.008, dt);
          g.tick(step);
          dt -= step;
        }
      }
      if (g.takeAimWarning(frameSeconds) &&
          _Prefs.haptics &&
          !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        HapticFeedback.lightImpact();
      }
      frames.value++;
      final state = (
        g.phase,
        g.setScores.length,
        g.hits,
        g.info,
        g.a,
        g.b,
        g.aim,
        g.aimCharge,
        g.aimLimit,
        g.canReturn,
        g.smashReady,
        g.netKillButton,
        g.driveQueued,
        g.trickReady,
        g.trickQueued,
        g.twoBeatQueued,
        g.queued,
        g.charge,
        g.serving,
        g.canDrink,
      );
      if (hud != state) {
        hud = state;
        setState(() {});
      }
    })..start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((widget.season != null && state == AppLifecycleState.inactive) ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      setState(freeze);
      save();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(key);
    ticker.dispose();
    frames.dispose();
    g.crowd.dispose();
    g._officialPictures.dispose();
    sounds.dispose();
    super.dispose();
  }

  bool _choosing = false;

  void _startQuickMatch() {
    setState(() {
      g.startMode(_selectedMode ?? g.mode, asWoman: _asWoman);
      _selectedMode = null;
      _choosing = false;
      countdown = debt = 0;
      g.paused = false;
    });
  }

  MatchMode? _selectedMode;
  bool _asWoman = false;
  Body? preview;
  double rotation = .32;
  bool closeUp = false;
  void pause() => setState(() {
    if (_choosing) return;
    if (g case final _Practice m) {
      if (m.paused && (m.done || m.failure != null)) return;
    }
    if (preview != null) {
      preview = null;
    } else {
      _selectedMode = null;
      _asWoman = g.mixedWoman;
      if (leaving) return;
      if (!g.paused || countdown > 0) {
        freeze();
        save();
      } else if (widget.season != null && g.phase != Phase.over) {
        countdown = 3;
      } else {
        g.paused = false;
      }
    }
  });
  bool key(KeyEvent event) {
    final k = event.logicalKey;
    if (event is KeyUpEvent) g.release(k);
    if (event is! KeyDownEvent) return false;
    if (_choosing) {
      if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.space) {
        _startQuickMatch();
        return true;
      }
      if (k == LogicalKeyboardKey.escape && !kIsWeb) {
        exitGame();
        return true;
      }
      return false;
    }
    if (k == LogicalKeyboardKey.escape) {
      pause();
      return true;
    }
    if (g.paused || g.phase == Phase.over) return false;
    if (k == LogicalKeyboardKey.keyE) {
      drink();
      return true;
    }
    final n = [
      LogicalKeyboardKey.keyA,
      LogicalKeyboardKey.keyS,
      LogicalKeyboardKey.keyD,
      LogicalKeyboardKey.keyF,
    ].indexOf(k);
    if (n >= 0) {
      g.press(Shot.values[n], k);
      return true;
    }
    if (k == LogicalKeyboardKey.keyT) {
      g.playTrick();
      return true;
    }
    if (k == LogicalKeyboardKey.space) {
      g.press(Shot.clear, k);
      return true;
    }
    if (k == LogicalKeyboardKey.arrowLeft) {
      g.pressAim(-1, k);
      return true;
    }
    if (k == LogicalKeyboardKey.arrowRight) {
      g.pressAim(1, k);
      return true;
    }
    if (k == LogicalKeyboardKey.arrowUp) {
      g.selectAim(0);
      return true;
    }
    return false;
  }

  Widget label(String s, double size, [Color color = white]) => _T(
    s,
    style: TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: size,
      color: color,
      letterSpacing: .4,
    ),
  );
  Widget button(
    Widget child,
    VoidCallback action, {
    bool active = false,
    double width = 52,
    double height = 48,
  }) => Semantics(
    button: true,
    child: GestureDetector(
      onTapDown: (_) => action(),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? lime : const Color(0xe6112239),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: active ? lime : Colors.white24),
        ),
        child: child,
      ),
    ),
  );
  // The match screen is English only, whatever the menus use.
  @override
  Widget build(BuildContext context) =>
      _English(child: Builder(builder: _buildMatch));

  Widget _buildMatch(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final mobile = switch (Theme.of(context).platform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };
    final scale =
        min(1.3, min(size.height / 520, size.width / 960)).clamp(.6, 1.3) *
        _Prefs.hud;
    final over = g.phase == Phase.over;
    final practice = g is _Practice ? g as _Practice : null;
    final selected = _selectedMode ?? g.mode;
    final changing =
        selected != g.mode ||
        (selected == MatchMode.mixed && _asWoman != g.mixedWoman);
    Widget scaled(Widget child, Alignment a) => Align(
      alignment: a,
      child: Transform.scale(scale: scale, alignment: a, child: child),
    );
    return PopScope(
      canPop: _choosing && !kIsWeb,
      onPopInvokedWithResult: (pop, _) {
        if (!pop && (!g.paused || countdown > 0)) pause();
      },
      child: Scaffold(
        backgroundColor: navy,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (over)
              AnimatedBuilder(
                animation: frames,
                builder: (_, child) =>
                    Transform(transform: closingCamera(g, size), child: child),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(painter: Arena(g), isComplex: true),
                    ),
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: Arena(g, frames),
                        willChange: true,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              RepaintBoundary(
                child: CustomPaint(painter: Arena(g), isComplex: true),
              ),
              // Draw the shuttle over the set indicator during deep clears.
              if (practice == null && !_choosing)
                SetIndicator(game: g, scale: scale),
              RepaintBoundary(
                child: CustomPaint(painter: Arena(g, frames), willChange: true),
              ),
              if (practice == null && _Prefs.pointBanner)
                Transform.scale(
                  scale: scale,
                  child: PointBanner(game: g, frames: frames),
                ),
            ],
            SafeArea(
              child: Padding(
                padding: EdgeInsets.all(16 * scale),
                child: Stack(
                  children: [
                    if (!over && !_choosing)
                      MatchControls(
                        hudScale: scale,
                        game: g,
                        onDrink: inventoryReady || widget.season != null
                            ? drink
                            : null,
                        audio: sounds.enabled,
                        toggleAudio: () => setState(
                          () =>
                              _Prefs.soundOn = sounds.enabled = !sounds.enabled,
                        ),
                        pause: pause,
                      ),
                    if (over)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Material(
                            clipBehavior: Clip.antiAlias,
                            shape: _cut,
                            color: const Color(0xf2091827),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(18, 7, 8, 7),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _heading(
                                        g.setsWon == 2 ? 'You win' : 'You lose',
                                        18,
                                      ),
                                      _caption(
                                        g.setScores
                                            .map((s) => "${s.$1}–${s.$2}")
                                            .join('   '),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 18),
                                  if (widget.season == null && !kIsWeb) ...[
                                    _cta('Main menu', exitGame, primary: false),
                                    const SizedBox(width: 8),
                                  ],
                                  _cta(
                                    widget.season == null
                                        ? 'Play again'
                                        : 'Back to competition',
                                    widget.season == null
                                        ? () => setState(() {
                                            debt = 0;
                                            g.reset();
                                          })
                                        : exitGame,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    else if (g.setFinished)
                      scaled(
                        button(
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              label(
                                g.a > g.b
                                    ? 'You win the set'
                                    : 'Opponent wins set',
                                21,
                                lime,
                              ),
                              label(
                                g.setNumber == 1
                                    ? 'Up next • SET 2'
                                    : 'Up next • FINAL',
                                15,
                              ),
                            ],
                          ),
                          () => g.play(Shot.clear),
                          width: 228,
                          height: 72,
                        ),
                        Alignment.center,
                      ),
                  ],
                ),
              ),
            ),
            if (_choosing)
              // A menu, not the match: it follows the menu language.
              _English(
                on: false,
                child: _QuickSetup(
                  level: g.level,
                  mode: selected,
                  woman: _asWoman,
                  onLevel: (i) => setState(() => g.level = i),
                  onMode: (mode) => setState(() => _selectedMode = mode),
                  onWoman: (value) => setState(() => _asWoman = value),
                  start: _startQuickMatch,
                  exit: exitGame,
                  me: widget.me,
                ),
              )
            else if (countdown > 0)
              GestureDetector(
                onTap: pause,
                child: ColoredBox(
                  color: Colors.black38,
                  child: Center(
                    child: _heading(countdown.ceil().toString(), 84),
                  ),
                ),
              )
            else if (g.paused && practice != null)
              ColoredBox(
                color: Colors.black54,
                child: Center(
                  child: SingleChildScrollView(
                    child: SizedBox(
                      width: 340,
                      child: _box([
                        _caption(
                          '${practice.weekly ? 'TRAINING' : 'FIRST NIGHT'}   /   ${practice.drill.title.toUpperCase()}',
                        ),
                        _heading(
                          practice.failure != null
                              ? 'Save failed'
                              : practice.done
                              ? (practice.weekly
                                    ? 'Week complete'
                                    : practice.passed
                                    ? 'Drill complete'
                                    : 'Keep practicing')
                              : 'Paused',
                        ),
                        _T(
                          '${practice.correct} on target  ·  ${practice.marks.length} of 5 played',
                        ),
                        _T(
                          practice.weekly &&
                                  practice.done &&
                                  !practice.saving &&
                                  practice.failure == null
                              ? 'Stamina +${Season.trainingGain(practice.owner.resilience)}'
                              : practice.drill.tip,
                        ),
                        if (practice.saving)
                          const LinearProgressIndicator()
                        else if (practice.failure != null)
                          _cta('Retry save', () async {
                            await practice.persist();
                            if (mounted) setState(() {});
                          })
                        else if (!practice.done)
                          _cta('Resume', pause)
                        else if (!practice.weekly)
                          _cta('Try again', () {
                            setState(() {
                              practice.marks = '';
                              practice.feed();
                              practice.paused = false;
                            });
                          }, primary: !practice.passed),
                        _cta(
                          practice.weekly ? 'Back to career' : 'Back to drills',
                          practice.saving ? null : exitGame,
                          primary: practice.done && practice.passed,
                        ),
                      ]),
                    ),
                  ),
                ),
              )
            else if (g.paused && widget.season != null)
              ColoredBox(
                color: Colors.black54,
                child: Center(
                  child: SingleChildScrollView(
                    child: SizedBox(
                      width: 320,
                      child: _box([
                        _caption(
                          widget.season!.event!.str('name').toUpperCase(),
                        ),
                        _heading(over ? 'Match finished' : 'Paused'),
                        TextButton(
                          onPressed: () => _profile(
                            context,
                            widget.season!,
                            widget.season!.rival,
                            live: g,
                          ),
                          child: _T("vs ${widget.season!.rival['alias']}"),
                        ),
                        if (saveError != null)
                          const _T('Save failed. Retry before closing.'),
                        if (!over) _cta('Resume', pause),
                        _cta(
                          over ? 'Continue career' : 'Save & exit',
                          exitGame,
                          primary: over,
                        ),
                      ]),
                    ),
                  ),
                ),
              )
            else if (g.paused)
              ColoredBox(
                color: Colors.black54,
                child: Center(
                  child: FittedBox(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: navy,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          label('Paused', 24),
                          if (!kIsWeb)
                            _cta('Main menu', exitGame, primary: false),
                          const SizedBox(height: 12),
                          button(
                            label('View players in 3D', 15),
                            () => setState(
                              () => preview = portrait(
                                true,
                                woman: g.isWoman(g.me),
                                outfit: _QuickMatch.outfit,
                              ),
                            ),
                            width: 300,
                          ),
                          const SizedBox(height: 12),
                          label('Hold to power up • Release to lock power', 14),
                          label(
                            mobile
                                ? 'Tap the bottle to restore ${g.bottleRecovery} rally energy'
                                : 'E   Drink • Restore ${g.bottleRecovery} rally energy',
                            13,
                          ),
                          label(
                            mobile
                                ? 'Hold left or right to aim wider • Red means out'
                                : '← →   Aim     A   Clear     S   Drop / Drive     D   Smash / Net Kill     F   Drive     T   Trickshot',
                            13,
                            lime,
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (int i = 0; i < difficulties.length; i++)
                                Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: button(
                                    label(
                                      difficulties[i].name,
                                      15,
                                      g.level == i ? navy : white,
                                    ),
                                    () => setState(() => g.level = i),
                                    active: g.level == i,
                                    width: 78,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          label(
                            'Offline • Singles or doubles',
                            14,
                            Colors.white70,
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final mode in MatchMode.values)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  child: button(
                                    label(
                                      mode.title,
                                      14,
                                      selected == mode ? navy : white,
                                    ),
                                    () => setState(() => _selectedMode = mode),
                                    active: selected == mode,
                                    width: 99,
                                    height: 40,
                                  ),
                                ),
                            ],
                          ),
                          if (selected == MatchMode.mixed)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                label('Play as', 14),
                                for (final woman in [false, true])
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 8,
                                      top: 6,
                                    ),
                                    child: button(
                                      label(
                                        woman ? 'Woman' : 'Man',
                                        14,
                                        _asWoman == woman ? navy : white,
                                      ),
                                      () => setState(() => _asWoman = woman),
                                      active: _asWoman == woman,
                                      width: 100,
                                      height: 36,
                                    ),
                                  ),
                              ],
                            ),
                          const SizedBox(height: 14),
                          button(
                            label(
                              'Resume current match',
                              16,
                              changing ? white : navy,
                            ),
                            pause,
                            active: !changing,
                            width: 300,
                          ),
                          const SizedBox(height: 8),
                          button(
                            label(
                              'Start new match',
                              15,
                              changing ? navy : white,
                            ),
                            _startQuickMatch,
                            active: changing,
                            width: 300,
                          ),
                          const SizedBox(height: 10),
                          label(
                            'Sound effects • http://www.freesfx.co.uk',
                            11,
                            Colors.white70,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (preview != null)
              Stack(
                fit: StackFit.expand,
                children: [
                  GestureDetector(
                    onHorizontalDragUpdate: (event) =>
                        setState(() => rotation += event.delta.dx * .012),
                    child: CustomPaint(
                      painter: Studio(preview!, rotation, closeUp),
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Stack(
                        children: [
                          Align(
                            alignment: Alignment.topLeft,
                            child: button(const Icon(Icons.arrow_back), pause),
                          ),
                          Align(
                            alignment: Alignment.topRight,
                            child: button(
                              Icon(closeUp ? Icons.zoom_out : Icons.zoom_in),
                              () => setState(() => closeUp = !closeUp),
                            ),
                          ),
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                label('Drag to rotate', 13),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (final blue in [true, false])
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        child: button(
                                          label(
                                            g.isWoman(blue ? g.me : g.cpu)
                                                ? (blue ? 'Mai' : 'An')
                                                : (blue ? 'Minh' : 'Khoa'),
                                            15,
                                            preview!.blue == blue
                                                ? navy
                                                : white,
                                          ),
                                          () => setState(
                                            () => preview = portrait(
                                              blue,
                                              outfit: blue
                                                  ? _QuickMatch.outfit
                                                  : null,
                                              woman: g.isWoman(
                                                blue ? g.me : g.cpu,
                                              ),
                                            ),
                                          ),
                                          active: preview!.blue == blue,
                                          width: 112,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
