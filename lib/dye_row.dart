part of 'main.dart';

/// Lets the close look of an item change its main colour. Nothing between
/// the two has to know of it.
class _Dyer extends InheritedWidget {
  const _Dyer({
    required this.finish,
    required this.onPick,
    required super.child,
    this.cost = 0,
    this.onBuy,
  });
  final Finish finish;

  /// Told the main colour picked, or 0 for the colours it came in.
  final ValueChanged<int> onPick;

  /// What the colour on show adds to the price; 0 once it is paid for.
  final int cost;

  /// Pays for that colour, on an item already owned.
  final VoidCallback? onBuy;

  static _Dyer? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Dyer>();

  @override
  bool updateShouldNotify(_Dyer old) =>
      old.finish != finish || old.cost != cost || old.onBuy != onBuy;
}

/// The last row of an item's plate: its own colours first, then every main
/// colour there is, as one run of slanted blocks. A tap picks the nearest
/// one, and so does sliding along the row.
class _DyeRow extends StatelessWidget {
  const _DyeRow(this.dyer, this.light);
  final _Dyer dyer;
  final Color light;

  static const height = 44.0;
  static final _count = dyes.length + 1;

  @override
  Widget build(BuildContext context) {
    final at = 1 + dyes.indexWhere((d) => d.$2 == dyer.finish.dye);
    final name = at == 0 ? 'Original' : dyes[at - 1].$1;
    return LayoutBuilder(
      builder: (_, c) {
        void pick(double x) {
          final k = (x / c.maxWidth * _count).floor().clamp(0, _count - 1);
          if (k != at) dyer.onPick(k == 0 ? 0 : dyes[k - 1].$2);
        }

        return Semantics(
          label: '${_tr('Main colour')}: ${_tr(name)}',
          slider: true,
          onIncrease: () => pick((at + 1.5) * c.maxWidth / _count),
          onDecrease: () => pick((at - .5) * c.maxWidth / _count),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => pick(d.localPosition.dx),
            onHorizontalDragUpdate: (d) => pick(d.localPosition.dx),
            child: SizedBox(
              height: height,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _T(
                        'MAIN COLOUR',
                        style: _sport(10, const Color(0xff93a3b8)),
                      ),
                      Row(
                        spacing: 7,
                        children: [
                          _T(name, style: _sport(12, light)),
                          if (dyer.cost > 0)
                            Text('+${usd(dyer.cost)}', style: _sport(13, lime)),
                        ],
                      ),
                    ],
                  ),
                  Expanded(
                    child: CustomPaint(painter: _DyePainter(dyer.finish, at)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DyePainter extends CustomPainter {
  const _DyePainter(this.finish, this.lit);
  final Finish finish;
  final int lit;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / _DyeRow._count, lean = step * .30;
    final mid = size.height / 2 + 1;
    Path block(int k, double grow) {
      final left = k * step + 2 - grow, right = (k + 1) * step - 2 + grow;
      final half = 8.0 + grow;
      return Path()..addPolygon([
        Offset(left + lean, mid - half),
        Offset(right + lean / 2, mid - half), //
        Offset(right - lean / 2, mid + half), Offset(left, mid + half),
      ], true);
    }

    for (var k = 0; k < _DyeRow._count; k++) {
      final on = k == lit;
      if (on) {
        canvas
          ..drawPath(
            block(k, 3.4),
            Paint()
              ..color = const Color(0x66ffffff)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
          )
          ..drawPath(block(k, 3.4), Paint()..color = white)
          ..drawPath(block(k, 1.7), Paint()..color = const Color(0xff0c1626));
      }
      final path = block(k, on ? .4 : 0), box = path.getBounds();
      Color solid(int rgb) => Color(0xff000000 | rgb);
      canvas.save();
      canvas.clipPath(path);
      if (k == 0) {
        // The design's own two colours, cut corner to corner.
        canvas
          ..drawRect(box, Paint()..color = solid(finish.base))
          ..drawPath(
            Path()..addPolygon([
              box.topRight, box.bottomRight, box.bottomLeft, //
            ], true),
            Paint()..color = solid(finish.trim),
          );
      } else {
        canvas.drawRect(box, Paint()..color = solid(dyes[k - 1].$2));
      }
      // Lacquer: lit above, deeper below.
      canvas
        ..drawRect(
          Rect.fromLTRB(box.left, box.top, box.right, mid - 1),
          Paint()..color = const Color(0x2effffff),
        )
        ..drawRect(
          Rect.fromLTRB(box.left, box.bottom - 2.4, box.right, box.bottom),
          Paint()..color = const Color(0x3d000000),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_DyePainter old) => old.lit != lit || old.finish != finish;
}
