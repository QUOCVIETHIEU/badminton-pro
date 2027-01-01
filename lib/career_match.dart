part of 'main.dart';

// Rebuild a single rally from a fixed-step input log. Touch IDs are local
// integers only. A saved input cannot hold down a button on a new device.
class _CareerMatch extends Match {
  final Season season;
  // Display time since the last completed 8 ms replay step. Never saved
  // or used by the simulation, input windows or contact checks.
  double frameRemainder = 0;
  final lostPoints = <String>[];
  double _lastLane = 0;
  bool _escaped = false;
  // Give local events one teaching return, then let the rival adapt.
  // Mid-rally snapshots replay their original decisions until the next point.
  bool get _intro => _legacyTactics || _replies.isEmpty;
  String get _lesson => season.draw['lesson'] ?? '';

  @override
  double _placeReply(Shot shot) {
    if (_intro && _lesson == 'Club') return 0;
    if (_intro && _lesson == 'Province' && !_escaped) {
      return -me.lateral * (1.88 + rng.nextDouble() * .34);
    }
    return super._placeReply(shot);
  }

  @override
  void _planReply(Shot incoming, Flight f, bool serve, bool liftedSmash) {
    if (_legacyTactics) {
      bot = _legacyReply(incoming, f, serve, liftedSmash);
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
      return;
    }
    if (_lesson == 'District' && serve && incoming == Shot.drop) {
      bot = Shot.drive;
    } else if (_intro && _lesson == 'Province' && !liftedSmash) {
      bot = Shot.clear;
    } else {
      super._planReply(incoming, f, serve, liftedSmash);
    }
  }

