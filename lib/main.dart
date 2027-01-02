import 'dart:async';
import 'dart:math';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'dart:convert';
import 'career_store.dart';
import 'package:flutter/foundation.dart'
    show compute, kIsWeb, defaultTargetPlatform, mapEquals;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'dye.dart';
import 'model.dart';
import 'motion.dart';
import 'motion.dart' as motions show pose;
import 'nations.dart';
import 'camera.dart';
import 'flight.dart';
import 'equipment.dart';
import 'forge.dart' show Cast;
import 'cups.dart';
part 'brand.dart';
part 'mesh_view.dart';
part 'orbit.dart';
part 'kit_print.dart';
part 'kit_view.dart';
part 'shoe_print.dart';
part 'shoe_view.dart';
part 'viewer_case.dart';
part 'broadcast.dart';
part 'profile.dart';
part 'online.dart';
part 'gift_cards.dart';
part 'gifts.dart';
part 'mini_cards.dart';
part 'mini_games.dart';
part 'wheel_hub.dart';
part 'mini_rounds.dart';
part 'court_round.dart';
part 'court_force.dart';
part 'target_game.dart';
part 'defend_game.dart';
part 'smash_game.dart';
part 'stadium.dart';
part 'strings.dart';
part 'story_vi.dart';
part 'match.dart';
part 'quick_match.dart';
part 'settings.dart';
part 'ceremony.dart';
part 'career_ui.dart';
part 'creator.dart';
part 'look_editor.dart';
part 'actor.dart';
part 'countries.dart';
part 'career_hub.dart';
part 'prime_button.dart';
part 'pro_shop.dart';
part 'shelf.dart';
part 'shop_filter.dart';
part 'reactions.dart';
part 'racket_art.dart';
part 'racket_makes.dart';
part 'racket_card.dart';
part 'dye_row.dart';
part 'rarity_badge.dart';
part 'series_name.dart';
part 'career_calendar.dart';
part 'case_frame.dart';
part 'career_road.dart';
part 'trophy.dart';
part 'cup_viewer.dart';
part 'game_dialog.dart';
part 'drink.dart';
part 'prop.dart';
part 'prop_print.dart';
part 'prop_view.dart';
part 'purchase_dialog.dart';
part 'gain_bar.dart';
part 'career_match.dart';
part 'pause_dialog.dart';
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
  await loadSkins();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  // The whole screen, without the status and navigation bars. A swipe from the
  // edge shows them for a moment.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  _language.value =
      await SharedPreferencesAsync().getString('language') ?? 'auto';
  await _Prefs.load();
  runApp(const CareerApp());
}

/// The whole game, in the language chosen in the settings.
class CareerApp extends StatelessWidget {
  const CareerApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: _language,
    builder: (_, choice, child) => MaterialApp(
      title: 'Badminton Career',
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
        dialogTheme: const DialogThemeData(shape: _cut, backgroundColor: navy),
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
  );
}

class Game extends StatefulWidget {
  final Season? season;
  final RowData? saved;
  final _Drill? _practice;
  final bool _weekly;
  // The career player shown on the Quick Match setup, when there is one.
  final QuickProfile? me;

  /// Keeps the time of a finished Quick Match, when there is a career to
  /// keep it in.
  final Future<void> Function(RowData match)? onTimed;
  const Game({super.key, this.season, this.saved, this.me, this.onTimed})
    : _practice = null,
      _weekly = false;
  const Game._practiceGame(Season owner, _Drill drill, this._weekly)
    : season = owner,
      _practice = drill,
      saved = null,
      onTimed = null,
      me = null;
  @override
  State<Game> createState() => _GameState();
}

class _GameState extends State<Game> with WidgetsBindingObserver {
  late final _Beat ticker;
  late final Match g;
  final sounds = CourtAudio();
  final frames = ValueNotifier<int>(0);
  final faces = _Faces();

  /// How long the match can do without a frame. Play, and anything held
  /// down, takes every one the screen has. Before a serve only the players
  /// breathe, so the phone rests in between instead of heating up.
  Duration _rest() {
    if (countdown > 0) return const Duration(milliseconds: 24);
    if (g.phase != Phase.ready ||
        g.pendingServe != null ||
        g._aimPointer != null ||
        g._holding != null) {
      return Duration.zero;
    }
    final idle = g.server == g.me && g.clock - g.pointAt > _PointBanner._show;
    return Duration(milliseconds: idle ? 50 : 24);
  }

