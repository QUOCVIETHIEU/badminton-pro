import 'dart:math';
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
part 'arena.dart';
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
  final sounds = <String, AudioPlayer>{};
  bool audio = true;
  final frames = ValueNotifier<int>(0);
  Object? hud;
  int last = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(key);
    g = Match((name) {
      if (audio) {
        final player = sounds.putIfAbsent(name, () => AudioPlayer());
        player.play(AssetSource('$name.wav'));
      }
    });
    ticker = createTicker((t) {
      final now = t.inMicroseconds;
      var dt = min(.055, (now - last) / 1e6);
      last = now;
      if (g.paused) return;
      while (dt > 0) {
        final step = min(.008, dt);
        g.tick(step);
        dt -= step;
      }
      frames.value++;
      final state = (
        g.phase,
        g.hits,
        g.info,
        g.a,
        g.b,
        g.aim,
        g.canReturn,
        g.smashReady,
        g.queued,
        g.charge,
        g.serving,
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
    for (final p in sounds.values) {
      p.dispose();
    }
    super.dispose();
  }

  Body? preview;
  double rotation = .32;
  bool closeUp = false;
  void pause() => setState(() {
    if (preview != null) {
      preview = null;
    } else {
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
  Widget score(bool human) => Container(
    width: 182,
    height: 34,
    color: const Color(0xf2091827),
    child: Row(
      children: [
        Container(
          width: 5,
          color: human ? Colors.blueAccent : Colors.redAccent,
        ),
        const SizedBox(width: 10),
        Expanded(child: label(human ? 'YOU' : 'OPPONENT', 13)),
        if (human == g.serving) const Icon(Icons.circle, size: 8, color: lime),
        const SizedBox(width: 12),
        Container(
          width: 40,
          color: human == g.serving ? lime : Colors.white12,
          alignment: Alignment.center,
          child: label(
            '${human ? g.a : g.b}',
            19,
            human == g.serving ? navy : white,
          ),
        ),
      ],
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
          RepaintBoundary(
            child: CustomPaint(painter: Arena(g, frames), willChange: true),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.all(16 * scale),
              child: Stack(
                children: [
                  scaled(
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          score(true),
                          const SizedBox(height: 1),
                          score(false),
                        ],
                      ),
                    ),
                    Alignment.topLeft,
                  ),
                  MatchControls(
                    hudScale: scale,
                    game: g,
                    audio: audio,
                    toggleAudio: () => setState(() => audio = !audio),
                    pause: pause,
                  ),
                  if (over ||
                      (g.phase == Phase.point &&
                          (g.ball.y > 0 || g.flight!.fault)))
                    scaled(
                      button(
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            label(
                              over
                                  ? (g.a > g.b ? 'You win' : 'You lose')
                                  : g.info,
                              21,
                              lime,
                            ),
                            label(
                              over
                                  ? 'Play again'
                                  : g.flight!.fault
                                  ? 'Opponent scores'
                                  : 'Shuttle landed in',
                              15,
                            ),
                          ],
                        ),
                        () => g.play(Shot.clear),
                        width: 228,
                        height: 72,
                      ),
                      Alignment.topCenter,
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
                          () => setState(() => preview = portrait(true)),
                          width: 300,
                        ),
                        const SizedBox(height: 12),
                        label('Hold to power up • Release to lock power', 14),
                        label(
                          mobile
                              ? 'Tap left or right once per shot • Default is center'
                              : '← →   Aim     A   Clear     S   Drop     D   Smash     F   Drive',
                          13,
                          lime,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0; i < 3; i++)
                              Padding(
                                padding: const EdgeInsets.all(4),
                                child: button(
                                  label(
                                    ['Easy', 'Normal', 'Hard'][i],
                                    15,
                                    g.level == i ? navy : white,
                                  ),
                                  () => setState(() => g.level = i),
                                  active: g.level == i,
                                  width: 94,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        button(
                          label('Resume', 16, navy),
                          pause,
                          active: true,
                          width: 300,
                        ),
                        const SizedBox(height: 8),
                        button(label('Restart match', 15), () {
                          g.reset();
                          pause();
                        }, width: 300),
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
                                          blue ? 'Minh' : 'Khoa',
                                          15,
                                          preview!.blue == blue ? navy : white,
                                        ),
                                        () => setState(
                                          () => preview = portrait(blue),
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
