part of 'main.dart';

/// Who plays, as far as a portrait shows it.
typedef _Sitter = ({bool blue, bool woman, int lookId, Outfit? outfit});

/// What the second isolate hands back: a portrait of both players in every
/// mood, and the heads for the closing scene on court.
typedef _Sitting = ({
  List<(bool, Mood, Body)> busts,
  List<(Look, Mood, ReadyHead)> heads,
});

/// Builds all faces of a match away from the thread that draws it.
_Sitting _sit((ByteData, List<_Sitter>) job) {
  final (library, sitters) = job;
  Body.loadAthletes(library);
  return (
    busts: [
      for (final s in sitters.take(2))
        for (final mood in [Mood.calm, Mood.joy, Mood.regret])
          (
            s.blue,
            mood,
            portrait(
              s.blue,
              woman: s.woman,
              outfit: s.outfit,
              lookId: s.lookId,
              legs: false,
              mood: mood,
            ),
          ),
    ],
    heads: [
      for (final s in sitters)
        for (final mood in [Mood.joy, Mood.regret])
          () {
            final look = Look.of(s.lookId, woman: s.woman, first: s.blue);
            return (
              look,
              mood,
              HeadLibrary.loaded.head(look, near: false, mood: mood),
            );
          }(),
    ],
  );
}

/// The faces of both players during a match. They are made in the background
/// once it starts, and until then nothing of them is shown.
class _Faces extends ChangeNotifier {
  List<_Sitter> _sitters = const [];
  final _busts = <(bool, Mood), Body>{};
  final _pictures = <(bool, Mood), ui.Image>{};
  bool _gone = false;

  bool get ready => _busts.isNotEmpty;
  Body bust(bool mine, Mood mood) => _busts[(mine, mood)]!;

  static bool _same(List<_Sitter> a, List<_Sitter> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      final x = a[i], y = b[i];
      if (x.blue != y.blue || x.woman != y.woman || x.lookId != y.lookId) {
        return false;
      }
      if (!mapEquals(x.outfit, y.outfit)) return false;
    }
    return true;
  }

  Future<void> meet(Match g) async {
    final sitters = <_Sitter>[
      for (final p in [
        g.me,
        g.cpu,
        ...g.players.where((p) => p != g.me && p != g.cpu),
      ])
        (
          blue: p.dir == 1,
          woman: g.isWoman(p),
          lookId: g.lookOf(p),
          outfit: g.outfitOf(p),
        ),
    ];
    if (_same(sitters, _sitters)) return;
    _sitters = sitters;
    _clear();
    try {
      final library = await rootBundle.load('assets/athletes.bin');
      final made = await compute(_sit, (library, sitters));
      // Another match may have begun since.
      if (_gone || !identical(sitters, _sitters)) return;
      for (final (mine, mood, body) in made.busts) {
        _busts[(mine, mood)] = body;
      }
      for (final (look, mood, head) in made.heads) {
        HeadLibrary.loaded.keep(look, mood, head);
      }
      notifyListeners();
    } catch (e) {
      // A match is complete without them.
      debugPrint('Unable to draw the faces: $e');
    }
  }

  /// A small picture of a face, drawn once.
  ui.Image picture(bool mine, Mood mood, bool left) =>
      _pictures[(mine, mood)] ??= _CasePainter._picture(
        const Size.square(200),
        2,
        (c) {
          // Only the face: from the hair to the collar.
          c
            ..translate(100, 100)
            ..scale(1.62)
            ..translate(-100, -100);
          Studio(
            bust(mine, mood),
            (mine ? -.34 : .34) * (left ? -1 : 1),
            true,
            mirrored: left,
            stage: true,
            shine: false,
            sheet: _KitPrint.court,
            near: 1.36,
            aim: mood == Mood.regret ? 1.640 : 1.655,
          ).paint(c, const Size.square(200));
        },
      );

  final _changes = <(bool, Mood), Morph>{};

  /// The calm face on its way to [mood].
  Morph change(bool mine, Mood mood) =>
      _changes[(mine, mood)] ??= Morph(bust(mine, Mood.calm), bust(mine, mood));

  /// Draws one picture still missing, while the players wait for a serve.
  void prepare(Match g) {
    if (!ready) return;
    for (final mood in [Mood.joy, Mood.regret]) {
      for (final mine in [true, false]) {
        if (_pictures.containsKey((mine, mood))) continue;
        picture(mine, mood, (mine ? g.me : g.cpu).leftHanded);
        return;
      }
    }
    // Then what the end of the match needs, once it may come.
    if (g.setScores.isEmpty) return;
    for (final mood in [Mood.joy, Mood.regret]) {
      for (final mine in [true, false]) {
        if (_changes.containsKey((mine, mood))) continue;
        change(mine, mood);
        return;
      }
    }
  }

  void _clear() {
    for (final p in _pictures.values) {
      p.dispose();
    }
    _pictures.clear();
    _changes.clear();
    _busts.clear();
  }

  @override
  void dispose() {
    _gone = true;
    _clear();
    super.dispose();
  }
}

