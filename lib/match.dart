part of 'main.dart';

const labels = ['Clear', 'Drop', 'Smash', 'Drive'];

enum Phase { ready, rally, point, setBreak, over }

enum ShotQuality { clean, normal, poor }

typedef _Difficulty = ({
  String name,
  double speed,
  double reaction,
  double block,
  double push,
  double attack,
  double pace,
  double accuracy,
});

// Reaction and block delays are in seconds. Pace scales smash flight time.
const difficulties = <_Difficulty>[
  (
    name: 'Normal',
    speed: 6.32,
    reaction: .095,
    block: .060,
    push: 13.0,
    attack: .53,
    pace: .89,
    accuracy: .68,
  ),
  (
    name: 'Hard',
    speed: 7.10,
    reaction: .065,
    block: .055,
    push: 14.0,
    attack: .64,
    pace: .84,
    accuracy: .78,
  ),
  (
    name: 'Pro',
    speed: 7.55,
    reaction: .055,
    block: .047,
    push: 16.0,
    attack: .74,
    pace: .78,
    accuracy: .88,
  ),
  (
    name: 'Expert',
    speed: 8.05,
    reaction: .045,
    block: .040,
    push: 21.0,
    attack: .84,
    pace: .72,
    accuracy: .97,
  ),
];

class Player {
  final int dir;
  Player(this.dir);
  // Animation space always has the racket on positive X. Only the lateral
  // axis changes handedness. Score parity and shot targets stay in court space.
  bool leftHanded = false;
  int get lateral => leftHanded ? -dir : dir;
  P cover = const P(0, 0);
  double rallyEnergy = 100;
  double _strain = 0;
  // Preserve the model used by an existing input replay until the next serve.
  bool legacyRally = false;
  // Units are twice a percentage point. See career/RALLY_ENERGY.md.
  static const _energyPerHit = 100 / 200;
  void _spendRally(double units) {
    rallyEnergy = max(.0, rallyEnergy - units * _energyPerHit);
  }

  double get fatigue {
    final acute = 1 - ease(2, 91, rallyEnergy);
    return acute + (1 - acute) * .08 * _strain;
  }

  void startRally(double energy) {
    rallyEnergy = energy;
    _strain = 0;
  }

  // Simulated intercepts need identical reserves without draining the athlete.
  void prepareForecast(Player source) {
    swing = source.swing;
    pos = source.pos;
    velocity = source.velocity;
    rallyEnergy = source.rallyEnergy;
    _strain = source._strain;
    legacyRally = source.legacyRally;
    if (!legacyRally) {
      leftHanded = source.leftHanded;
      step = source.step;
      speedScale = source.speedScale;
      effortScale = source.effortScale;
    }
  }

  double effortScale = 1, speedScale = 1;
  double get pace => speedScale * (1 - .81 * fatigue);
  double get push => 1 - .84 * fatigue;
  double get jump => 1 - .72 * fatigue;

  void _work(double effort, {double explosive = 0}) {
    final load = effort * (1 + .12 * _strain);
    _spendRally((2 * load + 1.2 * explosive) * effortScale);
    _strain = min(1.0, _strain + effort * .56);
  }

  // Relative game costs. Separate the arm action at contact from the
  // approach, leg drive and braking already charged by footwork.
  void swingCost(
    Shot shot,
    double? power,
    P shuttle, {
    Flight? outgoing,
    bool block = false,
    double pressure = 0,
    bool feint = false,
    bool disguise = false,
    bool trick = false,
  }) {
    final reach = localOffset(shuttle - pos);
    final stretch = ease(.65, 1.35, reach.flat.length);
    final low = 1 - ease(.42, 1.42, reach.z);
    final lunge = .055 * stretch + .065 * low;
    final rotation = backhand ? (reach.z > 1.85 ? .038 : .014) : 0.0;

    // Use the resolved flight for both players. A bot's tap is not a
    // full-power swing. A miss still costs the intended arm and leg effort.
    final distance = outgoing == null
        ? .0
        : (outgoing.to - shuttle.flat).length;
    final range = ease(2, 12, distance);
    final speed = outgoing?.velocity(0).length ?? .0;
    final effort =
        power ??
        (outgoing == null
            ? 1.0
            : switch (shot) {
                Shot.drop => .16 + .35 * range,
                Shot.drive => .35 + .65 * ease(8, 38, speed),
                Shot.clear => .35 + .65 * range,
                Shot.smash => .60 + .40 * ease(16, 55, speed),
              });
    final acceleration = effort * effort;
    final arm = switch (shot) {
      Shot.drop => .018 + .022 * effort + .034 * range,
      Shot.drive => .042 + .056 * acceleration + .024 * range,
      Shot.clear => .047 + .060 * acceleration + .066 * range + .022 * low,
      Shot.smash => .065 + .34 * acceleration + .024 * range,
    };
    // A short block redirects pace. A disguised drop retains the wind-up
    // and landing, but does not spend the energy of a full smash.
    final swing = block && shot == Shot.drop ? .72 * arm : arm;
    final jumpLoad = shot == Shot.smash || feint || trick
        ? .17 * jumpWeight
        : .0;
    final preparation = trick
        ? .10
        : disguise
        ? .055
        : feint
        ? .045
        : .0;
    // Charge for the actual angle, not for holding an arrow or for drift.
    final side = outgoing == null || legacyRally
        ? .0
        : ease(.35, 4.5, (outgoing.to.x - shuttle.x).abs());
    final redirect = side * (.018 + .022 * effort);
    final absorption = block && !legacyRally ? .045 * pressure : .0;
    _work(
      swing + jumpLoad + rotation + lunge + preparation + redirect + absorption,
      explosive:
          jumpLoad + lunge + (shot == Shot.smash ? .34 * acceleration : 0),
    );
  }

  void footwork(double dt, double distance, P before) {
    // Integrate speed and velocity changes, not the number of frames.
    // A turn at constant speed still requires braking and pushing off.
    final initial = before.length, current = velocity.length;
    final speed = (initial + current) * .5;
    final change = current - initial;
    final steering = max(0.0, (velocity - before).length - change.abs());
    final sprint = ease(1.5, 6.5, speed);
    final travel =
        distance * (legacyRally ? .011 + .014 * sprint : .013 + .023 * sprint);
    final burst =
        speed *
        (change.abs() * (change > 0 ? .00125 : .0008) + .00145 * steering);
    // A high clear buys breathing room only if the player can slow down.
    _strain *= exp(-dt * (.045 + .39 * (1 - sprint)));
    _work(travel + burst, explosive: burst + travel * sprint);
  }

  P pos = const P(0, 0), velocity = const P(0, 0), contact = const P(0, 0);
  double step = 0, swing = 1, jumpWeight = 0;
  double windup = preparationTime;
  // Compress a late takeoff without skipping the crouch or moving contact.
  double preparationClock(double remaining) {
    if ((stroke != Shot.smash && slice == 0) ||
        windup >= preparationTime ||
        remaining <= 0) {
      return -remaining;
    }
    return -remaining * preparationTime / windup;
  }

  double impact = 0;
  bool served = false, backhand = false, blockingSmash = false;
  double slice = 0;
  // Seconds available for the two-beat preparation, retained for follow-through.
  double beat = 0;
  P strikeOrigin = const P(0, 0);
  Shot stroke = Shot.clear;
  P worldOffset(P v) => P(v.x * lateral, v.y * dir, v.z) * athleteScale;
  P localOffset(P v) => P(v.x * lateral, v.y * dir, v.z) * (1 / athleteScale);

  // Advance by actual court travel, not requested velocity at the boundary.
  // Start the outside foot first, and lengthen the stride as pace builds.
  void _advanceFeet(P start, double distance, double dt, double initialSpeed) {
    if (distance < .000001 || dt <= 0) return;
    if (initialSpeed < .12 && velocity.length >= .12) {
      step = (pos.x - start.x) * dir < 0 ? pi : 0;
    }
    final metres = distance / athleteScale;
    final stride = strideLength(metres / dt);
    step = (step + pi * metres / stride) % (2 * pi);
  }

