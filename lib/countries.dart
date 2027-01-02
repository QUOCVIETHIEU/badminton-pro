part of 'main.dart';

final _nations = [
  for (final row in nationRows.trim().split('\n')) row.split('|'),
];

/// Country code to continental zone.
final _countries = {for (final n in _nations) n[0]: n[1]};
final _countryNames = {for (final n in _nations) n[0]: (n[2], n[3])};

String _country(String code, {bool english = false}) {
  final names = _countryNames[code];
  return names == null ? code : (_vi && !english ? names.$2 : names.$1);
}

const _zones = [
  ('AS', 'Asia'),
  ('EU', 'Europe'),
  ('PA', 'Americas'),
  ('OC', 'Oceania'),
  ('AF', 'Africa'),
];

/// Lowercase text without Vietnamese or Latin accents, for search.
String _plain(String text) {
  const from =
      'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđçñ';
  const to =
      'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyydcn';
  final lower = text.toLowerCase();
  final out = StringBuffer();
  for (final ch in lower.characters) {
    final i = from.indexOf(ch);
    out.write(i < 0 ? ch : to[i]);
  }
  return out.toString();
}

/// Searchable nation picker grouped by continent.
Future<String?> _pickNation(BuildContext context, String current) =>
    showDialog<String>(
      context: context,
      builder: (_) => _NationPicker(current),
    );

class _NationPicker extends StatefulWidget {
  const _NationPicker(this.current);
  final String current;
  @override
  State<_NationPicker> createState() => _NationPickerState();
}

class _NationPickerState extends State<_NationPicker> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final q = _plain(query.trim());
    bool match(List<String> n) =>
        q.isEmpty ||
        _plain(n[2]).contains(q) ||
        _plain(n[3]).contains(q) ||
        n[0].toLowerCase() == q;
    final rows = <Widget>[];
    for (final (zone, title) in _zones) {
      final list = _nations.where((n) => n[1] == zone && match(n)).toList()
        ..sort(
          (a, b) => _plain(_country(a[0])).compareTo(_plain(_country(b[0]))),
        );
      if (list.isEmpty) continue;
      rows.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: _caption('${title.toUpperCase()}   ·   ${list.length}'),
        ),
      );
      for (final n in list) {
        final selected = n[0] == widget.current;
        rows.add(
          ListTile(
            dense: true,
            selected: selected,
            selectedColor: _aqua,
            selectedTileColor: const Color(0x2258ebff),
            shape: const _Lean(),
            leading: Text(_flag(n[0]), style: const TextStyle(fontSize: 22)),
            title: Text(
              _country(n[0]),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            trailing: selected
                ? const Icon(Icons.check_rounded, color: _aqua)
                : Text(n[0], style: const TextStyle(color: _muted)),
            onTap: () => Navigator.pop(context, n[0]),
          ),
        );
      }
    }
    final size = MediaQuery.sizeOf(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(12),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: min(560, size.height - 24)),
        child: _GameCase(
          tone: _Tone.info,
          width: min(560, size.width - 24),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 20, 0, 16),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: _CaseHead(
                        tone: _Tone.info,
                        tag: 'Nationality',
                        icon: Icons.flag_rounded,
                        title: 'Choose nation',
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 210,
                      child: TextField(
                        autofocus: false,
                        onChanged: (v) => setState(() => query = v),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 9,
                          ),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 38,
                          ),
                          filled: true,
                          fillColor: const Color(0x24a9c4e4),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: _aqua,
                          ),
                          hintText: _tr('Search country'),
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.zero,
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 22),
                  ],
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: rows.isEmpty
                      ? const Center(child: _T('No country found'))
                      : ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          children: rows,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
