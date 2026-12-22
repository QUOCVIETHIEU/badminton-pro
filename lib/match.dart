part of 'main.dart';

const labels = ['Clear', 'Drop', 'Smash', 'Drive'];

enum Phase { ready, rally, point, setBreak, over }

enum ShotQuality { clean, normal, poor }

class Player {
  final int dir;
  Player(this.dir);
  // Stamina persists across points. Strain rises on bursts and dissipates
  // during quieter parts of the rally.
  double stamina = 100;
  double _strain = 0, _rallyCost = 0, _restBudget = 0;

  double get fatigue => .68 * (1 - stamina / 100) + .32 * _strain;
  double get pace => 1 - .20 * fatigue;
  double get push => 1 - .30 * fatigue;
  double get jump => 1 - .21 * fatigue;

  void resetFitness() {
    stamina = 100;
    _strain = _rallyCost = _restBudget = 0;
  }

  void _work(double effort) {
    // Taper the visible drain late in long games without discounting the
    // immediate effort of a sprint or a jump.
    final drain = .24 + .76 * ease(0, 55, stamina);
    final spent = min(stamina, effort * drain * (1 + .12 * _strain));
    stamina -= spent;
    _rallyCost += spent;
    _strain = min(1.0, _strain + effort * .56);
  }

  void recover(double amount) {
    stamina = min(100.0, stamina + amount);
  }

  void finishRally() {
    // Only part of this rally's expenditure can be recovered. Waiting to
    // serve cannot refill match stamina or make brief rallies profitable.
    _restBudget = min(.42, .18 * _rallyCost);
    _rallyCost = 0;
  }

  void rest(double dt) {
    _strain *= exp(-1.25 * dt);
    final gain = min(_restBudget, dt * (.18 + .15 * _strain));
    recover(gain);
    _restBudget -= gain;
  }

  void swingCost(Shot shot, double power, P shuttle, {double distance = 0}) {
    // The legs still jump and absorb the landing on a feint or a miss.
    final jumpLoad = shot == Shot.smash ? .17 * jumpWeight : 0.0;
    final reach = localOffset(shuttle - pos);
    final stretch = ease(.65, 1.35, reach.flat.length);
    final low = 1 - ease(.42, 1.42, reach.z);
    final lunge = .055 * stretch + .065 * low;
    final rotation = backhand ? (reach.z > 1.85 ? .038 : .014) : 0.0;
    final arm = switch (shot) {
      Shot.drop => .025 + .03 * power,
      Shot.drive => .05 + .065 * power,
      Shot.clear => .045 + .065 * power + .05 * ease(3, 12, distance),
      Shot.smash => .055 + .135 * power * power,
    };
    _work(arm + jumpLoad + rotation + lunge);
  }

  void footwork(double dt, double distance, P before) {
    // Integrate speed and velocity changes, not the number of frames.
    // A turn at constant speed still requires braking and pushing off.
    final initial = before.length, current = velocity.length;
    final speed = (initial + current) * .5;
    final change = current - initial;
    final steering = max(0.0, (velocity - before).length - change.abs());
    final sprint = ease(1.5, 6.5, speed);
    final travel = distance * (.011 + .014 * sprint);
    final burst =
        speed *
        (change.abs() * (change > 0 ? .00125 : .0008) + .00145 * steering);
    // A high clear buys breathing room only if the player can slow down.
    _strain *= exp(-dt * (.045 + .39 * (1 - sprint)));
    _work(travel + burst);
  }

  P pos = const P(0, 0), velocity = const P(0, 0), contact = const P(0, 0);
  double step = 0, swing = 1, jumpWeight = 0;
  bool served = false, backhand = false;
  P strikeOrigin = const P(0, 0);
  Shot stroke = Shot.clear;
  P worldOffset(P v) => P(v.x * dir, v.y * dir, v.z) * athleteScale;
  P localOffset(P v) => P(v.x * dir, v.y * dir, v.z) * (1 / athleteScale);

