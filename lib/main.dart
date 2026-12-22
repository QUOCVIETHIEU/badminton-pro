import 'dart:math';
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
part 'match.dart';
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
  runApp(
    MaterialApp(
      title: 'Rally Court',
      locale: const Locale('en'),
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const Game(),
    ),
  );
}

class Game extends StatefulWidget {
  const Game({super.key});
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
    g = Match(sounds.play);
    sounds.warmUp();
    loadBottles();
    ticker = createTicker((t) {
      final now = t.inMicroseconds;
      final frameSeconds = min(.055, (now - last) / 1e6);
      var dt = frameSeconds;
      last = now;
      if (g.paused) return;
      while (dt > 0) {
        final step = min(.008, dt);
        g.tick(step);
        dt -= step;
      }
      if (g.takeAimWarning(frameSeconds) &&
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
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      setState(() => g.paused = true);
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

  MatchMode? _selectedMode;
  bool _asWoman = false;
  Body? preview;
  double rotation = .32;
  bool closeUp = false;
  void pause() => setState(() {
    if (preview != null) {
      preview = null;
    } else {
      _selectedMode = null;
      _asWoman = g.mixedWoman;
      g.paused = !g.paused;
    }
  });
  bool key(KeyEvent event) {
    final k = event.logicalKey;
    if (event is KeyUpEvent) g.release(k);
    if (event is! KeyDownEvent) return false;
    if (k == LogicalKeyboardKey.escape) {
      pause();
      return true;
    }
    if (g.paused) return false;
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
      g.clearAim();
      return true;
    }
    return false;
  }

  Widget label(String s, double size, [Color color = white]) => Text(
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
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final mobile = switch (Theme.of(context).platform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };
    final scale = min(
      1.3,
      min(size.height / 520, size.width / 960),
    ).clamp(.6, 1.3);
    final over = g.phase == Phase.over;
    final selected = _selectedMode ?? g.mode;
    final changing =
        selected != g.mode ||
        (selected == MatchMode.mixed && _asWoman != g.mixedWoman);
    Widget scaled(Widget child, Alignment a) => Align(
      alignment: a,
      child: Transform.scale(scale: scale, alignment: a, child: child),
    );
    return Scaffold(
      backgroundColor: navy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: Arena(g), isComplex: true),
          ),
          // Draw the shuttle over the set indicator during deep clears.
          SetIndicator(game: g, scale: scale),
          RepaintBoundary(
            child: CustomPaint(painter: Arena(g, frames), willChange: true),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.all(16 * scale),
              child: Stack(
                children: [
                  MatchControls(
                    hudScale: scale,
                    game: g,
                    onDrink: inventoryReady ? drink : null,
                    audio: sounds.enabled,
                    toggleAudio: () =>
                        setState(() => sounds.enabled = !sounds.enabled),
                    pause: pause,
                  ),
                  if (g.setFinished)
                    scaled(
                      button(
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            label(
                              over
                                  ? (g.setsWon == 2 ? 'You win' : 'You lose')
                                  : (g.a > g.b
                                        ? 'You win the set'
                                        : 'Opponent wins set'),
                              21,
                              lime,
                            ),
                            if (over)
                              label(
                                g.setScores
                                    .map((s) => '${s.$1}–${s.$2}')
                                    .join('   '),
                                15,
                              ),
                            label(
                              over
                                  ? 'Play again'
                                  : (g.setNumber == 1
                                        ? 'Up next • SET 2'
                                        : 'Up next • FINAL'),
                              15,
                            ),
                          ],
                        ),
                        () => g.play(Shot.clear),
                        width: 228,
                        height: over ? 96 : 72,
                      ),
                      Alignment.center,
                    ),
                ],
              ),
            ),
          ),
          if (g.paused)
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
                        const SizedBox(height: 12),
                        button(
                          label('View players in 3D', 15),
                          () => setState(
                            () => preview = portrait(
                              true,
                              woman: g.isWoman(g.me),
                            ),
                          ),
                          width: 300,
                        ),
                        const SizedBox(height: 12),
                        label('Hold to power up • Release to lock power', 14),
                        label(
                          mobile
                              ? 'Tap the bottle to restore 30 rally energy'
                              : 'E   Drink • Restore 30 rally energy',
                          13,
                        ),
                        label(
                          mobile
                              ? 'Hold left or right to aim wider • Red means out'
                              : '← →   Aim     A   Clear     S   Drop     D   Smash     F   Drive     T   Trickshot',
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
                          label('Start new match', 15, changing ? navy : white),
                          () {
                            g.startMode(
                              _selectedMode ?? g.mode,
                              asWoman: _asWoman,
                            );
                            pause();
                          },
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
                                          preview!.blue == blue ? navy : white,
                                        ),
                                        () => setState(
                                          () => preview = portrait(
                                            blue,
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
    );
  }
}