  /// A touch ends the rest at once. The time rested before it must not count
  /// toward the shot it starts to charge.
  void _wake() {
    if (ticker.wake()) _woken = true;
  }

  bool _woken = false;

  // Keep the net paths and other painter caches across HUD charge updates.
  late Arena _action = Arena(g, frames);
  Widget _courtLayers({Widget? indicator}) {
    if (_action.layout != g.crowd.layout || _action._venue != g.crowd.venue) {
      _action = Arena(g, frames);
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: Arena(g), isComplex: true)),
        ?indicator,
        RepaintBoundary(child: CustomPaint(painter: _action, willChange: true)),
      ],
    );
  }

  Object? hud;
  int last = 0;
  static const bottleKey = 'energyBottles';
  final inventory = SharedPreferencesAsync();
  bool inventoryReady = false;
  double debt = 0, countdown = 0;
  void _startTicker() {
    if (!_choosing && g is! _Practice) faces.meet(g);
    if (ticker.isActive) return;
    // A restarted ticker has a fresh time origin. Exclude time spent paused.
    last = 0;
    _woken = false;
    ticker.start();
  }

  void freeze() {
    ticker.stop();
    countdown = 0;
    // Let go of held shots and aim, so nothing keeps charging after a pause.
    for (final key in [g._holding, g._aimPointer].whereType<Object>()) {
      g.release(key);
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
            times: match.timed ? match.setTimes : null,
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

  /// The last frame of a Quick Match: later ones never get here.
  void _keepTime() {
    final keep = widget.onTimed;
    if (keep == null || g is! _QuickMatch) return;
    keep({
      'title': 'Quick Match',
      'rival': g.doubles
          ? ''
          : _QuickSetup._rivals[g.mode == MatchMode.women]![g.level].name,
      'won': g.setsWon == 2,
      'sets': List<int>.of(g.setTimes),
      'scores': [
        for (final s in g.setScores) [s.$1, s.$2],
      ],
    }).catchError((Object e) => debugPrint('Unable to keep the time: $e'));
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
        ? (_QuickMatch(sounds.play)
            ..nation = widget.me?.nation ?? _homeNation()
            ..look = widget.me?.look
            ..name = widget.me?.name ?? '')
        : _CareerMatch(widget.season!, widget.saved, (cue) {
            if (ready) sounds.play(cue);
          });
    _choosing = g is _QuickMatch;
    if (_choosing) g.paused = true;
    ready = true;
    sounds.enabled = _Prefs.sound;
    sounds.warmUp();
    if (widget.season == null) loadBottles();
    ticker = _Beat(_rest, (t) {
      final now = t.inMicroseconds;
      if (_woken) last = now;
      _woken = false;
      // Longer gaps are hiccups, not play. A rest may last a little longer.
      final longest = g.phase == Phase.ready ? .08 : .055;
      final frameSeconds = min(longest, (now - last) / 1e6);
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
        if (g.elapsed > _Farewell.victoryAt(g.doubles) + 2.6) {
          ticker.stop();
          return;
        }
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
        if (g.phase == Phase.over) _keepTime();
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
        g.matchSeconds,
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
    });
    if (!g.paused) _startTicker();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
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
    faces.dispose();
    g.crowd.dispose();
    g._officialPictures.dispose();
    g._setting.dispose();
    g._netting.dispose();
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
      _startTicker();
    });
  }

  MatchMode? _selectedMode;
  bool _asWoman = false;
  void pause() => setState(() {
    if (_choosing) return;
    if (g case final _Practice m) {
      if (m.paused && (m.done || m.failure != null)) return;
    }
    _selectedMode = null;
    _asWoman = g.mixedWoman;
    if (leaving) return;
    if (!g.paused || countdown > 0) {
      freeze();
      save();
    } else if (g.phase != Phase.over) {
      countdown = 3;
      _startTicker();
    } else {
      g.paused = false;
      _startTicker();
    }
  });

  /// Leaves a paused Quick Match. Web has no menu behind the match, so it
  /// goes back to the setup instead.
  void _leaveQuickMatch() {
    if (!kIsWeb) {
      exitGame();
      return;
    }
    setState(() {
      g.reset();
      g.paused = _choosing = true;
    });
  }

  bool key(KeyEvent event) {
    final k = event.logicalKey;
    if (event is KeyUpEvent) g.release(k);
    if (event is! KeyDownEvent) return false;
    _wake();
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
          color: const Color(0xe6112239),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white24),
        ),
        child: child,
      ),
    ),
  );
  Widget _pauseDialog(bool over) {
    final season = widget.season;
    if (season != null) {
      return _PauseDialog(
        game: g,
        season: season,
        kicker: '${season.event!.str('name')}   /   ${season.round}',
        next: over ? null : 'Resume',
        onNext: pause,
        leave: over ? 'Continue career' : 'Save & exit',
        onLeave: exitGame,
        error: saveError == null ? null : 'Save failed. Retry before closing.',
      );
    }
    return _PauseDialog(
      game: g,
      me: widget.me,
      kicker: 'Quick match   /   ${difficulties[g.level].name}',
      next: over ? 'Play again' : 'Resume',
      onNext: over ? _startQuickMatch : pause,
      leave: kIsWeb ? 'Match setup' : 'Main menu',
      onLeave: _leaveQuickMatch,
      // Web never opens Settings, where the other builds carry this credit.
      credit: kIsWeb ? 'Sound effects by http://www.freesfx.co.uk' : null,
    );
  }

  /// The pause of a drill, and its result once it is done.
  Widget _practiceDialog(_Practice practice) {
    final done = practice.done, failed = practice.failure != null;
    final tone = failed
        ? _Tone.of(_danger)
        : done && practice.passed
        ? _Tone.go
        : _Tone.info;
    final (label, next) = practice.saving
        ? (null, null)
        : failed
        ? (
            'Retry save',
            () async {
              await practice.persist();
              if (mounted) setState(() {});
            },
          )
        : !done
        ? ('Resume', pause)
        : practice.weekly
        ? (null, null)
        : (
            'Try again',
            () => setState(() {
              practice.marks = '';
              practice.feed();
              practice.paused = false;
              _startTicker();
            }),
          );
    final leave = practice.weekly ? 'Back to career' : 'Back to drills';
    // Leaving leads once the drill is passed, or when nothing else is left.
    final leads =
        !practice.saving && (label == null || done && practice.passed);
    IconData icon(String text) => switch (text) {
      'Resume' => Icons.play_arrow_rounded,
      'Try again' || 'Retry save' => Icons.replay_rounded,
      _ => Icons.logout_rounded,
    };
    Widget main(String text, VoidCallback tap) => Expanded(
      flex: 3,
      child: _ConfirmButton(
        label: text,
        icon: icon(text),
        color: lime,
        text: navy,
        onTap: tap,
      ),
    );
    Widget quiet(String text, VoidCallback? tap) =>
        Expanded(flex: 2, child: _QuietButton(text, tap, icon: icon(text)));
    return _GameCase(
      tone: tone,
      width: 460,
      closable: !done && !failed && !practice.saving,
      onClose: pause,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 20, 0, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CaseHead(
              tone: tone,
              tag:
                  '${practice.weekly ? 'Training' : 'First night'}   /   ${practice.drill.title}',
              title: failed
                  ? 'Save failed'
                  : done
                  ? (practice.weekly
                        ? 'Week complete'
                        : practice.passed
                        ? 'Drill complete'
                        : 'Keep practicing')
                  : 'Paused',
              subtitle:
                  '${practice.correct} on target  ·  ${practice.marks.length} of 5 played',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 16),
              child: _T(
                practice.weekly && done && !practice.saving && !failed
                    ? 'Stamina +${Season.trainingGain(practice.owner.resilience)}'
                    : practice.drill.tip,
                style: const TextStyle(fontSize: 13, color: _ice),
              ),
            ),
            if (practice.saving)
              const Padding(
                padding: EdgeInsets.fromLTRB(22, 0, 22, 12),
                child: LinearProgressIndicator(),
              ),
            Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: leads
                    ? [
                        if (label != null) quiet(label, next),
                        main(leave, exitGame),
                      ]
                    : [
                        quiet(leave, practice.saving ? null : exitGame),
                        if (label != null) main(label, next!),
                      ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // The match screen is English only, whatever the menus use.
  @override
  Widget build(BuildContext context) =>
      _English(child: Builder(builder: _buildMatch));

  Widget _buildMatch(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale =
        min(1.3, min(size.height / 520, size.width / 960)).clamp(.6, 1.3) *
        _Prefs.hud;
    final over = g.phase == Phase.over;
    final practice = g is _Practice ? g as _Practice : null;
    final selected = _selectedMode ?? g.mode;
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
        body: Listener(
          onPointerDown: (_) => _wake(),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (over)
                AnimatedBuilder(
                  animation: frames,
                  builder: (_, child) => Transform(
                    transform: closingCamera(g, size),
                    child: child,
                  ),
                  child: _courtLayers(),
                )
              else ...[
                _courtLayers(
                  // Draw the shuttle over the set indicator during deep clears.
                  indicator: practice == null && !_choosing
                      ? _Kept((
                          g,
                          scale,
                          g.level,
                          g.mode,
                          g.crowd.venue,
                        ), () => SetIndicator(game: g, scale: scale))
                      : null,
                ),
                if (practice == null && !g.live && _Prefs.pointBanner)
                  Transform.scale(
                    scale: scale,
                    child: _PointBanner(game: g, frames: frames, faces: faces),
                  ),
              ],
              if (!over && !_choosing)
                MatchControls(
                  hudScale: scale,
                  game: g,
                  onDrink: inventoryReady || widget.season != null
                      ? drink
                      : null,
                  audio: sounds.enabled,
                  toggleAudio: () => setState(
                    () => _Prefs.soundOn = sounds.enabled = !sounds.enabled,
                  ),
                  pause: pause,
                ),
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.all(16 * scale),
                  child: Stack(
                    children: [
                      if (over)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: _ResultStage(
                            game: g,
                            faces: faces,
                            season: widget.season,
                            me: widget.me,
                            board: Material(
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
                                          g.setsWon == 2
                                              ? 'You win'
                                              : 'You lose',
                                          18,
                                        ),
                                        _caption(
                                          g.setScores
                                              .map((s) => "${s.$1}–${s.$2}")
                                              .join('   '),
                                        ),
                                        if (g.timed)
                                          Row(
                                            spacing: 4,
                                            children: [
                                              const Icon(
                                                Icons.timer_outlined,
                                                size: 12,
                                                color: _muted,
                                              ),
                                              _caption(clockOf(g.matchSeconds)),
                                            ],
                                          ),
                                      ],
                                    ),
                                    const SizedBox(width: 18),
                                    if (widget.season == null && !kIsWeb) ...[
                                      _cta(
                                        'Main menu',
                                        Icons.home_rounded,
                                        exitGame,
                                        primary: false,
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    _cta(
                                      widget.season == null
                                          ? 'Play again'
                                          : 'Back to competition',
                                      widget.season == null
                                          ? Icons.replay_rounded
                                          : Icons.emoji_events_rounded,
                                      widget.season == null
                                          ? () => setState(() {
                                              debt = 0;
                                              g.reset();
                                              _startTicker();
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
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _practiceDialog(practice),
                    ),
                  ),
                )
              else if (g.paused)
                ColoredBox(
                  color: const Color(0x99020811),
                  child: SafeArea(
                    minimum: const EdgeInsets.all(10),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _pauseDialog(over),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Drives the match: a frame after every frame, or after a rest when there is
/// little to show. A [Ticker] would ask for all 120 a second even then.
class _Beat {
  _Beat(this.rest, this.onFrame);
  final Duration Function() rest;
  final void Function(Duration elapsed) onFrame;
  bool _active = false;
  Duration? _origin;
  Timer? _pause;
  int? _frame;
  bool get isActive => _active;

  void start() {
    _active = true;
    _origin = null;
    _ask();
  }

  void stop() {
    _active = false;
    _pause?.cancel();
    _pause = null;
    if (_frame case final id?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    }
    _frame = null;
  }

  /// Ends a rest early. Tells whether there was one.
  bool wake() {
    if (_pause == null) return false;
    _pause!.cancel();
    _pause = null;
    _ask();
    return true;
  }

  void _ask() =>
      _frame = SchedulerBinding.instance.scheduleFrameCallback((time) {
        _frame = null;
        onFrame(time - (_origin ??= time));
        // The frame may have stopped the match, or started it afresh.
        if (!_active || _frame != null) return;
        final wait = rest();
        if (wait == Duration.zero) {
          _ask();
        } else {
          _pause = Timer(wait, () {
            _pause = null;
            _ask();
          });
        }
      });

  void dispose() => stop();
}
