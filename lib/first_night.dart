part of 'main.dart';

enum _Drill {
  clear(
    Shot.clear,
    'Deep clear',
    'Hold Clear, then release before red. Land in the last 1.5 m.',
    3,
  ),
  drop(
    Shot.drop,
    'Net drop',
    'Tap Drop to land inside the short service line.',
    2,
  ),
  smash(
    Shot.smash,
    'Overhead smash',
    'Hold Smash as the shuttle rises. Hit high and land in court.',
    2,
  );

  const _Drill(this.shot, this.title, this.tip, this.target);
  final Shot shot;
  final String title, tip;
  final int target;
}

/// The bot serves, the player answers, and the landing is what counts: no
/// points are played. Used by the drills and by the target game.
abstract class _Feed extends Match {
  _Feed(this.owner, super.sound) {
    me.leftHanded = owner.leftHanded;
    serving = false;
  }
  final Season owner;
  late final outfit = _outfit(owner);
  late final _coach = _plainKit(owner.p.str('nation'), against: outfit['Kit']);
  @override
  Outfit outfitOf(Player p) => p.dir == 1 ? outfit : _coach;
  @override
  bool isWoman(Player p) => owner.woman;
  @override
  int lookOf(Player p) => p.dir == 1 ? owner.lookId : 0;
  @override
  Shot? get requested => receiver == me ? super.requested : null;
  @override
  void _offerTrick(Flight f) {}

  /// What stands in place of the scoreboard, and how wide it is.
  Widget get panel;
  double get panelWidth => 258;

  /// Whether the button of [s] lights up as the one to press.
  bool wants(Shot s);

  /// Whether the game has a use for [s] at all: other buttons are not shown.
  bool uses(Shot s) => true;

  /// Draws on the mat, below the players and the net.
  void paintFloor(Arena on);

  /// Sets up the next serve.
  void feed();

  /// Seconds before a serve and after a landing, and whether another comes.
  double get before => 1.05;
  double get after => 1.25;
  bool get another;

  @override
  void tick(double dt) {
    if (paused) return;
    if (phase == Phase.point) {
      clock += dt;
      elapsed += dt;
      for (final p in players) {
        p.slowDown(dt);
      }
      ball = flight!.afterLanding(min(.75, elapsed));
      if (elapsed >= after && another) feed();
      return;
    }
    if (phase == Phase.ready && pendingServe == null && elapsed >= before) {
      pendingServe = Shot.clear;
    }
    super.tick(dt);
  }
}

class _Practice extends _Feed {
  _Practice(super.owner, this.drill, super.sound, this.weekly, this.updated) {
    marks = (weekly ? owner.training : owner.practice)[drill.name] ?? '';
    if (marks.length == 5) marks = '';
    feed();
  }
  final bool weekly;
  final VoidCallback updated;
  final _Drill drill;
  String marks = '';
  int get correct => '1'.allMatches(marks).length;
  bool get done => marks.length == 5;
  bool get passed => correct >= drill.target;
  bool validStroke = false;
  bool saving = false;
  String? failure;
  @override
  int get side => marks.length.isEven ? 1 : -1;
  @override
  bool get canBuffer => phase == Phase.ready && super.canBuffer;
  @override
  bool get another => !done && !saving && failure == null;
  @override
  bool wants(Shot s) => drill.shot == s;

  @override
  void paintFloor(Arena on) {
    if (drill != _Drill.smash) {
      final clear = drill == _Drill.clear;
      final y = clear ? 5.2 : 1.98;
      on.quad(-2.59, y, 2.59, clear ? 6.7 : 0, lime.withAlpha(48));
      on.line(on.project(P(-2.59, y)), on.project(P(2.59, y)), lime, 1.5);
    }
    if (phase == Phase.point) {
      final o = on.project(flight!.to.flat);
      on.c.drawCircle(o, 7, on.ink(navy));
      on.c.drawCircle(
        o,
        5,
        on.ink(marks.endsWith('1') ? lime : Colors.orangeAccent),
      );
    }
  }

  @override
  void feed() {
    setup();
    validStroke = false;
    rng = Random(owner.seed + marks.length);
  }

  @override
  void hit(Player p, Shot s, bool serve) {
    if (p == me) {
      validStroke =
          s == drill.shot &&
          (s != Shot.smash ||
              (!twoBeatQueued &&
                  ball.z >= Match._minSmashHeight &&
                  (charge ?? 1) >= .32));
    }
    super.hit(p, s, serve);
  }

  @override
  void score() {
    final f = flight!;
    final returned = _lastHitter == me;
    final inside = !f.fault && f.to.y > 0;
    final target = switch (drill) {
      _Drill.clear => f.to.y >= 5.2,
      _Drill.drop => f.to.y <= 1.98,
      _Drill.smash => true,
    };
    final good = returned && validStroke && inside && target;
    info = !returned
        ? 'Missed'
        : f.net
        ? 'Net'
        : !inside
        ? 'Out'
        : !validStroke
        ? 'Try ${drill.title}'
        : good
        ? 'On target'
        : drill == _Drill.clear
        ? 'Too short'
        : 'Too deep';
    marks += good ? '1' : '0';
    ball = f.to;
    phase = Phase.point;
    elapsed = 0;
    _clearInput();
    clearAim();
    sound((clip: CourtClip.floor, volume: 1.0));
    persist();
  }

  Future<void> persist() async {
    if (saving) return;
    saving = true;
    failure = null;
    try {
      await owner.savePractice(drill.name, marks, weekly: weekly);
    } catch (e) {
      failure = e.toString();
    } finally {
      saving = false;
      updated();
    }
  }

  @override
  Widget get panel => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: navy.withAlpha(230),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 5,
      children: [
        _caption(drill.title.toUpperCase()),
        _T(
          '$correct hits   ·   Goal ${drill.target}',
          style: TextStyle(
            color: passed ? lime : white,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            for (int i = 0; i < 5; i++)
              Container(
                width: 22,
                height: 5,
                decoration: BoxDecoration(
                  color: i >= marks.length
                      ? Colors.white24
                      : marks[i] == '1'
                      ? lime
                      : Colors.orangeAccent,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
        _T(
          phase == Phase.point
              ? info
              : canReturn
              ? 'Hit now'
              : phase == Phase.ready
              ? 'Get ready'
              : 'Watch the landing',
          style: const TextStyle(fontSize: 12, color: white),
        ),
      ],
    ),
  );
}
