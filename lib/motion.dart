import 'dart:math';
import 'model.dart';
import 'equipment.dart';

part 'swing.dart';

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

const _upperArm = .313;
const _forearm = .272;
// Elbow-to-string distance for a given angle between forearm and shaft.
double _spanAtCosine(double cosine) => sqrt(
  _forearm * _forearm +
      gripToCenter * gripToCenter +
      2 * _forearm * gripToCenter * cosine,
);
// As far as the strings get from the shoulder.
final _armReach = .975 * (_upperArm + _span(_leastBend));

// Metres per step in the athlete's frame. One full cycle is two steps.
double strideLength(double pace) => .72 + .82 * ease(1, 8, pace);

class Motion {
  final Body body;
  final P hand, tip, head;
  final List<P> feet;
  Motion(this.body, this.hand, this.tip, this.feet, this.head);

  /// The racket arm, and how far the chest it hangs on is turned and leans.
  RacketArm? _arm;
  double _turn = 0, _lean = 0;
  P _hips = const P(0, 0);

  /// What a stroke takes over from the one before it, for [pose].
  Carried? get carried => switch (_arm) {
    final arm? => (arm: arm, turn: _turn, lean: _lean, hips: _hips, left: 1),
    null => null,
  };
}

/// How the last stroke left the racket arm and the chest, and how much of that
/// is [left]. A quick reply starts from there and not from the guard.
typedef Carried = ({
  RacketArm arm,
  double turn,
  double lean,
  P hips,
  double left,
});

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
    ], at(m.head))
    .._arm = m._arm
    .._turn = m._turn
    .._lean = m._lean
    .._hips = m._hips;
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
  Carried? carried,
}) {
  const up = Body.up;
  final held = carried?.left ?? 0.0;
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
  final height = level ?? contact.z;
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
  final phase = deceptive ? (1 + time / beat).clamp(.0, 1.0) : .0;
  // A late second tap has room for a smaller check of the wrist.
  final amplitude = ease(.055, .25, beat);
  final show = amplitude * ease(0, .29, phase) * (1 - ease(.72, 1, phase));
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
  final early = high && !smash ? 1.0 : 0.0;
  final wind =
      ease(
        -.39 - .07 * drive - .11 * early,
        -.15 - .028 * drive - .07 * early,
        t,
      ) *
      (1 - ease(-.145 + .04 * drive, .022, t));
  final hit =
      ease(-.135 + .055 * drive, 0, t) *
      (1 - ease(.01, .185 - .065 * drive, t));
  // The body unwinds straight on through the hit and slows down from there.
  final through = soft ? .19 : .155 - .05 * drive;
  final begun = ease(-.015, through, min(t, 0));
  final ran = (t / through).clamp(0.0, 1.0);
  final follow =
      (begun + (1 - begun) * ran * (2 - ran)) * (1 - ease(.17, _rest, t));
  // The feet keep their own time.
  final tread =
      ease(-.015, soft ? .19 : .14 - .05 * drive, t) * (1 - ease(.16, .44, t));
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
  var hips = P(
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
  if (carried != null) hips = hips.mix(carried.hips, held);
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
  final ownTurn =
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
  final turn = ownTurn + ((carried?.turn ?? 0) - ownTurn) * held;
  final roll = rear
      ? -.19 * coil + .48 * ease(-.14, -.012, t) * (1 - ease(.025, .22, t))
      : high
      ? -(.14 + .12 * drive) * wind +
            (.34 + .13 * drive) * hit +
            .16 * follow +
            (smash ? .12 * reachUp : 0)
      : -.19 * lunge * side;
  final ownLean =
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
  final lean = ownLean + ((carried?.lean ?? 0) - ownLean) * held;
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
  var chest =
      hips +
      spine.mix(P(0, -.035 + .025 * fit, 1), stand).unit * (.515 - .015 * fit);
  final across = P(
    cos(turn),
    sin(turn),
    tan(roll),
  ).unit.mix(const P(1, 0), stand).unit;
  // What the arm cannot reach, the body leans out to. A forecast has to know
  // what is out of reach.
  final forecast = mesh == null && level == null;
  if (!forecast && !serve && farewell == null && stand == 0) {
    final far = contact - chest - across * .202;
    final lack =
        (far.length - _armReach).clamp(.0, .30) *
        ease(-.26, -.03, t) *
        (1 - ease(.03, .26, t));
    if (lack > 0) {
      final out = far.flat.unit * lack, back = (chest - hips).length;
      hips = hips + out * .4;
      chest = hips + (chest + out - hips).unit * back;
    }
  }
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
        ? -.28 * wind + .11 * hit + .26 * tread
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
  var wrist = ready;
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
  wrist = wrist.mix(shoulder + const P(.22, .20, -.44), cheer);
  final arm = wrist - shoulder;
  wrist =
      shoulder +
      (arm.length < 1e-8 ? const P(0, 1, 0) : arm.unit) *
          arm.length.clamp(.145, .583);
  wrist = wrist.mix(shoulder + P(.119 - .014 * fit, .028, -.653), stand);
  var elbow = hinge(
    shoulder,
    wrist,
    const P(.88, -.52, -.82)
        .mix(const P(.31, -.24, -1), guard)
        .mix(const P(1, .02, -.34), serving)
        .mix(const P(1, .0, -.10), receiving),
    _upperArm,
    _forearm + .055 * stand,
  );
  var shaft = rest;
  if (serviceAxis != null) shaft = rest.mix(serviceAxis, serving).unit;
  if (cheer > 0) shaft = shaft.mix(const P(.59, .62, -.51), cheer).unit;
  if (stand > 0) shaft = shaft.mix(const P(.08, .91, -.40), stand).unit;
  var stringFace = const P(.34, 1, .14)
      .mix(P(0, 1, soft ? .22 : .22 + .34 * ease(-.055, .025, t)), serving)
      .mix(const P(.56, .85, .04).mix(const P(.21, .85, .48), defense), guard)
      .mix(const P(.28, .90, .34), receiving);
  // A stroke is one movement: out of the guard, back, through the shuttle at
  // full speed and on into the guard again.
  RacketArm? stroke;
  var nudge = const P(0, 0);
  if (!serve &&
      stand == 0 &&
      t < _rest &&
      (held > 0 || t > -max(preparationTime, beat))) {
    final blow = _Blow(
      shot: shot,
      contact: contact,
      high: high,
      reverse: reverse,
      parry: parry,
      power: power,
      slice: slice,
      brush: brushSide,
      beat: beat,
      jumpClear: jumpClear,
    );
    if (mesh == null && time == 0) {
      stroke = blow.meet(shoulder);
    } else {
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
      final guarded = RacketArm(
        (elbow - shoulder).unit,
        (wrist - elbow).unit,
        shaft,
      ).facing(stringFace);
      stroke = _flow(
        _moments(
          blow,
          met._arm!.yaw(-met._turn),
          blow.way.yaw(-met._turn),
          guarded.yaw(strokeTurn + bluffTurn - turn),
        ),
        t,
      ).yaw(turn).natural;
      if (cheer > 0) stroke = stroke.mix(guarded, cheer).unit;
      // A shuttle that is missed stays missed.
      final off = contact - met.tip;
      nudge =
          off *
          (min(1, .3 / max(.3, off.length)) *
              ease(-.22, -.01, t) *
              (1 - ease(.03, .24, t)));
      if (held > 0) stroke = stroke.mix(carried!.arm, held).unit.natural;
    }
    if (recoil > 0) {
      stroke = RacketArm(
        stroke.upper,
        stroke.fore,
        (stroke.shaft + const P(0, -.05, .03) * recoil).unit,
        stroke.face,
      );
    }
    elbow = stroke.elbow(shoulder);
    wrist = stroke.grip(shoulder);
    shaft = stroke.shaft;
    stringFace = stroke.normal;
  }
  final tip = wrist + shaft * gripToCenter;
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
  final motion = Motion(body, wrist, tip, feet, head)
    .._arm =
        stroke ??
        RacketArm((elbow - shoulder).unit, (wrist - elbow).unit, shaft)
    .._turn = turn
    .._lean = lean
    .._hips = hips;
  // Whoever is taller or shorter than the standard athlete still meets the
  // cork where the match says they do.
  if (tall == 1 && nudge.length < 1e-6) return motion;
  return _grown(motion, tall, nudge * tall);
}