/// Draws a [portrait] at twice the sharpness of the screen and scales it
/// down, so lashes, irises and teeth are not broken up into dots.
class _SoftPortrait extends CustomPainter {
  _SoftPortrait(this.portrait, this.ratio, Listenable? moving)
    : super(repaint: Listenable.merge([_FlagArt.arrivals, moving]));
  final Studio portrait;
  final double ratio;

  @override
  void paint(Canvas canvas, Size size) {
    final image = _CasePainter._picture(
      size,
      2 * ratio,
      (c) => portrait.paint(c, size),
    );
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width + .0, image.height + .0),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
    // The recorded frame keeps what it needs of it.
    image.dispose();
  }

  @override
  bool shouldRepaint(_SoftPortrait old) =>
      old.ratio != ratio || portrait.shouldRepaint(old.portrait);
}

/// The face of one player after a point: a smile for the one who won it,
/// closed eyes for the other.
class _FaceTile extends StatelessWidget {
  const _FaceTile(this.faces, this.game, this.mine, this.won, this.size);
  final _Faces faces;
  final Match game;
  final bool mine, won;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = mine ? _mineSide : _rivalSide;
    final shape = BeveledRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(mine ? size * .2 : 0),
        bottomLeft: Radius.circular(mine ? 0 : size * .2),
        topRight: Radius.circular(mine ? 0 : size * .2),
        bottomRight: Radius.circular(mine ? size * .2 : 0),
      ),
      side: BorderSide(color: won ? color : color.withAlpha(140), width: 1.4),
    );
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        shape: shape,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(const Color(0xff0b1a2e), color, won ? .62 : .30)!,
            const Color(0xff0b1a2e),
          ],
        ),
      ),
      foregroundDecoration: ShapeDecoration(shape: shape),
      child: RawImage(
        image: faces.picture(
          mine,
          won ? Mood.joy : Mood.regret,
          (mine ? game.me : game.cpu).leftHanded,
        ),
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

/// [child] between the faces of both players, once these are there.
class _BetweenFaces extends StatelessWidget {
  const _BetweenFaces({
    required this.faces,
    required this.game,
    required this.won,
    required this.size,
    required this.child,
  });
  final _Faces faces;
  final Match game;
  final bool won;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) => !faces.ready
      ? child
      : Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            _FaceTile(faces, game, true, won, size),
            child,
            _FaceTile(faces, game, false, !won, size),
          ],
        );
}

/// The end of a match: both players on their cards at either side of the
/// [board], the winner a step higher. Their faces are calm at first, then
/// one breaks into a smile and the other closes the eyes.
class _ResultStage extends StatefulWidget {
  const _ResultStage({
    required this.game,
    required this.faces,
    required this.board,
    this.season,
    this.me,
  });
  final Match game;
  final _Faces faces;
  final Widget board;
  final Season? season;
  final QuickProfile? me;

  @override
  State<_ResultStage> createState() => _ResultStageState();
}

class _ResultStageState extends State<_ResultStage>
    with SingleTickerProviderStateMixin {
  late final run = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..addListener(_move);
  late final _slide = CurvedAnimation(
    parent: run,
    curve: const Interval(0, .30),
  );
  Morph? _mine, _rival;
  final _shown = [ValueNotifier(0), ValueNotifier(0)];
  int _turn = 0;
  late final bool won = widget.game.setsWon == 2;

  @override
  void initState() {
    super.initState();
    widget.faces.addListener(_begin);
    _begin();
  }

  void _begin() {
    if (!widget.faces.ready || _mine != null) return;
    // Calm again, after a match before this one.
    Morph morph(bool mine) =>
        widget.faces.change(mine, mine == won ? Mood.joy : Mood.regret)..to(0);
    _mine = morph(true);
    _rival = morph(false);
    run.forward();
    if (mounted) setState(() {});
  }

  /// One face a frame, in turns: a close portrait is a lot to draw.
  void _move() {
    final t = const Interval(
      .42,
      .88,
      curve: Curves.easeInOutCubic,
    ).transform(run.value);
    final i = _turn++ % 2;
    void show(int i) {
      if ((i == 0 ? _mine! : _rival!).to(t)) _shown[i].value++;
    }

    show(i);
    if (run.isCompleted) show(1 - i);
  }

  @override
  void dispose() {
    widget.faces.removeListener(_begin);
    _slide.dispose();
    run.dispose();
    for (final s in _shown) {
      s.dispose();
    }
    super.dispose();
  }

  Widget _card(bool mine) {
    final up = mine == won;
    return SizedBox(
      height: up ? 172 : 154,
      child: _PlayerCard(
        _cornerOf(
          widget.game,
          widget.season,
          widget.me,
          mine,
          (mine ? _mine! : _rival!).body,
        ),
        mine ? _mineSide : _rivalSide,
        right: !mine,
        intro: _slide,
        moving: _shown[mine ? 0 : 1],
        sheet: _KitPrint.court,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: _mine == null
        ? widget.board
        : Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 10,
            children: [_card(true), widget.board, _card(false)],
          ),
  );
}
