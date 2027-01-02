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
  // Points on the 0–100 bar. At reference pace, 0.22 shared plus about
  // 0.28 of individual work per contact gives roughly 200 contacts.
  bool _legacyDrain = false;
  bool _orangePace = false;
  void _spendRally(double points) {
    rallyEnergy = max(.0, rallyEnergy - points);
  }

  double get fatigue {
    final acute = 1 - ease(2, 91, rallyEnergy);
    return acute + (1 - acute) * .08 * _strain;
  }

  void startRally(double energy, {bool legacyDrain = false}) {
    _legacyDrain = legacyDrain;
    rallyEnergy = energy;
    _strain = 0;
  }

  // Simulated intercepts need identical reserves without draining the athlete.
  void prepareForecast(Player source) {
    swing = source.swing;
    pos = source.pos;
    velocity = source.velocity;
    rallyEnergy = source.rallyEnergy;
    _orangePace = source._orangePace;
    _strain = source._strain;
    // Keep the existing intercept and launch forecasts at a given reserve.
    // Only actual court travel incurs the additional sprint cost.
    _legacyDrain = true;
  }

  double effortScale = 1, speedScale = 1;
  double get pace {
    final base = speedScale * (1 - .81 * fatigue);
    if (!_orangePace || rallyEnergy <= 25 || rallyEnergy >= 60) return base;
    // Blend across the edges so losing energy never makes the player faster.
    final blend = ease(25, 30, rallyEnergy) * (1 - ease(50, 60, rallyEnergy));
    return base * (1 + .10 * blend);
  }

  double get push => 1 - .84 * fatigue;
  double get jump => 1 - .72 * fatigue;

  void _work(double effort, {double explosive = 0, double barCost = 0}) {
    final load = effort * (1 + .12 * _strain);
    // The additional cost must not feed back into short-term strain.
    final extra = _legacyDrain ? 0.0 : barCost;
    _spendRally((load + .6 * explosive + extra) * effortScale);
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
    double incomingPressure = 0,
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
    // Read the resolved landing point, never the held arrow. A straight
    // shot along the sideline costs no extra lateral effort.
    final lateral = outgoing == null ? .0 : (outgoing.to.x - shuttle.x).abs();
    final redirect = ease(.35, 4.5, lateral) * (.012 + .018 * effort);
    final absorb = block ? .040 * incomingPressure : .0;
    _work(
      swing + jumpLoad + rotation + lunge + preparation,
      barCost: redirect + absorb,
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
    final travel = distance * (.011 + .014 * sprint);
    final burst =
        speed *
        (change.abs() * (change > 0 ? .00125 : .0008) + .00145 * steering);
    // A high clear buys breathing room only if the player can slow down.
    _strain *= exp(-dt * (.045 + .39 * (1 - sprint)));
    _work(
      travel + burst,
      explosive: burst + travel * sprint,
      barCost: .010 * distance * sprint,
    );
  }

  P pos = const P(0, 0), velocity = const P(0, 0), contact = const P(0, 0);
  double step = 0, swing = 1, jumpWeight = 0;
  double windup = preparationTime;

  /// How long before the strike this preparation began. For the picture only.
  double lead = preparationTime;
  bool loading = false;

  /// The stroke last drawn, and what the one after it takes over from it.
  Object? drawnStroke;
  Carried? drawn;

  /// The beat of the stroke last drawn. The one to come must not change a
  /// swing that is still running out.
  double drawnBeat = 0;
  ({Carried from, double since, double until})? takeover;

  /// The time the picture gives a stroke that is [remaining] seconds away. One
  /// called for late hurries through getting ready, skips nothing, and swings
  /// as fast as any other.
  double preparationClock(double remaining) {
    final short = preparationDuration - lead;
    if (short <= 0 || remaining <= 0) return -remaining;
    final left = min(1.0, remaining / lead);
    return -remaining - short * left * left;
  }

  /// Goes on from [clock] when the shuttle is now met in [remaining] seconds:
  /// a stroke that is under way never jumps back.
  void keepClock(double clock, double remaining) {
    if (remaining <= 0 || remaining >= preparationDuration) return;
    var low = remaining, high = preparationDuration;
    for (int i = 0; i < 20; i++) {
      lead = (low + high) / 2;
      preparationClock(remaining) < clock ? low = lead : high = lead;
    }
  }

  double impact = 0;
  bool served = false, backhand = false, blockingSmash = false;
  double slice = 0;
  // Seconds available for the two-beat preparation, retained for follow-through.
  double beat = 0;
  bool jumpClear = false;
  double get preparationDuration => max(preparationTime, beat);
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

enum _Trick {
  slice(Shot.drop, 'Jump Slice', .94),
  reverse(Shot.drop, 'Reverse Slice', 1.58),
  punch(Shot.clear, 'Punch Clear', 6.46),
  drive(Shot.drive, 'No-look Drive', 4.85);

  const _Trick(this.shot, this.label, this.depth);
  final double depth;
  final Shot shot;
  final String label;
}

/// How a player who lets the shuttle go turns the head after it, [dt] later.
({double yaw, double pitch}) _watching(
  P shuttle,
  double yaw,
  double pitch,
  double dt,
) {
  final toCork = shuttle - const P(0, 0, 1.58);
  // Keep looking over the same shoulder as a deep clear passes overhead.
  final turn = toCork.y < 0 && toCork.x.abs() < .25
      ? (yaw < 0 ? -1.0 : 1.0) * 1.68
      : atan2(-toCork.x, toCork.y).clamp(-1.68, 1.68);
  final nod = atan2(toCork.z, toCork.flat.length).clamp(-.62, .72);
  return (
    yaw: yaw + (turn - yaw).clamp(-7 * dt, 7 * dt),
    pitch: pitch + (nod - pitch).clamp(-5 * dt, 5 * dt),
  );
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

  /// Why the last rally ended: 'Net', 'Out' or '' for a clean winner.
  String pointReason = '';
  _Ruling? _ruling;
  final _officialPictures = _OfficialPictures();
  final _setting = _Setting(), _netting = _Setting();
  // Cosmetic choices must not change the bot's next tactical decision.
  final _gestures = Random();
  final _closing = <Player, _Farewell>{};

  /// How far [p] turns the shoulders away from the net, in radians.
  double turnOf(Player p) => 0;

  /// A last word on the clock of a shot, never on its line.
  Flight _retime(Player p, Flight f) => f;

  /// How long and wide the trail of the shuttle is drawn.
  double get trail => 1;
  double _celebration = 0;
  double _watchYaw = 0, _watchPitch = 0;

  void _watchOut(double dt) {
    if (_leaveAt == null) return;
    final watcher = receiver ?? cpu;
    final look = _watching(
      watcher.localOffset(ball - watcher.pos),
      _watchYaw,
      _watchPitch,
      dt,
    );
    _watchYaw = look.yaw;
    _watchPitch = look.pitch;
  }

  final me = Player(1), cpu = Player(-1);
  int get _powerBonus => 0;
  int get _accuracyBonus => 0;
  int get bottleRecovery => 30;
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
    me.rallyEnergy = min(100.0, me.rallyEnergy + bottleRecovery);
    return true;
  }

  int a = 0, b = 0, hits = 0, level = 1;
  _Difficulty? _customSkill;
  _Difficulty get _skill => _customSkill ?? difficulties[level];
  final setScores = <(int, int)>[];

  /// How long each finished set took, in whole seconds.
  final setTimes = <int>[];

  /// The set being played: from its first serve to its last point, with the
  /// walks between rallies. A pause stops it, and so does the break.
  double _setTime = 0;
  int get setSeconds => _setTime.floor();
  int get matchSeconds => setTimes.fold(setSeconds, (sum, t) => sum + t);

  /// False when a part of the match was played before it was timed.
  bool get timed => true;

  void _runClock(double dt) {
    if (!setFinished && (_setTime > 0 || phase == Phase.rally)) _setTime += dt;
  }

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
  // Replays keep the decision rules in force when the rally started.
  static const _currentTactics = 16;
  static const _midcourt = 3.35;
  static const _driveStart = 2.75;
  bool get _midcourtDrives => _tacticsVersion >= 14;
  // The player's clears go to the rear court, and higher the harder they are.
  bool get _deepClears => _tacticsVersion >= 16;

  double _driveDepth(double power, P contact, double x) {
    // F also allows light drives below the combined button's threshold.
    if (power <= driveThreshold) {
      return 1.75 + (_driveStart - 1.75) * power / driveThreshold;
    }
    final strength = (power - driveThreshold) / (1 - driveThreshold);
    if (_tacticsVersion >= 15) {
      // A high, early contact can be driven down. From farther back
      // leave more room beyond the tape, especially on a straight drive.
      final rear = ease(.6, 5.8, contact.y.abs());
      final high = ease(1.5, 2.85, contact.z);
      final cross = ease(.3, 4.5, (x - contact.x).abs());
      final reach = .54 + .46 * rear - .19 * high - .14 * cross;
      return _driveStart + (_midcourt - _driveStart) * strength * reach;
    }
    return _driveStart + (_midcourt - _driveStart) * strength;
  }

  bool get _trickMisstep => _tacticsVersion >= 11;
  bool get _combinedControls => _tacticsVersion >= 6;
  double get driveThreshold => switch (_tacticsVersion) {
    >= 13 => .85,
    >= 10 => .60,
    _ => .30,
  };
  // Preserve the physical button for release, cancellation and double taps.
  bool get driveQueued =>
      _combinedControls &&
      queued == Shot.drop &&
      !twoBeatQueued &&
      !trickQueued &&
      (charge ?? 0) > driveThreshold;
  double? _killAt;
  double _nextKillCheck = 0;
  bool _killQueued = false;
  bool get netKillReady =>
      canReturn &&
      !trickQueued &&
      queued != Shot.smash &&
      _killAt != null &&
      _killAt! >= elapsed + _killPrep;
  bool get netKillButton => netKillReady || _killQueued;
  static const _killPrep = .09;
  bool get _fastRally => _tacticsVersion >= 5;
  int _tacticsVersion = _currentTactics;
  bool get _varyDepth => _tacticsVersion >= 4;
  bool get _legacyTactics => _tacticsVersion == 1;
  bool get _pressurePlay => _tacticsVersion >= 3;
  double _nextBotBeat = 0;
  double _botSlice = 0, _nextBotSlice = 0;
  // Record actual outcomes, including cancelled jump attacks. The two
  // teams in doubles should never learn from each other's shot history.
  final _replies = <(Shot, int, {bool deep})>[];
  final _partnerReplies = <(Shot, int, {bool deep})>[];
  List<(Shot, int, {bool deep})> _history(Player p) =>
      p.dir < 0 ? _replies : _partnerReplies;

  // A flat push and a high clear can both pin the same rear corner.
  // Count the actual landing depth, including shortened defensive lifts.
  double get _rearWeight {
    if (!_varyDepth || _replies.isEmpty) return 1;
    if (_replies.last.deep) {
      return _replies.length > 1 && _replies[_replies.length - 2].deep
          ? .12
          : .38;
    }
    return _replies.where((reply) => reply.deep).length >= 2 ? .55 : 1;
  }

  double _variety(Player p, Shot shot) {
    final recent = _history(p);
    if (recent.isEmpty) return 1;
    if (recent.last.$1 == shot) {
      // Every rally choice has at least a lift and a short block available.
      return recent.length > 1 && recent[recent.length - 2].$1 == shot
          ? .0
          : .48;
    }
    // Avoid falling into A-B-A-B as well as repeating A-A-A.
    if (recent.length >= 3 &&
        recent.last.$1 == recent[recent.length - 3].$1 &&
        recent[recent.length - 2].$1 == shot) {
      return .29;
    }
    return 1;
  }

  double _misstep = 0;
  double _biteUntil = 0;

  // Commit to the false depth, plant, then push off to recover.
  void _commitMisstep(Player hitter, Shot shot, {double caution = 0}) {
    final human = hitter == me;
    _misstep = (shot == Shot.drop ? 1 : -1) * hitter.dir.toDouble();
    _biteUntil = human ? (.208 - .012 * level) * (1 - .64 * caution) : .118;
    delay = max(delay, _biteUntil + (human ? .085 * (1 - caution) : .036));
  }

  P _falseStep(P position) {
    // A no-look drive sells the opposite lane, not just a change of depth.
    if (_lastHitter == me && me.slice != 0 && me.stroke == Shot.drive) {
      return position + P(-.44 * me.slice, .14 * _misstep);
    }
    return position + P(0, .46 * _misstep);
  }

  double _lastTap = double.negativeInfinity;
  static const _doubleTap = .32;
  static const _jumpClearHold = .18;
  static const _beatDropPower = .30;
  static const _beatClearPower = .78;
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

  /// What a player wears. Every kit carries a flag.
  Outfit outfitOf(Player p) => p.dir == 1 ? _ally : _guest;

  /// How a player looks, as [Look.id].
  int lookOf(Player p) => 0;
  static final _ally = _plainKit(_homeNation(), ally: true);
  static final _guest = _plainKit(_homeNation());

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

  /// Where a game with a mark on the floor sends the shot being played.
  P? get _landing => null;
  double get _serveTempo => 1;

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
  // The second press chooses the finish. Releasing it locks that choice.
  bool get jumpClearQueued =>
      twoBeatQueued &&
      queued == Shot.smash &&
      (_holding == null
          ? _locked == _beatClearPower
          : clock - _start >= _jumpClearHold);
  double? get charge {
    if (_killQueued) return null;
    if (twoBeatQueued) {
      return queued == Shot.clear || jumpClearQueued
          ? _beatClearPower
          : _beatDropPower;
    }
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
    if (shot == Shot.smash && _killQueued) return;
    final doubleTap =
        (shot == Shot.drop || shot == Shot.clear || shot == Shot.smash) &&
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
    if (_killQueued) {
      _holding = input;
      return;
    }
    twoBeatQueued = doubleTap;
    _lastTap = double.negativeInfinity;
    _holding = input;
    _locked = null;
    _start = clock;
    _window = canReturn ? (remaining * .85).clamp(.18, .5) : .5;
    if (doubleTap && canReturn) {
      if (shot == Shot.smash) {
        // Keep the first tap's takeoff and intercept, even in mid-air.
        me.beat = remaining.clamp(.0, preparationTime);
      } else {
        final clock = me.loading ? me.preparationClock(swingIn) : null;
        planContact(shot);
        if (clock != null) me.keepClock(clock, swingIn);
      }
    }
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
    _killQueued = false;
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
  bool _botReceivingLift = false;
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
  // When a late runner really gets to the shuttle, after the planned contact.
  // Only the drawing uses it: the swing then meets the cork where it is hit
  // instead of ending early and jumping there.
  double? _lateStrike;
  double _nextStrikeCheck = 0;
  double get swingIn => (_lateStrike ?? contactTime) - elapsed;

  /// Runs [p] on to [dest] with the steps of [tick] and finds the instant the
  /// return is played. Null when it is on time, or out of reach for good.
  double? _findLateStrike(Flight f, Player p, P dest) {
    final runner = Player(p.dir)
      ..prepareForecast(p)
      .._legacyDrain = p._legacyDrain
      ..effortScale = p.effortScale
      ..speedScale = p.speedScale;
    // The step due now comes first, as this is asked before it is taken.
    for (var t = elapsed; t < f.duration; t += .008) {
      runner.run(
        t < _biteUntil
            ? _falseStep(runner.pos)
            : t < delay
            ? runner.pos
            : dest,
        .008,
        p == me ? _playerSpeed : _skill.speed,
      );
      if (t < contactTime) continue;
      final q = f.at(t);
      if (q.z <= .36) return null;
      if ((runner.pos - q.flat).length < _returnReach) {
        return t < contactTime + .008 ? null : t;
      }
    }
    return null;
  }

  P? _blockStance;
  double? _leaveAt;
  static const _playerDelay = .035, _blockWindup = .060;
  static const _playerBoost = 14.0, _playerSpeed = 7.5;
  static const _returnReach = 1.32;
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
      Shot.drive => depth >= (p == me && _midcourtDrives ? _driveStart : 5.2),
    };
    return placed && error <= .25 ? ShotQuality.clean : ShotQuality.normal;
  }

  P initialHeading = const P(0, 0, -1);
  P get heading => _headingAt(elapsed);
  P _headingAt(double time) {
    final f = flight;
    if (f == null) return const P(0, 0, -1);
    if (!live) {
      final impact = f.velocity(f.duration);
      // Settle onto the cork and feather rim along the last shot direction.
      final rest = (impact.flat.unit - Body.up * .23).unit;
      final tilt = ball.z * 3;
      return impact.unit
          .mix((rest + Body.up * tilt).unit, ease(0, .13, time))
          .unit;
    }
    return f.launchHeading(time, initialHeading, _flipTime);
  }

  Player? receiver;
  bool get live => phase == Phase.rally;
  bool missed = false;
  bool get canReturn => live && receiver == me && !missed;
  // No early presses: a shot or direction counts only once the opponent
  // has struck the shuttle (or served) and it is the player's to return.
  bool get canBuffer => false;

  // Direction is taken on the player's own serve or once the opponent has
  // hit, never in advance.
  bool get _canAim =>
      canReturn || _canCallSmash || (phase == Phase.ready && server == me);

  Shot? get requested => !live || missed || flight!.fault
      ? null
      : canReturn
      ? (driveQueued ? Shot.drive : queued)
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
      netKillReady ||
      (canReturn || _canCallSmash) &&
          !trickQueued &&
          queued != Shot.smash &&
          _lastSmash >= 0 &&
          _smashTime <= _lastSmash;

  bool trickQueued = false;
  bool _trickOffered = false;
  double _nextTrick = 0;
  bool get _stickyTrick => _tacticsVersion >= 8;
  static const _trickDisplay = .75, _trickHideBeforeContact = .28;

  // Use the original return window. A queued smash or double tap can
  // change contactTime while the player is reaching for Trickshot.
  double get _trickTimeLeft => standingTime - elapsed;
  bool get _acceptTrick =>
      _trickOffered &&
      !paused &&
      canReturn &&
      !trickQueued &&
      _trickTimeLeft >= (_stickyTrick ? .12 : _trickHideBeforeContact - .10);
  // Keep the touch target visible for the former 100 ms grace period.
  // Allow a final frame of input latency after the last painted button.
  bool get trickReady =>
      _acceptTrick &&
      _trickTimeLeft >= _trickHideBeforeContact - (_stickyTrick ? .10 : 0);

  void _offerTrick(Flight f) {
    if (_trickOffered ||
        clock < _nextTrick ||
        queued != null ||
        me.rallyEnergy < 12 ||
        _trickTimeLeft < .88 ||
        _trickTimeLeft > _trickHideBeforeContact + _trickDisplay ||
        _blockStance != null ||
        f.fault) {
      return;
    }
    final q = f.at(standingTime);
    if (q.z < 2.12 ||
        q.y > -1.4 ||
        q.x.abs() > 2.05 ||
        f.velocity(standingTime).z >= 0) {
      return;
    }

    // Allow time to move around a backhand and plant before the jump.
    final stance = q.flat - me.worldOffset(const P(.31, .36));
    final walk = (stance - me.pos).length;
    if (walk > .25 + _playerSpeed * me.pace * (remaining - .32)) return;
    _trickOffered = true;
    _nextTrick = clock + 18;
  }

  _Trick _trick = _Trick.slice;
  final _recentTricks = <_Trick>[];
  double _trickLane = 0;

  // Read the defenders once at button-down. Lock the disguise through
  // contact, but let the player override the destination with either arrow.
  void _chooseTrick() {
    final contact = flight!.at(standingTime);
    final nearSide = contact.x.abs() > .35
        ? contact.x.sign
        : cpu.pos.x > 0
        ? 1.0
        : -1.0;
    final edge = sidelines.halfWidth - .46;
    double space(P finish) {
      double gap(Player defender) =>
          (finish - defender.pos - defender.velocity * .16).flat.length;
      return doubles ? min(gap(cpu), gap(rival)) : gap(cpu);
    }

    var best = double.negativeInfinity;
    for (final move in _Trick.values) {
      // Skip the last two strokes and favour a fresh finish over a loop.
      final previous = _recentTricks.lastIndexOf(move);
      if (previous >= 0 && _recentTricks.length - previous <= 2) continue;
      double room(double x) {
        final depth = _midcourtDrives && move == _Trick.drive
            ? _driveDepth(1, contact, x)
            : move.depth;
        return space(P(x, depth));
      }

      final lane = switch (move) {
        _Trick.slice => -nearSide,
        _Trick.reverse => nearSide,
        _ => room(edge) > room(-edge) ? 1.0 : -1.0,
      };
      final distance = room((aim == 0 ? lane : aim) * edge);
      // A flat drive gives the receiver less time than a deep clear.
      final score =
          distance -
          (previous >= 0 ? 1.35 : 0) +
          switch (move) {
            _Trick.punch => -.55,
            _Trick.drive => contact.y > -4.5 ? 1.55 : .85,
            _ => .0,
          };
      if (score > best) {
        best = score;
        _trick = move;
        _trickLane = lane;
      }
    }
  }

  void playTrick() {
    if (!_acceptTrick) return;
    _clearInput();
    trickQueued = true;
    if (_tacticsVersion >= 12) _chooseTrick();
    queued = _trick.shot;
    planContact(queued);
    info = _tacticsVersion >= 12 ? _trick.label : 'Trickshot';
  }

  double _sliceSide() => aim != 0
      ? aim
      : _tacticsVersion >= 12
      ? _trickLane
      : target.x.abs() > .35
      ? -target.x.sign
      : cpu.pos.x > 0
      ? -1
      : 1;

  double get remaining => contactTime - elapsed;
  int get side => (serving ? a : b).isEven ? 1 : -1;
  void reset() {
    _closing.clear();
    _nextBotBeat = _nextBotSlice = 0;
    _celebration = 0;
    _liftRead = _sideRead = _depthRead = 0;
    _beatRead = _beatDepth = 0;
    _smashRead = .5;
    _nextTrick = 0;
    _recentTricks.clear();
    crowd.nextVenue();
    pointAt = double.negativeInfinity;
    a = b = 0;
    setScores.clear();
    setTimes.clear();
    _setTime = 0;
    _nearRight = me;
    _farRight = cpu;
    serving = true;
    setup();
  }

  void setup() {
    _replies.clear();
    _partnerReplies.clear();
    _botSlice = 0;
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
    _killAt = null;
    flight = null;
    _incomingSmash = false;
    _botReceivingLift = false;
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
    me._orangePace = true;
    for (final p in players) {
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
      p.jumpClear = false;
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
    if (paused || phase == Phase.point || setFinished || !_canAim) return;
    clearAim();
    aim = direction;
  }

  void pressAim(double direction, Object input) {
    if (paused || phase == Phase.point || setFinished || !_canAim) return;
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
      final kill = s == Shot.smash && netKillReady;
      if (kill) {
        // Recheck from the current feet before committing the swing.
        _killAt = _netKillTime(flight!, me, committing: true);
        if (_killAt == null) return;
      }
      _clearInput();
      _killQueued = kill;
      queued = s;
      planContact(s);
    }
  }

  // Read the opponent's recovery step, never the shot or aim they queued.
  double _placeReply(Shot shot) {
    final skill = _skill;
    final predicted = me.pos.x + me.velocity.x * .17;
    if (_pressurePlay && shot == Shot.smash) {
      // A fast straight attack gives less recovery time than a long diagonal.
      // Jam the racket hip if the defender is already covering that line.
      final straight = ball.x.sign;
      final covered = straight * predicted > .75;
      if (covered && rng.nextDouble() < .38 ||
          predicted.abs() < .75 && rng.nextDouble() < .20) {
        return (predicted - .24 * me.lateral).clamp(-2.25, 2.25);
      }
      if (!covered && ball.x.abs() > .8 && rng.nextDouble() < .42 * _tactics) {
        return straight * (sidelines.halfWidth - .48 - .38 * (1 - _tactics));
      }
    }
    // Jam the racket hip during a lateral recovery, especially after
    // stretching the defender wide. Otherwise play into the open lane.
    if (_varyDepth &&
        shot == Shot.drive &&
        predicted.abs() < 1.6 &&
        rng.nextDouble() <
            _tactics * (.14 + .32 * ease(.8, 3, me.velocity.x.abs()))) {
      return predicted - .24 * me.lateral;
    }
    // Aim behind a fast recovery only if braking carries them past centre.
    final exposed =
        predicted +
        me.velocity.x *
            me.velocity.x.abs() *
            _tactics /
            max(10.0, 64 * me.push);
    var side = exposed.abs() < .15 || rng.nextDouble() > skill.accuracy
        ? (rng.nextBool() ? 1 : -1)
        : (exposed > 0 ? -1 : 1);
    // Catch the first step back to base while the defender is still braking.
    if (_pressurePlay &&
        shot != Shot.clear &&
        me.pos.x * me.velocity.x < 0 &&
        predicted.abs() < 1.1 &&
        me.velocity.x.abs() > 1.7 &&
        rng.nextDouble() < .72 * _tactics) {
      side = -me.velocity.x.sign.toInt();
    }
    final repeatedLane =
        _replies.length >= 2 &&
        _replies.last.$2 == side &&
        _replies[_replies.length - 2].$2 == side;
    final pinned = _sideRead.abs() > .34;
    // Wrong-foot a recovering defender, but keep the open court when
    // they are stranded at a sideline.
    if (exposed.abs() < 1.75 &&
        _replies.isNotEmpty &&
        _replies.last.$2 == side &&
        rng.nextDouble() <
            (repeatedLane
                ? .91
                : pinned
                ? .54
                : .24)) {
      side = -side;
    }
    if (shot == Shot.smash && rng.nextDouble() < (repeatedLane ? .32 : .12)) {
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

  // Choose on the incoming flight. Never inspect a queued player command.
  void _planReply(Shot incoming, Flight f, bool serve, bool liftedSmash) {
    final r = receiver!;
    final q = f.at(standingTime);
    final distance = (q.flat - r.pos).length;
    final travel = distance / (_skill.speed * r.pace);
    final spare = standingTime - delay - travel;
    final deep = f.to.y.abs() > 5.45;
    final shortLift = incoming == Shot.clear && f.to.y.abs() < 5.1;
    final previous = _history(r).lastOrNull?.$1;
    final depth = doubles
        ? (_lastHitter!.pos.y + _lastHitter!.velocity.y * .15).abs()
        : -(me.pos.y + me.velocity.y * .15);
    final pinned = !doubles && _sideRead.abs() > .34;
    final balanced = spare > .23 && standingTime > .52 && r.rallyEnergy > 14;
    final high = incoming == Shot.clear && q.z > 2.10;
    final loose =
        _pressurePlay && !serve && high && !deep && r.rallyEnergy > 12;
    // Slice from a planted stance only. Save the chosen lane through
    // the entire windup so the racket and the outgoing direction agree.
    if (!serve &&
        balanced &&
        high &&
        !(loose && q.y.abs() < 2.6) &&
        clock >= _nextBotSlice &&
        q.x.abs() < 2.15 &&
        q.y.abs() > 1.4 &&
        f.velocity(standingTime).z < 0 &&
        depth > 2.75 &&
        previous != Shot.drop &&
        rng.nextDouble() <
            .08 +
                .14 * _tactics +
                (depth > 4 ? (_pressurePlay ? .28 : .14) : 0)) {
      final stance = q.flat - r.worldOffset(const P(.31, .36));
      final plant = _liftApproach(r, stance, standingTime - .26);
      if ((plant.pos - stance).length < .25) {
        bot = Shot.drop;
        _botSlice = doubles ? _pairAim(r, bot).sign : _placeReply(bot).sign;
        if (_botSlice == 0) _botSlice = q.x > 0 ? -1 : 1;
        return;
      }
    }
    final pressAttack = _fastRally && r.dir < 0 && !serve;
    // Keep attacking a predictable defensive lift when there is time to
    // get behind it. The takeoff and racket checks still decide feasibility.
    final followUp = pressAttack && spare > .25 && r.rallyEnergy > 24;
    if (high && r.rallyEnergy > 12 && (!(liftedSmash && deep) || followUp)) {
      final chance =
          (_skill.attack +
              (shortLift ? .22 : .07) -
              (deep ? .21 : 0) -
              (shortLift || doubles ? 0 : .38 * _liftRead * _skill.accuracy) -
              r.fatigue * .32) *
          (serve
              ? .48
              : liftedSmash
              ? .43
              : 1.0) *
          (_style == 'Anchor' && hits > 10 ? .8 : 1) *
          _variety(r, Shot.smash);
      // Do not turn down a sitter just to avoid two attacks in a row.
      var attack = loose
          ? max(
              chance,
              (shortLift ? .64 : .40) + .34 * _tactics - .25 * r.fatigue,
            )
          : chance;
      if (pressAttack) {
        final bonus = .08 + .10 * _tactics;
        attack += bonus * (spare < .18 ? .5 : 1);
        if (followUp && liftedSmash && deep) {
          attack = max(attack, .24 + .22 * _tactics - .18 * r.fatigue);
        }
      }
      if (rng.nextDouble() <
          min(
            loose
                ? .98
                : shortLift
                ? .94
                : .79,
            attack,
          )) {
        bot = Shot.smash;
        return;
      }
    }
    _placeRallyShot(r, depth, q, spare, liftedSmash, pinned);
    if (!serve &&
        balanced &&
        clock >= _nextBotBeat &&
        (bot == Shot.clear || bot == Shot.drop)) {
      final opening = bot == Shot.drop ? depth > 3.5 : depth < 3;
      _botBeat =
          rng.nextDouble() <
          (.16 + .29 * _tactics + (opening ? .14 : 0) + (pinned ? .13 : 0)) *
              (_style == 'Deceiver' ? 1.35 : 1);
    }
  }

  void _placeRallyShot(
    Player r,
    double depth,
    P q,
    double spare,
    bool liftedSmash,
    bool pinned,
  ) {
    final stretched = spare < .18;
    final forward = 1 - ease(1.7, 3.6, depth);
    final back = ease(3.1, 5.2, depth);
    final punishLift = doubles ? .0 : _smashRead * _tactics;
    final urgency =
        _tactics * (1 + (pinned ? .65 : 0) + (doubles ? 0 : me.fatigue));
    final previous = _history(r).lastOrNull?.$1;
    final recovery = stretched
        ? 2.2 * ease(.55, .98, r.fatigue) * _beatRead * (1 - back)
        : .0;
    final canDrive = !stretched && q.z >= 1.12;
    double clear, drop;
    var drive = 0.0;
    if (_varyDepth && r.dir < 0) {
      // Read the recovery once. Multiplying several bonuses for the same
      // step towards the net used to overwhelm every option but a push.
      final opponent = _lastHitter!;
      final approach = opponent.velocity.y * opponent.dir;
      final closing = ease(.6, 3.5, approach);
      final retreating = ease(.6, 3.5, -approach);
      final changingSides = ease(.75, 3.5, opponent.velocity.x.abs());
      final opening = doubles
          ? min(forward, 1 - ease(2.6, 4.5, _mate(opponent).pos.y.abs()))
          : forward;
      final afterDeep = _replies.lastOrNull?.deep ?? false;
      final tempo = min(1.4, urgency);
      clear =
          recovery +
          (1 - .55 * punishLift) *
              (.40 +
                  .95 * opening +
                  .45 * closing * tempo +
                  .45 * r.fatigue +
                  (stretched ? .78 : 0)) *
              _rearWeight;
      drop =
          .55 +
          .85 * back +
          .28 * punishLift +
          tempo * (.42 * retreating + .34 * changingSides) +
          (afterDeep ? .46 : 0) +
          (liftedSmash ? .32 : 0);
      if (canDrive) {
        drive =
            .58 +
            tempo * (.34 * closing + .44 * changingSides) +
            (previous == Shot.drop ? .28 : 0) +
            (liftedSmash ? .42 : 0);
      }
    } else {
      clear =
          recovery +
          (1 - .75 * punishLift) *
              (.38 +
                  forward * (1.5 + urgency) +
                  r.fatigue +
                  (stretched ? .9 : 0));
      drop =
          .42 +
          back * (1.8 + urgency) +
          .48 * punishLift +
          (liftedSmash ? .45 : 0);
      drive = !canDrive
          ? .0
          : .28 +
                _tactics * (forward * 1.7 + .15) +
                .42 * ease(.5, 3, _lastHitter!.velocity.length) +
                _skill.accuracy * (liftedSmash ? .85 : .30);
      // Draw the opponent forward, push through the vacant rear court,
      // then take pace off the next shot as they recover.
      if (previous == Shot.drop && depth < 3.45) {
        drive *= 1 + urgency;
        clear *= 1 + .65 * urgency;
      } else if (previous == Shot.clear || previous == Shot.drive) {
        drop *= 1 + urgency * ease(2.7, 4.1, depth);
      }
      if (_pressurePlay) {
        final towardNet = _lastHitter!.velocity.y * _lastHitter!.dir;
        final closing = ease(.6, 3.5, towardNet);
        final retreating = ease(.6, 3.5, -towardNet);
        clear *= 1 + urgency * (forward + closing);
        drive *= 1 + urgency * closing;
        drop *= 1 + urgency * (back + retreating);
        // Follow a deep push with a short return, or pin a rushing player
        // behind them again before they can regain their balance.
        if (depth < 2.5) drop *= 1 - .72 * _tactics;
        if (depth > 4.5 && !stretched) clear *= 1 - .72 * _tactics;
      }
    }
    if (_style == 'Retriever') clear *= 1.35;
    if (_style == 'Sculptor' && depth > 3.5) drop *= 1.4;
    if (_style == 'Rush') drive *= 1.35;
    clear *= _variety(r, Shot.clear);
    drop *= _variety(r, Shot.drop);
    drive *= _variety(r, Shot.drive);
    final roll = rng.nextDouble() * (clear + drop + drive);
    bot = roll < clear
        ? Shot.clear
        : roll < clear + drop
        ? Shot.drop
        : Shot.drive;
  }

  // Pick a landing depth in court metres before launching a player smash.
  // A high contact close to the tape allows a steeper finish. From the
  // baseline, aim deeper so the same swing has room to clear the net.
  double _smashDepth(double x, double power) {
    final rear = ball.y.abs();
    final height = ball.z - 2.65;
    final depth = 1.82 + .57 * rear - .86 * height - 1.20 * (1 - power);
    // A diagonal covers more horizontal distance for the same depth.
    // Take a little off the depth without steering the player's aim.
    final straight = rear + depth;
    final extra = (P(x, depth) - ball.flat).length - straight;
    return (depth - .18 * extra).clamp(1.55, 6.25);
  }

  void hit(Player p, Shot s, bool serve) {
    final human = p == me, d = p.dir;
    final netKill = human && !serve && s == Shot.smash && _killQueued;
    _killAt = null;
    _nextKillCheck = .04;
    final other = p.dir == 1 ? cpu : me;
    final opponent = doubles && p.dir == 1 ? cpu : me;
    final late = !serve && (ball.z < 1 || (ball.flat - p.pos).length > 1.12);
    if (serve) {
      s = s == Shot.clear ? Shot.clear : Shot.drop;
    }
    // Preserve the chosen swing even when a quick smash becomes a soft drop.
    final trick =
        !serve && (human ? trickQueued : s == Shot.drop && _botSlice != 0);
    final move = human && trick && _tacticsVersion >= 12 ? _trick : null;
    if (move != null) {
      if (_recentTricks.length == 3) _recentTricks.removeAt(0);
      _recentTricks.add(move);
    }
    final jumpFeint = human && !serve && s == Shot.smash && twoBeatQueued;
    final twoBeat =
        jumpFeint ||
        (!serve && p.beat > 0 && (s == Shot.drop || s == Shot.clear));
    if (!twoBeat) p.beat = 0;
    if (!human && twoBeat) _nextBotBeat = clock + 5.5;
    _botBeat = false;
    var power = netKill
        ? 1.0
        : human && !serve
        ? charge
        : null;
    // Contact can precede finger-up on a late return. A held shot isn't a flick.
    if (power != null && s == Shot.drop && _holding != null) {
      power = max(weakDrop, power);
    }
    final net = power != null && s == Shot.drop && power < weakDrop;
    final fake = !jumpFeint && power != null && s == Shot.smash && power < .32;
    final touch =
        power != null &&
        p.backhand &&
        (s == Shot.clear || s == Shot.drive) &&
        power < .30;
    if (trick && !human) _nextBotSlice = clock + 10;
    final sliceLane = human && trick ? _sliceSide() : _botSlice;
    p.slice = trick ? sliceLane * d : 0;
    _botSlice = 0;
    p.stroke = s;
    p.jumpClear = jumpFeint && jumpClearQueued;
    if (jumpFeint) s = p.jumpClear ? Shot.clear : Shot.drop;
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
        : trick
        ? sliceLane * (sidelines.halfWidth - .46)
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
    if (human && trick && aim == 0) x = sliceLane * (sidelines.halfWidth - .46);
    if (human) clearAim();
    if (late && !human) x *= .65 + .22 * _tactics;
    final midcourtDrive = human && s == Shot.drive && _midcourtDrives;
    final double y;
    if (serve) {
      y = s == Shot.clear ? (doubles ? 5.78 : 6.48) : 2.38;
    } else if (_pressurePlay && !human && s == Shot.clear) {
      // Leave room for the rebound of a blocked smash.
      y = 6.42 + .19 * _tactics - (late ? .16 : 0);
    } else if (twoBeat) {
      y = s == Shot.drop ? .68 : 6.42;
    } else if (midcourtDrive) {
      y = _driveDepth(power ?? 1, ball, x);
    } else if (trick) {
      y = move == null || move == _Trick.slice
          ? .94 + .35 * p.fatigue
          : move.depth;
    } else if (netKill && _tacticsVersion >= 15) {
      // Blend between a steep finish and pushing past a close defender.
      // Avoid switching targets abruptly as the defender crosses 2.8 m.
      final open = ease(1.6, 4.0, cpu.pos.y.abs());
      final high = ease(1.86, 2.26, ball.z);
      y = 3.36 + .46 * ball.y.abs() - .55 * high - 1.38 * open;
    } else if (netKill) {
      y = cpu.pos.y.abs() > 2.8 ? 2.42 : 3.85;
    } else if (human && s == Shot.smash && _tacticsVersion >= 9) {
      y = _smashDepth(x, power ?? 1);
    } else if (attacking) {
      // Put a net kill down in front of a deep defender. Against a player
      // already crowding the tape, drive through the space behind them.
      final kill =
          _pressurePlay &&
          p.dir < 0 &&
          p.jumpWeight == 0 &&
          ball.y.abs() <= (_fastRally ? 2.6 : 2.2);
      y = kill && opponent.pos.y.abs() > 2.8
          ? 2.15 + .55 * rng.nextDouble()
          : 3.15 + .29 * ball.y.abs() + rng.nextDouble() * .68;
    } else if (!human && s == Shot.drop) {
      y = .76 + .47 * rng.nextDouble() + (late ? .24 : 0);
    } else if (_varyDepth && !human && d < 0 && s == Shot.drive) {
      // Go long only if the rear court is open. A flat counter otherwise
      // targets the defender's hip or cuts across the recovery path.
      final openRear =
          opponent.pos.y.abs() < 2.55 &&
          (!doubles || partner.pos.y.abs() < 3.6);
      final deepPush = openRear && rng.nextDouble() < .42 * _rearWeight;
      final body = (x - opponent.pos.x).abs() < .75;
      y = deepPush
          ? 6.15
          : body
          ? (opponent.pos.y.abs() + .78).clamp(3.2, 4.95)
          : 3.25 + 1.52 * rng.nextDouble();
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
        Shot.clear when _deepClears && p.backhand =>
          4.4 +
              2.1 *
                  (1 - pow(1 - (power - .3) / (longClear - .3), 1.8))
                      .toDouble(),
        Shot.clear when _deepClears =>
          4.7 + 1.85 * (1 - pow(1 - power / longClear, 2.2)).toDouble(),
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
      Shot.clear =>
        _pressurePlay && !human
            ? .065
            : _deepClears
            ? .18
            : .38,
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
        _accuracyBonus > 0 &&
        late &&
        !serve &&
        x.abs() <= sidelines.halfWidth) {
      final precision = _accuracyBonus;
      x -= x.sign * min(x.abs(), .12 * tired * (1 - min(.5, .018 * precision)));
    }
    final blockLimit = midcourtDrive ? _midcourt : 6.65;
    final end =
        _landing ??
        P(x, d * (block ? min(blockLimit, depth + rebound) : depth));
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
          time = _deepClears
              ? .98 + .043 * dist + .46 * power
              : .81 + .043 * dist + .53 * power;
          clearance = 1.74 + .80 * power;
        case Shot.smash:
          // Partial swings still hang longer than a full smash.
          time *= 1 + .72 * (1 - power);
          clearance += .095 * (1 - power);
        case Shot.drive:
          time *= 1.34 - .51 * power;
      }
    }
    if (midcourtDrive && _tacticsVersion >= 15) {
      // Take a little hang time off short drives. Low pickups still use
      // the solver's minimum flight time to clear the tape.
      final firm = ease(driveThreshold, 1, power ?? 1);
      final short = 1 - ease(3, 8, dist);
      time *= 1 - .09 * short * firm;
      clearance = 1.63 - .035 * firm;
    }
    if (move == _Trick.punch) {
      clearance = 2.12;
      time = .87 + .045 * dist;
    } else if (move == _Trick.reverse) {
      clearance = 1.61;
      time = .39 + .052 * dist;
    } else if (trick && s == Shot.drop) {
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
        _powerBonus > 0 &&
        !serve &&
        (s == Shot.smash || s == Shot.clear)) {
      time /= 1 + min(.08, .003 * _powerBonus);
    }
    var f = Flight(
      ball,
      end,
      time,
      Flight.shuttleDrag,
      clearance,
      intoNet: net,
      keepWidth: defendCorner,
      top: _deepClears && human && !serve && s == Shot.clear
          // Full power goes highest: a lower top for less of it.
          ? Flight.highTop -
                .6 * (1 - min(1.0, (power ?? longClear) / longClear))
          : Flight.usualTop,
      sidelines: sidelines,
    );
    if (_fastRally && !serve) {
      // A saved rally must finish at the tempo used by its input log.
      final oldTempo = _tacticsVersion < 7;
      f = f.atTempo(switch (s) {
        Shot.clear => oldTempo ? 1.04 : 1.02,
        Shot.drive => oldTempo ? 1.05 : 1.02,
        Shot.smash when p.dir < 0 => oldTempo ? 1.08 : 1.06,
        Shot.smash => oldTempo ? 1.05 : 1.04,
        Shot.drop => 1.0,
      });
    }
    if (serve) f = f.atTempo(_serveTempo);
    f = _retime(p, f);
    // Choose the attack before launch. Never bend a live trajectory or
    // inspect the defender's input when deciding where to place it.
    final defense = attacking && !doubles ? _playableSmash(f, clearance) : null;
    if (defense != null) f = defense.flight;
    for (final athlete in players) {
      athlete._spendRally(athlete._legacyDrain ? .25 : .22);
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
        incomingPressure: pressure,
        feint: fake || jumpFeint,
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
    _botReceivingLift = human && !serve && s == Shot.clear && !f.fault;
    final timeOfFlight = f.duration;
    initialHeading = serve
        ? p.worldOffset(serveTail).unit * -1
        : flight?.heading(elapsed) ?? const P(0, 0, -1);
    _trickOffered = false;
    flight = f;
    elapsed = 0;
    missed = false;
    _lateStrike = null;
    _nextStrikeCheck = 0;
    if (!_legacyTactics && !human && !serve && !f.fault) {
      final recent = _history(p);
      if (recent.length == 3) recent.removeAt(0);
      recent.add((
        s,
        f.to.x.abs() < .8 ? 0 : f.to.x.sign.toInt(),
        deep: f.to.y.abs() >= 5.35,
      ));
    }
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
      if (move != null && !f.fault) info = move.label;
      return;
    }
    receiver = other;

    // A buffered return belongs to this incoming shot only.
    if (human || f.fault) _clearInput();
    delay = human ? max(landing, _skill.reaction) : _playerDelay;
    if (trick) {
      delay += _pressurePlay && human
          ? .215 - .024 * level
          : .135 - .02 * level;
    }
    _misstep = _biteUntil = 0;
    final disguised = twoBeat && !f.fault && p.beat >= .12;
    if (_trickMisstep && human && trick && !f.fault) {
      _commitMisstep(p, s);
    } else if (disguised) {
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
        _commitMisstep(p, s, caution: caution);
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
      _planReply(s, f, serve, block);
    }
    if (canReturn) _findSmashWindow(f);
    planContact(requested);
    info = netKill
        ? 'Net Kill'
        : serve
        ? (s == Shot.clear ? 'Long serve' : 'Short serve')
        : trick
        ? move?.label ?? 'Trickshot'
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
        rng.nextDouble() <
        (_legacyTactics
            ? _tactics * _tactics * (.12 + .47 * opening)
            : _pressurePlay
            ? min(.98, .22 + _tactics * (.36 + .55 * opening))
            : _tactics * (.19 + .68 * opening));
    final earliest = finish
        ? .335 - .078 * _tactics + .024 * rng.nextDouble()
        : .351 - .018 * _tactics + .015 * rng.nextDouble();
    const maxAttempts = 8;
    for (int attempt = 0; attempt < maxAttempts; attempt++) {
      final first = max(
        earliest / original.tempo,
        f.duration * f.crossing + .02,
      );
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
        original.duration * original.tempo + .045 * (attempt + 1),
        Flight.shuttleDrag,
        clearance,
        sidelines: original.sidelines,
      ).atTempo(original.tempo);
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
    final drop = dropChance * _variety(receiver!, Shot.drop);
    final drive = stretched
        ? .0
        : (.72 + .23 * _tactics - dropChance) * _variety(receiver!, Shot.drive);
    final clear =
        (stretched ? 1 - dropChance : .28 - .23 * _tactics) *
        _variety(receiver!, Shot.clear) *
        _rearWeight;
    final pick = roll * (drop + drive + clear);
    bot = pick < drop
        ? Shot.drop
        : pick < drop + drive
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

  // Plan on a copy. A defender cannot use the airborne part of a jump
  // to finish running to the takeoff point.
  Player _liftApproach(Player p, P stance, double at) {
    final runner = Player(p.dir)
      ..prepareForecast(p)
      ..leftHanded = p.leftHanded
      ..step = p.step
      ..speedScale = p.speedScale
      ..effortScale = p.effortScale;
    for (double t = elapsed; t < at; t += .008) {
      final dt = min(.008, at - t);
      final now = t + dt;
      final dest = now < _biteUntil
          ? _falseStep(runner.pos)
          : now < delay
          ? runner.pos
          : stance;
      runner.run(dest, dt, p == me ? _playerSpeed : _skill.speed);
    }
    return runner;
  }

  // Use the same local contact and grip as Arena. The forecast and the
  // actual swing both have to bring the string bed to the cork.
  double _liftGap(
    Player p,
    P q,
    Shot shot,
    double jump,
    bool reverse,
    double at,
  ) {
    final motion = pose(
      buildMesh: false,
      blue: p.dir == 1,
      woman: isWoman(receiver!),
      alternate: receiver == rival,
      time: 0,
      contact: p.localOffset(q - p.pos),
      shot: shot,
      backhand: reverse,
      jumpWeight: jump,
      step: p.step,
      velocity: p.localOffset(p.velocity),
      beat: p.beat,
      clock: clock + at - elapsed,
    );
    return (p.pos + p.worldOffset(motion.tip) - q).length;
  }

  // Try the original intercept first. If still chasing, select a reachable
  // lower contact on the same flight before starting the swing.
  double _standingLiftTime(Flight f, Player p) {
    var at = contactTime, best = contactTime, smallestGap = double.infinity;
    for (final height in const [double.infinity, 2.02, 1.68, 1.22, .85, .54]) {
      if (height.isFinite && f.at(at).z <= height) continue;
      while (at + .005 < f.duration && f.at(at).z > height) {
        at += .005;
      }
      final q = f.at(at);
      if (q.z < .45) break;
      final high = q.z > 1.85;
      final reverse = q.x * p.lateral < -.45;
      final stance =
          q.flat -
          p.worldOffset(
            P(_stanceSide(p, high, reverse), _stanceDepth(p, high, q.z)),
          );
      final runner = _liftApproach(p, stance, at)..beat = p.beat;
      final gap = _liftGap(runner, q, bot, 0, reverse, at);
      if (gap < .065) return at;
      if (gap < smallestGap) {
        best = at;
        smallestGap = gap;
      }
    }
    return best;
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
    if (_botReceivingLift) {
      // Recover after a smash instead of jumping straight into a wide lift.
      if ((!_fastRally &&
              defender.stroke == Shot.smash &&
              flight!.to.x.abs() > 1.75) ||
          flight!.velocity(at).z >= 0 ||
          stance.x.abs() > 2.8 ||
          stance.y.abs() > 6.6) {
        return false;
      }
      final plant = _liftApproach(defender, stance, at - .378);
      if ((plant.pos - stance).length > .15 || plant.velocity.length > 1.55) {
        return false;
      }
      final contact = _liftApproach(defender, stance, at);
      return _liftGap(
            contact,
            q,
            Shot.smash,
            _jumpAt(defender, q.z),
            false,
            at,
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

  // Cut off a floating return above the tape with a short, grounded swing.
  // Sample the existing flight and verify both the approach and the racket.
  double? _netKillTime(Flight f, Player r, {bool committing = false}) {
    final human = r == me;
    final first = max(
      f.duration * f.crossing + .02,
      human
          ? max(delay, elapsed) + _killPrep + (committing ? 0 : .04)
          : delay + _quickSwing,
    );
    final speed = human ? _playerSpeed : _skill.speed;
    // A clear's usual intercept is at 2.22 m. Give it time to descend
    // into standing reach if the player cannot take it at that instant.
    final last = min(standingTime + (_fastRally ? .13 : .08), f.duration - .01);
    final reach = _fastRally ? 2.55 : 2.15;
    final floor = _fastRally ? 1.86 : _minSmashHeight;
    for (var t = first; t <= last; t += _fastRally ? .008 : .016) {
      final q = f.at(t);
      final depth = -q.y * r.dir;
      if (depth > reach) break;
      if (depth < .18 || q.z < floor || q.z > 2.26) continue;
      final stance = q.flat - r.worldOffset(const P(.31, .36));
      if ((stance - r.pos).length >
          (t - max(delay, elapsed)) * speed * r.pace + .15) {
        continue;
      }
      final runner = _liftApproach(r, stance, t);
      if ((runner.pos - stance).length > .18) continue;
      if (_liftGap(runner, q, Shot.smash, 0, false, t) < .065) return t;
    }
    return null;
  }

  // Contacts and reach use court metres and local metres respectively.
  // Apply the same takeoff envelope to both sides and both game modes.
  double _jumpAt(Player player, double height) =>
      min(player.jump, ((height / athleteScale - 1.94) / .85).clamp(.32, 1.0));

  // Intercept a descending clear earlier, close to the top of the jump.
  void planContact(Shot? shot) {
    final f = flight!;
    final defender = receiver!;
    _lateStrike = null;
    _nextStrikeCheck = 0;
    contactTime = standingTime;
    _jumpPower = receiver!.jump;
    if (_combinedControls &&
        defender == me &&
        elapsed == 0 &&
        shot == null &&
        !f.fault &&
        !_incomingSmash &&
        me.rallyEnergy > 5 &&
        this is! _Feed) {
      _killAt = _netKillTime(f, me);
    }
    if (defender == me && shot == Shot.smash && _killQueued) {
      contactTime = _killAt!;
      _jumpPower = me.jumpWeight = me.beat = 0;
      me.windup = min(contactTime - elapsed, preparationTime);
      target = f.at(contactTime).flat;
      return;
    }
    if (_pressurePlay &&
        defender.dir < 0 &&
        !_lastHitter!.served &&
        !f.fault &&
        !_incomingSmash &&
        defender.rallyEnergy > 5) {
      final kill = _netKillTime(f, defender);
      if (kill != null) {
        bot = Shot.smash;
        _botSlice = _jumpPower = defender.beat = 0;
        _botBeat = false;
        contactTime = kill;
        defender.windup = min(kill, preparationTime);
        target = f.at(kill).flat;
        return;
      }
    }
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
      final ceiling = (2.25 + smashRise * defender.jump) * athleteScale;
      while (contactTime - .005 >= earliest) {
        final earlier = f.at(contactTime - .005);
        if (earlier.z > ceiling || earlier.z <= f.at(contactTime).z) break;
        contactTime -= .005;
      }
      var q = f.at(contactTime);
      var ready = _canJumpAt(q, contactTime);
      // Missing the apex need not rule out an attack. Try a lower jump
      // on the descent, with the same plant and contact checks.
      if (_pressurePlay && !ready && defender.dir < 0) {
        for (var at = contactTime + .032; at <= standingTime; at += .032) {
          final lower = f.at(at);
          if (lower.z < 2.26) break;
          if (_canJumpAt(lower, at)) {
            contactTime = at;
            q = lower;
            ready = true;
            break;
          }
        }
      }
      if (!ready) {
        contactTime = standingTime;
        if (_legacyTactics) {
          bot = _lastHitter!.pos.y.abs() > 3.45 && defender.fatigue < .6
              ? Shot.drop
              : Shot.clear;
        } else {
          final incoming = f.at(standingTime);
          final spare =
              standingTime -
              delay -
              (incoming.flat - defender.pos).length /
                  (_skill.speed * defender.pace);
          _placeRallyShot(
            defender,
            _lastHitter!.pos.y.abs(),
            incoming,
            spare,
            defender.stroke == Shot.smash,
            !doubles && _sideRead.abs() > .34,
          );
          shot = bot;
        }
      } else {
        _jumpPower = _jumpAt(defender, q.z);
      }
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
    if (twoBeat && shot != Shot.smash && _blockStance == null) {
      final floor = f.at(contactTime).z > 1.85 ? 1.89 : .62;
      final latest = min(f.duration, contactTime + .095);
      while (contactTime + .005 <= latest &&
          f.at(contactTime + .005).z >= floor) {
        contactTime += .005;
      }
    }
    final longDrop =
        twoBeat &&
        shot == Shot.drop &&
        f.at(contactTime).z > 1.85 &&
        f.at(contactTime).y.abs() >= 3.5;
    receiver!.beat = twoBeat
        ? (contactTime - elapsed).clamp(.0, longDrop ? .70 : preparationTime)
        : 0;
    if (_botReceivingLift &&
        defender != me &&
        bot != Shot.smash &&
        _botSlice == 0) {
      contactTime = _standingLiftTime(f, defender);
    }
    target = f.at(contactTime).flat;
  }

  // Test the string bed at the strike instant using the same pose as the renderer.
  bool smashConnects(Player p) {
    final motion = pose(
      buildMesh: false,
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
      setTimes.add(setSeconds);
      _setTime = 0;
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
    pointReason = decision.net
        ? 'Net'
        : decision.out
        ? 'Out'
        : '';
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
    _runClock(dt);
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
    if (canReturn) {
      // Keep the hint in sync with the actual approach, not just the
      // forecast from launch. Stop searching once the chance is gone.
      if (_killAt != null && !_killQueued && elapsed >= _nextKillCheck) {
        _killAt = _netKillTime(f, me);
        _nextKillCheck = elapsed + .04;
      }
      _offerTrick(f);
    }
    final shot = requested;
    final intercept = f.at(contactTime);
    final overhead = shot == Shot.smash || intercept.z > 1.85;
    // Approach from the inside of the court. Lock the side to the intercept
    // rather than flipping the grip as the player runs past the shuttle.
    final slicing = !missed && (r == me ? trickQueued : _botSlice != 0);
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
      final loading =
          incoming && shot != null && remaining < p.preparationDuration;
      if (loading && !p.loading) p.lead = max(.05, swingIn);
      p.loading = loading;
      if (loading) {
        p.blockingSmash = blocking;
        p.backhand = blocking
            ? (intercept.x - dest.x) * p.lateral < -.12
            : backhand;
        p.slice = slicing ? (p == me ? _sliceSide() : _botSlice * p.dir) : 0;
        p.stroke = shot;
        if (shot != Shot.smash &&
            !blocking &&
            !slicing &&
            !missed &&
            !(_botReceivingLift && p != me) &&
            elapsed >= _nextStrikeCheck) {
          _lateStrike = _findLateStrike(f, p, dest);
          _nextStrikeCheck = elapsed + .04;
        }
        p.contact = _lateStrike == null ? intercept : f.at(_lateStrike!);
        if (shot == Shot.smash) {
          // Aim overhead even for a low feed. Never pull the racket down to it.
          if (p == me && !_killQueued && intercept.z < _minSmashHeight) {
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
      final legacySliceStep =
          !_trickMisstep &&
          incoming &&
          p != me &&
          _lastHitter == me &&
          me.slice != 0 &&
          !f.fault &&
          elapsed < delay &&
          elapsed < (_pressurePlay ? .19 - .018 * level : .14 - .018 * level);
      p.run(
        incoming && elapsed < _biteUntil
            ? _falseStep(p.pos)
            : legacySliceStep
            ? p.pos +
                  P(
                    -me.slice * ((_pressurePlay ? .52 : .30) - .04 * level),
                    _pressurePlay ? .22 : .06,
                  )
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
        // Give a committed player slice the same reach as a normal drop.
        // Keep the command through a late step, only while this shuttle
        // is still overhead. The CPU and saved rallies keep their timing.
        final committed = r == me && _stickyTrick;
        final reach = committed ? _returnReach : 1.05;
        if ((r.pos - ball.flat).length < reach && ball.z > 1.85) {
          hit(r, shot, false);
          return;
        }
        if (committed && ball.z > 1.85 && elapsed < standingTime + .08) {
          final next = min(standingTime + .08, elapsed + .008);
          if (f.at(next).z > 1.85) {
            contactTime = next;
            target = f.at(next).flat;
            return;
          }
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
      final lift = _botReceivingLift && r != me;
      if (lift || shot == Shot.smash || _blockStance != null) {
        // A missed lift must not turn into a return on a later frame
        // just because the shuttle entered the player's body radius.
        final connected = lift
            ? _liftGap(
                    r,
                    intercept,
                    shot,
                    r.jumpWeight,
                    r.backhand,
                    contactTime,
                  ) <=
                  .095
            : shot == Shot.smash
            ? smashConnects(r)
            : _canBlock(r);
        if (connected) {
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
      } else if ((r.pos - ball.flat).length < _returnReach && ball.z > .36) {
        hit(r, shot, false);
        return;
      }
    }
    if (elapsed >= f.duration) {
      score();
    }
  }
}
