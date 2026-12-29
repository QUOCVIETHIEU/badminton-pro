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

class _Practice extends Match {
  _Practice(this.owner, this.drill, super.sound, this.weekly, this.updated) {
    me.leftHanded = owner.leftHanded;
    serving = false;
    marks = (weekly ? owner.training : owner.practice)[drill.name] ?? '';
    if (marks.length == 5) marks = '';
    feed();
  }
  final bool weekly;
  final VoidCallback updated;
  final Season owner;
  final _Drill drill;
  late final outfit = _outfit(owner);
  late final _coach = _plainKit(owner.p.str('nation'), against: outfit['Kit']);
  @override
  Outfit outfitOf(Player p) => p.dir == 1 ? outfit : _coach;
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
  bool isWoman(Player p) => owner.woman;
  @override
  Shot? get requested => receiver == me ? super.requested : null;
  @override
  bool get canBuffer => phase == Phase.ready && super.canBuffer;
  @override
  void _offerTrick(Flight f) {}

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
  void tick(double dt) {
    if (paused) return;
    if (phase == Phase.point) {
      clock += dt;
      elapsed += dt;
      for (final p in players) {
        p.slowDown(dt);
      }
      ball = flight!.afterLanding(min(.75, elapsed));
      if (elapsed >= 1.25 && !done && !saving && failure == null) feed();
      return;
    }
    if (phase == Phase.ready && pendingServe == null && elapsed >= 1.05) {
      pendingServe = Shot.clear;
    }
    super.tick(dt);
  }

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
