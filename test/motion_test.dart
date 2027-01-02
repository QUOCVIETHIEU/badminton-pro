import 'dart:io';
import 'dart:math';
import 'package:badminton_pro/model.dart';
import 'package:badminton_pro/motion.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The creation stage and the match move a player with one and the same
/// [pose]. They may differ in how finely the body is drawn, never in how it
/// moves.
void main() {
  setUpAll(
    () => Body.loadAthletes(
      ByteData.sublistView(File('assets/athletes.bin').readAsBytesSync()),
    ),
  );

  Motion moved(
    bool stage,
    bool woman, {
    double pace = 0,
    double step = 0,
    double time = 1,
    Shot shot = Shot.clear,
    P contact = const P(0, 0),
    bool backhand = false,
    double? jump,
  }) => pose(
    blue: true,
    detail: stage,
    distant: !stage,
    mood: stage ? Mood.friendly : Mood.calm,
    woman: woman,
    velocity: P(0, pace),
    step: step,
    time: time,
    shot: shot,
    contact: contact,
    backhand: backhand,
    jumpWeight: jump,
    clock: .7,
  );

  void same(Motion a, Motion b) {
    for (final (p, q) in [
      (a.hand, b.hand),
      (a.tip, b.tip),
      (a.head, b.head),
      (a.feet[0], b.feet[0]),
      (a.feet[1], b.feet[1]),
    ]) {
      expect((p - q).length, lessThan(1e-9));
    }
  }

  test('the stage and the match walk, run and strike alike', () {
    for (final woman in [false, true]) {
      for (final pace in [1.45, 5.4]) {
        for (var step = 0.0; step < 6.28; step += .7) {
          same(
            moved(true, woman, pace: pace, step: step),
            moved(false, woman, pace: pace, step: step),
          );
        }
      }
      for (final (shot, contact, backhand, jump) in const [
        (Shot.clear, P(.30, .32, 2.34), false, null),
        (Shot.drive, P(-.60, .50, 1.18), true, null),
        (Shot.clear, P(.72, .72, .58), false, null),
        (Shot.smash, P(.30, .35, 2.76), false, 1.0),
      ]) {
        for (var time = -.5; time < .6; time += .1) {
          Motion at(bool stage) => moved(
            stage,
            woman,
            time: time,
            shot: shot,
            contact: contact,
            backhand: backhand,
            jump: jump,
          );
          same(at(true), at(false));
        }
      }
    }
  });

  test('the stage has no movement of its own', () {
    final stage = File('lib/actor.dart').readAsStringSync();
    expect('motions.pose('.allMatches(stage), hasLength(1));
    // Handshake and wave are played by the match's own closing sequence.
    expect(stage, isNot(contains('FarewellPose')));
    expect(stage, contains('_Farewell('));
    expect(stage, contains('strideLength('));
  });

  test('a forearm turns with its hand, the left as the right', () {
    // Arms held up turn the most. The wrist stays as thick as it is at rest.
    List<double> wrist(int side, P hand) {
      final body = Body(true, detail: true)
        ..torso(
          const P(0, 0, .9),
          const P(0, 0, 1.45),
          const P(0, 0, 1.7),
          1,
          0,
        );
      final shoulder = P(.2 * side, 0, 1.43);
      final elbow = shoulder + P(.16 * side, .12, .23);
      final from = body.points.length;
      final end = elbow + P(hand.x * side, hand.y, hand.z).unit * .269;
      body.arm(shoulder, elbow, end, 1, side: side);
      final way = (end - elbow).unit;
      final ring = [
        for (int i = from; i < body.points.length; i++)
          if (((body.points[i] - end).dot(way)).abs() < .012)
            (body.points[i] - end - way * (body.points[i] - end).dot(way))
                .length,
      ]..sort();
      return [ring.first, ring[ring.length ~/ 2], ring.last];
    }

    for (final hand in const [P(.1, .2, 1), P(-.3, .1, 1), P(.2, 1, .3)]) {
      final left = wrist(-1, hand), right = wrist(1, hand);
      for (int k = 0; k < 3; k++) {
        expect(left[k], closeTo(right[k], .001), reason: '$hand $k');
      }
      expect(left[1], greaterThan(.019));
    }
  });

  test('a bent knee keeps its kneecap', () {
    // How far the front of the joint stands from its middle.
    double front(double bend) {
      final body = Body(true, detail: true);
      const hip = P(.1, 0, .94), knee = P(.1, 0, .5);
      final way = P(0, -sin(bend), -cos(bend));
      body.limb(hip, knee, knee + way * .435, false, 1);
      final out = (const P(0, 0, -1) - way).unit;
      var far = .0;
      for (int i = 0; i < body.points.length; i++) {
        final p = body.points[i] - knee;
        if (p.length < .12 && p.cross(out).length < .02) {
          far = max(far, p.dot(out));
        }
      }
      return far;
    }

    final straight = front(.15);
    for (final bend in const [.6, 1.0, 1.5]) {
      expect(front(bend), greaterThan(straight * .93), reason: '$bend');
    }
  });

  test('a walk is upright and smooth, with a foot always on the floor', () {
    const walking = (
      blend: 1.0,
      leftHanded: false,
      transfer: .0,
      reach: .0,
      palm: P(0, 0),
      handAxis: P(0, 1),
      greeting: .0,
      bend: .0,
      look: .0,
      glance: .0,
      salute: .0,
      pump: .0,
    );
    const parts = 120;
    Motion at(int i, [FarewellPose? gesture = walking]) => pose(
      blue: true,
      time: 1,
      contact: const P(0, 0),
      shot: Shot.clear,
      velocity: const P(0, 1.45),
      step: 2 * pi * i / parts,
      farewell: gesture,
    );
    var before = at(0);
    final flat = [0, 0];
    for (int i = 1; i <= parts; i++) {
      final now = at(i);
      expect(now.head.z, greaterThan(at(i, null).head.z + .025));
      // An ankle is at .066 over a flat foot, and higher on the toes.
      expect(min(now.feet[0].z, now.feet[1].z), lessThan(.115), reason: '$i');
      // Once landed, a flat foot stays where it is as the body passes over.
      for (int foot = 0; foot < 2; foot++) {
        final a = before.feet[foot], b = now.feet[foot];
        flat[foot] = max(a.z, b.z) < .0661 ? flat[foot] + 1 : 0;
        if (flat[foot] > 5) {
          final passed = 1.45 * 2 * strideLength(1.45) / 1.45 / parts;
          expect(
            (b.y - a.y + passed).abs(),
            lessThan(passed * .6),
            reason: '$i',
          );
        }
      }
      for (final (a, b) in [
        (before.head, now.head),
        (before.hand, now.hand),
        (before.tip, now.tip),
        (before.feet[0], now.feet[0]),
        (before.feet[1], now.feet[1]),
      ]) {
        expect((a - b).length, lessThan(.045), reason: '$i');
      }
      before = now;
    }
    expect(
      File('lib/actor.dart').readAsStringSync(),
      contains('_Farewell.strolling('),
    );
  });
}
