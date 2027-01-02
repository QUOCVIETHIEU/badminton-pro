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
  bool ladies = false, left = false;

  /// Whether the player has changed a part: from then on only the dice
  /// makes up a new look.
  bool touched = false;
  late Look look = _thrown();
  late final _Actor actor = _Actor(this, poster: true);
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

  Look _thrown([int sex = Look.male]) => _dealt(dice, nation, ladies, sex);

  /// A look made up for the [nation].
  static Look _dealt(Random dice, String nation, bool ladies, int sex) {
    final made = Look.random(dice, nation, woman: ladies);
    return made.copyWith(sex: sex, beard: sex == Look.female ? 0 : made.beard);
  }

  void _wear(Look next, {bool mine = true}) => setState(() {
    look = next;
    touched = touched || mine;
    _dress();
  });

  /// Opens the page where the player is put together.
  Future<void> _edit() async {
    naming.unfocus();
    final made = await Navigator.push(
      context,
      MaterialPageRoute<({Look look, bool touched})>(
        builder: (_) => _LookEditor(
          look: look,
          touched: touched,
          nation: nation,
          ladies: ladies,
          left: left,
        ),
      ),
    );
    if (made == null || !mounted) return;
    touched = made.touched;
    _wear(made.look, mine: false);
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

  void _begin() {
    if (name.text.trim().isEmpty) {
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
      final short = c.maxHeight < 400;
      final gap = short ? 7.0 : 12.0;
      if (MediaQuery.viewInsetsOf(context).bottom > 0 && c.maxHeight < 220) {
        // Only the name while the keyboard is up.
        return Column(
          children: [
            SizedBox(height: min(52, c.maxHeight), child: _nameField(short)),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 10,
            child: _fit(
              Row(
                children: [
                  Container(width: 18, height: 3, color: lime),
                  const SizedBox(width: 8),
                  _caption('CREATE PLAYER   ·   SINGLES'),
                ],
              ),
            ),
          ),
          _slot(20, _heading('Your player', 40)),
          SizedBox(height: gap / 2),
          const Expanded(
            flex: 15,
            // All three grow and shrink as one.
            child: FittedBox(
              alignment: Alignment.centerLeft,
              child: Row(
                spacing: 8,
                children: [
                  _StatTile(Icons.leaderboard_rounded, 'World rank', '#500'),
                  _StatTile(Icons.payments_outlined, 'Purse', '\$100'),
                  _StatTile(Icons.route_rounded, 'Milestones', '$_lastChapter'),
                ],
              ),
            ),
          ),
          SizedBox(height: gap),
          Expanded(flex: 96, child: _profile(gap, short)),
          SizedBox(height: gap * 1.3),
          SizedBox(
            height: short ? 42 : 58,
            child: _BeginButton(name.text.trim().isNotEmpty, _begin),
          ),
        ],
      );
    },
  );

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

  /// On to the next part, and round again after the last.
  void _nextSight() => setState(() {
    const all = _Sight.values;
    actor.look(all[(actor.sight.index + 1) % all.length]);
  });

  /// The player fills the frame; the way to their looks floats over it.
  Widget _preview() => _CreatorStage(
    lit: true,
    child: Stack(
      fit: StackFit.expand,
      children: [
        _ActorStage(actor, aside: 0, glow: true),
        Positioned(
          right: 6,
          top: 6,
          child: Column(
            children: [
              _GlassButton(
                key: const ValueKey('editLook'),
                label: 'Edit',
                onTap: _edit,
                child: const Icon(Icons.edit_rounded),
              ),
              // One button goes round all the views and shows which one it
              // is at.
              _GlassButton(
                key: const ValueKey('views'),
                label: actor.sight.label,
                onTap: _nextSight,
                child: SizedBox.square(
                  dimension: 27,
                  child: CustomPaint(
                    painter: _FigureSign(
                      _Sign.values.byName(actor.sight.name),
                      false,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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

/// One figure of the career about to begin.
class _StatTile extends StatelessWidget {
  const _StatTile(this.icon, this.label, this.value);
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 36,
    child: DecoratedBox(
      decoration: const ShapeDecoration(
        shape: _cut,
        gradient: LinearGradient(
          colors: [Color(0xaa16314f), Color(0x660b1c31)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        child: Row(
          children: [
            Icon(icon, size: 18, color: lime),
            const SizedBox(width: 8),
            Text(value, style: _sport(19)),
            const SizedBox(width: 7),
            _T(
              label.toUpperCase(),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: _muted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The player in the lit room, turned with a finger, clear of the [aside]
/// that buttons take on the right.
class _ActorStage extends StatelessWidget {
  const _ActorStage(this.actor, {required this.aside, this.glow = false});
  final _Actor actor;
  final double aside;

  /// A soft light behind the player.
  final bool glow;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const RepaintBoundary(child: CustomPaint(painter: _StudioRoom())),
      if (glow)
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -.25),
              radius: .75,
              colors: [Color(0x553f8fe0), Color(0x003f8fe0)],
            ),
          ),
        ),
      GestureDetector(
        onHorizontalDragUpdate: (d) => actor.drag(d.delta.dx * .015),
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: _ActorPainter(actor, aside),
          ),
        ),
      ),
      // Buttons need darker edges; the player alone is better lit.
      if (!glow)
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
    ],
  );
}

/// A small cut pane of clear glass with a sign, floating over a picture:
/// what lies behind is seen through it.
class _GlassButton extends StatelessWidget {
  const _GlassButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.child,
  });
  final String label;
  final VoidCallback onTap;
  final Widget child;

  static final _pane = _cut.copyWith(
    borderRadius: const BorderRadius.only(
      topLeft: Radius.circular(8),
      bottomRight: Radius.circular(8),
    ),
    side: const BorderSide(color: Color(0xb358ebff), width: 1.1),
  );

  @override
  Widget build(BuildContext context) => Tooltip(
    message: _say(label),
    child: Semantics(
      button: true,
      label: _say(label),
      // The finger has more room than the eye sees.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: _pane,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0x33ffffff), Color(0x0affffff)],
              ),
            ),
            child: SizedBox.square(
              dimension: 38,
              child: IconTheme(
                data: const IconThemeData(size: 19, color: Colors.white),
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A cut plate with a sign before its word; [full] is the one to go on with.
class _StageAction extends StatelessWidget {
  const _StageAction(
    this.label,
    this.icon,
    this.onTap, {
    this.on = false,
    this.full = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool on, full;
  @override
  Widget build(BuildContext context) => Material(
    shape: _cut.copyWith(
      side: BorderSide(color: on || full ? lime : _aqua, width: 1.3),
    ),
    color: full
        ? lime
        : on
        ? const Color(0xff21402f)
        : const Color(0xee0d2a45),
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
              Icon(
                icon,
                size: 20,
                color: full
                    ? navy
                    : on
                    ? lime
                    : _aqua,
              ),
              const SizedBox(width: 8),
              Text(
                _say(label),
                style: _sport(
                  15,
                  full
                      ? navy
                      : on
                      ? lime
                      : _ice,
                ),
              ),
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
Edit|Thay đổi
Appearance|Ngoại hình
Done|Xong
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