  void run(P dest, double dt, double speed, {double acceleration = 32}) {
    final start = pos, before = velocity;
    speed *= pace;
    acceleration *= push;
    final delta = dest - pos;
    final accel =
        delta * (min(speed / max(.001, delta.length), 10.0)) - velocity;
    velocity =
        velocity +
        accel * min(1.0, acceleration * dt / max(.001, accel.length));
    pos = pos + velocity * dt;
    pos = P(pos.x.clamp(-2.8, 2.8), -dir * (-dir * pos.y).clamp(.55, 6.6));
    footwork(dt, (pos - start).length, before);
    step += velocity.length * dt * 4.4;
    swing += dt;
  }
}

class Match {
  final void Function(String) sound;
  Match(this.sound, {Random? random}) : rng = random ?? Random() {
    setup();
  }
  final Random rng;
  final me = Player(1), cpu = Player(-1);
  static const initialBottles = 1000;
  int bottles = initialBottles;
  bool get canDrink =>
      !paused && phase != Phase.over && bottles > 0 && me.stamina < 100;
  bool drink() {
    if (!canDrink) return false;
    bottles--;
    me.recover(30);
    return true;
  }

  int a = 0, b = 0, hits = 0, level = 1;
  final setScores = <(int, int)>[];
  int get setsWon => setScores.where((s) => s.$1 > s.$2).length;
  int get setsLost => setScores.length - setsWon;
  bool get setFinished => phase == Phase.setBreak || phase == Phase.over;
  int get setNumber => setScores.length + (setFinished ? 0 : 1);
  String get setLabel => setNumber == 3 ? 'FINAL' : 'SET $setNumber';
  bool serving = true, paused = false;
  Phase phase = Phase.ready;
  double clock = 0, elapsed = 0, aim = 0, delay = 0, contactTime = 0;
  String info = '';
  Shot? queued, pendingServe;
  static const weakDrop = .19, longClear = .90;
  static const _dropTapTime = .040;
  Object? _holding;
  Object? _aimPointer;
  bool _toggleOnRelease = false;
  double _start = 0, _window = .5;
  double? _locked;
  double? get charge {
    if (_holding == null) return _locked;
    final held = clock - _start;
    // Make a normal tap clear the tape even on a slow incoming shuttle.
    // Keep the rest of the hold available for fine control of depth.
    if (queued == Shot.drop) {
      if (held < _dropTapTime) return weakDrop * held / _dropTapTime;
      final extra = (held - _dropTapTime) / (_window - _dropTapTime);
      return weakDrop + (1 - weakDrop) * extra.clamp(0.0, 1.0);
    }
    // A short incoming flight can accelerate the build-up, but never
    // shorten the safe release time for a deep clear.
    final deep = _window * .8;
    if (queued != Shot.clear || held <= deep) {
      return (held / _window).clamp(0.0, 1.0);
    }
    const limitTime = .70;
    final power = held <= limitTime
        ? .8 + (longClear - .8) * (held - deep) / (limitTime - deep)
        : min(1.0, longClear + (held - limitTime) * .5);
    // Round to whole percentage points before checking the clear limit.
    return (power * 100).round() / 100;
  }

  bool get risky =>
      queued == Shot.drop && (charge ?? 1) < weakDrop ||
      queued == Shot.clear && (charge ?? 0) > longClear;

  void press(Shot shot, Object input) {
    if (paused) return;
    if (!live && !canBuffer) {
      play(shot);
      return;
    }
    // Accept a press just ahead of the opponent's contact. Keep its original
    // charge clock but wait for the incoming flight to plan the interception.
    if (!canReturn && !canBuffer) return;
    _toggleOnRelease = false;
    if (canReturn) {
      play(shot);
    } else {
      queued = shot;
    }
    _holding = input;
    _locked = null;
    _start = clock;
    _window = canReturn ? (remaining * .85).clamp(.18, .5) : .5;
  }

