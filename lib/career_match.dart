part of 'main.dart';

// Rebuild a single rally from a fixed-step input log. Touch IDs are local
// integers only. A saved input cannot hold down a button on a new device.
class _CareerMatch extends Match {
  final Season season;
  final lostPoints = <String>[];
  double _lastLane = 0;
  bool _escaped = false;
  // Old draws retain the tactics used to record their saved rallies.
  String get _lesson => season.draw['lesson'] ?? '';

  @override
  double _placeReply(Shot shot) {
    if (_lesson == 'Club') return 0;
    if (_lesson == 'Province' && !_escaped) {
      return -me.lateral * (1.88 + rng.nextDouble() * .34);
    }
    return super._placeReply(shot);
  }

  @override
  Shot _chooseReply(Shot incoming, Flight f, bool serve, bool liftedSmash) {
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
    return super._chooseReply(incoming, f, serve, liftedSmash);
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

  int look(bool near) => near ? season.lookId : season.rival['face_seed'] ?? 0;
  late final outfit = _outfit(season);
  bool restoring = true, longRally = false;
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
    'National': .5,
    'Trials': .15,
    'Future': .25,
    'Series': .04,
    'Challenge': .45,
    'Lift100': .55,
    'Continental': .8,
    'Lift300': .65,
    'Nations': .85,
    'Lift500': .75,
    'Lift750': .85,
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
      final ai = List<double>.from(state['ai']);
      _liftRead = ai[0];
      _sideRead = ai[1];
      _depthRead = ai[2];
      _smashRead = ai[3];
      _beatRead = ai[4];
      _beatDepth = ai[5];
      _nextBotBeat = ai[6];
      _nextTrick = ai[7];
      if (ai.length >= 10) _base = P(ai[8], ai[9]);
      longRally = saved['long'];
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
      if (!me._legacyDrain) 'energyVersion': 2,
      'openingEnergy': me.rallyEnergy,
      'botOpeningEnergy': cpu.rallyEnergy,
      'boost': _boost,
      'boostSet': _boostSet,
      'a': a,
      'b': b,
      'serve': serving,
      'clock': clock,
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
      return;
    }
    final before = phase;
    tick(.008);
    frame++;
    if (hits > 60) longRally = true;
    if (phase == Phase.ready && before != Phase.ready && !restoring) {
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
  void setup() {
    super.setup();
    // Stamina above the base 50 slows the drain; shoes add foot speed.
    me.effortScale = 1 - .007 * (season.stamina - 50);
    me.speedScale = 1 + .007 * season.stat('speed');
  }

  List<(String, int)> _drinks = [];
  int _boost = 0, _boostSet = -1;

  /// Stamina raises the floor and slows the slide of opening energy across
  /// a match: at 50 it is the base game, at 100 the floor is 97. A drink adds half its value to every rally
  /// start for the rest of the set.
  @override
  double openingEnergy(Player p, int played) {
    if (p != me) return super.openingEnergy(p, played);
    final extra = season.stamina - 50;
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

Outfit _outfit(Season s, {RowData? preview}) {
  final values = <String, Finish>{};
  for (final i in [...s.items.where((i) => i['equipped'] != null), ?preview]) {
    final colors = i.str('colors').split('/');
    values[i.str('category')] = (
      base: int.parse(colors.first, radix: 16),
      trim: int.parse(colors.last, radix: 16),
      shape: i.str('shape'),
      detail: i.numAt('detail'),
    );
  }
  if (s.teamKit && preview?['category'] != 'Kit') {
    values['Kit'] = (
      base: 0xb2182d,
      trim: 0xffda76,
      shape: 'National',
      detail: 7,
    );
  }
  return values;
}
