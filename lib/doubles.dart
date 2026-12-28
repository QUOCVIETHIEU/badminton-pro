part of 'main.dart';

enum MatchMode {
  singles('Singles', 'SINGLES'),
  men("Men’s", 'MEN • 2V2'),
  women("Women’s", 'WOMEN • 2V2'),
  mixed('Mixed', 'MIXED • 2V2');

  const MatchMode(this.title, this.caption);
  final String title, caption;
}

extension _Pairs on Match {
  Player _mate(Player p) {
    if (p.dir == 1) return p == me ? partner : me;
    return p == cpu ? rival : cpu;
  }

  Player _court(bool near, int court) {
    final right = near ? _nearRight : _farRight;
    return court == 1 ? right : _mate(right);
  }

  Player get serviceReceiver => doubles
      ? _court(!serving, side)
      : serving
      ? cpu
      : me;

  void _rotateService(bool won) {
    // Only the serving pair changes courts after winning a rally.
    if (won != serving) return;
    if (won) {
      _nearRight = _mate(_nearRight);
    } else {
      _farRight = _mate(_farRight);
    }
  }

  P _pairStart(Player p) {
    final court = p == _court(p.dir == 1, 1) ? 1 : -1;
    final front = p == server || p == serviceReceiver;
    final depth = p == server
        ? 2.42
        : p == serviceReceiver
        ? 2.89
        : 4.59;
    return P(p.dir * court * (front ? .84 : 1.09), -p.dir * depth);
  }

  // Move into parallel coverage on a lift, front/back on a downward shot.
  // Freeze the lanes until the next contact, even if the partners cross.
  void _formation(Player hitter, Shot shot) {
    final mate = _mate(hitter);
    final sign = hitter.pos.x < mate.pos.x ? -1.0 : 1.0;
    final d = hitter.dir;
    if (shot == Shot.clear || shot == Shot.drive) {
      hitter.cover = P(sign * 1.41, -d * 3.63);
      mate.cover = P(-sign * 1.41, -d * 3.63);
    } else {
      final close = hitter.pos.y.abs() < mate.pos.y.abs();
      final front = close ? hitter : mate;
      final back = close ? mate : hitter;
      front.cover = P(flight!.to.x * .34, -d * 2.06);
      back.cover = P(-front.cover.x * .50, -d * 4.77);
    }
  }

  Player _interceptor(Player hitter, P q) {
    final first = hitter.dir == 1 ? cpu : me;
    final second = _mate(first);
    double cost(Player p) {
      final stance =
          q.flat -
          p.worldOffset(
            P(q.x * p.lateral < -.45 ? -.39 : .31, q.z > 1.85 ? .36 : .85),
          );
      final gap = (stance - p.pos - p.velocity * .085).length;
      final landing = p.stroke == Shot.smash ? max(.0, .42 - p.swing) : .0;
      return gap / (p.pace * (p == me ? Match._playerSpeed : _skill.speed)) +
          landing;
    }

    return cost(first) <= cost(second) + (first == me ? .055 : 0)
        ? first
        : second;
  }

  P _coverPosition(Player p, Player receiving, P intercept) {
    if (p.dir != receiving.dir) return p.cover;
    final lane = intercept.x.abs() > .44
        ? -intercept.x.sign
        : (p.pos.x < receiving.pos.x ? -1.0 : 1.0);
    final deep = intercept.y.abs() > 3.9;
    final short = intercept.y.abs() < 2.55;
    return P(
      lane * (deep || short ? .94 : 1.48),
      -p.dir *
          (deep
              ? 2.36
              : short
              ? 4.52
              : 3.58),
    );
  }

  double _pairAim(Player hitter, Shot shot) {
    final a = hitter.dir == 1 ? cpu : me;
    final b = _mate(a);
    final depth = shot == Shot.drop
        ? 1.1
        : shot == Shot.clear
        ? 6.25
        : 4.15;
    double opening(double x) {
      final spot = P(x, depth * hitter.dir);
      final recent = _history(hitter);
      final lane = x.sign.toInt();
      final repeated =
          recent.length >= 2 &&
          recent.last.$2 == lane &&
          recent[recent.length - 2].$2 == lane;
      final lead = _pressurePlay ? .16 * _tactics : .0;
      final gapA = (a.pos + a.velocity * lead - spot).length;
      final gapB = (b.pos + b.velocity * lead - spot).length;
      return min(gapA, gapB) +
          rng.nextDouble() * (1.7 - _tactics) -
          (repeated ? 1.25 : 0);
    }

    final edge = 2.35 + rng.nextDouble() * .49;
    final left = opening(-edge), right = opening(edge);
    if (shot != Shot.clear && opening(0) + .32 > max(left, right)) {
      return (a.pos.x + b.pos.x) * .45;
    }
    return left > right ? -edge : edge;
  }

  // The player covering the free court yields to the striker. Keep the
  // striker's planned contact and actual shuttle path unchanged.
  void _separatePair(Player first, Player second, Player receiving) {
    final priority = first.dir == receiving.dir ? receiving : _lastHitter!;
    final support = priority == first ? second : first;
    final gap = support.pos - priority.pos;
    const spacing = .84;
    if (gap.x.abs() >= spacing || gap.y.abs() >= spacing) return;
    final length = gap.length;
    if (length >= spacing) return;
    final away = length > .001 ? gap.unit : const P(1, 0);
    final next = priority.pos + away * spacing;
    support.pos = P(
      next.x.clamp(-2.8, 2.8),
      -support.dir * (-support.dir * next.y).clamp(.55, 6.6),
    );
    final inward = support.velocity.dot(away);
    if (inward < 0) support.velocity = support.velocity - away * inward;
  }