  void release(Object input, {bool cancel = false}) {
    if (input == _aimPointer) {
      _aimPointer = null;
      if (_toggleOnRelease || cancel) aim = 0;
      _toggleOnRelease = false;
      return;
    }
    if (_holding != input) return;
    _locked = charge;
    _holding = null;
    if (cancel) {
      _locked = null;
      queued = null;
      if (canReturn) planContact(null);
    }
  }

  void _clearInput() {
    queued = null;
    _holding = null;
    _locked = null;
  }

  double serviceTime = -serveDuration;
  Player get server => serving ? me : cpu;
  P get serveBall {
    final local = serviceCork(serviceTime);
    return server.pos + server.worldOffset(local);
  }

  Shot bot = Shot.clear;
  P? _blockStance;
  P _base = const P(0, 3.32);
  double _blockBoost = 0;
  P ball = const P(0, 0), target = const P(0, 0);
  Flight? flight;
  ShotQuality quality = ShotQuality.normal;

  // Judge the stroke once, before the receiver can intercept the shuttle.
  // A low pickup has a longer natural reach than an overhead strike.
  ShotQuality _qualityOf(Player p, Shot shot, Flight outgoing, double? power) {
    if (outgoing.fault) return ShotQuality.poor;
    if (p.served) return ShotQuality.normal;
    final contact = p.localOffset(outgoing.from - p.pos);
    final high = contact.z > 1.85;
    final ideal = P(
      p.backhand ? (high ? -.54 : -.39) : .31,
      high
          ? .36
          : outgoing.from.z < 1.1
          ? 1.15
          : .94,
    );
    final error = p == cpu && _blockStance != null
        ? (_blockStance! - p.pos).length / athleteScale
        : (contact.flat - ideal).length;
    final depth = outgoing.to.y.abs();
    if (error > .65 ||
        outgoing.from.z < .55 ||
        (shot == Shot.clear && depth < 3.8)) {
      return ShotQuality.poor;
    }
    final placed = switch (shot) {
      Shot.clear => depth >= 5.95,
      Shot.drop => depth <= 1.25,
      Shot.smash => contact.z >= 2.55 && (power ?? 1) >= .75,
      Shot.drive => depth >= 5.2,
    };
    return placed && error <= .25 ? ShotQuality.clean : ShotQuality.normal;
  }

  P initialHeading = const P(0, 0, -1);
  P get heading {
    final f = flight;
    if (f == null) return const P(0, 0, -1);
    if (!live) {
      final impact = f.velocity(f.duration);
      // Settle onto the cork and feather rim along the last shot direction.
      final rest = (impact.flat.unit - Body.up * .23).unit;
      return impact.unit.mix(rest, ease(0, .115, elapsed)).unit;
    }
    final outgoing = f.heading(elapsed);
    if (elapsed >= .04) return outgoing;
    // Fix the flip plane at launch so a reversal cannot switch sides mid-turn.
    final launch = f.heading(0);
    final arc = initialHeading.cross(launch);
    final tangent = arc.length > .001
        ? arc.unit.cross(initialHeading)
        : initialHeading
              .cross(initialHeading.z.abs() < .9 ? Body.up : const P(1, 0))
              .unit;
    final t = ease(0, .04, elapsed);
    final angle = acos(initialHeading.dot(launch).clamp(-1.0, 1.0)) * t;
    return (initialHeading * cos(angle) +
            tangent * sin(angle) +
            (outgoing - launch) * t)
        .unit;
  }

  Player? receiver;
  bool get live => phase == Phase.rally;
  bool missed = false;
  bool get canReturn => live && receiver == me && !missed;
  static const _inputLead = .15;
  bool get canBuffer {
    if (phase == Phase.ready) {
      return !serving && pendingServe != null && serviceTime >= -_inputLead;
    }
    return live &&
        receiver == cpu &&
        !missed &&
        !flight!.fault &&
        remaining <= _inputLead;
  }

