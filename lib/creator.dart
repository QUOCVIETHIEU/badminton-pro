part of 'main.dart';

/// What the player put together on the creation page.
typedef _NewPlayer = ({
  String name,
  String nation,
  Look look,
  bool ladies,
  bool left,
});

/// Puts a new player together from the parts of the library (lib/look.dart):
/// who they are, then body, face and hair. Every choice is shown as a picture
/// of this very player with that part on.
class _Creator extends StatefulWidget {
  const _Creator({required this.onBegin});
  final ValueChanged<_NewPlayer> onBegin;
  @override
  State<_Creator> createState() => _CreatorState();
}

/// A part of the face with its choices, and how its pictures are framed.
enum _Trait {
  face('Type', _View.head),
  shape('Shape', _View.head),
  eyes('Eyes', _View.eyes),
  brows('Brows', _View.eyes),
  nose('Nose', _View.nose),
  mouth('Mouth', _View.mouth),
  ears('Ears', _View.ears),
  beard('Beard', _View.mouth),
  hair('Hair', _View.hair),
  build('Build', _View.figure);

  const _Trait(this.label, this.view);
  final String label;
  final _View view;

  List<LookPart> get choices => switch (this) {
    face => Look.faces,
    shape => Look.shapes,
    eyes => Look.eyeKinds,
    brows => Look.browKinds,
    nose => Look.noses,
    mouth => Look.mouths,
    ears => Look.earKinds,
    beard => Look.beards,
    hair => Look.hairs,
    build => Look.builds,
  };

  int of(Look l) => switch (this) {
    face => l.face,
    shape => l.shape,
    eyes => l.eyes,
    brows => l.brows,
    nose => l.nose,
    mouth => l.mouth,
    ears => l.ears,
    beard => l.beard,
    hair => l.hair,
    build => l.build,
  };

  Look on(Look l, int i) => switch (this) {
    face => l.copyWith(face: i),
    shape => l.copyWith(shape: i),
    eyes => l.copyWith(eyes: i),
    brows => l.copyWith(brows: i),
    nose => l.copyWith(nose: i),
    mouth => l.copyWith(mouth: i),
    ears => l.copyWith(ears: i),
    beard => l.copyWith(beard: i),
    hair => l.copyWith(hair: i),
    build => l.copyWith(build: i),
  };
}

/// Where a picture of a part looks: the height of its middle, how many metres
/// it takes in, and how far the player turns.
enum _View {
  head(1.627, .305, -.15),
  eyes(1.636, .15, -.12, .08),
  nose(1.60, .14, -.62, .10),
  mouth(1.572, .14, -.22, .09),
  ears(1.625, .2, -1.05),
  hair(1.625, .36, -.55),
  figure(.92, 1.98, -.28);

  const _View(this.middle, this.span, this.turn, [this.ahead = 0]);
  final double middle, span, turn;

  /// How far in front of the neck the middle of the picture lies.
  final double ahead;
}

