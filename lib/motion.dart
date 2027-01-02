import 'dart:math';
import 'model.dart';
import 'equipment.dart';

const preparationTime = .54;
const smashRise = .65;

enum Shot { clear, drop, smash, drive }

double ease(double start, double end, double t) {
  final x = ((t - start) / (end - start)).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

// Solve the hinge in the plane selected by the knee/elbow pole.
P hinge(P root, P end, P pole, double upper, double lower) {
  final v = end - root, axis = v.length > 1e-8 ? v.unit : const P(0, 1, 0);
  final dist = v.length.clamp(
    (upper - lower).abs() + .001,
    upper + lower - .001,
  );
  final along = (upper * upper - lower * lower + dist * dist) / (2 * dist);
  final offset = sqrt(max(0.0, upper * upper - along * along));
  final bend = pole - axis * pole.dot(axis);
  // A straight-on feed may align the hinge pole with the limb.
  final tangent = bend.length > 1e-8
      ? bend.unit
      : axis.cross(axis.z.abs() < .9 ? Body.up : const P(1, 0)).unit;
  return root + axis * along + tangent * offset;
}

// The hand must stay on the thumb end of the grip. A forearm and
// shaft folding back over each other shorten the elbow-to-strings span.
// Solve that span first, then put the grip back on the same string target.
const _upperArm = .313;
const _forearm = .272;
// Elbow-to-string distance for a given angle between forearm and shaft.
double _spanAtCosine(double cosine) => sqrt(
  _forearm * _forearm +
      gripToCenter * gripToCenter +
      2 * _forearm * gripToCenter * cosine,
);
final _minSpan = _spanAtCosine(.26);
final _extendedSpan = _spanAtCosine(cos(10 * pi / 180));

(P, P, P) _fitGrip(P shoulder, P elbow, P hand, P shaft, double extension) {
  final target = hand + shaft * gripToCenter;
  final span = (target - elbow).length;
  // Leave some wrist angle even at full reach. The elbow leads the
  // high backhand, then the forearm and grip open up as a single lever.
  final limit = _minSpan + (_extendedSpan - _minSpan) * extension;
  if (span >= limit) return (elbow, hand, shaft);
  final reach = target - shoulder;
  // An inside feed can be closer than even a fully folded upper arm
  // allows. Keep the racket outside the body on the same line.
  final aim = reach.length > .0001 ? reach.unit : const P(0, 1, 0);
  final tip = shoulder + aim * max(reach.length, _minSpan - _upperArm + .002);
  final distance = min(limit, (tip - shoulder).length + _upperArm - .002);
  final joint = hinge(shoulder, tip, elbow - shoulder, _upperArm, distance);
  final grip = hinge(joint, tip, hand - joint, _forearm, gripToCenter);
  return (joint, grip, (tip - grip).unit);
}

// Metres per step in the athlete's frame. One full cycle is two steps.
double strideLength(double pace) => .72 + .82 * ease(1, 8, pace);

class Motion {
  final Body body;
  final P hand, tip, head;
  final List<P> feet;
  Motion(this.body, this.hand, this.tip, this.feet, this.head);
}

/// [m] as tall as its athlete is, and moved by [shift].
Motion _grown(Motion m, double tall, P shift) {
  m.body.tall = tall;
  final p = m.body.points.raw;
  for (int i = 0; i < 3 * m.body.points.length; i += 3) {
    p[i] = p[i] * tall + shift.x;
    p[i + 1] = p[i + 1] * tall + shift.y;
    p[i + 2] = p[i + 2] * tall + shift.z;
  }
  P at(P v) => v * tall + shift;
  if (m.body.offeredHand case final hand?) {
    m.body.offeredHand = (
      wrist: at(hand.wrist),
      axis: hand.axis,
      curl: hand.curl,
    );
  }
  return Motion(m.body, at(m.hand), at(m.tip), [
    for (final foot in m.feet) at(foot),
  ], at(m.head));
}

/// An athlete standing for a picture: upright, feet apart, arms loose at the
/// sides and the racket in hand.
Body standing({
  required bool blue,
  Mood mood = Mood.calm,
  bool woman = false,
  Outfit? outfit,
  int lookId = 0,
}) => pose(
  blue: blue,
  woman: woman,
  lookId: lookId,
  outfit: outfit,
  time: 1,
  contact: const P(0, 0),
  shot: Shot.clear,
  detail: true,
  stand: 1,
  mood: mood,
).body;

// Coordinates are in metres in a right-handed player's local frame.
// Time is in seconds relative to shuttle contact.
typedef FarewellPose = ({
  double blend,
  bool leftHanded,
  double transfer,
  double reach,
  P palm,
  P handAxis,
  double greeting,
  double bend,
  double look,
  double glance,
  double salute,
  double pump,
});

Motion pose({
  FarewellPose? farewell,
  required bool blue,
  required double time,
  required P contact,
  required Shot shot,
  P velocity = const P(0, 0),
  double step = 0,
  double? splitTime,
  double clock = 0,
  bool serve = false,
  bool backhand = false,
  bool blockingSmash = false,
  double? jumpWeight,
  double slice = 0,
  bool reverseSlice = false,
  double impact = 0,
  double defense = 0,
  double receive = 0,
  double watchYaw = 0,
  double watchPitch = 0,
  double celebration = 0,
  double pointTime = 0,
  double beat = 0,
  bool jumpClear = false,
  double wrongStep = 0,
  bool detail = false,
  bool distant = false,
  bool buildMesh = true,
  bool woman = false,
  bool alternate = false,
  Outfit? outfit,
  int lookId = 0,
  double stand = 0,
  // The height a stroke is chosen by, where it is not that of the contact.
  double? level,
  Mood mood = Mood.calm,
}) {
  const up = Body.up;
  final body = Body(
    blue,
    detail: detail,
    distant: distant,
    woman: woman,
    alternate: alternate,
    outfit: outfit,
    lookId: lookId,
    mood: mood,
  );
  // Contact forecasts need the joints and racket tip, but no vertices. They
  // go by one standard athlete; only what is drawn is as tall as its look.
  final mesh = buildMesh ? body : null;
  final tall = mesh == null ? 1.0 : body.look.size;
  final asked = contact, height = level ?? contact.z;
  contact = contact * (1 / tall);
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
  final relaxed = farewell?.blend ?? 0.0;
  final salute = farewell?.salute ?? 0.0;
  final fist = farewell?.pump ?? 0.0;
  final glance = watchYaw * .36;
  final serving = serve ? 1 - ease(.06, .45, t) : 0.0;
  final drawServe = serve
      ? ease(-serveDuration, -.08, t) * (1 - ease(-.08, 0, t))
      : 0.0;
  final pushServe = serve ? ease(-.08, .08, t) * serving : 0.0;
  final high = height > 1.85 && !serve;
  final smash = high && shot == Shot.smash;
  final disguised = slice != 0 && high;
  final slicing = disguised && shot == Shot.drop;
  final brushSide = reverseSlice ? -slice : slice;
  final punch = disguised && shot == Shot.clear;
  final noLook = disguised && shot == Shot.drive;
  final reverse = backhand && !serve && shot != Shot.smash;
  final rear = reverse && high;
  // The support foot pivots first. Keep the racket foot down until
  // after the forearm releases, then turn back toward the net.
  final plantTurn = rear
      ? ease(-.345, -.09, t) * (1 - ease(.075, .295, t))
      : 0.0;
  final supportTurn = rear
      ? ease(-.515, -.345, t) * (1 - ease(.295, .485, t))
      : 0.0;
  final shoulderTurn = rear
      ? ease(-.47, -.155, t) * (1 - ease(.085, .45, t))
      : 0.0;
  final unwindBackhand = shoulderTurn * ease(-.115, .105, t);
  final soft = shot == Shot.drop;
  final deceptive = beat > 0 && !serve && (soft || shot == Shot.clear);
  final highDrop = deceptive && high && soft;
  final jumpFeint = smash && beat > 0;
  final phase = deceptive ? (1 + time / beat).clamp(.0, 1.0) : .0;
  // A late second tap has room for a smaller check of the wrist.
  final amplitude = ease(.055, .25, beat);
  final show = amplitude * ease(0, .29, phase) * (1 - ease(.72, 1, phase));
  final check = highDrop ? ease(.34, .62, phase) : ease(.46, .61, phase);
  final reload = rear ? ease(.46, .62, phase) : ease(.62, .81, phase);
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
  // A close block needs a lateral base, not a full crossover lunge.
  // Keep the same stroke through the rebound after possession changes.
  final parry = blockingSmash && !high && !serve && !deceptive;
  final underhand =
      !serve &&
      !high &&
      !deceptive &&
      (parry || reverse || (!blue && height < 1.32));
  // A forecourt pickup is a reaching step, distinct from a body block.
  final forehandLift = underhand && !parry && !reverse;
  final reachStep = forehandLift
      ? ease(-.38, -.105, t) * (1 - ease(.155, .46, t))
      : 0.0;
  final stretch = parry ? ease(.70, 1.19, contact.flat.length) : 1.0;
  final lungeScale = .22 + .78 * stretch;
  final lunge = high || serve
      ? 0.0
      : lungeScale * engage * ((1.83 - contact.z) * .93).clamp(.32, 1.0);
  // Sink into the leading leg before a low pickup, then push back up.
  final scoop = serve || shot == Shot.smash
      ? 0.0
      : 1 - ease(1.0, 1.32, contact.z);
  final plant =
      lungeScale *
      scoop *
      engage *
      (1 - (forehandLift ? ease(.055, .305, t) : ease(.015, .25, t)));
  // Ballistic rise with contact just after the apex. Compress on landing.
  final peak = smash ? smashRise : .59;
  // Speed up only the descent and leg recovery, keeping racket timing fixed.
  final legTime = smash && t > 0 ? t * 1.10 : t;
  final jump = power * max(0.0, peak - 4.905 * pow(legTime + .014, 2));
  final airborne = jump / peak;
  // Plant both feet before takeoff. Fold both heels behind the hips,
  // then bring the racket foot forward only after the strings pass the cork.
  final jumpStance = smash
      ? ease(-preparationTime, -.432, t) * (1 - ease(.41, .61, legTime))
      : 0.0;
  final tuck = smash
      ? power * ease(-.36, -.128, t) * (1 - ease(.038, .325, legTime))
      : 0.0;
  final switchFeet = smash ? ease(-.095, .205, legTime) : 0.0;
  final arch = smash
      ? drive * ease(-.36, -.185, t) * (1 - ease(-.105, 0, t))
      : 0.0;
  final squat =
      power *
      .19 *
      (ease(-preparationTime, -.44, t) * (1 - ease(-.44, -.378, t)) +
          ease(.35, .414, legTime) * (1 - ease(.414, .61, legTime)));
  final unwind = ease(-.175, -.008, t);
  // Let the last approach step finish under the stroke preparation.
  // The stroke itself still owns the plant, takeoff and landing.
  final pace = velocity.length;
  final footLock = max(max(engage, jumpStance), max(plantTurn, reachStep));
  final speed =
      ease(.12, 3.45 - 1.83 * relaxed, pace) * (1 - footLock) * (1 - serving);
  final run = velocity.flat.unit;
  final lateral = ease(.52, .94, run.x.abs());
  final sprint = ease(3.7, 6.6, pace);
  final retreat = ease(.1, .85, -run.y);
  // Open the hips on a long crossing step, keeping the chest nearer the net.
  // Retreat side-on. In the rear corners use a compact chasse instead
  // of crossing the feet while tracking the incoming shuttle.
  final corner = retreat * ease(.10, .52, run.x.abs());
  final travelTurn =
      -run.x * (.29 + .82 * sprint + .56 * corner) -
      .52 * retreat * (1 - ease(.04, .42, run.x.abs()));
  final shuffle = max(corner, lateral * (1 - sprint));
  final stride = strideLength(pace) / tall;
  // Walking, a foot stays down until the other one lands.
  final halfPlant =
      min(.42, stride * (.39 + .09 * relaxed)) * (1 - .38 * shuffle);
  final swing = 1 - halfPlant / stride;
  final rhythm = sin(step - pi * swing);
  final travelYaw = speed * travelTurn;
  final reaction = splitTime ?? 1.0;
  final hop = sin(pi * (reaction / .105).clamp(0.0, 1.0)) * (1 - footLock);
  final sink =
      ease(.055, .135, reaction) *
      (1 - ease(.135, .265, reaction)) *
      (1 - footLock);
  // Keep the near player slightly taller and narrower between strokes.
  // Release the stance before planting either foot for a shot.
  final waiting = blue
      ? (1 - speed) * (1 - serving) * (1 - max(engage, pivot))
      : 0.0;
  final baseWidth = .29 - .06 * waiting;

  // Keep the swing on the chosen side as the runner passes the intercept.
  final side = reverse || contact.x < -.15 ? -1 : 1;
  // Plant the outside foot and lean into a wide defensive block.
  final wide = high || serve ? 0.0 : ease(.48, 1.04, contact.x.abs()) * engage;
  // Carry the racket in front between strokes. Release the guard before
  // contact so the strike solver still owns the wrist and the string bed.
  final guard = (1 - max(engage, pivot)) * (1 - serving) * (1 - cheer);
  final block = defense * guard;
  // Between strokes an athlete carries the back straight and the head over
  // the shoulders. The strokes themselves, and every forecast, keep theirs.
  final proud = mesh == null
      ? 0.0
      : (1 - max(max(engage, pivot), max(jumpStance, reachStep))) *
            (1 - .5 * serving) *
            (1 - relaxed) *
            (1 - .55 * block);
  // Load the non-racket leg until the server strikes, then unweight
  // the feet briefly as the stance opens into the first running step.
  final receiving = receive * guard;
  final split = 4 * receiving * (1 - receiving) * (1 - speed);
  // Transfer weight over the planted leg for a wide backhand instead
  // of bending the wrist or extending the arm past its physical reach.
  final shift = reverse
      ? ease(.54, .97, -contact.x) * engage * ease(1.4, 1.83, contact.z)
      : 0.0;
  final greeted = farewell?.greeting ?? 0.0;
  final tallWalk = relaxed * (1 - max(greeted, farewell?.bend ?? 0.0));
  final hipZ =
      .835 +
      .052 * relaxed +
      // Off the court they walk tall, on nearly straight legs,
      // tallest as they pass over the standing foot.
      tallWalk * (.030 + speed * (.030 + .029 * (1 - rhythm * rhythm))) -
      .055 * block -
      (parry ? .095 * engage : 0) -
      (.026 + .038 * waiting) * receiving +
      .032 * split +
      .038 * waiting +
      .018 * proud +
      .045 * serving +
      .012 * sin(clock * 3) +
      .045 * overhead +
      (rear ? .025 : .068) * shift +
      .035 * plantTurn * ease(-.09, 0, t) * (1 - ease(.005, .155, t)) +
      .030 * hop -
      .052 * sink -
      speed * (.045 + .029 * rhythm * rhythm) -
      .027 * pump +
      .045 * cheer -
      .072 * braceStep -
      .2 * lunge -
      .075 * plant -
      .084 * coil -
      .045 * brace -
      squat +
      jump;
  final pickupBend = farewell?.bend ?? 0.0;
  final hips = P(
    (.065 * lunge + .15 * wide) * side -
        .09 * brace -
        (rear ? .215 : .09) * shift +
        .085 * (supportTurn - plantTurn),
    .075 * receiving +
        .055 * serving +
        .067 * lunge +
        .075 * plant -
        .048 * reachStep +
        .115 * arch +
        .055 * wrongStep,
    hipZ - .16 * pickupBend,
  ).mix(const P(0, 0, .930), stand);
  // Sell the opposite corner with the eyes and chest. Keep the gaze
  // there slightly longer than the shoulders as the wrist reverses.
  final fake = slicing
      ? slice *
            ease(-.44, -.18, t) *
            (1 - ease(-.075, .045, t)) *
            (1 + .38 * (1 - ease(-.085, 0, t)))
      : 0.0;
  final strokeHip = forehandLift
      ? .26 * reachStep
      : rear
      ? 2.14 * ease(-.49, -.14, t) * (1 - ease(.055, .41, t))
      : reverse
      ? .81 * pivot * lungeScale
      : high
      ? .25 * fake -
            .64 * wind +
            .32 * hit +
            .55 * follow +
            airborne * (.53 * unwind - .18) +
            .27 * drive * wind * unwind
      : serve
      ? .28 * serving
      : -.25 * side * engage;
  final hipYaw = strokeHip - .38 * receiving + travelYaw;
  final strokeTurn = forehandLift
      ? (.04 + .33 * ease(-.12, .19, t)) * reachStep
      : rear
      ? 2.81 * shoulderTurn - .88 * unwindBackhand
      : reverse
      ? (1.36 * pivot - .19 * follow) * lungeScale
      : high
      ? .49 * fake -
            (1.05 + .21 * drive) * wind +
            (.13 + .23 * drive) * hit +
            (soft ? .43 : .88 + .19 * drive) * follow
      : serve
      ? .09 * serving - .085 * drawServe + .13 * pushServe
      : -.19 * side * wind + .4 * side * hit + .46 * side * follow;
  final turn =
      strokeTurn -
      .16 * arch +
      .38 * travelYaw +
      .14 * guard +
      .18 * fist -
      .35 * receiving +
      glance -
      .32 * cheer +
      bluffTurn +
      .24 * wrongStep * braceStep;
  final roll = rear
      ? -.19 * coil + .48 * ease(-.14, -.012, t) * (1 - ease(.025, .22, t))
      : high
      ? -(.14 + .12 * drive) * wind +
            (.34 + .13 * drive) * hit +
            .16 * follow +
            (smash ? .12 * reachUp : 0)
      : -.19 * lunge * side;
  final lean =
      .26 -
      .27 * relaxed -
      (.19 + .10 * receiving) * proud +
      .61 * pickupBend +
      .19 * greeted -
      .12 * salute +
      .09 * block +
      .27 * receiving -
      (soft ? .11 : -.09) * show +
      .24 * wrongStep -
      .21 * cheer -
      (.42 + .18 * drive) * (high && !rear ? wind : 0) -
      (smash ? .24 : .17) * reachUp -
      .22 * arch +
      .32 * lunge +
      .13 * plant -
      .135 * reachStep +
      (.26 + .22 * drive - .36 * scoop) * follow * lungeScale * (1 - serving) +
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
      run * ((.24 - .19 * relaxed - .08 * proud) * speed);
  // Only the relaxed studio stance changes. Keep the court skeleton and
  // contact forecasts independent of the selected appearance.
  final fit = stand == 0 ? 0.0 : body.look.feminine * stand;
  final chest =
      hips +
      spine.mix(P(0, -.035 + .025 * fit, 1), stand).unit * (.515 - .015 * fit);
  final across = P(
    cos(turn),
    sin(turn),
    tan(roll),
  ).unit.mix(const P(1, 0), stand).unit;
  final head =
      chest +
      P(
        .028 * lunge * side -
            .047 * reachUp -
            .058 * pivot -
            .065 * sin(watchYaw),
        .075 + .06 * lunge - .08 * overhead - .040 * max(proud, tallWalk),
        .213 - .043 * lunge,
      ).mix(P(0, .036 - .010 * fit, .212 - .010 * fit), stand);
  final feet = <P>[];
  for (final s in [-1, 1]) {
    final hip = hips + P(s * .098, 0).yaw(hipYaw);
    var rollFoot = 0.0;
    var travelHeading = 0.0;
    final scissor = (high && !rear
        ? -.28 * wind + .11 * hit + .26 * follow
        : 0.0);
    final lead = s == side;
    var ankle = P(
      s *
          (baseWidth -
              .1 * overhead -
              .095 * lunge -
              .086 * serving +
              (lead ? .34 * wide : 0)),
      s *
              (.086 +
                  scissor +
                  .139 * serving +
                  airborne * (.36 * ease(-.15, .09, t) - .21)) +
          (lead ? .48 : -.56) * lunge +
          (lead ? .14 : -.06) * plant,
      .066 +
          jump +
          airborne * (s == 1 ? .205 - .13 * unwind : .09 + .15 * unwind),
    );
    var footYaw = hipYaw - travelYaw;
    if (smash) {
      final stagger = -.115 * (1 - switchFeet) + .20 * switchFeet;
      // Keep the heels tucked under the hips and scissor the knees.
      // Sweeping both heels far back hides the jump from the end camera.
      final stride = stagger * (1 - .58 * tuck);
      final heel = (blue ? .112 : .285) * tuck;
      ankle = ankle.mix(
        P(
          s * (.233 - .052 * tuck),
          s * stride - heel,
          .066 + jump + (.25 - .022 * s) * tuck + .035 * airborne,
        ),
        jumpStance,
      );
      footYaw = footYaw * .52;
    } else if (rear) {
      // Step around the supporting leg on an arc. Stagger the steps
      // so the other foot stays planted during each transfer.
      final leadFoot = s == 1;
      final swivel = leadFoot ? plantTurn : supportTurn;
      footYaw = (leadFoot ? 2.03 : 1.33) * swivel;
      final arc = sin(pi * swivel);
      final end = leadFoot
          ? const P(-.435, .128, .066)
          : const P(.035, -.27, .066);
      ankle =
          P(.29 * s, .086 * s, .066).mix(end, swivel) +
          (leadFoot ? const P(0, .31, .142) : const P(0, -.068, .069)) * arc;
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
      footYaw = (front ? .98 : .66) * stepIn * lungeScale;
      if (parry) {
        ankle = P(
          s * (.29 + .085 * stepIn),
          .086 * s,
          .066,
        ).mix(ankle, stretch);
      }
    }
    if (forehandLift) {
      // The lead foot rolls down heel-first. The trailing toe supports
      // the reach until the player pushes off to recover.
      final front = s == 1;
      final stride = (.35 + .29 * ((1.32 - contact.z) / .90).clamp(.0, 1.0));
      final stance = front
          ? P(.205 + .27 * wide, stride, .066)
          : const P(-.245, -.61, .09);
      ankle =
          P(.29 * s, .086 * s, .066).mix(stance, reachStep) +
          up * ((front ? .105 : .025) * sin(pi * reachStep));
    }
    if (serving > 0) {
      // The racket foot leads on an almost straight leg, the other one
      // waits behind it on its toes.
      ankle = ankle.mix(
        s == 1 ? const P(.115, .235, .066) : const P(-.095, -.20, .118),
        serving,
      );
    }
    if (receiving > 0) {
      // One foot behind the other, the rear one on its toes.
      final rearFoot = s == 1;
      ankle =
          ankle.mix(
            rearFoot ? const P(.125, -.27, .128) : const P(-.105, .29, .066),
            receiving,
          ) +
          up * (.041 * split);
    }
    if (speed > 0) {
      // A low chasse closes the trail foot without crossing. For a sprint,
      // stagger the feet in depth so the rear leg can pass the lead leg.
      final cycle = (step / (2 * pi) + (s == 1 ? 0 : .5)) % 1;
      final phase = min(1.0, cycle / swing);
      final lift = sin(pi * phase);
      // During support, move the shoe backwards exactly as far as the hips
      // travel. During flight, ease forward and land heel first.
      final along = cycle < swing
          ? halfPlant * (2 * ease(0, 1, phase) - 1)
          : halfPlant - 2 * stride * (cycle - swing);
      final track = P(
        s * (.146 - .048 * relaxed + .187 * shuffle),
        s * .045 * (1 - relaxed),
      ).yaw(travelTurn);
      final walking =
          track +
          run * along +
          up * (.066 + (.106 - .052 * shuffle) * lift * lift);
      ankle = ankle.mix(walking, speed);
      rollFoot = speed * (.23 - .13 * shuffle) * sin(2 * pi * phase);
      travelHeading = (.82 * travelTurn - .28 * run.x) * speed;
      if (tallWalk > 0) {
        // A walk lands on the heel, rolls over the foot and leaves from the
        // toes.
        final gait = tallWalk * speed;
        final stood = ((cycle - swing) / (1 - swing)).clamp(0.0, 1.0);
        final toes = cycle < swing
            ? 1 - ease(0, .42, phase)
            : ease(.52, 1, stood);
        final heel = cycle < swing
            ? ease(.62, .96, phase)
            : 1 - ease(0, .20, stood);
        rollFoot = rollFoot * (1 - gait) + gait * (.50 * toes - .30 * heel);
        ankle = ankle + up * (.062 * toes * gait) + run * (.022 * toes * gait);
      }
    }
    if (relaxed > 0) {
      ankle = ankle.mix(P(.146 * s, .055 * s, .066), relaxed * (1 - speed));
    }
    ankle = ankle + P(.058 * s * sink, 0, .034 * hop);
    ankle = ankle.mix(P(.140 * s, .012 * s, .066), stand);
    final delta = ankle - hip;
    if (delta.length > .873) {
      final reach = sqrt(max(0.0, .873 * .873 - delta.z * delta.z));
      ankle = hip + delta.flat.unit * reach + up * delta.z;
    }
    final knee = hinge(
      hip,
      ankle,
      P(s * (.38 - .16 * waiting - .32 * tuck), 1, .14).yaw(
            (reverse ? footYaw : strokeHip * .55) * (1 - speed) + travelYaw,
          ) +
          run * (.45 * speed),
      .44,
      .435,
    );
    feet.add(ankle);
    mesh?.leg(
      hip,
      knee,
      ankle,
      s,
      1,
      pitch:
          rollFoot +
          (s == 1 ? -.18 * sin(pi * reachStep) : .13 * reachStep) +
          .64 * tuck +
          (s == 1
              ? .50 * receiving
              : .44 * serving + .13 * sin(pi * supportTurn)),
      heading:
          travelHeading +
          (forehandLift
                  ? (s == 1 ? .11 : .86) * reachStep
                  : reverse && !rear
                  ? footYaw
                  : (s == 1 ? .11 : .38) * serving +
                        footYaw * (rear ? .93 : .48) +
                        (lead ? -.22 : .58) * side * lunge +
                        (s == 1 ? -.13 : .4) * receiving) *
              (1 - speed),
    );
  }
  mesh?.torso(
    hips,
    chest,
    head,
    1,
    -turn / 3 * (1 - stand),
    standingFit: fit,
    hipYaw: hipYaw * (1 - stand),
    roll: roll * (1 - stand),
    look:
        overhead * (.42 - .49 * follow) -
        .17 * lunge -
        (underhand ? .20 * scoop * engage : 0) -
        .115 * serving +
        watchPitch +
        .33 * salute +
        (farewell?.look ?? 0.0) +
        .18 * cheer -
        .26 * pump,
    headYaw:
        farewell?.glance ??
        (noLook
            ? .78 * slice * engage * (1 - ease(.07, .26, t))
            : slicing
            ? .66 * slice * engage * (1 - ease(.025, .20, t))
            : rear
            ? 1.48 * shoulderTurn - .72 * unwindBackhand
            : .58 * pivot * lungeScale + watchYaw - .22 * cheer),
  );
  // The arms hang a little below the top of the spine.
  final loose = up * (.018 * stand);
  final shoulderSpan = .202 - .006 * stand - .021 * fit;
  final left = chest - across * shoulderSpan - loose;
  if (farewell != null) {
    // The local rig always starts with the racket on +X. Right-handers
    // pass it to the other hand, so both players can offer their right.
    final f = farewell;
    final pass = f.leftHanded ? 0.0 : f.transfer;
    final together = 1 - (2 * pass - 1).abs();
    final gripSide = pass < .5 ? 1 : -1;
    var shaft = const P(.24, .34, .91).unit
        .mix(P(.46 * (1 - 2 * pass), .55 - .94 * f.greeting, -.82), relaxed)
        .unit;
    final exchange = chest + const P(0, .35, -.26);
    final carry =
        relaxed * (1 - together) * (1 - max(f.reach, max(f.salute, f.bend)));
    late P grip;
    for (final side in [-1, 1]) {
      final shoulder = chest + across * (.202 * side);
      final holds = side == gripSide;
      final start =
          shoulder +
          (side == 1
              ? const P(-.022, .425, -.165)
              : const P(-.085, .335, -.165));
      final swingArm = -.15 * speed * rhythm * side;
      var palm =
          shoulder + P(.085 * side, .075 + swingArm, -.535 + .035 * speed);
      palm = palm.mix(exchange + P(.024 * side, 0, 0), together);
      if (!holds) {
        final offset = Body.gripOffset(f.handAxis, side.toDouble());
        palm = palm.mix(f.palm * (1 / tall) + offset * f.greeting, f.reach);
        palm = palm.mix(
          shoulder + P(.16 * side, .17, .403 + .125 * f.pump),
          f.salute,
        );
      }
      palm = start.mix(palm, relaxed);
      final arm = palm - shoulder;
      if (arm.length > .583) palm = shoulder + arm.unit * .583;
      var elbow = hinge(
        shoulder,
        palm,
        P((.30 + .70 * f.greeting) * side, -.57 + .49 * f.greeting, -1),
        _upperArm,
        _forearm,
      );
      HandHold? carried;
      if (carry > 0) {
        // The arm swings opposite its leg. Rotate fixed-length segments
        // instead of pulling the palm along a horizontal line.
        final phase = -rhythm * speed * side;
        final swing = -.14 + .26 * phase;
        // The racket's weight damps the forearm swing.
        final flex = holds ? .34 - .065 * phase : .40 + .04 * phase;
        P direction(double angle, double out) =>
            P(out * side, sin(angle), -cos(angle)).unit;
        final joint = shoulder + direction(swing, .17) * _upperArm;
        final fore = direction(swing + flex, .11);
        final wrist = joint + fore * _forearm;
        final (hand, centre, axis) = body.walkingHand(wrist, fore, side, holds);
        elbow = elbow.mix(joint, carry);
        palm = palm.mix(holds ? centre : wrist, carry);
        if (holds) shaft = shaft.mix(axis, carry).unit;
        if (carry == 1) carried = hand;
      }
      mesh?.arm(
        shoulder,
        elbow,
        palm,
        1,
        side: side,
        gripAxis: holds ? shaft : null,
        carried: carried,
        relaxedWrist: carry > 0,
        handAxis: holds
            ? null
            : (palm - elbow).unit.mix(f.handAxis, f.greeting),
        joinHands: f.greeting > .65,
        curl:
            .24 + .64 * (f.reach - f.greeting) + .73 * ease(.83, 1, f.greeting),
        showGrip: holds,
      );
      if (holds) grip = palm;
    }
    final tip = grip + shaft * gripToCenter;
    mesh?.racket(grip, tip, const P(.54, .85, .06));
    return _grown(Motion(body, grip, tip, feet, head), tall, const P(0, 0));
  }
  final balance =
      left -
      run * (.155 * speed * rhythm) +
      P(
        -.085 - .08 * defense,
        .335,
        -.165 - .05 * defense,
      ).mix(const P(-.03, .27, -.115), receiving);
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
  if (rear) {
    offHand = balance.mix(
      left + const P(-.12, .235, -.29).yaw(turn),
      shoulderTurn,
    );
  } else if (reverse) {
    offHand =
        left +
        (balance - left).mix(P(-.43, .08, -.23 + .10 * coil).yaw(turn), pivot);
  } else if (smash || slicing) {
    offHand = offHand.mix(left + const P(.14, .22, -.31), reachUp);
  }
  if (forehandLift) {
    offHand = balance.mix(left + const P(-.31, -.435, -.115), reachStep);
  } else if (underhand) {
    offHand = offHand.mix(left + P(-.32, -.06 - .25 * stretch, -.20), engage);
  }
  if (serve) {
    final retract = ease(-serveRelease, .075, t);
    offHand = balance.mix(
      (holdingHand * (1 / tall)).mix(
            left + const P(-.155, .26, -.065),
            retract,
          ) -
          const P(.065, 0, -.10) * sin(pi * retract),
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
  offHand = offHand.mix(
    left + P(-.125 + .026 * fit, .050, -.552 - .012 * fit),
    stand,
  );
  mesh?.arm(
    left,
    hinge(
      left,
      offHand,
      const P(-1, -.32, -.75)
          .yaw(reverse ? turn : 0)
          .mix(const P(-.32, -.18, -1), guard)
          // Both elbows stand out to the sides at the start of a rally.
          .mix(const P(-1, -.10, -.50), serving)
          .mix(const P(-1, -.05, -.38), receiving),
      .309,
      .269,
    ),
    offHand,
    1,
    side: -1,
    handAxis: stand > 0 ? const P(-.04, .20, -1) : null,
    curl: .42,
    pinch: serving * (1 - ease(-serveRelease, .045, t)),
  );

  final shoulder = chest + across * shoulderSpan - loose;
  final ready =
      shoulder +
      run * (.074 * speed * rhythm) +
      P(
        -.022 - .09 * defense,
        .425,
        -.165 - .135 * defense + .035 * speed * rhythm,
      ).mix(const P(.10, .315, .015), receiving);
  final rest = const P(.24, .34, .91)
      .mix(const P(-.67, .69, .29), defense)
      .mix(const P(-.92, .36, .10), receiving)
      .unit;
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
  // A lower backhand needs a bent elbow. Forcing full reach here
  // folds the shaft back over the wrist even with the correct contact.
  final reach = rear
      ? (delta.length * .60).clamp(.29, .577)
      : high
      ? .577
      : (delta.length * .76).clamp(.39, .582);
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
    final load =
        shoulder +
        const P(
          -.12,
          .345,
          .075,
        ).yaw(turn).mix(const P(-.26, -.255, .17), shoulderTurn);
    final cocked = shoulder + const P(-.24, -.29, .22);
    final exit = shoulder + const P(-.28, .425, .095);
    wrist = ready
        .mix(load, pivot)
        .mix(cocked, ease(-.18, -.065, t))
        .mix(strike, ease(-.132, 0, t))
        .mix(exit, ease(0, .145, t))
        .mix(ready, ease(.145, .46, t));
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
  final lift = underhand
      ? 0.0
      : scoop * ease(-.32, -.12, t) * (1 - ease(.15, .42, t));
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
  // Guide the strings through the cork. The elbow stays below the grip
  // on a block, while a low lift starts below the cork and carries upward.
  final guideWeight = underhand
      ? ease(-.32, -.11, t) * (1 - ease(.105, .36, t))
      : 0.0;
  if (underhand) wrist = ready;
  P? guidedAxis;
  if (guideWeight > 0) {
    if (forehandLift) {
      // Match the vertical speed on either side of contact. Let the
      // racket head rise farther past the hand for a deep lift.
      final arc = sin(pi * .5 * (t / .17).clamp(-1.0, 1.0));
      final dip = (contact.z - .18).clamp(.0, .225);
      final carry = soft
          ? .23
          : shot == Shot.clear
          ? .58
          : .38;
      final slope = min(1.8 * dip, carry);
      final height =
          arc * (slope + (arc < 0 ? slope - dip : carry - slope) * arc);
      pickup =
          contact + P(.045 * arc * arc, .19 * arc - .11 * arc * arc, height);
    } else {
      final carry = parry
          ? (soft ? .065 : .16)
          : (soft ? .18 : .39) * (1 - .62 * ease(1, 1.65, contact.z));
      final swing = sin(pi * .5 * (t / .17).clamp(-1.0, 1.0));
      final dip = min(max(.0, contact.z - .18), parry ? .045 : .24);
      final slope = min(dip, carry);
      pickup =
          contact +
          P(
            -.045 * side * swing,
            (parry ? .055 : .12) * swing,
            swing * (slope + (swing < 0 ? slope - dip : carry - slope) * swing),
          );
    }
    final span = (pickup - shoulder).length;
    // Turn the grip across the body on central blocks. Bias the elbow
    // inward on the forehand so the hand never leads outside the strings.
    final pole = forehandLift
        ? P(.45, -.23, -.24 - .73 * ease(-.06, .13, t))
        : parry
        ? P(.80 - 1.44 * ease(.10, .36, contact.x), .28, -.62)
        : P(
            reverse ? .82 : .66,
            .23,
            -.72 + .98 * scoop * (1 - ease(0, .145, t)),
          );
    final grip = hinge(
      shoulder,
      pickup,
      pole,
      forehandLift
          ? (span * .72).clamp(.46, .572)
          : (span * .67).clamp(.32, .578),
      gripToCenter,
    );
    guidedAxis = (pickup - grip).unit;
    wrist = wrist.mix(grip, guideWeight);
  }
  // Accelerate through the cork, with no pause at t=0. Keep the same
  // preparation for the short serve and the faster wrist flick.
  P? serviceAxis;
  if (serve) {
    final flick = !soft;
    final progress = (t / (t < 0 ? .08 : (flick ? .12 : .095))).clamp(
      -1.0,
      1.0,
    );
    final sweep = sin(progress * pi / 2);
    final forward = max(0.0, sweep);
    final back = max(0.0, -sweep);
    final centre =
        servePoint * (1 / tall) +
        P(
          .035 * sweep * sweep,
          -.17 * back +
              .09 * (1 - ease(-serveDuration, -.08, t)) +
              (flick ? .24 : .14) * forward,
          -.125 * back + (flick ? .25 : .085) * forward,
        );
    serviceAxis = P(
      -.66 + .14 * forward,
      .24 + .33 * sweep,
      -.66 + (flick ? .76 : .38) * forward,
    ).unit;
    wrist = ready.mix(centre - serviceAxis * gripToCenter, serving);
  }
  // Give a little at the wrist on a fast block, then release the face.
  // Zero displacement at contact keeps the string bed on the cork.
  final recoil = t > 0 && t < .14
      ? impact * ease(.008, .055, t) * (1 - ease(.055, .14, t))
      : 0.0;
  if (recoil > 0) wrist = wrist + const P(0, -.025, -.011) * recoil;
  // Show a smash preparation, hold the elbow high, then brush across
  // the cork. Both paths meet the ordinary contact solution at t = 0.
  if (slicing) {
    final hold = ease(-.36, -.16, t) * (1 - ease(-.055, 0, t));
    final extend = ease(0, .048, t) * (1 - ease(.048, .125, t));
    final sweep = ease(.028, .155, t) * (1 - ease(.17, .46, t));
    wrist = wrist
        .mix(shoulder + P(.27 - .12 * fake, -.15, .418), hold)
        .mix(shoulder + const P(.08, .43, .35), extend)
        .mix(shoulder + P(-.46 * brushSide, .32, -.21), sweep);
  } else if (punch || noLook) {
    // Show a short touch, then snap forward. Both weights vanish at contact.
    final hold = ease(-.38, -.17, t) * (1 - ease(-.085, 0, t));
    final snap = ease(0, .065, t) * (1 - ease(.10, .32, t));
    wrist = wrist
        .mix(shoulder + P(.23 - .13 * slice, .08, .40), hold)
        .mix(
          shoulder +
              (punch ? const P(.12, .38, .32) : P(.23 * slice, .46, .05)),
          snap,
        );
  }
  // The first beat stops short of the cork. A drop brakes a full swing,
  // a clear presents a soft face before the late forearm acceleration.
  final disguise =
      amplitude * ease(0, .28, phase) * (1 - ease(.11, soft ? .32 : .37, time));
  // The overhead path is longer. Give the elbow time to lead the flick
  // even when the second tap arrives late.
  final releaseBeat = highDrop
      ? ease(.63, 1, phase)
      : rear && deceptive
      ? ease(-min(soft ? .19 : .15, beat * (soft ? .46 : .38)), 0, time)
      : ease(soft ? .72 : .82, 1, phase);
  final carry = ease(
    0,
    highDrop
        ? .21
        : soft
        ? .115
        : .09,
    time,
  );
  if (deceptive) {
    final sign = reverse ? -1.0 : 1.0;
    final draw =
        shoulder + P(.28 * sign, high ? -.26 : -.13, high ? .24 : -.34);
    // Check the first swing short of contact. Hold the grip back for a
    // visible pause, then either cushion the cork or flick through it.
    // A turned backhand needs room outside the hitting shoulder. Draw
    // back in depth instead of lowering the hand onto the deltoid.
    final offered = highDrop
        ? shoulder + P(.32 * sign, rear ? -.035 : .09, .24)
        : rear
        ? shoulder + const P(-.34, -.065, .24)
        : strike + P(.055 * sign, -.085, high ? -.085 : .065);
    final pulled = highDrop
        ? shoulder + P(.37 * sign, rear ? -.13 : .025, .045)
        : rear
        ? shoulder + const P(-.33, -.18, .225)
        : offered + P(.07 * sign, -.15, high ? -.075 : -.09);
    final first = soft
        ? draw
              .mix(
                offered,
                highDrop ? ease(.06, .31, phase) : ease(.22, .46, phase),
              )
              .mix(pulled, check)
        : offered.mix(pulled, reload);
    final exit = highDrop
        ? shoulder + P(.15 * sign, .44, -.09)
        : rear
        ? shoulder + const P(-.27, .41, .12)
        : soft
        ? strike + const P(0, .055, -.038)
        : shoulder + P(-.07 * sign, .49, high ? -.18 : .25);
    wrist = wrist.mix(
      first.mix(strike, releaseBeat).mix(exit, carry),
      disguise,
    );
  }
  // Show the same jump and shoulder drive as a smash. Check the elbow
  // before extension, then soften the hand or flick through the cork.
  final holdBack = jumpFeint
      ? amplitude *
            ease(-min(.32, beat), -min(.16, beat * .52), t) *
            (1 - ease(-.125, 0, t))
      : .0;
  final settle = jumpFeint
      ? amplitude * ease(0, jumpClear ? .115 : .19, t) * (1 - ease(.20, .43, t))
      : .0;
  if (jumpFeint) {
    wrist = wrist
        .mix(shoulder + const P(.27, -.03, .32), holdBack)
        .mix(
          shoulder +
              (jumpClear ? const P(-.08, .47, .08) : const P(.14, .44, .18)),
          settle,
        );
  }
  wrist = wrist.mix(shoulder + const P(.22, .20, -.44), cheer);
  final arm = wrist - shoulder;
  wrist =
      shoulder +
      (arm.length < 1e-8 ? const P(0, 1, 0) : arm.unit) *
          arm.length.clamp(.145, .583);
  wrist = wrist.mix(shoulder + P(.119 - .014 * fit, .028, -.653), stand);
  final pole = const P(
    .88,
    -.52,
    -.82,
  ).mix(const P(1, -.46, -.16), overhead).yaw(reverse ? turn : 0);
  var elbow = hinge(
    shoulder,
    wrist,
    pole
        .mix(const P(.31, -.24, -1), guard)
        .mix(const P(-.85, .24, -.57), shoulderTurn * (1 - ease(.01, .16, t)))
        .mix(
          const P(-.33, .86, -.47),
          rear
              ? (1 - ease(.72, .97, delta.length)) *
                    ease(-.14, -.02, t) *
                    (1 - ease(.035, .155, t))
              : 0,
        )
        .mix(const P(.36, -.2, -1), guideWeight)
        .mix(const P(.45, -.86, -.15), reachStep)
        .mix(const P(1, .02, -.34), serving)
        .mix(const P(1, .0, -.10), receiving)
        .mix(const P(.43, .94, .23), leadElbow),
    _upperArm,
    _forearm + .055 * stand,
  );
  final cock = high
      ? P(-.19 + .71 * drive, -.82, .55 - .27 * drive)
      : P(.48 * side, .68, -.35);
  final trail = high
      ? P(-.73, .54, soft ? -.03 : -.77)
      : P(-.62 * side, .68, .42);
  // Keep the racket loaded behind the elbow until the last wrist rotation.
  final lag = drive * ease(-.21, -.12, t) * (1 - ease(-.06, 0, t));
  final direction = rest.mix(cock, max(wind, lag)).mix(trail, follow);
  final release =
      ease(high ? -.069 + .016 * drive : -.097, 0, t) *
      (1 - ease(0, soft ? .17 : .125 - .042 * drive, t));
  var shaft = direction.mix((contact - wrist).unit, release).unit;
  if (rear) {
    // The head trails the hand until forearm rotation brings the strings up.
    const loaded = P(.18, -.81, .50);
    final whip = const P(
      -.15,
      -.96,
      .19,
    ).mix(const P(-.49, -.65, .58), ease(-.078, -.029, t));
    shaft = rest
        .mix(loaded, pivot)
        .mix(whip, ease(-.18, -.068, t))
        .mix((contact - wrist).unit, ease(-.10, 0, t))
        .mix(const P(-.46, .81, .34), ease(0, .08, t))
        .mix(const P(-.72, .62, -.21), ease(.08, .18, t))
        .mix(rest, ease(.18, .45, t))
        .unit;
  } else if (reverse) {
    const loaded = P(.36, .43, .77);
    final flick = loaded.mix(const P(-.93, .31, .16), ease(-.105, -.035, t));
    const exit = P(-.45, .77, .42);
    shaft = rest
        .mix(flick, pivot)
        .mix(exit, follow)
        .mix((contact - wrist).unit, release)
        .unit;
  }
  if (smash) {
    // Drop the head behind the upper arm, then accelerate through the
    // contact tangent. Keep the racket moving after the cork has left.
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
    if (jumpFeint) {
      final axis = (contact - strike).unit;
      final brush = jumpClear
          ? const P(-.42, .85, .25)
          : const P(.26, .91, .32);
      final control =
          amplitude *
          ease(-min(.30, beat), -min(.14, beat * .48), t) *
          (1 - ease(.14, .37, t));
      final path = const P(.42, -.84, .33)
          .mix(axis, ease(-.115, 0, t))
          .mix(brush, ease(0, jumpClear ? .075 : .155, t));
      shaft = shaft.mix(path, control).unit;
    }
  }
  if (slicing) {
    final bluff = ease(-.25, -.105, t) * (1 - ease(-.050, 0, t));
    shaft = shaft.mix(P(-.69 * brushSide, -.64, .39), bluff).unit;
    final brush = ease(0, .068, t) * (1 - ease(.14, .36, t));
    final rollOver = ease(.035, .18, t);
    shaft = shaft
        .mix(P(-.74 * brushSide, .69, .24 - .83 * rollOver), brush)
        .unit;
  } else if (punch || noLook) {
    final showDrop = ease(-.30, -.15, t) * (1 - ease(-.08, 0, t));
    final finish = ease(0, .065, t) * (1 - ease(.12, .32, t));
    shaft = shaft
        .mix(P(-.45 * slice, -.24, .86), showDrop)
        .mix(punch ? const P(.08, .82, .57) : P(.45 * slice, .87, -.22), finish)
        .unit;
  }
  if (forehandLift) {
    shaft = rest.mix((pickup - wrist).unit, guideWeight).unit;
  } else if (underhand) {
    // Sweep outside the body on the way down instead of reversing the
    // shaft through the hand as the face drops below knee height.
    final sideArc = reverse ? const P(-1, 0, 0) : const P(1, 0, 0);
    final arc = 4 * guideWeight * (1 - guideWeight);
    final target = guidedAxis ?? rest;
    shaft =
        (rest.mix(target, guideWeight) +
                sideArc * (arc * .55 * ease(.0, .85, -rest.dot(target))))
            .unit;
  } else if (lift > 0) {
    shaft = shaft.mix((pickup - wrist).unit, lift).unit;
  }
  if (deceptive) {
    final sign = reverse ? -1.0 : 1.0;
    final cocked = rear
        ? const P(.32, -.74, .57)
        : P(.52 * sign, -.68, high ? .45 : -.42);
    final offered = highDrop
        ? P(.44 * sign, .60, .57)
        : rear
        ? const P(-.44, -.10, .89)
        : P(.42 * sign, .78, high ? .45 : -.27);
    final checked = highDrop
        ? P(.75 * sign, .39, .13)
        : rear
        ? const P(-.22, -.39, .89)
        : P(.78 * sign, .42, high ? .32 : -.39);
    final reloaded = rear
        ? const P(-.12, -.68, .73)
        : P(.82 * sign, -.25, high ? .38 : -.54);
    final first = soft
        ? cocked
              .mix(
                offered,
                highDrop ? ease(.07, .32, phase) : ease(.25, .46, phase),
              )
              .mix(checked, check)
        : offered.mix(reloaded, reload);
    final axis = (contact - strike).unit;
    final exit = highDrop
        ? P(.24 * sign, .9, -.24)
        : rear
        ? const P(-.56, .78, .18)
        : soft
        ? axis + const P(0, .12, -.04)
        : reverse
        ? const P(-.52, .65, .56)
        : P(-.36, .68, high ? -.64 : .85);
    shaft = shaft
        .mix(
          first
              .mix(axis, releaseBeat)
              .mix(
                exit,
                ease(
                  0,
                  highDrop
                      ? .22
                      : soft
                      ? .13
                      : .068,
                  time,
                ),
              )
              .unit,
          disguise,
        )
        .unit;
  }
  if (serviceAxis != null) shaft = rest.mix(serviceAxis, serving).unit;
  if (recoil > 0) shaft = (shaft + const P(0, -.033, .026) * recoil).unit;
  if (cheer > 0) {
    shaft = shaft.mix(const P(.59, .62, -.51), cheer).unit;
  }
  if (reverse || blockingSmash) {
    if (shaft.length < .5) shaft = (wrist - elbow).unit;
    // Keep the grip aligned throughout both beats. Use the elbow for
    // a close feed and reserve full extension for a distant contact.
    final extension = rear
        ? max(
            .92 * disguise * (1 - releaseBeat),
            (.92 + .08 * ease(.50, .86, delta.length)) *
                ease(-.26, -.12, t) *
                (1 - ease(.064, .185, t)),
          )
        : 0.0;
    (elbow, wrist, shaft) = _fitGrip(shoulder, elbow, wrist, shaft, extension);
  }
  if (stand > 0) shaft = shaft.mix(const P(.08, .91, -.40), stand).unit;
  final tip = wrist + shaft * gripToCenter;
  final normal = const P(
    .34,
    1,
    .14,
  ).mix(P(0, 1, soft ? .22 : .22 + .34 * ease(-.055, .025, t)), serving);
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
  // Use the shaft's side view to orient the string bed through the lift.
  // A fixed normal can become parallel to the shaft and flip the rim.
  final guideFace = forehandLift
      ? P(.12, shaft.z, -shaft.y)
      : P(0, 1, parry ? .32 : .87);
  final stringFace = face
      .mix(const P(.56, .85, .04).mix(const P(.21, .85, .48), defense), guard)
      .mix(const P(.28, .90, .34), receiving)
      .mix(openFace, lift)
      .mix(guideFace, guideWeight)
      .mix(P(.84 * brushSide, .72, .09), cut);
  mesh?.arm(
    shoulder,
    elbow,
    wrist,
    1,
    gripAxis: shaft,
    relaxedWrist: stand > 0,
    thumbFace: serving > 0 || (reverse && pivot > 0) || (parry && engage > 0)
        ? stringFace
        : null,
  );
  mesh?.racket(wrist, tip, stringFace);
  if (serve && t < 0) mesh?.heldShuttle(serviceCork(t) * (1 / tall));
  if (tall == 1) return Motion(body, wrist, tip, feet, head);
  // The strings still meet the cork where the match says they do.
  final near = farewell != null || stand > 0 || serve
      ? 0.0
      : ease(-.22, -.01, t) * (1 - ease(.03, .24, t));
  var nudge = const P(0, 0);
  if (near > 0) {
    final met = pose(
      blue: blue,
      time: 0,
      contact: contact,
      level: height,
      shot: shot,
      velocity: velocity,
      step: step,
      clock: clock,
      backhand: backhand,
      blockingSmash: blockingSmash,
      jumpWeight: jumpWeight,
      slice: slice,
      reverseSlice: reverseSlice,
      beat: beat,
      jumpClear: jumpClear,
      buildMesh: false,
    );
    nudge = (asked - met.tip * tall) * near;
  }
  return _grown(Motion(body, wrist, tip, feet, head), tall, nudge);
}