  Shot? get requested => !live || missed || flight!.fault
      ? null
      : canReturn
      ? queued
      : bot;
  double standingTime = 0;
  static const _minSmashHeight = 2.02;
  static const _quickSwing = .18;
  double _idealSmash = 0, _lastSmash = -1;
  double _jumpPower = 1;

  // Use one timing model for the hint and the actual strike. Allow time for
  // footwork if a cross-court clear is still outside the player's reach.
  double get _smashTime {
    final spot =
        flight!.at(_idealSmash).flat - const P(.31, .36) * athleteScale;
    final travel = max(0.0, (spot - me.pos).length - .32) / (7.5 * me.pace);
    return max(_idealSmash, elapsed + max(_quickSwing, travel));
  }

  bool get smashReady =>
      canReturn &&
      queued != Shot.smash &&
      _lastSmash >= 0 &&
      _smashTime <= _lastSmash;

  double get remaining => contactTime - elapsed;
  int get side => (serving ? a : b).isEven ? 1 : -1;
  void reset() {
    a = b = 0;
    setScores.clear();
    me.resetFitness();
    cpu.resetFitness();
    serving = true;
    setup();
  }

  void setup() {
    phase = Phase.ready;
    elapsed = 0;
    hits = 0;
    missed = false;
    flight = null;
    quality = ShotQuality.normal;
    receiver = null;
    _clearInput();
    clearAim();
    info = '';
    for (final p in [me, cpu]) {
      p.pos = P(
        side * p.dir * .88,
        -p.dir * (serving == (p == me) ? 2.48 : 3.36),
      );
      p.velocity = const P(0, 0);
      p.swing = 1;
      p.backhand = false;
      p.jumpWeight = 0;
      p.served = false;
    }
    serviceTime = -serveDuration;
    pendingServe = null;
    ball = serveBall;
  }

  // A tap chooses one return so mouse users can aim and then click a shot.
  void selectAim(double direction) {
    if (!paused) aim = aim == direction ? 0 : direction;
  }

  void pressAim(double direction, Object input) {
    if (paused || phase == Phase.point || setFinished) return;
    // Defer a second tap's reset so a simultaneous shot uses the held side,
    // independent of which finger Flutter reports first.
    _toggleOnRelease = aim == direction && _holding == null;
    _aimPointer = input;
    aim = direction;
  }

  void clearAim() {
    _aimPointer = null;
    _toggleOnRelease = false;
    aim = 0;
  }

  void play(Shot s) {
    if (paused) return;
    if (phase == Phase.over) {
      reset();
      return;
    }
    if (phase == Phase.point || phase == Phase.setBreak) return;
    if (phase == Phase.ready) {
      if (serving && (s == Shot.clear || s == Shot.drop)) pendingServe ??= s;
    } else if (canReturn) {
      if (s == queued) return;
      _clearInput();
      queued = s;
      planContact(s);
    }
  }

