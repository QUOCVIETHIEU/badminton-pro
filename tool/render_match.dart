import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:badminton_pro/main.dart' as game;
import 'package:badminton_pro/model.dart';
import 'package:badminton_pro/motion.dart';
import 'package:badminton_pro/equipment.dart';

/// Offline publicity stills and a deterministic exhibition rally, using the
/// match painter itself without any menus or input automation.
Future<void> main() async {
  final keepAlive = Timer.periodic(const Duration(milliseconds: 10), (_) {});
  Body.loadAthletes(
    File('assets/athletes.bin').readAsBytesSync().buffer.asByteData(),
  );
  var g = game.Match((_) {}, random: Random(23));
  final frames = ValueNotifier(0);
  const size = Size(1920, 1080);
  if (Platform.environment['CEREMONY_VIDEO'] == 'doubles') {
    g.startMode(game.MatchMode.mixed);
  }
  final background = game.Arena(g);
  var play = game.Arena(g, frames);
  final rec = PictureRecorder();
  background.paint(Canvas(rec), size);
  final still = rec.endRecording();
  Future<Image> render({bool crop = false}) async {
    final rec = PictureRecorder();
    final c = Canvas(rec);
    if (crop) c.translate(-420, 0);
    if (g.phase == game.Phase.over) {
      c.transform(game.closingCamera(g, size).storage);
    }
    c.drawPicture(still);
    play.paint(c, size);
    final picture = rec.endRecording();
    final image = await picture.toImage(crop ? 1080 : 1920, 1080);
    picture.dispose();
    return image;
  }

  Future<void> save(Image image, String name) async {
    final data = await image.toByteData(format: ImageByteFormat.png);
    File('models/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  }

  if (Platform.environment['TRICK_REVIEW'] == '1') {
    // Render the same high feed with early and late slice preparations.
    for (final (scene, left, lead) in const [
      ('early', false, .75),
      ('late', false, .23),
      ('mirror', true, .37),
    ]) {
      g = game.Match((_) {}, random: Random(23))..level = 3;
      play = game.Arena(g, frames);
      g.me.leftHanded = left;
      g.serving = false;
      g.setup();
      g.hit(g.cpu, Shot.clear, true);
      double? first, last;
      var selected = false;
      for (var i = 0; i < 480 && g.live && g.hits == 1; i++) {
        g.tick(1 / 180);
        if (g.trickReady) {
          first ??= g.remaining;
          last = g.remaining;
        }
        if (!selected && g.remaining <= lead) {
          selected = true;
          if (left || scene == 'late') g.pressAim(-1, 2);
          g.playTrick();
        }
        if (g.hits == 1 && g.remaining > .08 && g.remaining <= .08 + 1 / 180) {
          await save(await render(), 'trick-$scene-windup');
        }
      }
      stdout.writeln(
        '$scene offer $first to $last, ${g.info}, hits ${g.hits}, slice ${g.me.slice}, target ${g.flight!.to.x}',
      );
      await save(await render(), 'trick-$scene-contact');
    }
    keepAlive.cancel();
    exit(0);
  }
  if (Platform.environment['LIFT_REVIEW'] == '1') {
    for (final (scene, shot, side, hold) in const [
      ('centre', Shot.smash, 0.0, 11),
      ('left', Shot.smash, -1.0, 36),
      ('right', Shot.smash, 1.0, 36),
      ('attack', Shot.clear, 0.0, 24),
    ]) {
      g = game.Match((_) {}, random: Random(23))..level = 3;
      g.setup();
      play = game.Arena(g, frames);
      g.cpu.pos = const P(0, 3.8);
      g.me.pos = const P(0, -3.5);
      g.ball = const P(-.3, 3.45, 2.64);
      g.hit(g.cpu, shot, false);
      if (side != 0) g.pressAim(side, 2);
      g.press(Shot.clear, 1);
      for (var frame = 0; frame < 720 && g.live && g.hits < 3; frame++) {
        if (frame == hold) g.release(1);
        g.tick(1 / 180);
        if (g.hits == 2 && g.remaining > 0 && g.remaining <= 1 / 180) {
          await save(await render(), 'lift-$scene-before');
        }
      }
      await save(await render(), 'lift-$scene-after');
    }
    keepAlive.cancel();
    exit(0);
  }
  final closing = Platform.environment['CEREMONY_VIDEO'];
  if (closing != null && !['singles', 'doubles'].contains(closing)) {
    throw ArgumentError('Choose singles or doubles');
  }
  final officials =
      closing != null || Platform.environment['OFFICIALS_VIDEO'] == '1';
  if (officials || Platform.environment['TWO_BEAT_VIDEO'] == '1') {
    final movie = await Process.start('ffmpeg', [
      '-loglevel',
      'error',
      '-y',
      '-f',
      'rawvideo',
      '-pix_fmt',
      'rgba',
      '-s',
      officials ? '1920x1080' : '1080x1080',
      '-r',
      '30',
      '-i',
      '-',
      '-c:v',
      'libx264',
      '-preset',
      'veryfast',
      '-crf',
      '16',
      '-pix_fmt',
      'yuv420p',
      '-movflags',
      '+faststart',
      closing != null
          ? 'models/ceremony-$closing.mp4'
          : officials
          ? 'models/officials-review.mp4'
          : 'models/two-beat-review.mp4',
    ]);
    movie.stderr.listen(stderr.add);
    Future<void> clip(int count) async {
      play = game.Arena(g, frames);
      for (var frame = 0; frame < count; frame++) {
        for (var i = 0; i < (closing == null ? 3 : 6); i++) {
          g.tick(1 / 180);
        }
        final image = await render(crop: !officials);
        movie.stdin.add((await image.toByteData())!.buffer.asUint8List());
        await movie.stdin.flush();
        image.dispose();
      }
    }

    if (closing != null) {
      g.setScores.addAll([(15, 10), (9, 15)]);
      g.a = g.doubles ? 14 : 15;
      g.b = g.doubles ? 15 : 14;
      g.me.leftHanded = true;
      g.setup();
      g.me.pos = const P(-2.15, -5.85);
      g.cpu.pos = const P(1.45, 3.54);
      final striker = g.doubles ? g.cpu : g.me;
      g.ball = striker.pos + striker.worldOffset(const P(.31, .36, 2.25));
      g.hit(striker, Shot.drop, false);
      g.score();
      await clip(g.doubles ? 388 : 344);
    } else if (officials) {
      // Show both sidelines, a long clear, a close serve and a net fault.
      for (final scene in ['left', 'right', 'long', 'in', 'net', 'winner']) {
        g.reset();
        if (scene == 'winner') {
          // A drop into an open forecourt, with the defender still deep.
          g.ball = g.me.pos + const P(.31, .36, 2.25);
          g.aim = 1;
          g.cpu.pos = const P(-2.35, 5.9);
          g.hit(g.me, Shot.drop, false);
          await clip(((g.flight!.duration + .72) * 60).floor());
          continue;
        }
        g.serving = false;
        g.b = scene == 'left' ? 1 : 0;
        g.setup();
        g.pendingServe = Shot.clear;
        while (!g.live) {
          g.tick(1 / 180);
        }
        if (scene != 'in') {
          if (scene == 'left' || scene == 'right') {
            g.pressAim(scene == 'left' ? -1 : 1, 2);
          }
          g.press(scene == 'net' ? Shot.drop : Shot.clear, 1);
          final hold = switch (scene) {
            'net' => 4,
            'long' => 155,
            _ => 93,
          };
          for (var i = 0; i < hold; i++) {
            g.tick(1 / 180);
          }
          g.release(1);
          while (g.canReturn) {
            g.tick(1 / 180);
          }
        }
        while (g.live && g.flight!.duration - g.elapsed > .68) {
          g.tick(1 / 180);
        }
        await clip(84);
      }
    } else {
      for (final human in [true, false]) {
        for (final shot in [Shot.drop, Shot.clear]) {
          // Select a rally in which the opponent naturally plays this stroke.
          for (var seed = 1; seed <= 300; seed++) {
            g = game.Match((_) {}, random: Random(seed))..level = 3;
            g.serving = false;
            g.setup();
            g.pendingServe = shot == Shot.drop ? Shot.clear : Shot.drop;
            while (!g.live) {
              g.tick(1 / 180);
            }
            if (human) {
              for (final id in [1, 2]) {
                g.press(shot, id);
                for (var i = 0; i < 13; i++) {
                  g.tick(1 / 180);
                }
                g.release(id);
                for (var i = 0; i < 11; i++) {
                  g.tick(1 / 180);
                }
              }
            } else {
              g.play(shot);
              while (g.canReturn) {
                g.tick(1 / 180);
              }
              if (!g.live || g.cpu.beat == 0 || g.bot != shot) continue;
            }
            while (g.remaining > .54) {
              g.tick(1 / 180);
            }
            await clip(108);
            break;
          }
        }
      }
    }
    await movie.stdin.close();
    still.dispose();
    frames.dispose();
    keepAlive.cancel();
    exit(await movie.exitCode);
  }

  await save(await render(), 'game');
  final gear = PictureRecorder();
  final c = Canvas(gear);
  c.drawColor(const Color(0xff15263b), BlendMode.src);
  final racket = Body(true, detail: true);
  racket.racket(
    const P(0, 0),
    const P(.8, 0, .6) * gripToCenter,
    const P(0, 1),
  );
  const eye = P(0, -1, .2);
  game.drawBody(
    c,
    racket,
    (p) => Offset(116 + p.x * 1230, 533 - p.z * 1230),
    eye,
  );
  final shuttle = Body(false, detail: true);
  shuttle.shuttlecock(const P(0, 0), const P(.42, -.24, .87), size: 1);
  game.drawBody(
    c,
    shuttle,
    (p) => Offset(858 + p.x * 3450, 448 - (p.z + p.y * .2) * 3450),
    eye,
    bright: true,
  );
  final scene = gear.endRecording();
  await save(await scene.toImage(1200, 640), 'equipment');
  scene.dispose();
  final video = Platform.environment['RALLY_VIDEO'] == '1';
  final showcase = Platform.environment['SMASH_VIDEO'] == '1';
  final defense = Platform.environment['DEFENSE_VIDEO'] == '1';
  final late = showcase && Platform.environment['LATE_SWING'] == '1';
  final encoder = video
      ? await Process.start('ffmpeg', [
          '-loglevel',
          'error',
          '-y',
          '-f',
          'rawvideo',
          '-pix_fmt',
          'rgba',
          '-s',
          '1080x1080',
          '-r',
          '60',
          '-i',
          '-',
          '-c:v',
          'libx264',
          '-preset',
          'veryfast',
          '-crf',
          '16',
          '-pix_fmt',
          'yuv420p',
          '-movflags',
          '+faststart',
          defense
              ? 'models/defense.mp4'
              : late
              ? 'models/quick-smash.mp4'
              : showcase
              ? 'models/smash.mp4'
              : 'models/rally.mp4',
        ])
      : null;
  encoder?.stderr.listen(stderr.add);
  // Montage of long serves and returns down the middle and to either side.
  final clips = video ? 3 : 60;
  final length = defense
      ? clips * 180
      : video
      ? (late ? 214 : 480)
      : 100;
  final returns = [0, 0, 0];
  for (int frame = 0; frame < length; frame++) {
    final clip = frame ~/ 180, direction = clip % 3;
    if (defense) {
      if (frame % 180 == 0) {
        g = game.Match((_) {}, random: Random(23 + clip ~/ 3));
        play = game.Arena(g, frames);
        g.a = g.b = (clip ~/ 3) % 2;
        g.serving = false;
        g.level = int.parse(Platform.environment['LEVEL'] ?? '1');
        g.setup();
        g.pendingServe = Shot.clear;
      }
      if (g.canReturn && g.hits == 1 && g.queued == null) {
        g.aim = [0.0, -1.0, 1.0][direction];
        // Hold through contact to show the maximum player smash.
        g.press(Shot.smash, 1);
      }
    } else if (showcase) {
      // Use the same smash command against a high and a low serve.
      if (frame == 0 || frame == 240) {
        g.serving = false;
        g.setup();
      }
      if (frame == 15) g.pendingServe = Shot.clear;
      if (frame == 255) g.pendingServe = Shot.drop;
      if (g.canReturn &&
          g.hits == 1 &&
          g.queued == null &&
          (!late || g.remaining <= .22)) {
        g.play(Shot.smash);
      }
    } else if (frame == 18) {
      g.play(Shot.clear);
    }
    if (!defense && !showcase && g.canReturn && g.queued == null) {
      g.aim = g.hits % 4 == 0 ? -1 : 1;
      g.play(
        g.hits == 2
            ? Shot.clear
            : g.hits == 4
            ? Shot.smash
            : Shot.drop,
      );
    }
    for (int i = 0; i < 3; i++) {
      g.tick(1 / 180);
    }
    if (defense && frame % 180 == 179 && g.hits >= 3) returns[direction]++;
    if (!defense && !showcase && frame == 60) {
      await save(await render(), 'flight');
    }
    if (encoder != null) {
      final image = await render(crop: true);
      final data = await image.toByteData();
      encoder.stdin.add(data!.buffer.asUint8List());
      await encoder.stdin.flush();
      image.dispose();
    }
  }
  if (defense) {
    stdout.writeln(
      'Returns (centre, left, right): $returns per ${clips ~/ 3} serves',
    );
  }
  if (encoder != null) {
    await encoder.stdin.close();
    if (await encoder.exitCode != 0) exit(1);
  }
  // Show both sides of the net after identical short shots into an open corner.
  for (final far in [true, false]) {
    g.reset();
    final hitter = far ? g.me : g.cpu;
    final defender = far ? g.cpu : g.me;
    g.ball = hitter.pos + P(.31 * hitter.dir, .36 * hitter.dir, 2.25);
    g.aim = 1;
    g.hit(hitter, Shot.drop, false);
    defender.pos = P(g.flight!.to.x > 0 ? -2.35 : 2.35, hitter.dir * 5.9);
    final duration = g.flight!.duration;
    for (int i = 0; i < (duration + .28) * 180; i++) {
      g.tick(1 / 180);
    }
    await save(await render(crop: true), far ? 'landing-far' : 'landing-near');
  }
  still.dispose();
  frames.dispose();
  keepAlive.cancel();
  exit(0);
}