class _CreatorState extends State<_Creator>
    with SingleTickerProviderStateMixin {
  final dice = Random();
  final name = TextEditingController();
  final naming = FocusNode();
  String nation = 'VN';
  int page = 0;
  _Trait part = _Trait.face;
  bool ladies = false, left = false;

  /// Whether the player has changed a part: from then on only the dice
  /// makes up a new look.
  bool touched = false;
  late Look look = _thrown();
  late final _Actor actor = _Actor(this)..acting.addListener(_moved);

  /// The kind of moves on the board; null while the form is there.
  _Deed? board;
  late Outfit club = _club(nation);

  @override
  void initState() {
    super.initState();
    _dress();
  }

  static Outfit _club(String nation) => {
    // A new player starts in the club's own shirt.
    'Kit': (
      base: 0x334155,
      trim: 0xe2e8f0,
      shape: 'Raglan',
      detail: 3,
      nation: nation,
      name: '',
      dials: false,
      dye: 0,
    ),
  };

  void _dress() => actor.wear(look, woman: ladies, outfit: club);

  /// A look made up for the nation, of the sex chosen so far.
  Look _thrown([int sex = Look.male]) {
    final made = Look.random(dice, nation, woman: ladies);
    return made.copyWith(sex: sex, beard: sex == Look.female ? 0 : made.beard);
  }

  void _wear(Look next, {bool mine = true}) => setState(() {
    look = next;
    touched = touched || mine;
    _dress();
  });

  void _roll() {
    touched = false;
    _wear(_thrown(look.sex), mine: false);
  }

  void _setSex(int sex) {
    if (sex == look.sex) return;
    final before = ladies;
    if (sex != Look.unisex) ladies = sex == Look.female;
    // Another draw has other heights and hair, unless these were chosen.
    if (!touched && before != ladies) {
      return _wear(_thrown(sex), mine: false);
    }
    var next = look.copyWith(
      sex: sex,
      beard: sex == Look.female ? 0 : look.beard,
    );
    if (!_cuts(next).contains(next.hair)) {
      next = next.copyWith(hair: _thrown(sex).hair);
    }
    _wear(next, mine: false);
  }

  /// The ways to wear hair for the sex of [l].
  static List<int> _cuts(Look l) => [
    for (final (i, cut) in HairCut.all.indexed)
      if (switch (l.sex) {
        Look.male => cut.men > 0,
        Look.female => cut.women > 0,
        _ => true,
      })
        i,
  ];

  void _open(int to) => setState(() {
    page = to;
    board = null;
    actor.reel = false;
    // Close to what the page is about.
    actor.play(_Move.stand);
    actor.look(to > 1 ? _Sight.head : _Sight.full);
    _PartPictures.forget();
  });

  /// The board goes along with what the player shows.
  void _moved() {
    if (mounted && board != null) {
      setState(() => board = actor.act.kind ?? board);
    }
  }

  /// Has the player move, with the board of every move in place of the form,
  /// or stand still again.
  void _motion() {
    naming.unfocus();
    if (board != null) return _open(page);
    setState(() {
      board = _Deed.footwork;
      _PartPictures.forget();
      if (actor.sight != _Sight.full) actor.look(_Sight.full);
      _playAll();
    });
  }

  void _playAll() {
    actor.reel = true;
    actor.play(_Deed.values.first.moves.first);
  }

  void _show(_Move move) => setState(() {
    actor.reel = false;
    actor.play(move);
  });

  void _begin() {
    if (name.text.trim().isEmpty) {
      if (page != 0) _open(0);
      naming.requestFocus();
      return;
    }
    widget.onBegin((
      name: name.text,
      nation: nation,
      look: look,
      ladies: ladies,
      left: left,
    ));
  }

  @override
  void dispose() {
    _PartPictures.clear();
    actor.dispose();
    name.dispose();
    naming.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Every word here follows a new language at once.
    Localizations.localeOf(context);
    return _CreatorFrame(form: _form(), preview: _preview());
  }

  Widget _form() => LayoutBuilder(
    builder: (context, c) {
      final short = c.maxHeight < 320;
      final gap = short ? 7.0 : 12.0;
      if (MediaQuery.viewInsetsOf(context).bottom > 0 && c.maxHeight < 220) {
        // Only the name while the keyboard is up.
        return Column(
          children: [
            SizedBox(height: min(52, c.maxHeight), child: _nameField(short)),
          ],
        );
      }
      if (board case final kind?) return _board(kind, gap, short);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: short ? 38 : 46,
            child: _Segments(
              const [
                ('Profile', Icons.badge_rounded),
                ('Body', Icons.accessibility_new_rounded),
                ('Face', Icons.face_rounded),
                ('Hair', Icons.content_cut_rounded),
              ],
              page,
              _open,
            ),
          ),
          SizedBox(height: gap),
          Expanded(
            child: switch (page) {
              0 => _profile(gap, short),
              1 => _body(gap),
              2 => _face(gap),
              _ => _hair(gap),
            },
          ),
          SizedBox(height: gap * 1.3),
          SizedBox(
            height: short ? 46 : 58,
            child: _BeginButton(name.text.trim().isNotEmpty, _begin),
          ),
        ],
      );
    },
  );

  /// Every move of the match by kind, each a picture of this very player.
  Widget _board(_Deed kind, double gap, bool short) {
    final moves = kind.moves;
    final columns = (moves.length / 2).ceil();
    final rows = moves.length > 3 ? 2 : 1;
    final across = rows == 1 ? moves.length : columns;
    final who = (look: look, woman: ladies, outfit: club);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: short ? 38 : 46,
          child: _Segments(
            [for (final k in _Deed.values) (k.label, k.icon)],
            kind.index,
            (i) {
              _PartPictures.forget();
              _show(_Deed.values[i].moves.first);
            },
          ),
        ),
        SizedBox(height: gap),
        Expanded(
          child: Column(
            spacing: 6,
            children: [
              for (int r = 0; r < rows; r++)
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      for (int i = r * across; i < (r + 1) * across; i++)
                        Expanded(
                          child: i < moves.length
                              ? _PictureTile(
                                  key: ValueKey(('board', moves[i])),
                                  name: _say(moves[i].label),
                                  chosen: actor.act == moves[i],
                                  onTap: () => _show(moves[i]),
                                  picture: _MovePainter(
                                    moves[i],
                                    who,
                                    left,
                                    MediaQuery.devicePixelRatioOf(context),
                                  ),
                                )
                              : const SizedBox(),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: gap),
        SizedBox(
          height: short ? 38 : 46,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Expanded(
                child: _StageAction(
                  'Play all',
                  Icons.play_circle_fill_rounded,
                  on: actor.reel,
                  () => setState(_playAll),
                ),
              ),
              Expanded(
                child: _StageAction(
                  'Close',
                  Icons.close_rounded,
                  () => _open(page),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _nameField(bool short) => _Field(
    child: Row(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Icon(
            Icons.badge_outlined,
            size: short ? 18 : 22,
            color: name.text.trim().isNotEmpty ? lime : _aqua,
          ),
        ),
        Expanded(
          child: TextField(
            key: const ValueKey('playerName'),
            controller: name,
            focusNode: naming,
            maxLength: 18,
            textInputAction: TextInputAction.done,
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            cursorColor: lime,
            style: TextStyle(
              fontSize: short ? 16 : 20,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              letterSpacing: .3,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: _tr('Player name'),
              hintStyle: const TextStyle(
                color: Color(0x99acbfd4),
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w700,
              ),
              counterText: '',
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 14, left: 6),
          child: Text(
            '${name.text.characters.length}/18',
            style: const TextStyle(fontSize: 11, color: _muted),
          ),
        ),
      ],
    ),
  );

  Widget _profile(double gap, bool short) {
    final nationField = _Field(
      child: InkWell(
        key: const ValueKey('nationPicker'),
        customBorder: _cut,
        onTap: () async {
          final code = await _pickNation(context, nation);
          if (code == null || !mounted) return;
          nation = code;
          club = _club(code);
          _wear(touched ? look : _thrown(look.sex), mine: false);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Text(_flag(nation), style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _country(nation),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const Icon(Icons.expand_more_rounded, color: _aqua),
            ],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Expanded(child: _Labeled('Player name', _nameField(short))),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gap,
            children: [
              Expanded(child: _Labeled('Nation', nationField)),
              Expanded(
                child: _Labeled(
                  'Racket hand',
                  _Segments(
                    const [
                      ('Right', Icons.front_hand_rounded),
                      ('Left', Icons.back_hand_rounded),
                    ],
                    left ? 1 : 0,
                    (i) => setState(() {
                      left = i == 1;
                      actor.hand(left: left);
                    }),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gap,
            children: [
              Expanded(
                flex: 3,
                child: _Labeled(
                  'Sex',
                  _Segments(
                    const [
                      ('Male', Icons.male_rounded),
                      ('Female', Icons.female_rounded),
                      ('Unisex', Icons.transgender_rounded),
                    ],
                    look.sex,
                    _setSex,
                  ),
                ),
              ),
              // Only a unisex player has to say in which draw they play.
              if (look.sex == Look.unisex)
                Expanded(
                  flex: 2,
                  child: _Labeled(
                    'Draw',
                    _Segments(
                      const [("Men's", null), ("Women's", null)],
                      ladies ? 1 : 0,
                      (i) {
                        ladies = i == 1;
                        _wear(look, mine: false);
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _body(double gap) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: gap,
    children: [
      Expanded(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            for (int i = 0; i < Look.builds.length; i++)
              Expanded(child: _tile(_Trait.build, i)),
          ],
        ),
      ),
      SizedBox(
        height: 32,
        child: Row(
          children: [
            const SizedBox(width: 74, child: _Said('Height')),
            Expanded(
              child: SliderTheme(
                data: const SliderThemeData(
                  trackHeight: 5,
                  activeTrackColor: lime,
                  inactiveTrackColor: Color(0xff1d3a57),
                  thumbColor: lime,
                  overlayColor: Color(0x22d8ff3e),
                  overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
                ),
                child: Slider(
                  min: Look.lowest + .0,
                  max: Look.highest + .0,
                  value: look.height + .0,
                  onChanged: (v) {
                    if (v.round() != look.height) {
                      _wear(look.copyWith(height: v.round()));
                    }
                  },
                ),
              ),
            ),
            SizedBox(
              width: 62,
              child: Text(
                '${look.height} cm',
                textAlign: TextAlign.right,
                style: _sport(15),
              ),
            ),
          ],
        ),
      ),
      _swatches(
        'Skin',
        Look.skins,
        look.skin,
        (i) => _wear(look.copyWith(skin: i)),
      ),
    ],
  );

  Widget _face(double gap) {
    final parts = [
      for (final p in _Trait.values)
        if (p != _Trait.hair &&
            p != _Trait.build &&
            (p != _Trait.beard || look.sex != Look.female))
          p,
    ];
    final shown = parts.contains(part) ? part : _Trait.face;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        SizedBox(
          height: 30,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              for (final p in parts)
                Expanded(
                  // Room by the length of the word.
                  flex: 4 + _say(p.label).length,
                  child: _PartTab(_say(p.label), p == shown, () {
                    _PartPictures.forget();
                    setState(() => part = p);
                  }),
                ),
            ],
          ),
        ),
        Expanded(
          child: _rail(shown, [...shown.choices.indexed.map((e) => e.$1)]),
        ),
        if (shown == _Trait.eyes)
          _swatches(
            'Colour',
            Look.irises,
            look.iris,
            (i) => _wear(look.copyWith(iris: i)),
          ),
      ],
    );
  }

  Widget _hair(double gap) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: gap,
    children: [
      Expanded(child: _rail(_Trait.hair, _cuts(look))),
      _swatches(
        'Colour',
        Look.tones,
        look.tone,
        (i) => _wear(look.copyWith(tone: i)),
      ),
    ],
  );

  Widget _tile(_Trait p, int i) => _PictureTile(
    picture: _PartPainter(
      p,
      p.on(look, i),
      ladies,
      MediaQuery.devicePixelRatioOf(context),
    ),
    name: _partName(p, p.choices[i].name),
    chosen: p.of(look) == i,
    onTap: () => _wear(p.on(look, i)),
  );

  /// The choices of [p] in a rail that slides sideways, in as many rows as
  /// there is room for. It opens where the chosen one is.
  Widget _rail(_Trait p, List<int> choices) => LayoutBuilder(
    builder: (context, c) {
      const gap = 6.0;
      final rows = c.maxHeight >= 190 ? 2 : 1;
      final tall = (c.maxHeight - gap * (rows - 1)) / rows;
      final wide = (tall * .62).clamp(74.0, 128.0);
      final columns = (choices.length / rows).ceil();
      final full = columns * (wide + gap) - gap;
      final at = choices.indexOf(p.of(look)) ~/ rows;
      return GridView.builder(
        key: ValueKey((p, look.sex, rows)),
        scrollDirection: Axis.horizontal,
        controller: ScrollController(
          initialScrollOffset: (at * (wide + gap) - (c.maxWidth - wide) / 2)
              .clamp(0, max(0, full - c.maxWidth)),
        ),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: rows,
          mainAxisSpacing: gap,
          crossAxisSpacing: gap,
          mainAxisExtent: wide,
        ),
        itemCount: choices.length,
        itemBuilder: (_, k) => _tile(p, choices[k]),
      );
    },
  );

  Widget _swatches(
    String label,
    List<int> colours,
    int chosen,
    ValueChanged<int> onPick,
  ) => SizedBox(
    height: 34,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 74,
          child: Align(alignment: Alignment.centerLeft, child: _Said(label)),
        ),
        for (final (i, colour) in colours.indexed)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == chosen,
              label: '${_say(label)} ${i + 1}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onPick(i),
                child: CustomPaint(
                  painter: _SwatchPainter(
                    Color(0xff000000 | colour),
                    i == chosen,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _preview() => _CreatorStage(
    lit: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _stage()),
        _plate(),
      ],
    ),
  );

  /// The player beside one column of buttons: the parts to look at, and the
  /// switch that has them move or stand still.
  Widget _stage() => LayoutBuilder(
    builder: (context, c) {
      const edge = 7.0;
      final gap = c.maxHeight < 260 ? 5.0 : 7.0;
      // The parts to look at, and the switch for the moves under them.
      final keys = _Sight.values.length + 1;
      // Small beside the player, who is what the page is about.
      final tall = ((c.maxHeight - 2 * edge - gap * (keys - 1)) / keys * .88)
          .clamp(24.0, 42.0);
      final wide = (tall * 1.95).clamp(60.0, 76.0);
      Widget fitted(Widget key) =>
          SizedBox(width: wide, height: tall, child: key);
      return Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(child: CustomPaint(painter: _StudioRoom())),
          GestureDetector(
            onHorizontalDragUpdate: (d) => actor.drag(d.delta.dx * .015),
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size.infinite,
                painter: _ActorPainter(actor, wide + edge),
              ),
            ),
          ),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, .2, .9, 1],
                  colors: [
                    Color(0x66071426),
                    Color(0x00071426),
                    Color(0x00071426),
                    Color(0x66071426),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: edge,
            top: 0,
            bottom: 0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: gap,
              children: [
                for (final s in _Sight.values)
                  fitted(
                    _StageKey(
                      key: ValueKey(s),
                      label: _say(s.label),
                      figure: _Sign.values.byName(s.name),
                      on: actor.sight == s,
                      onTap: () => setState(() => actor.look(s)),
                    ),
                  ),
                fitted(
                  _StageKey(
                    key: const ValueKey('motion'),
                    label: _say('Motion'),
                    figure: _Sign.motion,
                    on: board != null,
                    onTap: _motion,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  /// Under the player: their flag and name, and the dice.
  Widget _plate() => ColoredBox(
    color: const Color(0xff0a1c31),
    child: SizedBox(
      height: 54,
      child: Row(
        children: [
          const SizedBox(width: 14),
          Text(_flag(nation), style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(
            child: _fit(
              Text(
                (name.text.trim().isEmpty
                        ? _tr('New player')
                        : name.text.trim())
                    .toUpperCase(),
                maxLines: 1,
                style: _sport(
                  18,
                  name.text.trim().isEmpty ? const Color(0x99e6eff9) : _ice,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          _StageAction('Random', Icons.casino_rounded, _roll),
          const SizedBox(width: 9),
        ],
      ),
    ),
  );
}

/// The form beside the player, or above them on a phone held upright.
class _CreatorFrame extends StatelessWidget {
  const _CreatorFrame({required this.form, required this.preview});
  final Widget form, preview;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final portrait = c.maxWidth < 470 && c.maxHeight > c.maxWidth;
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: portrait ? 900 : 560,
            maxWidth: 1060,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: c.maxHeight < 310 ? 4 : 10),
            child: Flex(
              direction: portrait ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: c.maxWidth < 760 ? 12 : 22,
              children: [
                Expanded(flex: 58, child: form),
                Expanded(flex: 42, child: preview),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// The lit room the player stands in.
class _CreatorStage extends StatelessWidget {
  const _CreatorStage({required this.child, this.lit = false});
  final Widget child;
  final bool lit;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      shape: _cut.copyWith(
        side: BorderSide(
          color: lit ? const Color(0x9958ebff) : const Color(0x444ea8df),
          width: 1.4,
        ),
      ),
      shadows: const [BoxShadow(color: Color(0x5558ebff), blurRadius: 28)],
    ),
    child: Material(shape: _cut, clipBehavior: Clip.antiAlias, child: child),
  );
}

/// A small caption in the words of the creator.
class _Said extends StatelessWidget {
  const _Said(this.word);
  final String word;
  @override
  Widget build(BuildContext context) => _fit(
    Text(
      _say(word).toUpperCase(),
      maxLines: 1,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.3,
        color: _muted,
      ),
    ),
  );
}

/// A cut plate with a sign before its word.
class _StageAction extends StatelessWidget {
  const _StageAction(this.label, this.icon, this.onTap, {this.on = false});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool on;
  @override
  Widget build(BuildContext context) => Material(
    shape: _cut.copyWith(
      side: BorderSide(color: on ? lime : _aqua, width: 1.3),
    ),
    color: on ? const Color(0xff21402f) : const Color(0xee0d2a45),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 7, 20, 7),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: on ? lime : _aqua),
              const SizedBox(width: 8),
              Text(_say(label), style: _sport(15, on ? lime : _ice)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// One part of the face, in the row above the pictures.
class _PartTab extends StatelessWidget {
  const _PartTab(this.label, this.on, this.onTap);
  final String label;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    shape: _cut.copyWith(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(7),
        bottomRight: Radius.circular(7),
      ),
      side: BorderSide(
        color: on ? lime : const Color(0x444ea8df),
        width: on ? 1.5 : 1,
      ),
    ),
    color: on ? const Color(0xff21402f) : const Color(0xdd10263e),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: _sport(12.5, on ? lime : _ice)),
          ),
        ),
      ),
    ),
  );
}

/// One choice: a picture of the player with it, and its name.
class _PictureTile extends StatelessWidget {
  const _PictureTile({
    super.key,
    required this.picture,
    required this.name,
    required this.chosen,
    required this.onTap,
  });
  final CustomPainter picture;
  final bool chosen;
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: chosen,
    label: name,
    excludeSemantics: true,
    child: Material(
      shape: _cut.copyWith(
        side: BorderSide(
          color: chosen ? lime : const Color(0x554ea8df),
          width: chosen ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      color: const Color(0xff12304c),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: RepaintBoundary(child: CustomPaint(painter: picture)),
            ),
            ColoredBox(
              color: chosen ? lime : const Color(0xff0b1f35),
              child: SizedBox(
                height: 24,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        name,
                        style: _sport(12, chosen ? navy : _ice),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The pictures of parts, made one to a frame while the page stays alive.
abstract final class _PartPictures {
  static final _kept = <Object, ui.Image>{};
  static final _wanted = <Object, ui.Image Function()>{};
  static final arrived = ValueNotifier(0);
  static bool _busy = false;

  static ui.Image? of(Object key, ui.Image Function() make) {
    final old = _kept.remove(key);
    if (old != null) return _kept[key] = old;
    _wanted[key] = make;
    _next();
    return null;
  }

  static void _next() {
    if (_busy) return;
    _busy = true;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        _busy = false;
        if (_wanted.isEmpty) return;
        final key = _wanted.keys.first;
        _kept[key] = _wanted.remove(key)!();
        // More than any page shows at a time.
        if (_kept.length > 120) _kept.remove(_kept.keys.first)!.dispose();
        arrived.value++;
        if (_wanted.isNotEmpty) _next();
      })
      ..scheduleFrame();
  }

  /// Draws the picture kept under [key] on its lit ground, once it is made.
  static void paint(
    Canvas canvas,
    Size size,
    Object key,
    double sharp,
    void Function(Canvas) draw,
  ) {
    if (size.isEmpty) return;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          const [Color(0xff2b587f), Color(0xff12304c)],
        ),
    );
    final image = of(key, () => _CasePainter._picture(size, sharp, draw));
    if (image == null) return;
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width + .0, image.height + .0),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  /// Leaves out what is no longer waited for.
  static void forget() => _wanted.clear();

  static void clear() {
    _wanted.clear();
    for (final image in _kept.values) {
      image.dispose();
    }
    _kept.clear();
  }
}

class _PartPainter extends CustomPainter {
  _PartPainter(this.part, this.look, this.woman, this.sharp)
    : super(repaint: _PartPictures.arrived);
  final _Trait part;
  final Look look;
  final bool woman;
  final double sharp;

  @override
  void paint(Canvas canvas, Size size) => _PartPictures.paint(
    canvas,
    size,
    (part.view, look.id, woman, size, sharp),
    sharp,
    (c) => _draw(c, size),
  );

  void _draw(Canvas c, Size size) {
    final view = part.view, whole = view == _View.figure;
    final Body body;
    if (whole) {
      body = standing(
        blue: true,
        mood: Mood.friendly,
        woman: woman,
        lookId: look.copyWith(height: 178).id,
        outfit: _CreatorState._club(''),
      );
    } else {
      body = portrait(
        true,
        woman: woman,
        lookId: look.id,
        outfit: _CreatorState._club(''),
        bust: true,
        mood: view == _View.head ? Mood.friendly : Mood.calm,
      );
    }
    final scale = whole
        ? min(size.height / view.span, size.width / .86)
        : size.shortestSide / view.span;
    final middle = size.center(Offset.zero);
    final side = P(0, view.ahead).yaw(view.turn).x;
    drawBody(
      c,
      body,
      (p) {
        final v = p.yaw(view.turn);
        return middle +
            Offset(side - v.x, view.middle - v.z + v.y * .06) * scale;
      },
      const P(0, 1, .06).yaw(-view.turn).unit,
      even: true,
    );
  }

  @override
  bool shouldRepaint(_PartPainter old) =>
      old.look.id != look.id ||
      old.part != part ||
      old.woman != woman ||
      old.sharp != sharp;
}

/// A leaning block of colour; the chosen one stands taller, ringed in lime.
class _SwatchPainter extends CustomPainter {
  const _SwatchPainter(this.color, this.on);
  final Color color;
  final bool on;
  @override
  void paint(Canvas canvas, Size size) {
    Path block(double edge, double rise) {
      final top = rise, low = size.height - rise;
      final lean = (low - top) * .22;
      return Path()
        ..moveTo(edge + lean, top)
        ..lineTo(size.width - edge + lean, top)
        ..lineTo(size.width - edge - lean, low)
        ..lineTo(edge - lean, low)
        ..close();
    }

    if (on) canvas.drawPath(block(1, 1), Paint()..color = lime);
    canvas.drawPath(
      on ? block(3.6, 3.6) : block(2.5, 6),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_SwatchPainter old) => old.color != color || old.on != on;
}

// The words of the creator have a table of their own: as phrases of the
// lexicon, "Long" or "Small" would be found inside names and other texts.
String _say(String word) => _vi ? _creatorWords[word] ?? _tr(word) : word;
String _partName(_Trait part, String name) =>
    _vi ? _creatorWords['${part.label}/$name'] ?? _say(name) : name;

final _creatorWords = {
  for (final line in _creatorLexicon.trim().split('\n'))
    line.substring(0, line.indexOf('|')): line.substring(line.indexOf('|') + 1),
};
const _creatorLexicon = '''
Body|Cơ thể
Face|Khuôn mặt
Hair|Kiểu tóc
Sex|Giới tính
Male|Nam
Female|Nữ
Unisex|Unisex
Draw|Nội dung
Men's|Nam
Women's|Nữ
Height|Chiều cao
Skin|Màu da
Colour|Màu
Random|Ngẫu nhiên
Full|Toàn thân
Head|Khuôn mặt
Chest|Thân trên
Back|Sau lưng
Arms|Cánh tay
Legs|Đôi chân
Walk|Đi bộ
Run|Chạy
Save|Cứu cầu
Smash|Đập cầu
Motion|Chuyển động
Play all|Phát tất cả
Footwork|Di chuyển
Strokes|Đánh cầu
Tricks|Trickshot
Celebration|Ăn mừng
Ready|Thủ thế
Side step|Di ngang
Move back|Lùi sau
Split step|Nhún tách chân
Leave it|Bỏ cầu
Clear|Phông cầu
Drop|Bỏ nhỏ
Net drop|Bỏ nhỏ lưới
Drive|Tạt cầu
Backhand|Trái tay
Block|Đỡ cầu
Serve|Giao cầu
Receive|Đỡ giao cầu
Two-beat clear|Phông 2 nhịp
Two-beat drop|Bỏ nhỏ 2 nhịp
Smash feint|Giả đập 2 nhịp
Jump slice|Cắt cầu
Reverse slice|Cắt ngược
Punch clear|Phông nhanh
No-look drive|Tạt không nhìn
Celebrate|Ăn mừng
Handshake|Bắt tay
Victory|Chào khán giả
Type|Kiểu mặt
Shape|Dáng mặt
Eyes|Mắt
Brows|Lông mày
Nose|Mũi
Mouth|Miệng
Ears|Tai
Beard|Râu
Slim|Ốm
Athletic|Cân đối
Strong|Săn chắc
Broad|Vạm vỡ
Stocky|Đậm người
Heavy|Mập
Chinese|Trung Quốc
Korean|Hàn Quốc
Japanese|Nhật Bản
Vietnamese|Việt Nam
Thai|Thái Lan
Malay|Mã Lai
Indian|Ấn Độ
Arab|Ả Rập
Nordic|Bắc Âu
European|Châu Âu
Mediterranean|Địa Trung Hải
Latin|Mỹ Latinh
West African|Tây Phi
East African|Đông Phi
Mixed|Lai
Shape/Oval|Trái xoan
Shape/Round|Tròn
Shape/Soft square|Vuông nhẹ
Shape/Square|Vuông
Shape/Long|Dài
Shape/Heart|Trái tim
Shape/Diamond|Kim cương
Shape/Full|Đầy đặn
Shape/Lean|Thon gầy
Eyes/Almond|Hạnh nhân
Eyes/Round|Tròn
Eyes/Narrow|Hẹp
Eyes/Single lid|Một mí
Eyes/Upturned|Xếch
Eyes/Downturned|Cụp
Eyes/Deep set|Sâu
Eyes/Large|To
Eyes/Wide set|Xa nhau
Nose/Straight|Thẳng
Nose/Small|Nhỏ
Nose/Button|Hếch
Nose/Sharp|Nhọn
Nose/Broad|Rộng
Nose/Long|Dài
Nose/Hooked|Khoằm
Nose/Roman|Cao
Nose/Flat|Tẹt
Mouth/Even|Cân đối
Mouth/Full|Môi dày
Mouth/Thin|Môi mỏng
Mouth/Wide|Rộng
Mouth/Small|Nhỏ
Mouth/Smiling|Mỉm cười
Mouth/Serious|Nghiêm
Mouth/Bow|Trái tim
Ears/Even|Cân đối
Ears/Small|Nhỏ
Ears/Large|To
Ears/Sticking out|Vểnh
Ears/Close|Ép sát
Ears/Round|Tròn
Ears/Pointed|Nhọn
Brows/Natural|Tự nhiên
Brows/Straight|Ngang
Brows/Arched|Cong
Brows/Thick|Rậm
Brows/Thin|Mảnh
Brows/Angled|Xếch
Beard/Clean|Không râu
Beard/Stubble|Râu lún phún
Beard/Moustache|Ria mép
Beard/Goatee|Râu dê
Beard/Short beard|Râu ngắn
Beard/Full beard|Râu quai nón
Bald|Trọc
Shaved|Cạo sát
Buzz cut|Húi cua
Crew cut|Đầu đinh
Flat top|Đầu bằng
Crop|Ngắn tỉa
Side part|Rẽ ngôi lệch
Side fringe|Mái lệch
Middle part|Hai mái
Straight fringe|Mái ngang
Two block|Two block
Quiff|Vuốt phồng
Slick back|Vuốt ngược
Undercut|Undercut
Spiky|Vuốt dựng
Faux hawk|Mào gà
Wavy|Gợn sóng
Curly top|Xoăn đỉnh
Curly|Xoăn
Mullet|Mullet
Man bun|Búi nam
Afro|Xoăn bông
Short afro|Xoăn bông ngắn
High top|Xoăn đỉnh cao
Cornrows|Tết sát đầu
Twists|Xoắn lọn
Ponytail|Đuôi ngựa
High ponytail|Đuôi ngựa cao
Low ponytail|Đuôi ngựa thấp
Ponytail, fringe|Đuôi ngựa, mái
Ponytail, curtain|Đuôi ngựa, mái bay
Side ponytail|Đuôi ngựa lệch
Bun|Búi
Top knot|Búi cao
Twin buns|Hai búi
Braid|Tết một bím
Two braids|Tết hai bím
Pixie|Pixie
Bob|Bob
Bob, fringe|Bob mái ngang
Side bob|Bob lệch
Long|Tóc dài
Long wavy|Dài gợn sóng
Half up|Buộc nửa đầu
Afro puff|Búi bông
Long braids|Bím dài
''';

/// A bevelled input plate used by the player creator.
class _Field extends StatelessWidget {
  const _Field({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      shape: _cut.copyWith(side: const BorderSide(color: Color(0x554ea8df))),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xf0163453), Color(0xf00b1c31)],
      ),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Center(child: child),
    ),
  );
}

/// Small caption above a creator control.
class _Labeled extends StatelessWidget {
  const _Labeled(this.label, this.child);
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        flex: 3,
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 3),
            child: _Said(label),
          ),
        ),
      ),
      Expanded(flex: 7, child: child),
    ],
  );
}

/// Segmented control with a sliding highlight.
class _Segments extends StatelessWidget {
  const _Segments(this.options, this.selected, this.onSelect);
  final List<(String, IconData?)> options;
  final int selected;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => _Field(
    child: Padding(
      padding: const EdgeInsets.all(3),
      child: LayoutBuilder(
        builder: (context, c) {
          final width = c.maxWidth / options.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                left: width * selected,
                top: 0,
                bottom: 0,
                width: width,
                child: const DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: _cut,
                    gradient: LinearGradient(
                      colors: [Color(0xff7af2ff), _aqua],
                    ),
                    shadows: [
                      BoxShadow(color: Color(0x6658ebff), blurRadius: 12),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (i, (label, icon)) in options.indexed)
                    Expanded(
                      child: InkWell(
                        customBorder: _cut,
                        onTap: () => onSelect(i),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (icon != null) ...[
                                    Icon(
                                      icon,
                                      size: 17,
                                      color: i == selected ? navy : _muted,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    _say(label),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      color: i == selected ? navy : _ice,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// The creator's call to action. Without a name it says what is missing, and
/// a tap leads there.
class _BeginButton extends StatelessWidget {
  const _BeginButton(this.ready, this.onPressed);
  final bool ready;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Container(
    decoration: ShapeDecoration(
      shape: _cut.copyWith(
        side: ready
            ? BorderSide.none
            : const BorderSide(color: Color(0x55d8ff3e)),
      ),
      gradient: ready
          ? const LinearGradient(colors: [Color(0xffe4ff5c), lime])
          : const LinearGradient(
              colors: [Color(0xff142c44), Color(0xff0e2137)],
            ),
      shadows: ready
          ? const [BoxShadow(color: Color(0x66d8ff3e), blurRadius: 22)]
          : const [],
    ),
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        customBorder: _cut,
        onTap: onPressed,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!ready) ...[
                    const Icon(Icons.edit_outlined, size: 18, color: _muted),
                    const SizedBox(width: 10),
                  ],
                  _T(
                    ready ? 'Begin career' : 'Enter a name to begin',
                    style: TextStyle(
                      fontSize: ready ? 22 : 15,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      color: ready ? navy : _muted,
                    ),
                  ),
                  if (ready) ...[
                    const SizedBox(width: 14),
                    const Icon(
                      Icons.double_arrow_rounded,
                      size: 24,
                      color: navy,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