  void hit(Player p, Shot s, bool serve) {
    final human = p == me, d = p.dir;
    final other = human ? cpu : me;
    final late = !serve && (ball.z < 1 || (ball.flat - p.pos).length > 1.12);
    if (serve) {
      s = s == Shot.clear ? Shot.clear : Shot.drop;
    }
    // Preserve the chosen swing even when a quick smash becomes a soft drop.
    var power = human && !serve ? charge : null;
    // Contact can precede finger-up on a late return. A held shot isn't a flick.
    if (power != null && s == Shot.drop && _holding != null) {
      power = max(weakDrop, power);
    }
    final net = power != null && s == Shot.drop && power < weakDrop;
    final fake = power != null && s == Shot.smash && power < .32;
    final touch =
        power != null &&
        p.backhand &&
        (s == Shot.clear || s == Shot.drive) &&
        power < .30;
    p.stroke = s;
    if (fake || touch) s = Shot.drop;
    p.contact = ball;
    p.swing = 0;
    p.served = serve;
    p.strikeOrigin = p.pos;
    hits++;

    sound(
      s == Shot.smash
          ? 'smash'
          : s == Shot.drop
          ? 'soft'
          : 'hit',
    );
    double x = human
        ? aim * 2.23
        : ((rng.nextDouble() < .55
                  ? (me.pos.x > 0 ? -1 : 1)
                  : (rng.nextBool() ? 1 : -1)) *
              (1.1 + rng.nextDouble() * 1.12));
    if (human) clearAim();
    if (serve) x = -side * d * (.55 + rng.nextDouble() * .91);
    if (late) x *= .65;
    final double y;
    if (serve) {
      y = s == Shot.clear ? 6.15 : 2.38;
    } else if (power == null) {
      y = [late ? 4.75 : 6.18, 1.04, 4.65, 5.55][s.index];
    } else if (net) {
      y = min(.42, ball.y.abs() * .18);
    } else if (fake || touch) {
      y = .80 + power * 1.8;
    } else {
      y = switch (s) {
        Shot.drop => .62 + 1.62 * power,
        Shot.clear when power > longClear => 6.78 + 2.2 * (power - longClear),
        Shot.clear when p.backhand =>
          1.34 + 5.26 * (power - .30) / (longClear - .30),
        Shot.clear => 3.1 + 3.5 * power / longClear,
        Shot.smash => 2.55 + 2.10 * power,
        Shot.drive => 1.75 + 4.56 * power,
      };
    }
    // Keep input thresholds and intentional faults independent of fatigue.
    final tired = p.fatigue;
    final depthLoss = switch (s) {
      Shot.clear => .12,
      Shot.drive => .10,
      Shot.smash => .06,
      Shot.drop => .04,
    };
    final depth = net || y > 6.7 ? y : y * (1 - depthLoss * tired);
    final end = P(x, d * depth);
    final dist = (end - ball.flat).length;
    var time = serve
        ? (s == Shot.clear ? 1.62 : .85)
        : switch (s) {
            Shot.clear => 1.06 + dist * .046,
            Shot.smash => .245 + dist * .024,
            Shot.drop => .46 + dist * .058,
            Shot.drive => .32 + dist * .038,
          };
    var clearance = s == Shot.clear
        ? min(2.3, 1.66 + .18 * ball.y.abs())
        : serve
        ? 1.655
        : 1.63;
    if (power != null) {
      switch (s) {
        case Shot.drop:
          clearance = net ? 1.18 + power * 1.55 : 1.59 + .52 * power * power;
          time += .24 * power;
        case Shot.clear:
          time = .81 + .043 * dist + .41 * power;
          clearance = 1.74 + .80 * power;
        case Shot.smash:
          // At full charge use the original smash flight, including its
          // net clearance. Lower charge adds hang time without a speed boost.
          time *= 1 + .72 * (1 - power);
          clearance += .095 * (1 - power);
        case Shot.drive:
          time *= 1.34 - .51 * power;
      }
    }
    time *=
        1 +
        tired *
            switch (s) {
              Shot.smash => .20,
              Shot.drive => .12,
              Shot.drop => .04,
              Shot.clear => 0.0,
            };
    if (serve) {
      p._work(s == Shot.clear ? .075 : .03);
    } else {
      p.swingCost(p.stroke, power ?? 1, ball, distance: dist);
    }
    final f = Flight(
      ball,
      end,
      time,
      [.185, .205, .202, .163][s.index],
      clearance,
      intoNet: net,
    );
    final u = f.crossing;
    quality = _qualityOf(p, s, f, power);
    final timeOfFlight = f.duration;
    initialHeading = flight?.heading(elapsed) ?? const P(0, 0, -1);
    flight = f;
    elapsed = 0;
    missed = false;
    receiver = other;
    other.jumpWeight = 0;
    phase = Phase.rally;
    contactTime = timeOfFlight;
    while (!f.fault &&
        contactTime > timeOfFlight * u + .04 &&
        f.at(contactTime).z <
            (s == Shot.clear
                ? 2.34 * athleteScale
                : s == Shot.drop
                ? .92
                : 1.34)) {
      contactTime -= .005;
    }
    standingTime = contactTime;
    // A buffered return belongs to this incoming shot only.
    if (human || f.fault) _clearInput();
    delay = human ? [.23, .14, .065][level] : .035;
    _blockStance = null;
    if (f.fault) {
      info = labels[s.index];
      target = other.pos;
      return;
    }
    if (!human) {
      // Recover behind the expected line of attack using the outgoing lift.
      // The defender cannot see the player's selected aim.
      _base = s == Shot.clear ? P(end.x * .14, 3.08) : const P(0, 3.32);
    } else if (s == Shot.smash) {
      _defendSmash(f);
    } else {
      bot = hits > 2 && s == Shot.clear && rng.nextDouble() < .48
          ? Shot.smash
          : [Shot.clear, Shot.drop, Shot.drive, Shot.clear][rng.nextInt(4)];
    }
    if (canReturn) _findSmashWindow(f);
    planContact(requested);
    info = serve
        ? (s == Shot.clear ? 'Long serve' : 'Short serve')
        : fake
        ? 'Smash feint'
        : labels[s.index];
  }