  // Continue the last stride without charging stamina after the point.
  void slowDown(double dt) {
    swing += dt;
    final speed = velocity.length;
    if (speed == 0) return;
    const braking = 19.0;
    final moving = min(dt, speed / braking);
    final distance = moving * (speed - .5 * braking * moving);
    final start = pos;
    final next = pos + velocity.unit * distance;
    pos = P(next.x.clamp(-2.8, 2.8), -dir * (-dir * next.y).clamp(.55, 6.6));
    _advanceFeet(start, (pos - start).length, dt, speed);
    velocity = velocity.unit * max(.0, speed - braking * dt);
  }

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
    final distance = (pos - start).length;
    footwork(dt, distance, before);
    _advanceFeet(start, distance, dt, before.length);
    swing += dt;
  }
}

class Match {
  final void Function(SoundCue) sound;
  Match(this.sound, {Random? random}) : rng = random ?? Random() {
    setup();
  }
  Random rng;
  final crowd = _Crowd();
  double pointAt = double.negativeInfinity;
  bool lastPointWon = false;
  _Ruling? _ruling;
  final _officialPictures = _OfficialPictures();
  // Cosmetic choices must not change the bot's next tactical decision.
  final _gestures = Random();
  final _closing = <Player, _Farewell>{};
  double _celebration = 0;
  double _watchYaw = 0, _watchPitch = 0;

  void _watchOut(double dt) {
    if (_leaveAt == null) return;
    final watcher = receiver ?? cpu;
    final toCork =
        watcher.localOffset(ball - watcher.pos) - const P(0, 0, 1.58);
    // Keep looking over the same shoulder as a deep clear passes overhead.
    final yaw = toCork.y < 0 && toCork.x.abs() < .25
        ? (_watchYaw < 0 ? -1.0 : 1.0) * 1.68
        : atan2(-toCork.x, toCork.y).clamp(-1.68, 1.68);
    final pitch = atan2(toCork.z, toCork.flat.length).clamp(-.62, .72);
    _watchYaw += (yaw - _watchYaw).clamp(-7 * dt, 7 * dt);
    _watchPitch += (pitch - _watchPitch).clamp(-5 * dt, 5 * dt);
  }

  final me = Player(1), cpu = Player(-1);
  static const initialBottles = 1000;
  int bottles = initialBottles;
  bool get canDrink =>
      !paused &&
      (phase == Phase.ready || live) &&
      bottles > 0 &&
      me.rallyEnergy < 100;

  /// Energy each player starts a rally with after [played] points.
  double openingEnergy(Player p, int played) => max(80.0, 100.0 - played);

  bool drink() {
    if (!canDrink) return false;
    bottles--;
    me.rallyEnergy = min(100.0, me.rallyEnergy + 30);
    return true;
  }

  int a = 0, b = 0, hits = 0, level = 1;
  _Difficulty? _customSkill;
  _Difficulty get _skill => _customSkill ?? difficulties[level];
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
  bool twoBeatQueued = false;
  bool _botBeat = false;
  double _nextBotBeat = 0;
  double _misstep = 0;
  double _biteUntil = 0;
  double _lastTap = double.negativeInfinity;
  static const _doubleTap = .32;
  Object? _aimPointer;
  MatchMode _mode = MatchMode.singles;
  MatchMode get mode => _mode;
  bool get doubles => mode != MatchMode.singles;
  Sidelines get sidelines => doubles ? Sidelines.doubles : Sidelines.singles;
  final partner = Player(1), rival = Player(-1);
  late Player _nearRight = me, _farRight = cpu;
  late final _singles = [me, cpu], _pairs = [me, partner, cpu, rival];
  List<Player> get players => doubles ? _pairs : _singles;
  bool mixedWoman = false;
  bool isWoman(Player p) =>
      mode == MatchMode.women ||
      (mode == MatchMode.mixed &&
          (p == rival || (p.dir == 1 && (p == me) == mixedWoman)));
  void startMode(MatchMode mode, {bool asWoman = false}) {
    _mode = mode;
    mixedWoman = mode == MatchMode.mixed && asWoman;
    reset();
  }

  Player? _lastHitter;
  static const aimWindow = .72;
  double _aimStart = 0, _aimLocked = .66;
  bool _aimWarned = false;
  // Classify by the original interception window, never the time left when
  // the button goes down. Waiting on a slow feed must not grant a free angle.
  bool get _defensiveAim =>
      canReturn &&
      !(_lastHitter?.served ?? false) &&
      (_incomingSmash ||
          _lastHitter?.stroke == Shot.drive ||
          (_lastHitter?.stroke == Shot.drop && standingTime < aimWindow));

  double get aimCharge => aim == 0
      ? 0
      : _defensiveAim
      ? 1
      : _aimPointer == null
      ? _aimLocked
      : ((clock - _aimStart) / aimWindow).clamp(0.0, 1.0);
  // Moving away from the centre gives a longer diagonal to the opposite
  // sideline. Use the stance at contact, not the racket's lateral offset.
  double get aimLimit {
    if (_defensiveAim) return 1;
    final base = sidelines.limit;
    if (aim == 0 || (phase == Phase.ready && serving)) return base;
    final cross = ease(.35, .85, -me.pos.x * aim);
    return base + (1 - base) * cross;
  }

  bool get wide => aimCharge > aimLimit + 1e-9;

  bool takeAimWarning(double frameSeconds) {
    if (_aimPointer == null || _aimWarned || paused) return false;
    final limit = aimLimit;
    // Leave time for touch release and haptic latency before the line.
    const warningSeconds = .340;
    if (limit >= 1) return false;
    final lead = min(frameSeconds / 2, .010);
    if ((limit - aimCharge) * aimWindow > warningSeconds + lead) return false;
    _aimWarned = true;
    return true;
  }

  double get _aimX {
    if (aim == 0) return 0;
    final edge = sidelines.halfWidth;
    if (_defensiveAim) return aim.sign * (edge - .08);
    final limit = aimLimit;
    final power = aimCharge;
    if (wide) {
      return aim * (edge + .06 + .22 * (power - limit) / (1 - limit));
    }
    // Blend the extra cross-court range into the last part of the ring.
    // A 90% diagonal stays close to the corner even before full charge.
    final progress = min(1.0, power / limit);
    final cross = (limit - sidelines.limit) / (1 - sidelines.limit);
    final reach = progress + .55 * cross * progress * (1 - progress);
    return aim * min(edge, .92 + (edge - .92) * reach);
  }

  double _start = 0, _window = .5;
  double? _locked;
  double? get charge {
    if (twoBeatQueued) return queued == Shot.drop ? .30 : .78;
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
    if (paused || trickQueued) return;
    if (!live && !canBuffer) {
      play(shot);
      return;
    }
    // Accept a press just ahead of the opponent's contact. Keep its original
    // charge clock but wait for the incoming flight to plan the interception.
    final returnNow = canReturn || (shot == Shot.smash && _canCallSmash);
    if (!returnNow && !canBuffer) return;
    final doubleTap =
        (shot == Shot.drop || shot == Shot.clear) &&
        queued == shot &&
        _holding == null &&
        clock - _lastTap <= _doubleTap;
    if (twoBeatQueued && queued == shot) return;
    if (returnNow) {
      play(shot);
    } else {
      if (queued != shot) _clearInput();
      queued = shot;
    }
    twoBeatQueued = doubleTap;
    _lastTap = double.negativeInfinity;
    _holding = input;
    _locked = null;
    _start = clock;
    _window = canReturn ? (remaining * .85).clamp(.18, .5) : .5;
    if (doubleTap && canReturn) planContact(shot);
  }

  void release(Object input, {bool cancel = false}) {
    if (input == _aimPointer) {
      _aimLocked = aimCharge;
      _aimPointer = null;
      if (cancel) clearAim();
      return;
    }
    if (_holding != input) return;
    if (!twoBeatQueued && clock - _start <= .19) _lastTap = _start;
    _locked = charge;
    _holding = null;
    if (cancel) {
      _clearInput();
      if (canReturn) planContact(null);
    }
  }