  Shot _legacyReply(Shot incoming, Flight f, bool serve, bool liftedSmash) {
    if (_lesson == 'District' && serve && incoming == Shot.drop) {
      return Shot.drive;
    }
    if (_lesson == 'Province') {
      if (!serve && f.to.x.abs() > .8) {
        final lane = f.to.x.sign;
        if (_lastLane != 0 && lane != _lastLane) _escaped = true;
        _lastLane = lane;
      }
      if (!_escaped && !liftedSmash) return Shot.clear;
    }
    final q = f.at(standingTime);
    final deep = f.to.y > 5.45;
    final previous = cpu.served || hits == 1 ? null : cpu.stroke;
    final pressure = cpu.fatigue;
    final shortLift = incoming == Shot.clear && f.to.y < 5.1;
    if (incoming == Shot.clear &&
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

  @override
  void score() {
    final set = setNumber;
    final serve = _lastHitter?.served ?? false;
    super.score();
    if (lastPointWon || season.chapter < 2) return;
    final f = flight!;
    final shot = labels[_lastHitter!.stroke.index];
    final lane = f.to.x.abs() < .5
        ? 'middle'
        : f.to.x < 0
        ? 'left'
        : 'right';
    final reason = _lastHitter == me
        ? f.net
              ? '$shot into the net'
              : f.to.x.abs() > sidelines.halfWidth
              ? '$shot wide $lane'
              : '$shot long'
        : missed
        ? 'Missed swing against ${shot.toLowerCase()} • $lane'
        : '${serve ? "Serve" : shot} unreturned • $lane';
    lostPoints.add('Set $set  $a–$b   $reason');
    if (lostPoints.length > 3) lostPoints.removeAt(0);
  }

  @override
  int lookOf(Player p) =>
      p.dir == 1 ? season.lookId : season.rival['face_seed'] ?? 0;
  late final outfit = _outfit(season);
  late final _rivalOutfit = _plainKit(
    season.rival['nation'] as String? ?? '',
    name: season.rival['alias'] as String? ?? '',
    against: outfit['Kit'],
  );
  @override
  Outfit outfitOf(Player p) => p.dir == 1 ? outfit : _rivalOutfit;
  bool restoring = true, longRally = false;

  /// The gear in play. A rally restored from a save keeps the gear it was
  /// played with; the next one takes what is worn now.
  late List<int> _gear = season.gear;
  int frame = 0;
  final commands = <List<dynamic>>[];
  final pointers = <Object, int>{};
  late RowData base;
  // Home setting. Mutes applause and sighs, keeps rackets and the floor.
  static bool crowdMuted = false;
  static const _fill = {
    'Club': .12,
    'District': .2,
    'Province': .3,
    'ClubNationals': .35,
    'JuniorU17': .3,
    'JuniorU19': .4,
    'National': .5,
    'NationalGames': .7,
    'Future': .25,
    'Series': .04,
    'Challenge': .45,
    'Lift100': .55,
    'Continental': .8,
    'Lift300': .65,
    'Lift500': .75,
    'Lift750': .85,
    'Crown': .9,
  };

  /// The AI reads carried between matches against the same rival.
  List<double> get memory => [
    _liftRead,
    _sideRead,
    _depthRead,
    _smashRead,
    _beatRead,
    _beatDepth,
  ];

  static _Difficulty scout(
    Season season,
    RowData opponent,
    int round,
    bool study,
  ) {
    final rating = opponent.numAt('rating');
    final u = ((rating - 42) / 56 + .025 * round).clamp(.0, 1.0) * 3;

    final a = difficulties[u.floor()], b = difficulties[u.ceil()];
    double blend(double x, double y) => x + (y - x) * (u - u.floor());
    final assist = ((55 - rating) / 15).clamp(.0, 1.0);
    // A rival studied on tape before the draw loses the edge of their style.
    final scouted = study && opponent['style'] == season.goal['opponent'];
    final style = scouted ? 'Scouted' : opponent.str('style');
    return (
      name: style,
      speed: blend(a.speed, b.speed) * (1 - .1 * assist),
      reaction: blend(a.reaction, b.reaction) + .08 * assist,
      block: blend(a.block, b.block) * (style == 'Counter' ? .92 : 1),
      push: blend(a.push, b.push),
      attack: blend(a.attack, b.attack) * (style == 'Striker' ? 1.4 : 1),
      pace: blend(a.pace, b.pace),
      accuracy: blend(a.accuracy, b.accuracy),
    );
  }

  _CareerMatch(this.season, RowData? saved, void Function(SoundCue) audio)
    : super((cue) {
        if (crowdMuted &&
            (cue.clip == CourtClip.applause || cue.clip == CourtClip.sigh)) {
          return;
        }
        audio(cue);
      }) {
    me.leftHanded = season.leftHanded;
    cpu.leftHanded = season.rival['hand'] == 'L';
    _customSkill = scout(
      season,
      season.rival,
      season.gameNo,
      season.draw['prep'] == 'video',
    );
    level =
        (((season.rival.numAt('rating') - 42) / 56 + .025 * season.gameNo)
                    .clamp(.0, 1.0) *
                3)
            .round();
    crowd._theme = switch (season.event!['venue']) {
      'Pacific' => 2,
      'Orchid' => 3,
      'Ember' => 0,
      _ => 1,
    };
    // Drinks come from the career inventory, the strongest first.
    _drinks = [
      for (final i in season.items.where((i) => i['category'] == 'Drink'))
        for (var n = 0; n < i.numAt('owned'); n++)
          (i.str('id'), i.numAt('recovery')),
    ]..sort((x, y) => y.$2 - x.$2);
    bottles = _drinks.length;
    crowd.fill = _fill[season.event!['tier']] ?? 1;
    if (saved == null) {
      final past = season.h2h[season.rival['id']]?['ai'];
      if (past is List && past.length == 6) {
        final ai = past.map((v) => (v as num).toDouble()).toList();
        _liftRead = ai[0];
        _sideRead = ai[1];
        _depthRead = ai[2];
        _smashRead = ai[3];
        _beatRead = ai[4];
        _beatDepth = ai[5];
      }
    }
    if (saved != null) {
      final state = saved['base'] as RowData;
      _boost = (state['boost'] as num?)?.toInt() ?? 0;
      _boostSet = (state['boostSet'] as num?)?.toInt() ?? -1;
      if (state['lost'] case final List history) {
        lostPoints.addAll(history.whereType<String>().take(3));
      }
      a = state['a'];
      b = state['b'];
      serving = state['serve'];
      clock = state['clock'];
      for (final score in state['sets']) {
        setScores.add((score[0] as int, score[1] as int));
      }
      // A match begun before there was a clock plays on without a record.
      final times = state['times'];
      if (times is List && times.length == setScores.length) {
        setTimes.addAll(times.map((t) => (t as num).toInt()));
        _setTime = (state['time'] as num?)?.toDouble() ?? 0;
        timed = state['timed'] != false;
      } else {
        setTimes.addAll(setScores.map((_) => 0));
        timed = setScores.isEmpty && a + b == 0;
      }
      final ai = List<double>.from(state['ai']);
      _liftRead = ai[0];
      _sideRead = ai[1];
      _depthRead = ai[2];
      _smashRead = ai[3];
      _beatRead = ai[4];
      _beatDepth = ai[5];
      _nextBotBeat = ai[6];
      _nextTrick = ai[7];
      if (state['recentTricks'] case final List moves) {
        _recentTricks.addAll(
          moves.map((name) => _Trick.values.byName(name as String)),
        );
      }
      if (ai.length >= 10) _base = P(ai[8], ai[9]);
      if (ai.length > 10) _nextBotSlice = ai[10];
      if (saved['frame'] > 0) _tacticsVersion = state['tacticsVersion'] ?? 1;
      longRally = saved['long'];
      final gear = state['gear'];
      if (saved['version'] == 1 &&
          saved['frame'] > 0 &&
          gear is List &&
          gear.length == 4) {
        _gear = List<int>.from(gear);
      }
    }
    setup();
    // Checkpoints replay the current rally from inputs. Keep its original
    // opening reserves until the next setup, including pre-change saves.
    if (saved != null && saved['version'] == 1 && saved['frame'] > 0) {
      final state = saved['base'] as RowData;
      final played = setScores.fold<int>(a + b, (n, s) => n + s.$1 + s.$2);
      final stored = state['openingEnergy'];
      final energy = stored is num && stored >= 0 && stored <= 100
          ? stored.toDouble()
          : max(60.0, 100.0 - 3 * played);
      // Replaying old input timings requires the old drain until next serve.
      final legacy = state['energyVersion'] == null;
      me._orangePace = (state['energyVersion'] ?? 1) >= 3;
      me.startRally(energy, legacyDrain: legacy);
      cpu.startRally(
        (state['botOpeningEnergy'] as num?)?.toDouble() ?? energy,
        legacyDrain: legacy,
      );
    }
    startPoint();
    if (saved != null && saved['version'] == 1) {
      final inputs = saved['commands'] as List;
      for (final cmd in inputs) {
        while (frame < cmd[0]) {
          step();
        }
        commands.add(List<dynamic>.from(cmd));
        final k = cmd[2] as int;
        switch (cmd[1]) {
          case 'shot':
            press(Shot.values[cmd[3]], k);
          case 'aim':
            pressAim(cmd[3], k);
          case 'up':
            release(k, cancel: cmd[3]);
          case 'trick':
            playTrick();
          case 'tap':
            play(Shot.values[cmd[3]]);
          case 'side':
            selectAim(cmd[3]);
          case 'drink':
            _applyDrink((cmd[3] as num).toInt());
        }
      }
      while (frame < saved['frame']) {
        step();
      }
    }
    restoring = false;
    if (saved != null) {
      lockInputs();
      paused = phase != Phase.over;
    }
  }
  void lockInputs() {
    for (final key in [_holding, _aimPointer].whereType<Object>()) {
      release(key);
    }
  }

  void startPoint() {
    _lastLane = 0;
    _escaped = false;
    final total = setScores.fold<int>(a + b, (sum, s) => sum + s.$1 + s.$2);
    rng = Random(season.seed + season.gameNo * 1000 + total);
    frame = 0;
    commands.clear();
    pointers.clear();
    base = {
      if (!_legacyTactics) 'tacticsVersion': _tacticsVersion,
      if (!me._legacyDrain) 'energyVersion': me._orangePace ? 3 : 2,
      'recentTricks': [for (final move in _recentTricks) move.name],
      'openingEnergy': me.rallyEnergy,
      'botOpeningEnergy': cpu.rallyEnergy,
      'gear': _gear,
      'boost': _boost,
      'boostSet': _boostSet,
      'a': a,
      'b': b,
      'serve': serving,
      'clock': clock,
      'time': _setTime,
      'times': List<int>.of(setTimes),
      if (!timed) 'timed': false,
      'lost': List<String>.of(lostPoints),
      'sets': [
        for (final s in setScores) [s.$1, s.$2],
      ],
      'ai': [
        _liftRead,
        _sideRead,
        _depthRead,
        _smashRead,
        _beatRead,
        _beatDepth,
        _nextBotBeat,
        _nextTrick,
        _base.x,
        _base.y,
        _nextBotSlice,
      ],
    };
  }

  void step() {
    // No simulation or replay cost while waiting for a manual serve.
    if (phase == Phase.ready &&
        server == me &&
        pendingServe == null &&
        _aimPointer == null &&
        !restoring) {
      // Keep the breathing pose live and fold the idle time into the replay.
      clock += .008;
      base['clock'] = (base['clock'] as double) + .008;
      _runClock(.008);
      base['time'] = _setTime;
      return;
    }
    final before = phase;
    tick(.008);
    frame++;
    if (hits > 60) longRally = true;
    if (phase == Phase.ready && before != Phase.ready && !restoring) {
      _tacticsVersion = Match._currentTactics;
      startPoint();
    }
  }

  String snapshot() => jsonEncode({
    'version': 1,
    'a': a,
    'b': b,
    'base': base,
    'frame': frame,
    'commands': commands,
    'long': longRally,
  });
  @override
  bool timed = true;
  bool nested = false;
  void logInput(String type, Object? key, dynamic value) {
    if (restoring || nested || paused || phase == Phase.over) return;
    final n = key == null
        ? -1
        : key is int &&
              (_holding == key || _aimPointer == key) &&
              !pointers.containsKey(key)
        ? key
        : pointers.putIfAbsent(key, () => commands.length);
    commands.add([frame, type, n, value]);
  }

  @override
  void press(Shot shot, Object input) {
    logInput('shot', input, shot.index);
    nested = true;
    try {
      super.press(shot, input);
    } finally {
      nested = false;
    }
  }

  @override
  void pressAim(double direction, Object input) {
    logInput('aim', input, direction);
    super.pressAim(direction, input);
  }

  @override
  void play(Shot s) {
    if (phase == Phase.over) return;
    logInput('tap', null, s.index);
    super.play(s);
  }

  @override
  void playTrick() {
    logInput('trick', null, null);
    super.playTrick();
  }

  @override
  void selectAim(double direction) {
    logInput('side', null, direction);
    super.selectAim(direction);
  }

  @override
  void release(Object input, {bool cancel = false}) {
    if (_aimPointer == input || _holding == input) {
      logInput('up', input, cancel);
    }
    super.release(input, cancel: cancel);
  }

  @override
  bool isWoman(Player p) => season.woman;
  @override
  int get _powerBonus => _gear[0];
  @override
  int get _accuracyBonus => _gear[1];
  @override
  void setup() {
    super.setup();
    if (!restoring) _gear = season.gear;
    // Stamina above the base 50 slows the drain; shoes add foot speed.
    me.effortScale = 1 - .007 * (_gear[3] - 50);
    me.speedScale = 1 + .007 * _gear[2];
  }

  List<(String, int)> _drinks = [];
  int _boost = 0, _boostSet = -1;

  /// Stamina raises the floor and slows the slide of opening energy across
  /// a match: at 50 it is the base game, at 100 the floor is 97. A drink adds half its value to every rally
  /// start for the rest of the set.
  @override
  double openingEnergy(Player p, int played) {
    if (p != me) return super.openingEnergy(p, played);
    final extra = _gear[3] - 50;
    final floor = 80 + .34 * extra;
    final slide = played * (1 - .014 * extra).clamp(.3, 1.0);
    final boost = _boostSet == setScores.length ? _boost / 2 : 0;
    return min(100.0, max(floor, 100.0 - slide) + boost);
  }

  void _applyDrink(int recovery) {
    me.rallyEnergy = min(100.0, me.rallyEnergy + recovery);
    if (_boostSet != setScores.length) _boost = 0;
    _boost = max(_boost, recovery);
    _boostSet = setScores.length;
  }

  @override
  bool drink() {
    if (!canDrink || _drinks.isEmpty) return false;
    final (item, recovery) = _drinks.removeAt(0);
    bottles = _drinks.length;
    logInput('drink', null, recovery);
    _applyDrink(recovery);
    season.consumeDrink(item);
    return true;
  }
}

/// What the player wears, with [preview] tried on, if any, in main colour
/// [dye] instead of the one it has.
Outfit _outfit(Season s, {RowData? preview, int? dye}) {
  final values = <String, Finish>{};
  for (final i in [
    ...s.items.where(
      (i) =>
          i['equipped'] != null || i['category'] == 'Accessory' && s.wears(i),
    ),
    ?preview,
  ]) {
    final colors = i.str('colors').split('/');
    final Finish finish = (
      base: int.parse(colors.first, radix: 16),
      trim: int.parse(colors.last, radix: 16),
      shape: i.str('shape'),
      detail: i.numAt('detail'),
      nation: i['category'] == 'Kit' ? s.p.str('nation') : '',
      name: i['category'] == 'Kit' ? s.p.str('display_name') : '',
      dials: s.hasDials(i.str('id')),
      dye: i == preview && dye != null ? dye : s.dyeOf(i),
    );
    if (i['category'] != 'Accessory') {
      values[i.str('category')] = finish;
      continue;
    }
    // Each accessory has a place of its own on the body, or none.
    if (_Kind.of(finish.shape).slot case final slot?) values[slot] = finish;
    if (i == preview) values['Accessory'] = finish;
  }
  if (s.teamKit && preview?['category'] != 'Kit') {
    values['Kit'] = _nationalKit(s);
  }
  return values;
}

/// The shirt of the national team, in the colours of the player's flag.
Finish _nationalKit(Season s) => (
  base: 0xb2182d,
  trim: 0xffda76,
  shape: 'National',
  detail: 7,
  nation: s.p.str('nation'),
  name: s.p.str('display_name'),
  dials: false,
  dye: 0,
);
