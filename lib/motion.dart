import 'dart:math';
import 'model.dart';
import 'equipment.dart';

const preparationTime = .54;

enum Shot { clear, drop, smash, drive }

double ease(double start, double end, double t) {
  final x = ((t - start) / (end - start)).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

// Solve the hinge in the plane selected by the knee/elbow pole.
P hinge(P root, P end, P pole, double upper, double lower) {
  final v = end - root, axis = v.unit;
  final dist = v.length.clamp(
    (upper - lower).abs() + .001,
    upper + lower - .001,
  );
  final along = (upper * upper - lower * lower + dist * dist) / (2 * dist);
  final offset = sqrt(max(0.0, upper * upper - along * along));
  return root + axis * along + (pole - axis * pole.dot(axis)).unit * offset;
}

class Motion {
  final Body body;
  final P hand, tip;
  final List<P> feet;
  Motion(this.body, this.hand, this.tip, this.feet);
}

// Coordinates are in metres in a right-handed player's local frame.
// Time is in seconds relative to shuttle contact.
Motion pose({
  required bool blue,
  required double time,
  required P contact,
  required Shot shot,
  P velocity = const P(0, 0),
  double step = 0,
  double clock = 0,
  bool serve = false,
  bool backhand = false,
  double? jumpWeight,
  double slice = 0,
  double impact = 0,
  double watchYaw = 0,
  double watchPitch = 0,
  double celebration = 0,
  double pointTime = 0,
  double beat = 0,
  double wrongStep = 0,
  bool detail = false,
}) {
  const up = Body.up;
  final body = Body(blue, detail: detail);
  // Widen the bot's backhand swing around contact, keeping both the
  // preparation boundary and the instant the strings meet the cork fixed.
  final t = !blue && backhand && !serve && shot != Shot.smash
      ? time * (.86 + .14 * ease(.14, preparationTime, time.abs()))
      : time;
  final cheer =
      celebration *
      ease(.10, .36, pointTime) *
      (1 - ease(.49, .735, pointTime));
  final pump = cheer * ease(.34, .46, pointTime);
  final glance = watchYaw * .36;
  final serving = serve ? 1 - ease(.06, .45, t) : 0.0;
  final backswing = serving * (1 - ease(-serveDuration, 0, t));
  final high = contact.z > 1.85 && !serve;
  final smash = high && shot == Shot.smash;
  final slicing = slice != 0 && high && shot == Shot.drop;
  final reverse = backhand && !serve && shot != Shot.smash;
  final rear = reverse && high;
  final soft = shot == Shot.drop;
  final deceptive = beat > 0 && !serve && (soft || shot == Shot.clear);
  final phase = deceptive ? (1 + time / beat).clamp(.0, 1.0) : .0;
  // A late second tap has room for a smaller check of the wrist.
  final amplitude = ease(.055, .25, beat);
  final show = amplitude * ease(0, .29, phase) * (1 - ease(.72, 1, phase));
  final check = ease(.46, .61, phase);
  final reload = ease(.62, .81, phase);
  final bluffTurn =
      (reverse ? -1 : 1) *
      (soft ? -.42 + .32 * ease(.24, .46, phase) : .22 - .32 * reload) *
      show;
  final braceStep = blue ? 0.0 : wrongStep.abs();
  final power = high ? (jumpWeight ?? (smash ? 1.0 : 0.0)) : 0.0;
  final drive = slicing
      ? .86
      : smash
      ? power
      : 0.0;
  final engage =
      ease(-.39 - .12 * drive, -.13 - .14 * drive, t) *
      (1 - ease(.15 + .16 * drive, .49 + .10 * drive, t));
  // Lead with the hips, then unwind the shoulders and finally the wrist.
  final wind =
      ease(-.39 - .07 * drive, -.15 - .028 * drive, t) *
      (1 - ease(-.145 + .04 * drive, .022, t));
  final hit =
      ease(-.135 + .055 * drive, 0, t) *
      (1 - ease(.01, .185 - .065 * drive, t));
  final follow =
      ease(-.015, soft ? .19 : .14 - .05 * drive, t) *
      (1 - ease(.19 + .055 * drive, .49 + .055 * drive, t));
  final overhead = high ? engage : 0.0;
  // Turn the back to the net on a deep backhand. Start the recovery
  // with the pelvis while the hitting shoulder is still loaded.
  final pivot = reverse ? ease(-.49, -.15, t) * (1 - ease(.015, .43, t)) : 0.0;
  final brace = rear ? ease(-.38, -.10, t) * (1 - ease(.02, .30, t)) : 0.0;
  final coil = rear ? ease(-.40, -.14, t) * (1 - ease(-.13, .07, t)) : 0.0;
  final reachUp = drive * ease(-.16, -.02, t) * (1 - ease(0, .135, t));
  final lunge = high || serve
      ? 0.0
      : engage * ((1.83 - contact.z) * .93).clamp(.32, 1.0);
  // Sink into the leading leg before a low pickup, then push back up.
  final scoop = serve || shot == Shot.smash
      ? 0.0
      : 1 - ease(1.0, 1.32, contact.z);
  final plant = scoop * engage * (1 - ease(.015, .25, t));
  // Ballistic rise with contact just after the apex. Compress on landing.
  final jump = power * max(0.0, .59 - 4.905 * pow(t + .014, 2));
  final airborne = jump / .59;
  // Plant both feet before takeoff. Fold both heels behind the hips,
  // then bring the racket foot forward only after the strings pass the cork.
  final jumpStance = smash
      ? ease(-preparationTime, -.432, t) * (1 - ease(.41, .61, t))
      : 0.0;
  final tuck = smash
      ? power * ease(-.347, -.105, t) * (1 - ease(.005, .295, t))
      : 0.0;
  final switchFeet = smash ? ease(-.025, .235, t) : 0.0;
  final arch = smash
      ? drive * ease(-.35, -.16, t) * (1 - ease(-.12, -.012, t))
      : 0.0;
  final squat =
      power *
      .19 *
      (ease(-preparationTime, -.44, t) * (1 - ease(-.44, -.36, t)) +
          ease(.333, .414, t) * (1 - ease(.414, .61, t)));
  final unwind = ease(-.175, -.008, t);
  final speed =
      min(1.0, velocity.length / 4.3) *
      (1 - max(engage, jumpStance)) *
      (1 - airborne);
  // Keep the near player slightly taller and narrower between strokes.
  // Release the stance before planting either foot for a shot.
  final waiting = blue
      ? (1 - speed) * (1 - serving) * (1 - max(engage, pivot))
      : 0.0;
  final baseWidth = .29 - .06 * waiting;
  final run = velocity.unit;
  final side = contact.x < -.15 ? -1 : 1;
  // Plant the outside foot and lean into a wide defensive block.
  final wide = high || serve ? 0.0 : ease(.48, 1.04, contact.x.abs()) * engage;
  final hipZ =
      .835 +
      .038 * waiting +
      .046 * serving +
      .012 * sin(clock * 3) +
      .045 * overhead +
      .035 * speed * sin(step).abs() -
      .027 * pump +
      .045 * cheer -
      .072 * braceStep -
      .2 * lunge -
      .075 * plant -
      .084 * coil -
      .045 * brace -
      squat +
      jump;
  final hips = P(
    (.065 * lunge + .15 * wide) * side - .09 * brace,
    .067 * lunge + .075 * plant + .085 * arch + .055 * wrongStep,
    hipZ,
  );
  // Sell the opposite corner with the eyes and chest. Keep the gaze
  // there slightly longer than the shoulders as the wrist reverses.
  final fake = slicing
      ? slice * ease(-.40, -.17, t) * (1 - ease(-.075, .045, t))
      : 0.0;
  final hipYaw = rear
      ? 2.26 * ease(-.49, -.18, t) * (1 - ease(-.025, .36, t))
      : reverse
      ? .81 * pivot
      : high
      ? .25 * fake -
            .64 * wind +
            .32 * hit +
            .55 * follow +
            airborne * (.53 * unwind - .18) +
            .27 * drive * wind * unwind
      : serve
      ? -.52 * serving - .19 * backswing
      : -.25 * side * engage;
  final strokeTurn = rear
      ? 2.48 * pivot + .44 * coil - .40 * follow
      : reverse
      ? 1.36 * pivot - .19 * follow
      : high
      ? .49 * fake -
            (1.05 + .21 * drive) * wind +
            (.13 + .23 * drive) * hit +
            (soft ? .43 : .88 + .19 * drive) * follow
      : serve
      ? -.39 * serving - .76 * backswing
      : -.19 * side * wind + .4 * side * hit + .46 * side * follow;
  final turn =
      strokeTurn +
      glance -
      .32 * cheer +
      bluffTurn +
      .24 * wrongStep * braceStep;
  final roll = rear
      ? -.15 * coil + .39 * ease(-.14, -.015, t) * (1 - ease(.01, .20, t))
      : high
      ? -(.14 + .12 * drive) * wind +
            (.34 + .13 * drive) * hit +
            .16 * follow +
            (smash ? .12 * reachUp : 0)
      : -.19 * lunge * side;
  final lean =
      .26 -
      (soft ? .11 : -.09) * show +
      .24 * wrongStep -
      .21 * cheer -
      (.42 + .18 * drive) * (high && !rear ? wind : 0) -
      (smash ? .24 : .17) * reachUp -
      .14 * arch +
      .32 * lunge +
      .13 * plant +
      (.26 + .22 * drive - .36 * scoop) * follow +
      squat * .7;
  final spine =
      P(
        (.12 * lunge + .38 * wide) * side -
            (high && !rear ? .16 * hit : 0) -
            .12 * reachUp -
            (rear ? .19 * pivot + .10 * coil : 0),
        sin(lean) - .22 * wide - .33 * coil - .11 * brace,
        cos(lean),
      ) +
      run * (.16 * speed);
  final chest = hips + spine.unit * .515;
  final across = P(cos(turn), sin(turn), tan(roll)).unit;
  final head =
      chest +
      P(
        .028 * lunge * side -
            .047 * reachUp -
            .058 * pivot -
            .065 * sin(watchYaw),
        .075 + .06 * lunge - .08 * overhead,
        .225 - .043 * lunge,
      );
  final feet = <P>[];
  for (final s in [-1, 1]) {
    final hip = hips + P(s * .098, 0).yaw(hipYaw);
    final gait = step + (s == 1 ? 0 : pi);
    final lift = max(0.0, sin(gait));
    final scissor = (high && !rear
        ? -.28 * wind + .11 * hit + .26 * follow
        : 0.0);
    final lead = s == side;
    var ankle = P(
      s *
          (baseWidth -
              .1 * overhead -
              .095 * lunge -
              .119 * serving +
              (lead ? .34 * wide : 0)),
      s *
              (.086 +
                  scissor -
                  .325 * serving +
                  airborne * (.36 * ease(-.15, .09, t) - .21)) +
          (lead ? .48 : -.56) * lunge +
          (lead ? .14 : -.06) * plant,
      .066 +
          jump +
          airborne * (s == 1 ? .205 - .13 * unwind : .09 + .15 * unwind),
    );
    var footYaw = hipYaw;
    if (smash) {
      final stagger = -.115 * (1 - switchFeet) + .20 * switchFeet;
      final stride = stagger * (1 - .38 * tuck);
      ankle = ankle.mix(
        P(
          s * (.233 - .052 * tuck),
          s * stride - .385 * tuck,
          .066 + jump + (.224 - .024 * s) * tuck + .035 * airborne,
        ),
        jumpStance,
      );
      footYaw = footYaw * .52;
    } else if (rear) {
      // Stagger the two steps so the racket foot plants through impact.
      final racketFoot = s == 1;
      final stepTime = t + (racketFoot ? -.06 : .06);
      final swivel =
          ease(-.46, -.17, stepTime) * (1 - ease(.03, .35, stepTime));
      footYaw = (racketFoot ? 2.58 : 1.82) * swivel;
      final stance = racketFoot
          ? const P(-.405, .096, .066)
          : const P(.25, -.20, .066);
      // Step around the planted leg rather than crossing through it.
      ankle =
          ankle.mix(stance, swivel) +
          P(0, racketFoot ? .28 : -.21, .11) * sin(pi * swivel);
    } else if (reverse) {
      // The racket leg crosses toward the left forecourt. The other leg
      // trails behind and supports the push back toward centre.
      final front = s == 1;
      final stepTime = t + (front ? -.045 : .045);
      final stepIn =
          ease(-.45, -.13, stepTime) * (1 - ease(.05, .40, stepTime));
      final stance = front
          ? P(-.22 - .32 * wide, .52 + .15 * plant, .066)
          : const P(.25, -.47, .066);
      ankle =
          P(baseWidth * s, .086 * s, .066).mix(stance, stepIn) +
          up * ((front ? .105 : .055) * sin(pi * stepIn));
      footYaw = (front ? .98 : .66) * stepIn;
    }
    ankle =
        ankle + run * (-.33 * cos(gait) * speed) + up * (.194 * lift * speed);
    final delta = ankle - hip;
    if (delta.length > .873) {
      final reach = sqrt(max(0.0, .873 * .873 - delta.z * delta.z));
      ankle = hip + delta.flat.unit * reach + up * delta.z;
    }
    final knee = hinge(
      hip,
      ankle,
      P(
            s * (.38 - .16 * waiting),
            1,
            .14,
          ).yaw(reverse ? footYaw : hipYaw * .55) +
          run * (.45 * speed),
      .44,
      .435,
    );
    feet.add(ankle);
    body.leg(
      hip,
      knee,
      ankle,
      s,
      1,
      pitch: .85 * tuck,
      heading: reverse && !rear
          ? footYaw
          : -(s == 1 ? .48 : .15) * serving +
                footYaw * (rear ? .93 : .48) +
                (lead ? -.22 : .58) * side * lunge,
    );
  }
  body.torso(
    hips,
    chest,
    head,
    1,
    -turn / 3,
    hipYaw: hipYaw,
    roll: roll,
    look:
        overhead * (.42 - .49 * follow) -
        .17 * lunge +
        watchPitch +
        .18 * cheer -
        .26 * pump,
    headYaw: slicing
        ? .66 * slice * engage * (1 - ease(.025, .20, t))
        : rear
        ? 1.16 * pivot + .47 * coil
        : .58 * pivot + watchYaw - .22 * cheer,
  );
  final left = chest - across * .202;
  final balance = left + P(-.31, .31, -.23);
  final guide =
      left +
      (smash
          ? const P(-.09, .255, .50)
          : high
          ? const P(.04, .35, .45)
          : const P(-.33, -.28, -.07));
  var offHand = balance
      .mix(guide, wind)
      .mix(
        left + (high ? const P(.13, .31, -.32) : const P(-.45, -.29, -.13)),
        max(hit, follow),
      );
  if (reverse) {
    offHand =
        left +
        P(-.31 - .12 * pivot, .31 - .23 * pivot, -.23 + .10 * coil).yaw(turn);
  } else if (smash || slicing) {
    offHand = offHand.mix(left + const P(.14, .22, -.31), reachUp);
  }
  if (serve) {
    final retract = ease(-serveDuration, .018, t);
    offHand = balance.mix(
      holdingHand.mix(left + const P(-.23, .28, -.08), retract),
      serving,
    );
  }
  if (cheer > 0) {
    offHand =
        offHand.mix(left + const P(-.18, .16, .49), cheer) +
        const P(-.075, .055, -.21) * pump;
  }
  offHand =
      offHand +
      P(
        -.12 * braceStep,
        .055 * show,
        .16 * show * (soft ? 1 : -1) + .10 * braceStep,
      );
  body.arm(
    left,
    hinge(
      left,
      offHand,
      const P(-1, -.32, -.75).yaw(reverse ? turn : 0),
      .309,
      .269,
    ),
    offHand,
    1,
    side: -1,
  );

  final shoulder = chest + across * .202;
  final ready = shoulder + P(.13, .397, -.18 + .05 * speed * cos(step));
  final loading =
      shoulder +
      (smash
          ? P(.225, -.24, .34 + .072 * arch)
          : high
          ? const P(.29, -.31, .345)
          : P(.22 * side, .27, -.25));
  final finish =
      chest +
      (high
          ? P(
              soft ? -.055 : -.27 - .09 * drive,
              .415,
              soft ? .03 : -.29 - .10 * drive,
            )
          : P(-.1 * side, .49, soft ? -.025 : .145));
  final delta = contact - shoulder;
  // The wrist, racket and contact form a triangle. Preserve the shaft
  // length while bringing the strings to the contact point.
  final reach = high ? .577 : (delta.length * .76).clamp(.39, .582);
  final strike = hinge(
    shoulder,
    contact,
    reverse
        ? const P(.48, .71, -.40)
        : high
        ? const P(.83, -.45, .23)
        : P(.95 * side, .37, -.34),
    reach,
    gripToCenter,
  );
  final snap =
      ease(high ? -.105 + .025 * drive : -.12, 0, t) *
      (1 - ease(0, soft ? .185 : .15 - .045 * drive, t));
  var wrist = ready.mix(loading, wind).mix(finish, follow).mix(strike, snap);
  if (rear) {
    // Carry the grip around with the shoulder. Lead with the elbow, then
    // extend the forearm and brake outside the face after the strike.
    final load = shoulder + const P(.08, .39, .02).yaw(turn);
    final cocked = shoulder + const P(-.38, -.06, .24);
    final exit = shoulder + const P(-.32, .41, .17);
    wrist = ready
        .mix(load, pivot)
        .mix(cocked, ease(-.18, -.065, t))
        .mix(strike, ease(-.075, 0, t))
        .mix(exit, ease(0, .11, t))
        .mix(ready, ease(.12, .46, t));
  } else if (reverse) {
    final load = shoulder + const P(.08, .36, .01);
    final end = shoulder + const P(-.22, .47, .07);
    wrist = ready.mix(load, pivot).mix(end, follow).mix(strike, snap);
  }
  // Bring the elbow forward while the hand stays behind the shoulder.
  // Interpolate direction and reach separately so the arm stays long
  // through impact instead of folding back towards the face.
  final leadElbow = smash
      ? ease(-.19, -.075, t) * (1 - ease(-.04, .065, t))
      : 0.0;
  if (smash) {
    final cocked = ready
        .mix(loading, ease(-.43, -.19, t))
        .mix(shoulder + const P(.17, -.208, .33), ease(-.19, -.085, t));
    final extend = ease(-.091, -.004, t);
    final sweep = ease(.034, .176, t);
    final impactArm = strike - shoulder;
    final out = const P(.035, .96, .31).mix((finish - shoulder).unit, sweep);
    final arc = (cocked - shoulder).unit
        .mix(impactArm.unit, extend)
        .mix(out, sin(.5 * pi * (t / .065).clamp(.0, 1.0)));
    final length = (cocked - shoulder).length;
    final radius = length + (impactArm.length - length) * extend - .064 * sweep;
    wrist = (shoulder + arc.unit * radius).mix(ready, ease(.19, .51, t));
  }
  // Move the string bed through contact on a rising arc. Start below the
  // cork, leave the face open, and carry a clear higher than a net shot.
  final lift = scoop * ease(-.32, -.12, t) * (1 - ease(.15, .42, t));
  var pickup = contact;
  if (lift > 0) {
    final rise = sin(pi * .5 * (t / .16).clamp(-1.0, 1.0));
    final height = soft
        ? .33
        : shot == Shot.clear
        ? .56
        : .41;
    final dz = rise * (rise < 0 ? min(height, contact.z - .17) : height);
    pickup =
        contact + P(-.12 * side * rise, .14 * rise - .09 * rise * rise, dz);
    final grip = hinge(
      shoulder,
      pickup,
      P(reverse ? .72 : .72 * side, -.25, .12),
      ((pickup - shoulder).length * .76).clamp(.39, .577),
      gripToCenter,
    );
    wrist = wrist.mix(grip, lift);
  }
  final serveGrip = servePoint + const P(.23, -.415, .211).unit * gripToCenter;
  if (serve) {
    final grip =
        const P(.534, -.182, 1.07).mix(serveGrip, 1 - backswing) -
        up * (.137 * sin(pi * backswing));
    wrist = ready.mix(
      grip.mix(shoulder + const P(.085, .455, .06), ease(0, .18, t)),
      serving,
    );
  }
  // Give a little at the wrist on a fast block, then release the face.
  // Zero displacement at contact keeps the string bed on the cork.
  final recoil = t > 0 && t < .14
      ? impact * sin(pi * t / .14) * (1 - t / .14)
      : 0.0;
  if (recoil > 0) wrist = wrist + const P(0, -.09, -.033) * recoil;
  // Show a smash preparation, hold the elbow high, then brush across
  // the cork. Both paths meet the ordinary contact solution at t = 0.
  if (slicing) {
    final hold = ease(-.32, -.15, t) * (1 - ease(-.068, 0, t));
    final extend = ease(0, .048, t) * (1 - ease(.048, .125, t));
    final sweep = ease(.028, .155, t) * (1 - ease(.17, .46, t));
    wrist = wrist
        .mix(shoulder + P(.27 - .12 * fake, -.15, .418), hold)
        .mix(shoulder + const P(.08, .43, .35), extend)
        .mix(shoulder + P(-.38 * slice, .36, -.18), sweep);
  }
  // The first beat stops short of the cork. A drop brakes a full swing,
  // a clear presents a soft face before the late forearm acceleration.
  final disguise =
      amplitude * ease(0, .28, phase) * (1 - ease(.11, soft ? .32 : .37, time));
  final releaseBeat = soft ? ease(.72, 1, phase) : ease(.82, 1, phase);
  final carry = ease(0, soft ? .115 : .09, time);
  if (deceptive) {
    final sign = reverse ? -1.0 : 1.0;
    final draw =
        shoulder + P(.28 * sign, high ? -.26 : -.13, high ? .24 : -.34);
    // Check the first swing short of contact. Hold the grip back for a
    // visible pause, then either cushion the cork or flick through it.
    final offered = strike + P(.055 * sign, -.085, high ? -.085 : .065);
    final pulled = offered + P(.07 * sign, -.15, high ? -.075 : -.09);
    final first = soft
        ? draw.mix(offered, ease(.22, .46, phase)).mix(pulled, check)
        : offered.mix(pulled, reload);
    final exit = soft
        ? strike + const P(0, .055, -.038)
        : shoulder + P(-.07 * sign, .49, high ? -.18 : .25);
    wrist = wrist.mix(
      first.mix(strike, releaseBeat).mix(exit, carry),
      disguise,
    );
  }
  wrist = wrist.mix(shoulder + const P(.22, .20, -.44), cheer);
  final arm = wrist - shoulder;
  wrist = shoulder + arm.unit * arm.length.clamp(.145, .583);
  final pole = const P(
    .88,
    -.52,
    -.82,
  ).mix(const P(1, -.46, -.16), overhead).yaw(reverse ? turn : 0);
  final elbow = hinge(
    shoulder,
    wrist,
    pole.mix(const P(.43, .94, .23), leadElbow),
    .313,
    .272,
  );
  body.arm(shoulder, elbow, wrist, 1);
  final cock = high
      ? P(-.19 + .71 * drive, -.82, .55 - .27 * drive)
      : P(.48 * side, .68, -.35);
  final trail = high
      ? P(-.73, .54, soft ? -.03 : -.77)
      : P(-.62 * side, .68, .42);
  // Keep the racket loaded behind the elbow until the last wrist rotation.
  final lag = drive * ease(-.21, -.12, t) * (1 - ease(-.06, 0, t));
  final direction = const P(
    .41,
    .45,
    .81,
  ).mix(cock, max(wind, lag)).mix(trail, follow);
  final release =
      ease(high ? -.069 + .016 * drive : -.097, 0, t) *
      (1 - ease(0, soft ? .17 : .125 - .042 * drive, t));
  var shaft = direction.mix((contact - wrist).unit, release).unit;
  if (rear) {
    // The head trails the hand until forearm rotation brings the strings up.
    final loaded = const P(-.68, .34, .63).yaw(turn);
    final whip = const P(
      -.85,
      -.50,
      .15,
    ).mix(const P(-.93, .06, .38), ease(-.075, -.035, t));
    final rest = const P(.41, .45, .81);
    shaft = rest
        .mix(loaded, pivot)
        .mix(whip, ease(-.18, -.068, t))
        .mix((contact - wrist).unit, ease(-.051, 0, t))
        .mix(const P(-.46, .81, .34), ease(0, .08, t))
        .mix(const P(-.72, .62, -.21), ease(.08, .18, t))
        .mix(rest, ease(.18, .45, t))
        .unit;
  } else if (reverse) {
    const loaded = P(.36, .43, .77);
    final flick = loaded.mix(const P(-.93, .31, .16), ease(-.105, -.035, t));
    const exit = P(-.45, .77, .42);
    shaft = const P(.41, .45, .81)
        .mix(flick, pivot)
        .mix(exit, follow)
        .mix((contact - wrist).unit, release)
        .unit;
  }
  if (smash) {
    // Drop the head behind the upper arm, then accelerate through the
    // contact tangent. Keep the racket moving after the cork has left.
    const rest = P(.41, .45, .81);
    final load = rest
        .mix(const P(.08, -.76, .64), ease(-.42, -.20, t))
        .mix(const P(.15, -.94, -.32), ease(-.19, -.074, t));
    final axis = (contact - strike).unit;
    final swing = t < 0
        ? 1 - cos(.5 * pi * ((t + .068) / .068).clamp(.0, 1.0))
        : sin(.5 * pi * (t / .052).clamp(.0, 1.0));
    shaft =
        (t < 0
                ? load.mix(axis, swing)
                : axis.mix(const P(-.20, .90, -.38), swing))
            .mix(const P(-.72, .25, -.65), ease(.043, .145, t))
            .mix(const P(-.18, .96, -.12), ease(.17, .335, t))
            .mix(rest, ease(.30, .50, t))
            .unit;
  }
  if (slicing) {
    final bluff = ease(-.21, -.095, t) * (1 - ease(-.062, 0, t));
    shaft = shaft.mix(P(-.69 * slice, -.64, .39), bluff).unit;
    final brush = ease(0, .068, t) * (1 - ease(.14, .36, t));
    final rollOver = ease(.035, .18, t);
    shaft = shaft.mix(P(-.74 * slice, .69, .24 - .83 * rollOver), brush).unit;
  }
  if (lift > 0) shaft = shaft.mix((pickup - wrist).unit, lift).unit;
  if (deceptive) {
    final sign = reverse ? -1.0 : 1.0;
    final cocked = P(.52 * sign, -.68, high ? .45 : -.42);
    final offered = P(.42 * sign, .78, high ? .45 : -.27);
    final first = soft
        ? cocked
              .mix(offered, ease(.25, .46, phase))
              .mix(P(.78 * sign, .42, high ? .32 : -.39), check)
        : offered.mix(P(.82 * sign, -.25, high ? .38 : -.54), reload);
    final axis = (contact - strike).unit;
    final exit = soft
        ? axis + const P(0, .12, -.04)
        : P(-.36 * sign, .68, high ? -.64 : .85);
    shaft = shaft
        .mix(
          first
              .mix(axis, releaseBeat)
              .mix(exit, ease(0, soft ? .13 : .068, time))
              .unit,
          disguise,
        )
        .unit;
  }
  if (serve) {
    final swing = ease(-serveDuration, 0, t);
    final aim =
        const P(.71, -.46, -.54).mix((servePoint - serveGrip).unit, swing) -
        up * (.57 * sin(pi * swing));
    shaft = shaft
        .mix(aim.unit.mix(const P(-.34, .74, .6), ease(0, .18, t)), serving)
        .unit;
  }
  if (recoil > 0) shaft = (shaft + const P(0, -.18, .08) * recoil).unit;
  if (cheer > 0) {
    shaft = shaft.mix(const P(.59, .62, -.51), cheer).unit;
  }
  final tip = wrist + shaft * gripToCenter;
  final normal = const P(.34, 1, .14).mix(
    const P(
      -.31,
      .84,
      .53,
    ).mix(P(.51, .88, soft ? .14 : .48), ease(-.14, 0, t)),
    serving,
  );
  final openFace = P(0, .52 + .42 * ease(0, .16, t), 1);
  final cut = slicing ? ease(-.08, 0, t) * (1 - ease(.06, .25, t)) : 0.0;
  // Rotate the string bed from edge-on to square, then turn it over.
  final face = smash
      ? normal
            .mix(const P(1, .08, 0), ease(-.34, -.12, t))
            .mix(const P(0, 1, -.32), ease(-.046, 0, t))
            .mix(const P(-.78, .12, -.61), ease(0, .077, t))
            .mix(normal, ease(.16, .48, t))
      : normal;
  body.racket(
    wrist,
    tip,
    face.mix(openFace, lift).mix(P(.84 * slice, .72, .09), cut),
  );
  if (serve && t < 0) body.heldShuttle(serviceCork(t));
  return Motion(body, wrist, tip, feet);
}