  void _clearInput() {
    _lastTap = double.negativeInfinity;
    twoBeatQueued = false;
    trickQueued = false;
    queued = null;
    _holding = null;
    _locked = null;
  }

  double serviceTime = -serveDuration;
  Player get server => doubles
      ? _court(serving, side)
      : serving
      ? me
      : cpu;
  P get serveBall {
    final local = serviceCork(serviceTime);
    return server.pos + server.worldOffset(local);
  }

  Shot bot = Shot.clear;
  bool _incomingSmash = false;
  bool _botLift = false;
  // Learn only from completed defensive returns. Keep the read across
  // rallies and forget it when the player starts a new match.
  double _liftRead = 0;
  double _sideRead = 0, _depthRead = 0, _smashRead = .5;
  double _beatRead = 0, _beatDepth = 0;
  String? get _style => _customSkill?.name;
  double get _tactics => const [.34, .55, .78, 1.0][level];

  // Recover towards the repeated finish before the opponent swings.
  // Alternating short and long disguises cancel the positional bias.
  double get _coverDepth {
    final tired = ease(.50, .98, cpu.fatigue);
    return _beatDepth * (.45 + .86 * tired) * (.65 + .35 * _tactics);
  }

  double _flipTime = .04;
  P? _blockStance;
  double? _leaveAt;
  static const _playerDelay = .035, _blockWindup = .060;
  static const _playerBoost = 14.0, _playerSpeed = 7.5;
  P _base = const P(0, 3.32);
  double _blockBoost = 0;
  P ball = const P(0, 0), target = const P(0, 0);
  Flight? flight;
  ShotQuality quality = ShotQuality.normal;

  // A delayed low contact needs a closer plant so the strings can still
  // reach the cork after the pause.
  double _stanceDepth(Player p, bool high, double height) {
    if (high) return .36;
    if (p.beat > 0) return .91;
    return height < 1.1 ? 1.15 : .94;
  }

  double _stanceSide(Player p, bool high, bool backhand) {
    if (!high && p.beat > 0) return backhand ? -.55 : .57;
    return backhand ? (high ? -.54 : -.39) : .31;
  }