  // Evaluate both lanes while the smash descends. A wide smash may be
  // reachable later and lower than a high block in front of the net.
  (Player, P, double) _pairBlock(Player hitter, Flight f) {
    final first = hitter.dir == 1 ? cpu : me;
    final second = _mate(first);
    var best = double.infinity;
    var choice = (first, first.pos, standingTime);
    for (final player in [first, second]) {
      final human = player == me;
      final reaction = human ? Match._playerDelay : _skill.block;
      final runner = Player(player.dir);
      for (
        var t = max(f.duration * f.crossing + .02, .20);
        t < f.duration;
        t += .012
      ) {
        final q = f.at(t);
        if (q.z > 1.45) continue;
        if (q.z < .49) break;
        final stance = P(
          q.x - (q.x - player.pos.x).clamp(-.36, .36),
          q.y - player.dir * (q.z < .9 ? .83 : .65),
        );
        runner.prepareForecast(player);
        for (double at = 0; at < t; at += .012) {
          runner.run(
            at < reaction ? runner.pos : stance,
            min(.012, t - at),
            human ? Match._playerSpeed : _skill.speed,
            acceleration: 32 + (human ? Match._playerBoost : _skill.push),
          );
        }
        final offset = (q.flat - runner.pos) * player.dir.toDouble();
        final penalty =
            max(.0, .12 - offset.y) * 3 + max(.0, offset.length - 1.06) * 3;
        final cost =
            penalty + (runner.pos - stance).length + (t - .32).abs() * .4;
        if (cost < best) {
          best = cost;
          choice = (player, stance, t);
        }
      }
    }
    return choice;
  }

  // A lob can pass over the front player's lane while the rear player
  // still has time to get behind it. Let an explicit smash call take priority
  // until the partner commits to a swing.
  bool get _canCallSmash {
    // _pairReply only opens a partner's window on a legal deep return.
    if (!doubles ||
        !live ||
        missed ||
        receiver != partner ||
        remaining <= preparationTime ||
        _lastSmash < 0 ||
        _smashTime > _lastSmash) {
      return false;
    }
    final stance =
        flight!.at(_idealSmash).flat - me.worldOffset(const P(.31, .36));
    final travel =
        (stance - me.pos - me.velocity * .08).length /
        (Match._playerSpeed * me.pace);
    return elapsed + travel + Match._quickSwing <= _lastSmash;
  }

  void _callSmash() {
    _botSlice = 0;
    _botBeat = false;
    receiver = me;
    delay = Match._playerDelay;
    _biteUntil = _misstep = 0;
  }

  void _pairReply(
    Player hitter,
    Flight f,
    Shot incoming,
    bool serve,
    bool disguised,
  ) {
    _formation(hitter, incoming);
    final q = f.at(standingTime);
    final defense = incoming == Shot.smash && !f.fault
        ? _pairBlock(hitter, f)
        : null;
    var r = serve ? serviceReceiver : defense?.$1 ?? _interceptor(hitter, q);
    receiver = r;
    _botBeat = false;
    _blockStance = null;
    _leaveAt = null;
    _biteUntil = _misstep = 0;
    _lastSmash = -1;
    if (!f.fault &&
        (r == me ||
            (r == partner && !serve && defense == null && f.to.y <= -4.5))) {
      _findSmashWindow(f);
      if (queued == Shot.smash && _canCallSmash) {
        _callSmash();
        r = me;
      }
    }
    if (r != me || f.fault) {
      _clearInput();
      clearAim();
    }
    delay = r == me
        ? Match._playerDelay
        : incoming == Shot.smash
        ? _skill.block
        : _skill.reaction;
    if (_pressurePlay && hitter == me && hitter.slice != 0 && !f.fault) {
      // Use the same false first step as in singles.
      delay += .215 - .024 * level;
      if (_trickMisstep) _commitMisstep(hitter, incoming);
    } else if (disguised && r != me && rng.nextDouble() < .65) {
      _misstep = (incoming == Shot.drop ? 1 : -1) * hitter.dir.toDouble();
      _biteUntil = .16;
      delay += .12;
    }
    info = serve ? 'Serve' : labels[incoming.index];
    if (f.fault) {
      target = f.to;
      _leaveAt = f.duration * .64;
      return;
    }
    if (defense != null) {
      _blockBoost = r == me ? Match._playerBoost : _skill.push;
      _blockStance = defense.$2;
      standingTime = defense.$3;
    }
    if (r != me) {
      if (incoming == Shot.smash) {
        final drop = .52 * _variety(r, Shot.drop);
        final lift =
            .48 * _variety(r, Shot.clear) * (r.dir < 0 ? _rearWeight : 1);
        bot = rng.nextDouble() * (drop + lift) < drop ? Shot.drop : Shot.clear;
      } else {
        _planReply(incoming, f, serve, false);
      }
    }
    planContact(requested);
  }
}