  void _defendSmash(Flight f) {
    // A split step permits a quicker lateral push than the normal recovery run.
    delay = [.067, .060, .055][level] + rng.nextDouble() * .059;
    _blockBoost = [9.0, 11.0, 14.0][level];
    final first = max(delay, f.duration * f.crossing + .02);
    final depth = (cpu.pos.y - .38).clamp(1.1, 3.55);
    // Meet the shuttle in front, allowing a deeper, lower block if needed.
    double best = double.infinity;
    for (double t = first; t < f.duration; t += .008) {
      final q = f.at(t);
      if (q.z < .48) break;
      if (q.z > 1.58) continue;
      final dx = (q.x - cpu.pos.x).abs();
      final available = t - delay;
      final travel = min(
        .5 * (32 + _blockBoost) * cpu.push * available * available,
        available * [4.45, 5.65, 6.7][level] * cpu.pace,
      );
      final stretch = max(0.0, dx - travel - .65);
      final cost =
          (q.y - depth).abs() + stretch * 1.3 + (q.z - 1.05).abs() * .4;
      if (cost < best) {
        best = cost;
        standingTime = t;
      }
    }
    final q = f.at(standingTime);
    final lateral = q.x - cpu.pos.x;
    final reach = lateral.abs();
    final front = q.z < .9 ? .84 : .61;
    _blockStance = P(q.x - lateral.clamp(-.22, .22), q.y + front);
    // A stretched defender blocks short or lifts. A balanced one can counter.
    final roll = rng.nextDouble();
    final stretched = reach > 1.45 || q.z < .85;
    bot = roll < (stretched ? .55 : .34)
        ? Shot.drop
        : !stretched && roll < .72
        ? Shot.drive
        : Shot.clear;
  }

  bool _canBlock() {
    final offset = cpu.pos - ball.flat;
    // Once the shuttle has passed the defender there is no second swing.
    return offset.y >= .04 && offset.length <= 1.19 && ball.z >= .39;
  }

  // Search once per incoming shot, from landing back to the net.
  void _findSmashWindow(Flight f) {
    _lastSmash = -1;
    _idealSmash = standingTime;
    final afterNet = f.duration * f.crossing + .04;
    for (double t = f.duration; t >= afterNet; t -= .005) {
      final z = f.at(t).z;
      if (z < _minSmashHeight) continue;
      if (_lastSmash < 0) _lastSmash = t;
      if (f.velocity(t).z > 0) break;
      _idealSmash = t;
      if (z >= (2.25 + .59 * me.jump) * athleteScale) break;
    }
  }

