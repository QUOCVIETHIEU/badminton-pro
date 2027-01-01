part of 'main.dart';

// Every nation a player can represent: code, continental zone, English and
// Vietnamese name. The zone picks the continental events and championships.
// Nations without players in the ranking still work: local draws are filled
// with people of the nation (lib/lineup.dart); a new nation needs its people
// there and in `People` (lib/look.dart).
const _nationRows = r'''
VN|AS|Vietnam|Việt Nam
AF|AS|Afghanistan|Afghanistan
BH|AS|Bahrain|Bahrain
BD|AS|Bangladesh|Bangladesh
BT|AS|Bhutan|Bhutan
BN|AS|Brunei|Brunei
KH|AS|Cambodia|Campuchia
CN|AS|China|Trung Quốc
HK|AS|Hong Kong|Hồng Kông
IN|AS|India|Ấn Độ
ID|AS|Indonesia|Indonesia
IR|AS|Iran|Iran
IQ|AS|Iraq|Iraq
JP|AS|Japan|Nhật Bản
JO|AS|Jordan|Jordan
KZ|AS|Kazakhstan|Kazakhstan
KW|AS|Kuwait|Kuwait
KG|AS|Kyrgyzstan|Kyrgyzstan
LA|AS|Laos|Lào
LB|AS|Lebanon|Liban
MO|AS|Macau|Ma Cao
MY|AS|Malaysia|Malaysia
MV|AS|Maldives|Maldives
MN|AS|Mongolia|Mông Cổ
MM|AS|Myanmar|Myanmar
NP|AS|Nepal|Nepal
KP|AS|North Korea|Triều Tiên
OM|AS|Oman|Oman
PK|AS|Pakistan|Pakistan
PS|AS|Palestine|Palestine
PH|AS|Philippines|Philippines
QA|AS|Qatar|Qatar
SA|AS|Saudi Arabia|Ả Rập Xê Út
SG|AS|Singapore|Singapore
KR|AS|South Korea|Hàn Quốc
LK|AS|Sri Lanka|Sri Lanka
SY|AS|Syria|Syria
TW|AS|Taiwan|Đài Loan
TJ|AS|Tajikistan|Tajikistan
TH|AS|Thailand|Thái Lan
TL|AS|Timor-Leste|Đông Timor
TM|AS|Turkmenistan|Turkmenistan
AE|AS|United Arab Emirates|UAE
UZ|AS|Uzbekistan|Uzbekistan
YE|AS|Yemen|Yemen
AL|EU|Albania|Albania
AD|EU|Andorra|Andorra
AM|EU|Armenia|Armenia
AT|EU|Austria|Áo
AZ|EU|Azerbaijan|Azerbaijan
BY|EU|Belarus|Belarus
BE|EU|Belgium|Bỉ
BA|EU|Bosnia and Herzegovina|Bosnia và Herzegovina
BG|EU|Bulgaria|Bulgaria
HR|EU|Croatia|Croatia
CY|EU|Cyprus|Síp
CZ|EU|Czechia|Séc
DK|EU|Denmark|Đan Mạch
EE|EU|Estonia|Estonia
FO|EU|Faroe Islands|Quần đảo Faroe
FI|EU|Finland|Phần Lan
FR|EU|France|Pháp
GE|EU|Georgia|Gruzia
DE|EU|Germany|Đức
GI|EU|Gibraltar|Gibraltar
GR|EU|Greece|Hy Lạp
GL|EU|Greenland|Greenland
HU|EU|Hungary|Hungary
IS|EU|Iceland|Iceland
IE|EU|Ireland|Ireland
IL|EU|Israel|Israel
IT|EU|Italy|Ý
XK|EU|Kosovo|Kosovo
LV|EU|Latvia|Latvia
LI|EU|Liechtenstein|Liechtenstein
LT|EU|Lithuania|Litva
LU|EU|Luxembourg|Luxembourg
MT|EU|Malta|Malta
MD|EU|Moldova|Moldova
MC|EU|Monaco|Monaco
ME|EU|Montenegro|Montenegro
NL|EU|Netherlands|Hà Lan
MK|EU|North Macedonia|Bắc Macedonia
NO|EU|Norway|Na Uy
PL|EU|Poland|Ba Lan
PT|EU|Portugal|Bồ Đào Nha
RO|EU|Romania|Romania
RU|EU|Russia|Nga
SM|EU|San Marino|San Marino
RS|EU|Serbia|Serbia
SK|EU|Slovakia|Slovakia
SI|EU|Slovenia|Slovenia
ES|EU|Spain|Tây Ban Nha
SE|EU|Sweden|Thụy Điển
CH|EU|Switzerland|Thụy Sĩ
TR|EU|Turkey|Thổ Nhĩ Kỳ
UA|EU|Ukraine|Ukraina
GB|EU|United Kingdom|Anh
AR|PA|Argentina|Argentina
AW|PA|Aruba|Aruba
BS|PA|Bahamas|Bahamas
BB|PA|Barbados|Barbados
BZ|PA|Belize|Belize
BO|PA|Bolivia|Bolivia
BR|PA|Brazil|Brazil
CA|PA|Canada|Canada
CL|PA|Chile|Chile
CO|PA|Colombia|Colombia
CR|PA|Costa Rica|Costa Rica
CU|PA|Cuba|Cuba
DM|PA|Dominica|Dominica
DO|PA|Dominican Republic|Cộng hòa Dominica
EC|PA|Ecuador|Ecuador
SV|PA|El Salvador|El Salvador
GD|PA|Grenada|Grenada
GT|PA|Guatemala|Guatemala
GY|PA|Guyana|Guyana
HT|PA|Haiti|Haiti
HN|PA|Honduras|Honduras
JM|PA|Jamaica|Jamaica
MX|PA|Mexico|Mexico
NI|PA|Nicaragua|Nicaragua
PA|PA|Panama|Panama
PY|PA|Paraguay|Paraguay
PE|PA|Peru|Peru
PR|PA|Puerto Rico|Puerto Rico
LC|PA|Saint Lucia|Saint Lucia
SR|PA|Suriname|Suriname
TT|PA|Trinidad and Tobago|Trinidad và Tobago
US|PA|USA|Mỹ
UY|PA|Uruguay|Uruguay
VE|PA|Venezuela|Venezuela
AU|OC|Australia|Úc
CK|OC|Cook Islands|Quần đảo Cook
FJ|OC|Fiji|Fiji
PF|OC|Tahiti|Tahiti
GU|OC|Guam|Guam
KI|OC|Kiribati|Kiribati
MH|OC|Marshall Islands|Quần đảo Marshall
FM|OC|Micronesia|Micronesia
NR|OC|Nauru|Nauru
NC|OC|New Caledonia|Nouvelle-Calédonie
NZ|OC|New Zealand|New Zealand
PW|OC|Palau|Palau
PG|OC|Papua New Guinea|Papua New Guinea
WS|OC|Samoa|Samoa
SB|OC|Solomon Islands|Quần đảo Solomon
TO|OC|Tonga|Tonga
TV|OC|Tuvalu|Tuvalu
VU|OC|Vanuatu|Vanuatu
DZ|AF|Algeria|Algeria
AO|AF|Angola|Angola
BJ|AF|Benin|Benin
BW|AF|Botswana|Botswana
BF|AF|Burkina Faso|Burkina Faso
BI|AF|Burundi|Burundi
CV|AF|Cape Verde|Cabo Verde
CM|AF|Cameroon|Cameroon
CF|AF|Central African Republic|Cộng hòa Trung Phi
TD|AF|Chad|Tchad
KM|AF|Comoros|Comoros
CG|AF|Congo|Congo
CD|AF|DR Congo|CHDC Congo
CI|AF|Côte d'Ivoire|Bờ Biển Ngà
DJ|AF|Djibouti|Djibouti
EG|AF|Egypt|Ai Cập
GQ|AF|Equatorial Guinea|Guinea Xích Đạo
ER|AF|Eritrea|Eritrea
SZ|AF|Eswatini|Eswatini
ET|AF|Ethiopia|Ethiopia
GA|AF|Gabon|Gabon
GM|AF|Gambia|Gambia
GH|AF|Ghana|Ghana
GN|AF|Guinea|Guinea
GW|AF|Guinea-Bissau|Guinea-Bissau
KE|AF|Kenya|Kenya
LS|AF|Lesotho|Lesotho
LR|AF|Liberia|Liberia
LY|AF|Libya|Libya
MG|AF|Madagascar|Madagascar
MW|AF|Malawi|Malawi
ML|AF|Mali|Mali
MR|AF|Mauritania|Mauritania
MU|AF|Mauritius|Mauritius
MA|AF|Morocco|Maroc
MZ|AF|Mozambique|Mozambique
NA|AF|Namibia|Namibia
NE|AF|Niger|Niger
NG|AF|Nigeria|Nigeria
RE|AF|Réunion|Réunion
RW|AF|Rwanda|Rwanda
ST|AF|São Tomé and Príncipe|São Tomé và Príncipe
SN|AF|Senegal|Senegal
SC|AF|Seychelles|Seychelles
SL|AF|Sierra Leone|Sierra Leone
SO|AF|Somalia|Somalia
ZA|AF|South Africa|Nam Phi
SS|AF|South Sudan|Nam Sudan
SD|AF|Sudan|Sudan
TZ|AF|Tanzania|Tanzania
TG|AF|Togo|Togo
TN|AF|Tunisia|Tunisia
UG|AF|Uganda|Uganda
ZM|AF|Zambia|Zambia
ZW|AF|Zimbabwe|Zimbabwe
''';

final _nations = [
  for (final row in _nationRows.trim().split('\n')) row.split('|'),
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
