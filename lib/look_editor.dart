part of 'main.dart';

/// The page where a player is put together, in two parts of its own: how they
/// look (body, face and hair) and how they move (every move of the match).
/// Beside either stands the player with the six views. Gives back the look
/// when it is done, nothing when it is left.
class _LookEditor extends StatefulWidget {
  const _LookEditor({
    required this.look,
    required this.touched,
    required this.nation,
    required this.ladies,
    required this.left,
  });
  final Look look;

  /// Whether a part has been chosen by hand before.
  final bool touched, ladies, left;
  final String nation;
  @override
  State<_LookEditor> createState() => _LookEditorState();
}

class _LookEditorState extends State<_LookEditor>
    with SingleTickerProviderStateMixin {
  final dice = Random();
  int page = 0;
  _Trait part = _Trait.face;
  late Look look = widget.look;
  late bool touched = widget.touched;
  late final ladies = widget.ladies, left = widget.left;
  late final Outfit club = _CreatorState._club(widget.nation);
  late final _Actor actor = _Actor(this, poster: true)
    ..acting.addListener(_moved);

  /// The kind of moves on the board; null while the parts are there.
  _Deed? board;

  @override
  void initState() {
    super.initState();
    _dress();
    actor.hand(left: left);
  }

  @override
  void dispose() {
    _coming?.removeStatusListener(_came);
    // The pictures stay for the next time the page opens.
    _PartPictures.forget();
    _PartPictures.held = false;
    actor.dispose();
    super.dispose();
  }

  /// The page coming in or going out.
  Animation<double>? _coming;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final coming = ModalRoute.of(context)?.animation;
    if (coming == null || coming == _coming) return;
    _coming?.removeStatusListener(_came);
    _coming = coming..addStatusListener(_came);
    _came(coming.status);
  }

  void _came(AnimationStatus now) =>
      _PartPictures.held = now != AnimationStatus.completed;

  void _dress() => actor.wear(look, woman: ladies, outfit: club);

  void _wear(Look next) => setState(() {
    look = next;
    touched = true;
    _dress();
  });

  void _roll() {
    _wear(_CreatorState._dealt(dice, widget.nation, ladies, look.sex));
    touched = false;
  }

  void _open(int to) => setState(() {
    page = to;
    board = null;
    actor.reel = false;
    // Close to what the page is about.
    actor.play(_Move.stand);
    actor.look(to > 0 ? _Sight.head : _Sight.full);
    _PartPictures.forget();
  });

  /// The board goes along with what the player shows.
  void _moved() {
    if (mounted && board != null) {
      setState(() => board = actor.act.kind ?? board);
    }
  }

  /// Goes over to how the player moves: the board of every move.
  void _motion() {
    if (board != null) return;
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

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: navy,
    body: Stack(
      fit: StackFit.expand,
      children: [
        const RepaintBoundary(
          child: CustomPaint(painter: _Stadium(), isComplex: true),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: _tr('Back'),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _fit(
                        Row(
                          children: [
                            _PageTitle(
                              key: const ValueKey('looks'),
                              label: _say('Appearance'),
                              on: board == null,
                              onTap: () {
                                if (board != null) _open(page);
                              },
                              sign: Icon(
                                Icons.face_retouching_natural,
                                color: board == null ? lime : _aqua,
                              ),
                            ),
                            const SizedBox(width: 10),
                            _PageTitle(
                              key: const ValueKey('motion'),
                              label: _say('Motion'),
                              on: board != null,
                              onTap: _motion,
                              sign: CustomPaint(
                                size: const Size.square(24),
                                painter: _FigureSign(
                                  _Sign.motion,
                                  board != null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: _CreatorFrame(
                    form: _form(),
                    preview: _CreatorStage(lit: true, child: _stage()),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _form() => LayoutBuilder(
    builder: (context, c) {
      final short = c.maxHeight < 320;
      final gap = short ? 7.0 : 12.0;
      if (board case final kind?) return _board(kind, gap, short);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: short ? 38 : 46,
            child: _Segments(
              const [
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
              0 => _body(gap),
              1 => _face(gap),
              _ => _hair(gap),
            },
          ),
          SizedBox(height: gap),
          SizedBox(
            height: short ? 38 : 46,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Expanded(
                  child: _StageAction('Random', Icons.casino_rounded, _roll),
                ),
                Expanded(child: _done()),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _done() => _StageAction(
    'Done',
    Icons.check_rounded,
    full: true,
    () => Navigator.pop(context, (look: look, touched: touched)),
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
              Expanded(child: _done()),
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
      Expanded(child: _rail(_Trait.hair, _CreatorState._cuts(look))),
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

  /// The player fills the frame; the one button for the views floats over it.
  Widget _stage() => Stack(
    fit: StackFit.expand,
    children: [
      _ActorStage(actor),
      Positioned(
        right: 6,
        top: 6,
        child: _ViewsButton(actor, () => setState(actor.lookOn)),
      ),
    ],
  );
}

/// The title of one of the two parts of the page, and the way to it. The one
/// in view is lit over a leaning bar.
class _PageTitle extends StatelessWidget {
  const _PageTitle({
    super.key,
    required this.label,
    required this.sign,
    required this.on,
    required this.onTap,
  });
  final String label;
  final Widget sign;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    child: InkWell(
      customBorder: _cut,
      onTap: onTap,
      child: SizedBox(
        height: 42,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  sign,
                  const SizedBox(width: 9),
                  Text(
                    label.toUpperCase(),
                    style: _sport(20, on ? white : _muted),
                  ),
                ],
              ),
            ),
            if (on)
              Positioned(
                left: 10,
                right: 14,
                bottom: 1,
                height: 3,
                child: Transform(
                  transform: Matrix4.skewX(-.6),
                  child: const ColoredBox(color: lime),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