  // Intercept a descending clear earlier, close to the top of the jump.
  void planContact(Shot? shot) {
    final f = flight!;
    contactTime = standingTime;
    _jumpPower = receiver!.jump;
    if (shot == Shot.smash && receiver == me) {
      if (_lastSmash >= 0 && elapsed + _quickSwing <= _lastSmash) {
        contactTime = min(_lastSmash, _smashTime);
        // Wait a few frames if a short approach cannot reach the ideal height.
        while (contactTime + .005 <= _lastSmash &&
            f.at(contactTime).z >
                2.24 + .53 * min(me.jump, (contactTime - elapsed) / .36)) {
          contactTime += .005;
        }
        final height = f.at(contactTime).z;
        // A shorter jump keeps a late but playable shuttle above the shoulder.
        _jumpPower = min(
          ((height - _minSmashHeight) / .65).clamp(.24, me.jump),
          ((contactTime - elapsed) / .36).clamp(.24, 1.0),
        );
      } else {
        // Low balls still produce the requested overhead swing and a miss.
        contactTime = max(standingTime, elapsed + .40);
      }
    } else if (shot == Shot.smash && f.at(standingTime).z > 2.1) {
      final earliest = max(
        f.duration * f.crossing + .04,
        elapsed + preparationTime,
      );
      while (contactTime - .005 >= earliest &&
          f.at(contactTime).z < (2.32 + .59 * cpu.jump) * athleteScale) {
        final earlier = f.at(contactTime - .005);
        if (earlier.z <= f.at(contactTime).z) break;
        contactTime -= .005;
      }
    }
    target = f.at(contactTime).flat;
  }

  // Test the string bed at the strike instant using the same pose as the renderer.
  bool smashConnects(Player p) {
    final motion = pose(
      blue: p == me,
      time: 0,
      contact: p.localOffset(p.contact - p.pos),
      shot: Shot.smash,
      jumpWeight: p.jumpWeight,
      velocity: p.localOffset(p.velocity),
      step: p.step,
      clock: clock,
    );
    final strings = p.pos + p.worldOffset(motion.tip);
    // Include the cork radius and the distance travelled during the last tick.
    final tolerance = p == me ? .15 : .115 * athleteScale;
    return (strings - ball).length <= tolerance;
  }

  void score() {
    ball = flight!.to;
    final win = (receiver == cpu) != flight!.fault;
    if (win) {
      a++;
    } else {
      b++;
    }
    clearAim();
    serving = win;
    if (requested != null) {
      receiver!.swing = -remaining;
      // A swing still in preparation when the shuttle lands never reaches
      // the contact branch. Already recorded misses have no requested shot.
      final r = receiver!;
      if (requested == Shot.smash) r.jumpWeight = max(r.jumpWeight, _jumpPower);
      r.swingCost(requested!, r == me ? charge ?? 1 : 1, ball);
      receiver!.strikeOrigin = receiver!.pos;
    }
    sound('floor');
    elapsed = 0;
    _clearInput();
    // At 14-all play to a two-point lead. At 20-all the next rally decides.
    final leader = max(a, b);
    if (leader >= 15 && (a - b).abs() >= 2 || leader == 21) {
      setScores.add((a, b));
      phase = setsWon == 2 || setsLost == 2 ? Phase.over : Phase.setBreak;
    } else {
      phase = Phase.point;
    }
    info = flight!.net
        ? 'Net'
        : flight!.out
        ? 'Out'
        : win
        ? 'You score'
        : 'Opponent scores';
    for (final p in [me, cpu]) {
      p.finishRally();
      p.served = false;
      p.velocity = const P(0, 0);
    }
  }

