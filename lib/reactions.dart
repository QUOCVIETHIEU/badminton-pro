part of 'main.dart';

/// Who plays, as far as a head shows it.
typedef _Sitter = ({bool blue, bool woman, int lookId});

/// Builds the heads for the closing scene on court, glad and sad, away from
/// the thread that draws the match.
List<(Look, Mood, ReadyHead)> _sit((ByteData, List<_Sitter>) job) {
  final (library, sitters) = job;
  Body.loadAthletes(library);
  return [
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
  ];
}

/// The faces with which the players answer the end of a match. They are made
/// in the background once it starts.
class _Faces {
  List<_Sitter> _sitters = const [];
  bool _gone = false;

  Future<void> meet(Match g) async {
    final sitters = <_Sitter>[
      for (final p in g.players)
        (blue: p.dir == 1, woman: g.isWoman(p), lookId: g.lookOf(p)),
    ];
    if (listEquals(sitters, _sitters)) return;
    _sitters = sitters;
    try {
      final library = await rootBundle.load('assets/athletes.bin');
      final made = await compute(_sit, (library, sitters));
      // Another match may have begun since.
      if (_gone || !identical(sitters, _sitters)) return;
      for (final (look, mood, head) in made) {
        HeadLibrary.loaded.keep(look, mood, head);
      }
    } catch (e) {
      // A match is complete without them.
      debugPrint('Unable to draw the faces: $e');
    }
  }

  void dispose() => _gone = true;
}
