part of 'main.dart';

/// A mini game played on the match court: a few tries a day, each paid the
/// moment it is decided. Leaving keeps the tries not yet played.
abstract class _CourtRound extends _Feed {
  _CourtRound(super.owner, super.sound) : day = owner.today {
    marks = owner.triesOf(game);
  }
  MiniGame get game;

  /// The day of the first try, and what each one brought.
  final String day;
  late final List<int> marks;

  bool get done => marks.length == game.tries;
  int get total => Rewards.worthOf(game, marks);

  /// Whether the marks so far are written down now, or a little later with
  /// the next ones: a game of quick tries does not save after each.
  bool get settles => true;

  /// How fast time runs, below 1 in slow motion.
  double get pace => 1;

  /// One try, with what it brought.
  Widget slot(int i);
  List<Widget> get slots => [for (var i = 0; i < game.tries; i++) slot(i)];

  /// Called on the way out. A shuttle already struck counts: leaving is no
  /// second try.
  void leave() {
    if (live && _lastHitter == me) score();
  }

  /// Goes on after a pause; a shuttle still to be returned is served again.
  void resume() {
    if (phase == Phase.ready || receiver == me && live) feed();
  }
}

/// The page of such a round: the court, its clock, the pause and the result.
abstract class _CourtRoundState<W extends _MiniPage, G extends _CourtRound>
    extends State<W>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final G g;
  late final Ticker ticker;
  final frames = ValueNotifier(0);
  late Arena _action = Arena(g, frames);
  Duration last = Duration.zero;
  Object? hud;

  final sounds = CourtAudio();
  bool over = false;
  String get title;
  Color get color;
  IconData get icon;

  /// Under the result: when there is more.
  String get more;
  String get ending => 'Round over';
  G make(Season season, void Function(SoundCue) sound);

  /// The buttons, and what on them has changed when they are to be redrawn.
  Widget controls(double scale);
  Object get hudState;

  /// The word on the last try and its share of the best, while it shows.
  (String, double)? get word;

  /// Whether it stands at the near end instead of over the far one.
  bool get wordNear => false;

  /// How far the picture is thrown by a hard strike.
  Offset get jolt => Offset.zero;

  /// What the round brought, beside the money at its end.
  Widget get facts => SizedBox(
    height: 44,
    child: FittedBox(child: Row(children: g.slots)),
  );

  /// Over the court and below the buttons.
  Widget? get veil => null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    sounds
      ..enabled = _Prefs.sound
      ..warmUp();
    g = make(widget.menu.current!, sounds.play);
    ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    frames.dispose();
    g.crowd.dispose();
    g._officialPictures.dispose();
    g._setting.dispose();
    g._netting.dispose();
    sounds.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !over && !g.paused) _pause();
  }

  /// Pays what is not yet paid, once a payment under way is written down;
  /// asked again on the way out, in case saving failed the first time.
  Future<void> _pay() async {
    final menu = widget.menu, g = this.g;
    while (menu.busy) {
      await Future<void>.delayed(const Duration(milliseconds: 30));
      if (!menu.mounted) return;
    }
    if (menu.current!.triesOf(g.game, g.day).length >= g.marks.length) return;
    await menu.change(() => menu.current!.payTries(g.game, g.day, g.marks));
  }

  void _leave() {
    g.leave();
    _pay();
    Navigator.pop(context);
  }

  void _sound() =>
      setState(() => _Prefs.soundOn = sounds.enabled = !sounds.enabled);

  void _go() {
    g.paused = false;
    last = Duration.zero;
    if (!ticker.isActive) ticker.start();
  }

  void _pause() => setState(() {
    if (over) return;
    if (!g.paused) {
      ticker.stop();
      for (final key in [g._holding, g._aimPointer].whereType<Object>()) {
        g.release(key);
      }
      g.paused = true;
      _pay();
      return;
    }
    g.resume();
    _go();
  });

  void _tick(Duration now) {
    var dt = min(.055, (now - last).inMicroseconds / 1e6) * g.pace;
    last = now;
    final played = g.marks.length;
    while (dt > 0) {
      final step = min(.008, dt);
      g.tick(step);
      dt -= step;
    }
    if (g.marks.length > played) {
      if (g.settles) _pay();
      if (_Prefs.haptics) {
        g.marks.last > 0
            ? HapticFeedback.heavyImpact()
            : HapticFeedback.lightImpact();
      }
    }
    frames.value++;
    if (g.done && g.phase == Phase.point && g.elapsed >= g.after) {
      ticker.stop();
      setState(() => over = true);
      return;
    }
    final state = hudState;
    if (hud != state) setState(() => hud = state);
  }

  /// What the round brought.
  Widget _end() => _RoundEnd(
    tone: _Tone.of(color),
    tag: title,
    icon: icon,
    title: ending,
    note: more,
    result: Text(
      g.total > 0 ? '+${usd(g.total)}' : usd(0),
      style: _sport(66, g.total > 0 ? lime : _muted).copyWith(height: 1.1),
    ),
    side: facts,
    onClose: _leave,
  );

  Widget _pauseCase() {
    final tone = _Tone.of(color);
    return _GameCase(
      tone: tone,
      width: 420,
      onClose: _pause,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 20, 0, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CaseHead(
              tone: tone,
              tag: title,
              icon: icon,
              title: 'Paused',
              subtitle: '${g.marks.length} of ${g.game.tries} played',
            ),
            const SizedBox(height: 18),
            Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 2,
                    child: _QuietButton(
                      'Leave',
                      _leave,
                      icon: Icons.logout_rounded,
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: _ConfirmButton(
                      label: 'Resume',
                      icon: Icons.play_arrow_rounded,
                      color: lime,
                      text: navy,
                      onTap: _pause,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale =
        min(1.3, min(size.height / 520, size.width / 960)).clamp(.6, 1.3) *
        _Prefs.hud;
    if (_action.layout != g.crowd.layout || _action._venue != g.crowd.venue) {
      _action = Arena(g, frames);
    }
    return PopScope(
      canPop: over,
      onPopInvokedWithResult: (pop, _) {
        if (!pop && !g.paused) _pause();
      },
      child: Scaffold(
        backgroundColor: navy,
        body: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(painter: Arena(g), isComplex: true),
            ),
            AnimatedBuilder(
              animation: frames,
              builder: (_, child) =>
                  Transform.translate(offset: jolt, child: child),
              child: RepaintBoundary(
                child: CustomPaint(painter: _action, willChange: true),
              ),
            ),
            if (veil case final veil? when !over) veil,
            // The match screen is English only, whatever the menus use.
            if (!over)
              _English(
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.all(16 * scale),
                    child: controls(scale),
                  ),
                ),
              ),
            if (word case (final text, final share) when !over)
              // Clear of both players and of what they look at.
              Align(
                alignment: Alignment(0, wordNear ? .93 : -.97),
                child: Transform.scale(
                  alignment: wordNear
                      ? Alignment.bottomCenter
                      : Alignment.topCenter,
                  scale: max(1, scale * 1.35),
                  child: _verdict(text, share, (g.marks.length, text)),
                ),
              ),
            if (g.paused)
              _English(
                child: ColoredBox(
                  color: const Color(0x99020811),
                  child: Center(
                    child: Transform.scale(
                      scale: max(1, scale),
                      child: _pauseCase(),
                    ),
                  ),
                ),
              ),
            // The result is a menu again, in the language of the menus.
            if (over)
              ColoredBox(
                color: const Color(0x99020811),
                child: Center(
                  child: Transform.scale(scale: max(1, scale), child: _end()),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