  void tick(double dt) {
    if (paused) return;
    clock += dt;

    if (phase == Phase.point ||
        phase == Phase.ready ||
        phase == Phase.setBreak) {
      me.rest(dt);
      cpu.rest(dt);
    }
    if (phase == Phase.point || setFinished) {
      me.swing += dt;
      cpu.swing += dt;
      elapsed += dt;
      if (phase == Phase.point && elapsed >= .75) setup();
      if (phase == Phase.setBreak && elapsed >= 2.5) {
        // The previous set winner retains service at 0–0.
        a = b = 0;
        for (final p in [me, cpu]) {
          p.recover((100 - p.stamina) * .5);
        }
        setup();
      }
      return;
    }
    if (phase == Phase.ready) {
      // Only the bot starts a serve on the match clock.
      if (pendingServe == null) {
        if (serving) return;
        elapsed += dt;
        if (elapsed < .70) return;
        pendingServe = rng.nextBool() ? Shot.clear : Shot.drop;
      }
      serviceTime = min(0.0, serviceTime + dt);
      ball = serveBall;
      if (serviceTime == 0) {
        hit(server, pendingServe!, true);
        pendingServe = null;
      }
      return;
    }
    if (!live) return;
    elapsed += dt;
    final f = flight!, r = receiver!;
    ball = f.at(elapsed);
    if (f.net && elapsed >= f.crossing * f.duration) info = 'Net';
    final shot = requested;
    final intercept = f.at(contactTime);
    final overhead = shot == Shot.smash || intercept.z > 1.85;
    // Approach from the inside of the court. Lock the side to the intercept
    // rather than flipping the grip as the player runs past the shuttle.
    final backhand = shot != Shot.smash && target.x * r.dir < -.45;
    for (final p in [cpu, me]) {
      final incoming = r == p;
      final blocking = incoming && p == cpu && _blockStance != null;
      // Push back to base after a defensive lift, before the opponent
      // chooses a smash direction. Keep the normal follow-through on jumps.
      final recovering =
          !incoming &&
          p == cpu &&
          p.stroke == Shot.clear &&
          !p.served &&
          p.jumpWeight == 0;
      final recoveryDelay = recovering ? .095 : .135 + .20 * p.jumpWeight;
      final dest = blocking
          ? _blockStance!
          : incoming
          ? target -
                P(
                      (backhand ? (overhead ? -.54 : -.39) : .31) * p.dir,
                      (overhead
                              ? .36
                              : intercept.z < 1.1
                              ? 1.15
                              : .94) *
                          p.dir,
                    ) *
                    athleteScale
          : p == cpu
          ? _base
          : const P(-.05, -3.32);
      if (incoming && shot != null && remaining < preparationTime) {
        p.backhand = blocking
            ? (intercept.x - dest.x) * p.dir < -.12
            : backhand;
        p.stroke = shot;
        p.contact = intercept;
        if (shot == Shot.smash) {
          // Aim overhead even for a low feed. Never pull the racket down to it.
          if (p != me || intercept.z < _minSmashHeight) {
            p.contact = P(
              target.x,
              target.y,
              max(2.66 * athleteScale, intercept.z),
            );
          }
          p.jumpWeight = min(_jumpPower, p.jumpWeight + dt * 10);
        } else if (remaining > .36) {
          p.jumpWeight = 0;
        }
      }
      if (!incoming && p.swing > .61) p.jumpWeight = 0;
      p.run(
        (incoming && (elapsed < delay || missed || f.fault)) ||
                (!incoming && p.swing < recoveryDelay)
            ? p.pos
            : dest,
        dt,
        p == me ? 7.5 : [4.45, 5.65, 6.7][level],
        acceleration: blocking && elapsed >= delay
            ? 32 + _blockBoost
            : recovering
            ? 38
            : 32,
      );
    }
    if (remaining <= 0 && shot != null && elapsed < f.duration) {
      if (shot == Shot.smash || _blockStance != null) {
        if (_blockStance != null ? _canBlock() : smashConnects(r)) {
          hit(r, shot, false);
          return;
        }
        // Consume the swing once, keeping the incoming flight and its clock.
        if (r == me) clearAim();
        r.swingCost(shot, r == me ? charge ?? 1 : 1, ball);
        missed = true;
        _clearInput();
        r.swing = -remaining;
        r.strikeOrigin = r.pos;
        r.served = false;
      } else if ((r.pos - ball.flat).length < 1.32 && ball.z > .36) {
        hit(r, shot, false);
        return;
      }
    }
    if (elapsed >= f.duration) {
      score();
    }
  }
}
