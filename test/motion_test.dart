import 'dart:io';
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
}