  // Judge the stroke once, before the receiver can intercept the shuttle.
  // A low pickup has a longer natural reach than an overhead strike.
  ShotQuality _qualityOf(Player p, Shot shot, Flight outgoing, double? power) {
    if (outgoing.fault) return ShotQuality.poor;
    if (p.served) return ShotQuality.normal;
    final contact = p.localOffset(outgoing.from - p.pos);
    final high = contact.z > 1.85;
    final ideal = P(
      _stanceSide(p, high, p.backhand),
      _stanceDepth(p, high, outgoing.from.z),
    );
    final error = _blockStance != null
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
      final tilt = ball.z * 3;
      return impact.unit
          .mix((rest + Body.up * tilt).unit, ease(0, .13, elapsed))
          .unit;
    }
    return f.launchHeading(elapsed, initialHeading, _flipTime);
  }

  Player? receiver;
  bool get live => phase == Phase.rally;
  bool missed = false;
  bool get canReturn => live && receiver == me && !missed;
  static const _inputLead = .15;
  bool get canBuffer {
    if (phase == Phase.ready) {
      return serviceReceiver == me &&
          pendingServe != null &&
          serviceTime >= -_inputLead;
    }
    return live &&
        receiver?.dir == -1 &&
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
        flight!.at(_idealSmash).flat - me.worldOffset(const P(.31, .36));
    final travel =
        max(0.0, (spot - me.pos).length - .32) / (_playerSpeed * me.pace);
    return max(_idealSmash, elapsed + max(_quickSwing, travel));
  }

  bool get smashReady =>
      (canReturn || _canCallSmash) &&
      !trickQueued &&
      queued != Shot.smash &&
      _lastSmash >= 0 &&
      _smashTime <= _lastSmash;

  bool trickQueued = false;
  bool _trickOffered = false;
  double _nextTrick = 0;

  // A late choice on the backhand side needs an extra step around the cork.
  double _trickLead = .20;
  static const _trickGrace = .10, _trickWindow = .80;
  bool _trickEvaluated = false;

  bool get _acceptTrick =>
      _trickOffered &&
      !paused &&
      canReturn &&
      queued == null &&
      remaining >= _trickLead;
  bool get trickReady => _acceptTrick && remaining >= _trickLead + _trickGrace;

  void _offerTrick(Flight f) {
    if (_trickOffered ||
        _trickEvaluated ||
        clock < _nextTrick ||
        queued != null ||
        me.rallyEnergy < 12 ||
        _blockStance != null ||
        f.fault) {
      return;
    }
    final q = f.at(standingTime);
    final reverse = q.x * me.lateral < -.45;
    final lead = reverse ? .28 : .20;
    if (me.legacyRally) {
      if (remaining < .88 || remaining > 1.08) return;
    } else {
      // Evaluate once per flight and skip offers too short to react to.
      _trickEvaluated = true;
      if (remaining < lead + _trickGrace + _trickWindow) return;
    }
    if (q.z < 2.12 ||
        q.y > -1.4 ||
        q.x.abs() > 2.05 ||
        f.velocity(standingTime).z >= 0) {
      return;
    }
    final stance = q.flat - me.worldOffset(const P(.31, .36));
    if (me.legacyRally) {
      final walk = (stance - me.pos).length;
      if (walk > .25 + _playerSpeed * me.pace * (remaining - .32)) return;
      _trickLead = .38;
    } else {
      // Simulate a tap at the end of the grace period, including momentum,
      // fatigue and any wrong first step. Leave the live player's energy alone.
      final normal =
          q.flat - me.worldOffset(P(_stanceSide(me, true, reverse), .36));
      final runner = Player(me.dir)..prepareForecast(me);
      for (double t = elapsed; t < standingTime; t += .008) {
        final dest = t < _biteUntil
            ? runner.pos + P(0, .46 * _misstep)
            : t < delay
            ? runner.pos
            : standingTime - t > lead
            ? normal
            : stance;
        runner.run(dest, min(.008, standingTime - t), _playerSpeed);
      }
      if ((runner.pos - stance).length > .23) return;
      _trickLead = lead;
    }
    _trickOffered = true;
    _nextTrick = clock + 18;
  }

  void playTrick() {
    if (!_acceptTrick) return;
    _clearInput();
    trickQueued = true;
    queued = Shot.drop;
    planContact(Shot.drop);
    me.windup = me.legacyRally
        ? preparationTime
        : min(preparationTime, remaining);
    info = 'Trickshot';
  }

  double _sliceSide() => aim != 0
      ? aim
      : target.x.abs() > .35
      ? -target.x.sign
      : cpu.pos.x > 0
      ? -1
      : 1;

  double get remaining => contactTime - elapsed;
  int get side => (serving ? a : b).isEven ? 1 : -1;
  void reset() {
    _closing.clear();
    _nextBotBeat = 0;
    _celebration = 0;
    _liftRead = _sideRead = _depthRead = 0;
    _beatRead = _beatDepth = 0;
    _smashRead = .5;
    _nextTrick = 0;
    crowd.nextVenue();
    pointAt = double.negativeInfinity;
    a = b = 0;
    setScores.clear();
    _nearRight = me;
    _farRight = cpu;
    serving = true;
    setup();
  }

  void setup() {
    _ruling = null;
    _misstep = _biteUntil = 0;
    _botBeat = false;
    _leaveAt = null;
    _watchYaw = _watchPitch = 0;
    phase = Phase.ready;
    elapsed = 0;
    hits = 0;
    missed = false;
    _trickOffered = false;
    _trickEvaluated = false;
    flight = null;
    _incomingSmash = false;
    _botLift = false;
    _blockStance = null;
    quality = ShotQuality.normal;
    receiver = null;
    _lastHitter = null;
    _clearInput();
    clearAim();
    info = '';
    // Count points once, including past sets. Rebuilding the ready state
    // never charges either player for an additional rally.
    final played = setScores.fold<int>(a + b, (n, set) => n + set.$1 + set.$2);
    for (final p in players) {
      p.legacyRally = false;
      p.startRally(openingEnergy(p, played));
      p.pos = doubles
          ? _pairStart(p)
          : P(
              side * p.dir * .88,
              -p.dir * (serving == (p == me) ? 2.48 : 3.36) +
                  (p == cpu && serving ? _coverDepth * .65 : 0),
            );
      p.cover = p.pos;
      p.velocity = const P(0, 0);
      p.step = 0;
      p.swing = 1;
      p.backhand = false;
      p.slice = 0;
      p.beat = 0;
      p.jumpWeight = 0;
      p.windup = preparationTime;
      p.impact = 0;
      p.blockingSmash = false;
      p.served = false;
    }
    serviceTime = -serveDuration;
    pendingServe = null;
    ball = serveBall;
  }

  // Direction and stroke use independent pointers. The most recent
  // direction stays locked until contact, even if the shot is queued later.
  void selectAim(double direction) {
    if (paused || phase == Phase.point || setFinished) return;
    clearAim();
    aim = direction;
  }

  void pressAim(double direction, Object input) {
    if (paused || phase == Phase.point || setFinished) return;
    _aimPointer = input;
    _aimStart = clock;
    _aimWarned = false;
    aim = direction;
  }

  void clearAim() {
    _aimPointer = null;
    _aimLocked = .66;
    aim = 0;
  }

  void play(Shot s) {
    if (paused || trickQueued) return;
    if (s == Shot.smash && _canCallSmash) _callSmash();
    if (phase == Phase.over) {
      reset();
      return;
    }
    if (phase == Phase.point || phase == Phase.setBreak) return;
    if (phase == Phase.ready) {
      if (server == me && (s == Shot.clear || s == Shot.drop)) {
        pendingServe ??= s;
      }
    } else if (canReturn) {
      if (s == queued && !trickQueued) return;
      _clearInput();
      queued = s;
      planContact(s);
    }
  }

  // Read the opponent's recovery step, never the shot or aim they queued.
  double _placeReply(Shot shot) {
    final skill = _skill;
    final predicted = me.pos.x + me.velocity.x * .17;
    // Aim behind a fast recovery only if braking carries them past centre.
    final exposed =
        predicted +
        me.velocity.x *
            me.velocity.x.abs() *
            _tactics /
            max(10.0, 64 * me.push);
    final side = exposed.abs() < .15 || rng.nextDouble() > skill.accuracy
        ? (rng.nextBool() ? 1 : -1)
        : (exposed > 0 ? -1 : 1);
    if (shot == Shot.smash && rng.nextDouble() < .12) {
      return (predicted - .18 * me.lateral).clamp(-2.25, 2.25);
    }
    final margin = switch (shot) {
      Shot.clear => .22,
      Shot.drop => .30,
      Shot.drive => .38,
      Shot.smash => .13,
    };
    return side *
        (sidelines.halfWidth -
            margin -
            (1 - skill.accuracy) * .9 -
            rng.nextDouble() * (.52 - .36 * _tactics));
  }

  // A lift after a smash is a new decision. On a deep return, recover
  // and move the defender front to back before attacking another short lift.
  Shot _chooseReply(Shot incoming, Flight f, bool serve, bool liftedSmash) {
    final q = f.at(standingTime);
    final deep = f.to.y > 5.45;
    final previous = cpu.served || hits == 1 ? null : cpu.stroke;
    final pressure = cpu.fatigue;
    final shortLift = incoming == Shot.clear && f.to.y < 5.1;
    if (incoming == Shot.clear &&
        (cpu.legacyRally || !(liftedSmash && f.to.x.abs() > 1.75)) &&
        q.z > 2.1 &&
        cpu.rallyEnergy > 12 &&
        !(liftedSmash && deep)) {
      final chance =
          (_skill.attack +
              (shortLift ? .14 : 0) -
              (deep ? .18 : 0) -
              (shortLift ? 0 : .38 * _liftRead * _skill.accuracy) -
              pressure * .32) *
          (serve
              ? .48
              : liftedSmash
              ? .43
              : 1.0);
      final risk = _style == 'Anchor' && hits > 10 ? .8 : 1;
      if (rng.nextDouble() < chance * risk) return Shot.smash;
    }
    final depth = -(me.pos.y + me.velocity.y * .15);
    final forward = 1 - ease(1.7, 3.6, depth);
    final back = ease(3.1, 5.2, depth);
    final stretched =
        (q.flat - cpu.pos).length >
        max(.0, standingTime - delay - .18) * cpu.pace * _skill.speed;
    // Buy time to recover instead of trading quick shots off balance.
    final recoveryLift = stretched
        ? 2.2 * ease(.55, .98, pressure) * _beatRead * (1 - back)
        : .0;
    // A lift buys recovery time, a tight drop punishes a deep defender,
    // and a flat push changes tempo when the defender is still moving.
    // Keep the shuttle down against aggressive overhead players. Move
    // them off the net with a punch to the back after drawing them in.
    // A tired defender cannot cover a second diagonal as quickly. Place
    // the shuttle into the open half when constructing the next attack.
    if (!stretched && rng.nextDouble() < _tactics * me.fatigue) {
      if (depth > 3.55) return Shot.drop;
      if (depth < 3.0) return q.z >= 1.12 ? Shot.drive : Shot.clear;
    }
    final punishLift = _smashRead * _tactics;
    var clear =
        recoveryLift +
        (1 - .75 * punishLift) *
            (.38 + forward * 1.5 + pressure + (stretched ? .9 : 0)) *
            (previous == Shot.clear ? .52 : 1);
    var drop =
        (.42 +
            back * (1.8 + _tactics) +
            .48 * punishLift +
            (liftedSmash ? .45 : 0)) *
        (previous == Shot.drop ? .45 : 1);
    var drive = q.z < 1.12 || stretched
        ? .0
        : .28 +
              _tactics * (forward * 1.7 + (previous == Shot.drop ? .8 : .15)) +
              .42 * ease(.5, 3, me.velocity.length) +
              _skill.accuracy * (liftedSmash ? .85 : .30);
    if (_style == 'Retriever') clear *= 1.35;
    if (_style == 'Sculptor' && depth > 3.5) drop *= 1.4;
    if (_style == 'Rush') drive *= 1.35;
    final roll = rng.nextDouble() * (clear + drop + drive);
    return roll < clear
        ? Shot.clear
        : roll < clear + drop
        ? Shot.drop
        : Shot.drive;
  }

  void hit(Player p, Shot s, bool serve) {
    final human = p == me, d = p.dir;
    final other = p.dir == 1 ? cpu : me;
    final opponent = doubles && p.dir == 1 ? cpu : me;
    final late = !serve && (ball.z < 1 || (ball.flat - p.pos).length > 1.12);
    if (serve) {
      s = s == Shot.clear ? Shot.clear : Shot.drop;
    }
    // Preserve the chosen swing even when a quick smash becomes a soft drop.
    final trick = human && !serve && trickQueued && s == Shot.drop;
    final twoBeat = !serve && p.beat > 0 && (s == Shot.drop || s == Shot.clear);
    if (!twoBeat) p.beat = 0;
    if (!human && twoBeat) _nextBotBeat = clock + 5.5;
    _botBeat = false;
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
    p.slice = trick ? _sliceSide() : 0;
    p.stroke = s;
    if (fake || touch) s = Shot.drop;
    p.contact = ball;
    p.swing = 0;
    p.served = serve;
    p.strikeOrigin = p.pos;
    hits++;

    final attacking = !human && s == Shot.smash;
    final defendCorner = human && !serve && aim != 0 && _defensiveAim;
    double x = human
        ? _aimX
        : serve
        ? 0
        : doubles
        ? _pairAim(p, s)
        : _placeReply(s);
    if (serve) {
      // Service must still go to the diagonal box.
      x =
          -side *
          d *
          (human && aim != 0 ? x.abs() : .55 + rng.nextDouble() * .91);
    }
    if (trick && aim == 0) x = p.slice * (sidelines.halfWidth - .46);
    if (human) clearAim();
    if (late && !human) x *= .65 + .22 * _tactics;
    final double y;
    if (serve) {
      y = s == Shot.clear ? (doubles ? 5.78 : 6.48) : 2.38;
    } else if (twoBeat) {
      y = s == Shot.drop ? .68 : 6.42;
    } else if (trick) {
      y = .94 + .35 * p.fatigue;
    } else if (attacking) {
      // A short lift allows a steeper angle than a baseline clear.
      y = 3.15 + .29 * ball.y.abs() + rng.nextDouble() * .68;
    } else if (!human && s == Shot.drop) {
      y = .76 + .47 * rng.nextDouble() + (late ? .24 : 0);
    } else if (!human && s == Shot.drive) {
      y = opponent.pos.y.abs() < 3.0
          ? 6.06 + .32 * _tactics
          : 4.26 + .92 * rng.nextDouble();
    } else if (power == null) {
      y = [late ? 5.15 : 6.53, 1.04, 4.65, 5.55][s.index];
    } else if (net) {
      y = min(.42, ball.y.abs() * .18);
    } else if (fake || touch) {
      y = .80 + power * 1.8;
    } else {
      y = switch (s) {
        Shot.drop => .62 + 1.62 * power,
        Shot.clear when power > longClear => 6.78 + 2.2 * (power - longClear),
        Shot.clear when p.backhand => 1.34 + 5.33 * ease(.30, longClear, power),
        Shot.clear =>
          3.15 + 3.52 * (1 - pow(1 - power / longClear, 1.65)).toDouble(),
        Shot.smash => 2.55 + 2.10 * power,
        Shot.drive => 1.75 + 4.56 * power,
      };
    }
    // Keep input thresholds and intentional faults independent of fatigue.
    final tired = p.fatigue;
    final depthLoss = switch (s) {
      Shot.clear => .38,
      Shot.drive => .32,
      Shot.smash => .22,
      Shot.drop => .09,
    };
    final depth = serve || net || y > 6.7
        ? y
        : y * (1 - depthLoss * tired * tired);
    // Some incoming speed survives a block. A soft hand absorbs more
    // than a drive. Preserve the intended errors and the safe clear limit.
    final incoming = flight?.velocity(elapsed) ?? const P(0, 0);
    final pressure = ease(4, 16, incoming.length);
    final block = _incomingSmash && s != Shot.smash && !net && y <= 6.7;
    final rebound = block ? pressure * (s == Shot.drop ? .13 : .26) : 0.0;
    if (human &&
        this is _CareerMatch &&
        late &&
        !serve &&
        x.abs() <= sidelines.halfWidth) {
      final precision = (this as _CareerMatch).season.stat('accuracy');
      x -= x.sign * min(x.abs(), .12 * tired * (1 - min(.5, .018 * precision)));
    }
    final end = P(x, d * (block ? min(6.65, depth + rebound) : depth));
    if (human &&
        _incomingSmash &&
        !net &&
        y <= 6.7 &&
        x.abs() <= sidelines.halfWidth) {
      final lift = s == Shot.clear ? ease(4.0, 5.45, end.y) : .0;
      _liftRead += .36 * (lift - _liftRead);
    }
    // Only learn from in-bounds replies, after feints and slices resolve.
    if (human && !serve && !net && y <= 6.7 && x.abs() <= sidelines.halfWidth) {
      _sideRead += .24 * (x / sidelines.halfWidth - _sideRead);
      _depthRead += .24 * ((end.y - 3.35) / 3.35 - _depthRead);
      if (_lastHitter?.stroke == Shot.clear) {
        _smashRead += .32 * ((s == Shot.smash ? 1 : 0) - _smashRead);
      }
    }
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
          time = .81 + .043 * dist + .53 * power;
          clearance = 1.74 + .80 * power;
        case Shot.smash:
          // Partial swings still hang longer than a full smash.
          time *= 1 + .72 * (1 - power);
          clearance += .095 * (1 - power);
        case Shot.drive:
          time *= 1.34 - .51 * power;
      }
    }
    if (trick) {
      // The sliced face takes pace off the cork just above the tape.
      clearance = 1.59;
      time = .44 + .054 * dist;
    }
    if (twoBeat) {
      clearance = s == Shot.drop ? 1.565 : 2.28;
      time = s == Shot.drop ? .44 + .055 * dist : 1.12 + .044 * dist;
    }
    if (!human && !serve && !late && !twoBeat) {
      if (s == Shot.drive) {
        time *= 1 - .27 * _tactics;
      } else if (s == Shot.drop && opponent.pos.y.abs() > 3.6) {
        clearance = 1.585;
        time *= 1 - .18 * _tactics;
      }
    }
    // A backhand has a shorter acceleration path than a forehand.
    if (!human && !serve && p.backhand && s != Shot.smash) {
      time *= s == Shot.drive ? 1.10 : 1.07;
    }
    if (attacking) {
      time *= _skill.pace;
      clearance = 1.60;
    }
    if (s == Shot.smash) time *= 1 - .075 * ease(.58, 1, power ?? 1);
    if (block) time *= 1 - .065 * pressure;
    time *=
        1 +
        tired *
            switch (s) {
              Shot.smash => .71,
              Shot.drive => .40,
              Shot.drop => .09,
              Shot.clear => .12,
            };
    if (human &&
        this is _CareerMatch &&
        !serve &&
        (s == Shot.smash || s == Shot.clear)) {
      time /= 1 + min(.08, .003 * (this as _CareerMatch).season.stat('power'));
    }
    var f = Flight(
      ball,
      end,
      time,
      Flight.shuttleDrag,
      clearance,
      intoNet: net,
      keepWidth: defendCorner,
      sidelines: sidelines,
    );
    // Choose the attack before launch. Never bend a live trajectory or
    // inspect the defender's input when deciding where to place it.
    final defense = attacking && !doubles ? _playableSmash(f, clearance) : null;
    if (defense != null) f = defense.flight;
    for (final athlete in players) {
      athlete._spendRally(athlete.legacyRally ? .5 : .40);
    }
    if (serve) {
      p._work(s == Shot.clear ? .075 : .03);
    } else {
      p.swingCost(
        s,
        power,
        ball,
        outgoing: f,
        block: block,
        pressure: pressure,
        feint: fake,
        disguise: twoBeat,
        trick: trick,
      );
    }
    final u = f.crossing;
    sound(strikeSound(p, s, f, power, pressure, block));
    quality = _qualityOf(p, s, f, power);
    p.impact = block ? pressure : 0;
    _flipTime = f.turnoverDuration(incoming);
    _incomingSmash = s == Shot.smash;
    _botLift = s == Shot.clear && !p.legacyRally;
    final timeOfFlight = f.duration;
    initialHeading = serve
        ? p.worldOffset(serveTail).unit * -1
        : flight?.heading(elapsed) ?? const P(0, 0, -1);
    _trickOffered = false;
    _trickEvaluated = false;
    flight = f;
    elapsed = 0;
    missed = false;
    _lastHitter = p;
    final landing = human && block && cpu.stroke == Shot.smash
        ? max(.0, .40 - cpu.swing)
        : .0;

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
    if ((human || doubles) && !serve && !f.fault) {
      contactTime = max(contactTime, _wideContactTime(f));
    }
    standingTime = contactTime;
    if (doubles) {
      _pairReply(p, f, s, serve, trick || twoBeat);
      return;
    }
    receiver = other;

    // A buffered return belongs to this incoming shot only.
    if (human || f.fault) _clearInput();
    delay = human ? max(landing, _skill.reaction) : _playerDelay;
    if (trick) delay += .135 - .02 * level;
    _misstep = _biteUntil = 0;
    final disguised = twoBeat && !f.fault && p.beat >= .12;
    if (disguised) {
      // A clear disguise sends the receiver back. A net disguise draws them in.
      // Tired legs favour a small split step over a committed first stride.
      final caution = human
          ? 1 -
                (1 - _beatRead * (.58 + .32 * _tactics)) *
                    (1 - .46 * ease(.55, .98, cpu.fatigue))
          : .0;
      final bite = human
          ? (.93 - .09 * level) * (1 - caution)
          : .48 + .08 * level;
      if (rng.nextDouble() < bite * min(1.0, p.beat / .28)) {
        _misstep = (s == Shot.drop ? 1 : -1) * p.dir.toDouble();
        // Commit to the false depth, plant, then push off to recover.
        _biteUntil = human ? (.208 - .012 * level) * (1 - .64 * caution) : .118;
        delay = max(delay, _biteUntil + (human ? .085 * (1 - caution) : .036));
      }
    }
    // Learn after the reaction, including winners. Ordinary replies fade the read.
    if (human && !serve && !f.fault) {
      _beatRead += .42 * ((disguised ? 1 : 0) - _beatRead);
      final finish = disguised ? (s == Shot.drop ? -1.0 : 1.0) : .0;
      _beatDepth += .42 * (finish - _beatDepth);
    }
    _blockStance = null;
    _leaveAt = null;
    if (f.fault) {
      info = labels[s.index];
      target = other.pos;
      if (human && f.out && !f.net) {
        // Follow the flight from inside the line, leaving room for the cork.
        final width = f.sidelines.halfWidth;
        target = P(
          f.to.x.clamp(-width + .46, width - .46),
          (f.to.y + .55).clamp(1.05, 6.12),
        );
        // A marginal call keeps the receiver moving longer. Brake with
        // normal footwork rather than freezing velocity at the decision.
        final margin = max(f.to.x.abs() - width, f.to.y - 6.7);
        final read = ease(.02, .38, margin);
        final chase = max(.0, f.duration - delay);
        _leaveAt = delay + chase * (.81 - .26 * read - .05 * _tactics);
      }
      return;
    }
    if (!human) {
      if (defense != null) {
        _blockBoost = _playerBoost;
        _blockStance = defense.stance;
        standingTime = defense.time;
      }
      // Recover behind the expected line of attack using the outgoing lift.
      // The defender cannot see the player's selected aim.
      final base = switch (s) {
        Shot.clear => P(f.to.x * .14, 3.08),
        Shot.drop => P(f.to.x * .22, 2.82),
        Shot.smash => P(f.to.x * .12, 3.42 + .52 * _liftRead),
        Shot.drive => const P(0, 3.32),
      };
      _base = P(
        base.x + .78 * _sideRead * _tactics,
        (base.y + .62 * _depthRead * _tactics + _coverDepth).clamp(2.0, 4.75),
      );
    } else if (s == Shot.smash) {
      _defendSmash(f);
    } else {
      bot = _chooseReply(s, f, serve, block);
      if (!serve &&
          clock >= _nextBotBeat &&
          cpu.rallyEnergy > 14 &&
          (bot == Shot.clear || bot == Shot.drop) &&
          standingTime > .49) {
        final approach = (f.at(standingTime).flat - cpu.pos).length;
        final balanced =
            approach < (standingTime - delay - .21) * _skill.speed * cpu.pace;
        final opening = bot == Shot.drop ? me.pos.y < -3.5 : me.pos.y > -3;
        _botBeat =
            balanced &&
            rng.nextDouble() <
                (.10 + .21 * _tactics + (opening ? .14 : 0)) *
                    (_style == 'Deceiver' ? 1.35 : 1);
      }
    }
    if (canReturn) _findSmashWindow(f);
    planContact(requested);
    info = serve
        ? (s == Shot.clear ? 'Long serve' : 'Short serve')
        : trick
        ? 'Trickshot'
        : twoBeat
        ? 'Double ${labels[s.index]}'
        : fake
        ? 'Smash feint'
        : labels[s.index];
  }

  // Find a low interception with room for a short racket preparation.
  // Preview the actual split step, including momentum and fatigue, on a
  // separate player. This search runs only once per opponent smash.
  ({Flight flight, P stance, double time}) _playableSmash(
    Flight original,
    double clearance,
  ) {
    var f = original;
    final runner = Player(me.dir);
    // Accelerate on a loose lift or against a defender still recovering.
    // A deep clear from a balanced defender buys more reaction time.
    final opening = max(
      1 - ease(3.6, 5.6, original.from.y),
      ease(.45, 2, me.pos.x.abs() + me.velocity.length * .10),
    );
    final finish =
        rng.nextDouble() < _tactics * _tactics * (.12 + .47 * opening);
    final earliest = finish
        ? .335 - .078 * _tactics + .024 * rng.nextDouble()
        : .351 - .018 * _tactics + .015 * rng.nextDouble();
    const maxAttempts = 8;
    for (int attempt = 0; attempt < maxAttempts; attempt++) {
      final first = max(earliest, f.duration * f.crossing + .02);
      for (double t = first; t < f.duration; t += .012) {
        final q = f.at(t);
        if (q.z > 1.42 || q.y > -.12) continue;
        if (q.z < .51) break;
        final dx = (q.x - me.pos.x).clamp(-.39, .39);
        final stance = P(q.x - dx, q.y - (q.z < .9 ? .83 : .63));
        runner.prepareForecast(me);
        for (double at = 0; at < t; at += .008) {
          final waiting = at < _playerDelay;
          runner.run(
            waiting ? runner.pos : stance,
            min(.008, t - at),
            _playerSpeed,
            acceleration: waiting ? 32 : 32 + _playerBoost,
          );
        }
        final offset = q.flat - runner.pos;
        if (offset.y > .13 && offset.length < 1.12) {
          return (flight: f, stance: stance, time: t);
        }
      }
      // Keep the original line whenever possible. Narrow an unreachable
      // angle before adding more hang time on a badly wrong-footed return.
      final correction = (attempt * .24).clamp(0.0, 1.0);
      final safe = P(
        me.pos.x.clamp(-2.35, 2.35),
        (me.pos.y - .7).clamp(-6.5, -2.6),
      );
      f = Flight(
        original.from,
        original.to.mix(safe, correction),
        original.duration + .045 * (attempt + 1),
        Flight.shuttleDrag,
        clearance,
        sidelines: original.sidelines,
      );
    }
    // Bounded fallback for a defender still moving away from the court.
    var t = f.duration;
    while (t > f.duration * f.crossing && f.at(t).z < .8) {
      t -= .005;
    }
    final q = f.at(t);
    return (flight: f, stance: P(q.x, q.y - .8), time: t);
  }

  // For a hard diagonal the defender covers the far channel instead of
  // cutting it off at midcourt. Keep the last low pickup playable.
  double _wideContactTime(Flight f) {
    final side = f.to.x.sign;
    final width = f.to.x.abs();
    final strength =
        ease(.72, .96, width / f.sidelines.halfWidth) *
        ease(0, .9, -side * f.from.x);
    if (strength == 0) return 0;
    final channel = (width - .42) * strength;
    final t = f.timeAtProgress(
      (channel - side * f.from.x) / (width - side * f.from.x),
    );
    if (f.at(t).z >= .52) return t;
    var last = t;
    while (last > f.duration * f.crossing && f.at(last).z < .52) {
      last -= .005;
    }
    return last;
  }

  void _defendSmash(Flight f) {
    // A split step permits a quicker lateral push than the normal recovery run.
    delay = _skill.block + rng.nextDouble() * (.065 - .048 * _tactics);
    _blockBoost = _skill.push;
    final first = max(
      _wideContactTime(f),
      max(delay, f.duration * f.crossing + .02),
    );
    final depth = (cpu.pos.y - .58).clamp(1.1, 3.55);
    final runner = Player(cpu.dir);
    // Meet the shuttle in front, allowing a deeper, lower block if needed.
    double best = double.infinity;
    for (double t = first; t < f.duration; t += .008) {
      final q = f.at(t);
      if (q.z < .48) break;
      if (q.z > 1.58) continue;
      // Evaluate the actual front/back step too. A low contact behind
      // the defender is not reachable even when the lateral gap is small.
      final stance = P(
        q.x - (q.x - cpu.pos.x).clamp(-.35, .35),
        q.y + (q.z < .9 ? .77 : .58),
      );
      runner.prepareForecast(cpu);
      for (double step = 0; step < t; step += .008) {
        final waiting = step < delay;
        runner.run(
          waiting ? runner.pos : stance,
          min(.008, t - step),
          _skill.speed,
          acceleration: waiting ? 32 : 32 + _blockBoost,
        );
      }
      final offset = runner.pos - q.flat;
      final risk = max(.0, .16 - offset.y) + max(.0, offset.length - 1.03);
      final cost = (q.y - depth).abs() + risk * 8 + (q.z - 1.05).abs() * .4;
      if (cost < best) {
        best = cost;
        _blockStance = stance;
        standingTime = t;
      }
    }
    final q = f.at(standingTime);
    final lateral = q.x - cpu.pos.x;
    final reach = lateral.abs();
    _blockStance ??= P(q.x - lateral.clamp(-.35, .35), q.y + .77);
    // A stretched defender blocks short or lifts. A balanced one can counter.
    final roll = rng.nextDouble();
    final stretched = reach > 1.45 || q.z < .85;
    final shortBlock = me.pos.y < -3.35 ? .68 : .28;
    final dropChance =
        (stretched ? .55 : .34) * (1 - _tactics) + shortBlock * _tactics;
    bot = roll < dropChance
        ? Shot.drop
        : !stretched && roll < .72 + .23 * _tactics
        ? Shot.drive
        : Shot.clear;
  }

  bool _canBlock(Player p) {
    final offset = (ball.flat - p.pos) * p.dir.toDouble();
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
      if (z >= (2.25 + smashRise * me.jump) * athleteScale) break;
    }
  }

  // Forecast the same footwork used in tick, including braking, the
  // reaction delay and fatigue. Only commit if there is time to set the feet.
  bool _canJumpAt(P q, double at) {
    final defender = receiver!;
    if (at < delay + preparationTime ||
        q.z < 2.26 ||
        q.z > (2.25 + smashRise * defender.jump) * athleteScale) {
      return false;
    }
    final stance = q.flat - defender.worldOffset(const P(.31, .36));
    if (!defender.legacyRally) {
      // Takeoff begins 378 ms before impact. Never count airborne steps
      // toward the approach or attack a shuttle still rising at the tape.
      if (flight!.velocity(at).z >= 0 ||
          q.y.abs() < 1.0 ||
          stance.x.abs() > 2.8 ||
          stance.y.abs() > 6.6 ||
          _biteUntil > 0 ||
          (_lastHitter?.slice ?? 0) != 0) {
        return false;
      }
      final plant = _forecastPlant(defender, stance, at - .378);
      if ((plant.pos - stance).length > .15 ||
          plant.velocity.length > 1.55 ||
          q.z > (2.23 + smashRise * plant.jump) * athleteScale) {
        return false;
      }
      final runner = _forecastPlant(defender, stance, at);
      return _stringGap(
            runner,
            q,
            Shot.smash,
            _jumpAt(defender, q.z),
            false,
            clock + at,
          ) <
          .065;
    }
    final runner = Player(defender.dir)..prepareForecast(defender);
    for (double t = 0; t < at; t += .008) {
      runner.run(
        t < delay ? runner.pos : stance,
        min(.008, at - t),
        _skill.speed,
      );
      if (at - t <= .30 && (runner.pos - stance).length > .62) return false;
    }
    return (runner.pos - stance).length < .19 && runner.velocity.length < 1.1;
  }

  Player _forecastPlant(Player p, P dest, double at) {
    final runner = Player(p.dir)..prepareForecast(p);
    for (double t = elapsed; t < at; t += .008) {
      final dt = min(.008, at - t);
      final time = t + dt;
      final fooled =
          _lastHitter == me &&
          me.slice != 0 &&
          time < delay &&
          time < .14 - .018 * level;
      final goal = time < _biteUntil
          ? runner.pos + P(0, .46 * _misstep)
          : fooled
          ? runner.pos + P(-me.slice * (.30 - .04 * level), .06)
          : time < delay
          ? runner.pos
          : dest;
      runner.run(goal, dt, _skill.speed);
    }
    return runner;
  }

  // Use a later point on the same descending flight when a high contact
  // is out of reach. The player must still cover the ground to the pickup.
  double _standingLift(Flight f, Player p, double first) {
    var best = first, smallestGap = double.infinity;
    for (final height in [2.03, 1.64, 1.22, .82, .54]) {
      while (first + .005 < f.duration && f.at(first).z > height) {
        first += .005;
      }
      final q = f.at(first);
      if (q.z < .45) break;
      final high = q.z > 1.85;
      final reverse = q.x * p.lateral < -.45;
      final dest =
          q.flat -
          p.worldOffset(
            P(_stanceSide(p, high, reverse), _stanceDepth(p, high, q.z)),
          );
      final runner = _forecastPlant(p, dest, first);
      final gap = _stringGap(
        runner,
        q,
        bot,
        0,
        reverse,
        clock + first - elapsed,
      );
      if (gap < smallestGap) {
        smallestGap = gap;
        best = first;
      }
      if (gap < .065 && (runner.pos - dest).length < (high ? .19 : .32)) {
        return first;
      }
    }
    return best;
  }

  double _stringGap(
    Player p,
    P q,
    Shot stroke,
    double jump,
    bool reverse,
    double at,
  ) {
    final motion = pose(
      blue: p.dir == 1,
      woman: isWoman(receiver!),
      alternate: receiver == partner || receiver == rival,
      time: 0,
      contact: p.localOffset(q - p.pos),
      shot: stroke,
      jumpWeight: jump,
      backhand: reverse,
      velocity: p.localOffset(p.velocity),
      step: p.step,
      beat: p.beat,
      clock: at,
    );
    return (p.pos + p.worldOffset(motion.tip) - q).length;
  }

  // Contacts and reach use court metres and local metres respectively.
  // Apply the same takeoff envelope to both sides and both game modes.
  double _jumpAt(Player player, double height) =>
      min(player.jump, ((height / athleteScale - 1.94) / .85).clamp(.32, 1.0));

  // Intercept a descending clear earlier, close to the top of the jump.
  void planContact(Shot? shot) {
    final f = flight!;
    final defender = receiver!;
    contactTime = standingTime;
    _jumpPower = receiver!.jump;
    if (receiver == me &&
        _blockStance != null &&
        shot != null &&
        shot != Shot.smash) {
      contactTime = max(standingTime, elapsed + _blockWindup);
    }
    if (shot == Shot.smash && receiver == me) {
      if (_lastSmash >= 0 && elapsed + _quickSwing <= _lastSmash) {
        contactTime = min(_lastSmash, _smashTime);
        // Wait a few frames if a short approach cannot reach the ideal height.
        while (contactTime + .005 <= _lastSmash &&
            f.at(contactTime).z >
                (2.25 +
                        smashRise *
                            min(me.jump, (contactTime - elapsed) / .32)) *
                    athleteScale) {
          contactTime += .005;
        }
        _jumpPower = min(
          _jumpAt(me, f.at(contactTime).z),
          ((contactTime - elapsed) / .32).clamp(.0, 1.0),
        );
      } else {
        // Low balls still produce the requested overhead swing and a miss.
        contactTime = max(standingTime, elapsed + .40);
      }
    } else if (shot == Shot.smash && receiver != me) {
      final earliest = max(
        max(_wideContactTime(f), f.duration * f.crossing + .04),
        elapsed + preparationTime,
      );
      final ceiling =
          ((defender.legacyRally ? 2.25 : 2.20) + smashRise * defender.jump) *
          athleteScale;
      while (contactTime - .005 >= earliest) {
        final earlier = f.at(contactTime - .005);
        if (earlier.z > ceiling || earlier.z <= f.at(contactTime).z) break;
        contactTime -= .005;
      }
      final q = f.at(contactTime);
      final repeatWide =
          !defender.legacyRally &&
          defender.stroke == Shot.smash &&
          f.to.x.abs() > 1.75 &&
          _botLift;
      if (repeatWide || !_canJumpAt(q, contactTime)) {
        contactTime = standingTime;
        bot = (_lastHitter ?? me).pos.y.abs() > 3.45 && defender.fatigue < .6
            ? Shot.drop
            : Shot.clear;
      } else {
        _jumpPower = _jumpAt(defender, q.z);
      }
    }
    if (_botLift &&
        !f.fault &&
        defender != me &&
        bot != Shot.smash &&
        _blockStance == null) {
      contactTime = _standingLift(f, defender, standingTime);
      if (f.at(contactTime).z < 1.85) _botBeat = false;
    }
    if (shot == Shot.smash) {
      defender.windup = (contactTime - elapsed).clamp(
        _quickSwing,
        preparationTime,
      );
    }
    // Let the cork descend for the extra beat without pausing the flight.
    // Shorten the hold on low feeds. A block must keep its intercept.
    final twoBeat = receiver == me ? twoBeatQueued : _botBeat;
    if (twoBeat && _blockStance == null) {
      final floor = f.at(contactTime).z > 1.85 ? 1.89 : .62;
      final latest = min(f.duration, contactTime + .095);
      while (contactTime + .005 <= latest &&
          f.at(contactTime + .005).z >= floor) {
        contactTime += .005;
      }
    }
    receiver!.beat = twoBeat
        ? (contactTime - elapsed).clamp(.0, preparationTime)
        : 0;
    target = f.at(contactTime).flat;
  }

  // Test the string bed at the strike instant using the same pose as the renderer.
  bool smashConnects(Player p) {
    final motion = pose(
      blue: p.dir == 1,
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
    final decision = _Ruling.atLanding(flight!, receiver!.dir == 1);
    _ruling = decision;
    final win = decision.playerWins;
    if (win) {
      a++;
    } else {
      b++;
    }
    clearAim();
    if (doubles) _rotateService(win);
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
    sound((clip: CourtClip.floor, volume: 1.0));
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
    lastPointWon = win;
    _celebration =
        phase != Phase.over && _celebration == 0 && _gestures.nextDouble() < .30
        ? (_gestures.nextBool() ? 1.0 : .72)
        : 0;
    pointAt = clock;
    sound((
      clip: win ? CourtClip.applause : CourtClip.sigh,
      volume: win ? (setFinished ? 1.0 : .79) : (setFinished ? .16 : .11),
    ));
    info = decision.net
        ? 'Net'
        : decision.out
        ? 'Out'
        : win
        ? 'You score'
        : 'Opponent scores';
    for (final p in players) {
      p.served = false;
    }
  }

  void tick(double dt) {
    if (paused) return;
    clock += dt;
    if (phase == Phase.over && elapsed >= .60) {
      elapsed += dt;
      _walkOff(dt);
      return;
    }

    if (phase == Phase.point || setFinished) {
      for (final p in players) {
        p.slowDown(dt);
      }
      elapsed += dt;
      if (elapsed - dt <= .75) {
        ball = flight!.afterLanding(elapsed);
        _watchOut(dt);
      }
      if (phase == Phase.point && elapsed >= .75) setup();
      if (phase == Phase.setBreak && elapsed >= 2.5) {
        // The previous set winner retains service at 0–0.
        a = b = 0;
        setup();
      }
      return;
    }
    if (phase == Phase.ready) {
      // Only the bot starts a serve on the match clock.
      if (pendingServe == null) {
        if (server == me) return;
        elapsed += dt;
        if (elapsed < 1.30) return;
        final longChance = .5 - .42 * _tactics * _smashRead;
        pendingServe = rng.nextDouble() < longChance ? Shot.clear : Shot.drop;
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
    _watchOut(dt);
    if (f.net && elapsed >= f.crossing * f.duration) info = 'Net';
    if (canReturn) _offerTrick(f);
    final shot = requested;
    final intercept = f.at(contactTime);
    final overhead = shot == Shot.smash || intercept.z > 1.85;
    // Approach from the inside of the court. Lock the side to the intercept
    // rather than flipping the grip as the player runs past the shuttle.
    final slicing = r == me && trickQueued;
    final backhand =
        !slicing && shot != Shot.smash && target.x * r.lateral < -.45;
    for (final p in players) {
      final incoming = r == p;
      final blocking = incoming && _blockStance != null && shot != Shot.smash;
      // Push back to base after a defensive lift, before the opponent
      // chooses a smash direction. Keep the normal follow-through on jumps.
      final recovering =
          !incoming &&
          p != me &&
          p.stroke == Shot.clear &&
          !p.served &&
          p.jumpWeight == 0;
      final recoveryDelay = recovering ? .095 : .135 + .20 * p.jumpWeight;
      final dest = blocking
          ? _blockStance!
          : incoming && f.fault
          ? elapsed < (_leaveAt ?? 0)
                ? target
                : p.pos
          : incoming
          ? target -
                P(
                      _stanceSide(p, overhead, backhand) * p.lateral,
                      _stanceDepth(p, overhead, intercept.z) * p.dir,
                    ) *
                    athleteScale
          : doubles
          ? _coverPosition(p, r, intercept)
          : p == cpu
          ? _base
          : const P(-.05, -3.32);
      if (p.swing > .61) p.jumpWeight = 0;
      if (incoming && shot != null && remaining < preparationTime) {
        p.blockingSmash = blocking;
        p.backhand = blocking
            ? (intercept.x - dest.x) * p.lateral < -.12
            : backhand;
        p.slice = slicing ? _sliceSide() : 0;
        p.stroke = shot;
        p.contact = intercept;
        if (shot == Shot.smash) {
          // Aim overhead even for a low feed. Never pull the racket down to it.
          if (p == me && intercept.z < _minSmashHeight) {
            p.contact = P(
              target.x,
              target.y,
              max(2.66 * athleteScale, intercept.z),
            );
          }
          p.jumpWeight = _jumpPower;
        } else if (slicing) {
          p.jumpWeight = .58 * p.jump;
        } else {
          p.jumpWeight = 0;
        }
      }
      // A defender reading the shoulders starts a split step the wrong
      // way, then recovers using the usual acceleration and stamina.
      final fooled =
          incoming &&
          p != me &&
          _lastHitter == me &&
          me.slice != 0 &&
          !f.fault &&
          elapsed < delay &&
          elapsed < .14 - .018 * level;
      p.run(
        incoming && elapsed < _biteUntil
            ? p.pos + P(0, .46 * _misstep)
            : fooled
            ? p.pos + P(-me.slice * (.30 - .04 * level), .06)
            : (incoming && (elapsed < delay || missed)) ||
                  (!incoming && p.swing < recoveryDelay)
            ? p.pos
            : dest,
        dt,
        p == me ? _playerSpeed : _skill.speed,
        acceleration: blocking && elapsed >= delay
            ? 32 + _blockBoost
            : recovering
            ? 38
            : 32,
      );
    }
    if (doubles) {
      _separatePair(me, partner, r);
      _separatePair(cpu, rival, r);
    }
    if (remaining <= 0 && shot != null && elapsed < f.duration) {
      if (slicing) {
        // Resolve the swing once at the planned overhead contact, even on
        // a miss. Never leave a queued pose frozen as the shuttle drops.
        final cork = r.legacyRally ? ball : intercept;
        if ((r.pos - cork.flat).length < 1.05 && cork.z > 1.85) {
          ball = cork;
          hit(r, shot, false);
          return;
        }
        r.swing = -remaining;
        r.strikeOrigin = r.pos;
        r.served = false;
        r._work(.18);
        missed = true;
        clearAim();
        _clearInput();
        return;
      }
      final liftReturn = _botLift && r != me && _blockStance == null;
      if (shot == Shot.smash || _blockStance != null || liftReturn) {
        // Resolve one instant, even when a simulation step straddles contact.
        final exact =
            r != me && !r.legacyRally && (liftReturn || shot == Shot.smash);
        final cork = exact ? intercept : ball;
        final connected = exact
            ? _stringGap(r, cork, shot, r.jumpWeight, r.backhand, clock) < .095
            : shot == Shot.smash
            ? smashConnects(r)
            : _canBlock(r);
        if (connected) {
          ball = cork;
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
