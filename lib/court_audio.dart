part of 'main.dart';

enum CourtClip {
  tap('soft'),
  drive('hit'),
  flick('flick_low'),
  strongFlick('flick_high'),
  scoop('scoop_low'),
  lift('scoop_high'),
  halfSmash('smash_low'),
  smash('smash'),
  shortClear('clear_low'),
  deepClear('clear_high'),
  applause('applause'),
  sigh('sigh'),
  floor('floor');

  const CourtClip(this.asset);
  final String asset;

  bool get isStroke => this != applause && this != sigh && this != floor;
  String fileName(bool second, {required bool indoor}) =>
      '${indoor && isStroke ? "indoor_" : ""}$asset${second ? "_b" : ""}.wav';
}

typedef SoundCue = ({CourtClip clip, double volume});

// Use the resolved stroke and actual contact, including disguised drops.
// Keep sound selection independent of the match's tactical random stream.
SoundCue strikeSound(
  Player player,
  Shot shot,
  Flight flight,
  double? power,
  double pressure,
  bool block,
) {
  final depth = flight.to.y.abs();
  final speed = flight.velocity(0).length;
  final force =
      power ??
      switch (shot) {
        Shot.smash => .52 + .48 * ease(24, 52, speed),
        Shot.clear => .3 + .65 * ease(2, 6.4, depth),
        Shot.drive => .74,
        Shot.drop => .32,
      };
  final effort =
      (force * (1 - .42 * player.fatigue) + (block ? .21 * pressure : 0)).clamp(
        0.0,
        1.0,
      );
  final CourtClip clip;
  if (player.served) {
    clip = shot == Shot.clear ? CourtClip.shortClear : CourtClip.tap;
  } else if (player.slice != 0 && shot == Shot.drop) {
    clip = CourtClip.flick;
  } else if (shot == Shot.smash) {
    clip = effort >= .70 ? CourtClip.smash : CourtClip.halfSmash;
  } else if (flight.from.z < 1.1) {
    clip = depth >= 4 || effort >= .60 ? CourtClip.lift : CourtClip.scoop;
  } else if (player.backhand) {
    clip = effort >= .58 ? CourtClip.strongFlick : CourtClip.flick;
  } else {
    clip = switch (shot) {
      Shot.clear => depth >= 5.45 ? CourtClip.deepClear : CourtClip.shortClear,
      Shot.drive => CourtClip.drive,
      _ => CourtClip.tap,
    };
  }
  final distance = player.dir < 0 ? .86 : 1.0;
  return (clip: clip, volume: distance * (.68 + .32 * effort));
}

class CourtAudio {
  /// Android's own player, which starts sounds away from the drawing thread.
  static const _channel = MethodChannel('rally_court/sounds');

  final _pools = <String, Future<AudioPool>>{};
  final _loaded = <String, Future<int>>{};
  final _alternate = <CourtClip>{};
  bool _disposed = false;
  late final Future<bool> _indoor = _hasIndoorBank();

  // Select one complete bank for the entire session, even on a cold start.
  Future<bool> _hasIndoorBank() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final files = manifest.listAssets().toSet();
      return CourtClip.values
          .where((clip) => clip.isStroke)
          .every(
            (clip) => [false, true].every(
              (second) => files.contains(
                'assets/${clip.fileName(second, indoor: true)}',
              ),
            ),
          );
    } catch (error) {
      debugPrint('Cannot read audio manifest: $error');
      return false;
    }
  }

  bool enabled = true;

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Without this every playing sound asks the system how far it has got, on
  /// each frame, for a position the game never shows.
  static void _quiet(AudioPool pool) {
    for (final player in [
      // The pool offers no other way to reach its players.
      // ignore: invalid_use_of_visible_for_testing_member
      ...pool.availablePlayers,
      // ignore: invalid_use_of_visible_for_testing_member
      ...pool.currentPlayers.values,
    ]) {
      player.positionUpdater = null;
    }
  }

  Future<AudioPool> _pool(String name) => _pools.putIfAbsent(name, () async {
    final pool = await AudioPool.create(
      source: AssetSource(name),
      maxPlayers: 1,
    );
    _quiet(pool);
    return pool;
  });

  Future<int> _load(String name) => _loaded.putIfAbsent(
    name,
    () async => (await _channel.invokeMethod<int>('load', 'assets/$name'))!,
  );

  Future<void> warmUp() async {
    // Prepare the primary bank first, then the alternate recordings.
    final indoor = await _indoor;
    for (final second in [false, true]) {
      for (final clip in CourtClip.values) {
        if (_disposed) return;
        if (clip == CourtClip.floor && second) continue;
        final name = clip.fileName(second, indoor: indoor);
        try {
          await (_android ? _load(name) : _pool(name));
        } catch (error) {
          _pools.remove(name);
          _loaded.remove(name);
          debugPrint('Cannot prepare $name: $error');
        }
      }
    }
  }

  Future<void> play(SoundCue cue) async {
    if (_disposed || !enabled) return;
    final clip = cue.clip;
    final second = clip != CourtClip.floor && !_alternate.add(clip);
    if (second) _alternate.remove(clip);
    final name = clip.fileName(second, indoor: await _indoor);
    if (_disposed || !enabled) return;
    try {
      if (_android) {
        final id = await _load(name);
        if (_disposed || !enabled) return;
        final stream = await _channel.invokeMethod<int>('play', {
          'id': id,
          'volume': cue.volume,
        });
        // Android SoundPool has no completion callback.
        final ms = switch (clip) {
          CourtClip.applause => 1900,
          CourtClip.sigh => 1450,
          _ => 630,
        };
        await Future<void>.delayed(Duration(milliseconds: ms));
        await _channel.invokeMethod<void>('stop', stream);
        return;
      }
      final pool = await _pool(name);
      if (_disposed || !enabled) return;
      await pool.start(volume: cue.volume);
      _quiet(pool);
    } catch (error) {
      debugPrint('Cannot play $name: $error');
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    for (final pending in _pools.values.toList()) {
      try {
        final pool = await pending;
        await pool.dispose();
      } catch (error) {
        debugPrint('Cannot release court audio: $error');
      }
    }
    _pools.clear();
    for (final pending in _loaded.values.toList()) {
      try {
        await _channel.invokeMethod<void>('unload', await pending);
      } catch (error) {
        debugPrint('Cannot release court audio: $error');
      }
    }
    _loaded.clear();
  }
}
