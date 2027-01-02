part of 'main.dart';

final _language = ValueNotifier<String>('auto');
bool get _vi => _language.value == 'auto'
    ? WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'vi'
    : _language.value == 'vi';

/// Marks a subtree as English only. The match screen is never translated,
/// whatever language the menus use.
class _English extends InheritedWidget {
  const _English({this.on = true, required super.child});

  /// False marks a menu inside the match screen, such as the Quick Match
  /// setup, which follows the menu language again.
  final bool on;
  static bool of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_English>()?.on ?? false;
  @override
  bool updateShouldNotify(_English oldWidget) => false;
}

/// Wraps [child] in [_English] when [from] is inside the match screen, so
/// a dialog opened from a match stays English too.
Widget _sameLanguage(BuildContext from, Widget child) =>
    _English.of(from) ? _English(child: child) : child;

class _T extends StatelessWidget {
  const _T(
    this.data, {
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.textScaler,
    this.semanticsLabel,
  });
  final String data;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  final TextScaler? textScaler;
  final String? semanticsLabel;
  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final english = _English.of(context);
    return Text(
      english ? data : _tr(data),
      style: style,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
      textScaler: textScaler,
      semanticsLabel: semanticsLabel == null || english
          ? semanticsLabel
          : _tr(semanticsLabel!),
    );
  }
}

final _translations = <String, String>{
  ..._story,
  for (final row in _lexicon.trim().split('\n'))
    row.split('|').first: row.split('|').last,
};
final _terms = {
  for (final entry in _translations.entries) ...{
    entry.key: entry.value,
    entry.key.toUpperCase(): entry.value.toUpperCase(),
  },
};
final _phrases = RegExp(
  r'(?<![A-Za-zÀ-ỹ])(?:' +
      ((_terms.keys.toList()..sort((a, b) => b.length.compareTo(a.length)))
          .map(RegExp.escape)
          .join('|')) +
      r')(?![A-Za-zÀ-ỹ])',
);
final _weekCode = RegExp(r'\bW(?=\d)');
final _yearCode = RegExp(r'\bY(?=\d)');
final _letters = RegExp('[a-zA-Z]');
String _tr(String value) {
  if (!_vi || value.isEmpty || !_letters.hasMatch(value)) return value;
  if (value.startsWith('W  ')) value = 'Thắng  ${value.substring(3)}';
  if (value.startsWith('L  ')) value = 'Thua  ${value.substring(3)}';
  value = value.replaceAll(_weekCode, 'T').replaceAll(_yearCode, 'N');
  return _terms[value] ??
      value.replaceAllMapped(_phrases, (m) => _terms[m[0]]!);
}

const _lexicon = r'''
Overgrip|Quấn cán vợt
Wristbands|Băng cổ tay
Headband|Băng đô
Towel|Khăn lau
Flask|Bình giữ nhiệt
Arm sleeves|Ống tay thể thao
Ankle brace|Băng cổ chân
Knee brace|Băng đầu gối
Shoe bag|Túi giày
Smart band|Vòng đeo sức khỏe
Backpack|Balo vợt
Tour bag|Túi vợt ngang
Pearl leather|Da ngọc trai
Holds 4|Đựng 4 vợt
Tacky PU|PU bám dính
Dry palm|Khô tay
Hand chalk|Phấn tay
Magnesium powder|Bột magie
No slipping|Tay không trơn
Terry cotton|Vải bông xù
Sweat stop|Chặn mồ hôi
Cool mesh|Lưới thoáng
Clear eyes|Mồ hôi không vào mắt
Pima cotton|Bông Pima
Quick dry|Mau khô
Vacuum steel|Thép chân không
Cold 24 h|Lạnh 24 giờ
Compression knit|Vải dệt nén
Muscle hold|Ôm cơ
Cross straps|Đai chéo
No rolling|Giữ cổ chân
Gel ring|Vòng gel
Joint support|Nâng khớp gối
Coated twill|Vải chéo phủ bóng
Air vents|Lỗ thoáng khí
Ceramic case|Vỏ gốm
Heart rate|Đo nhịp tim
Carbon twill|Vải vân carbon
Holds 6|Đựng 6 vợt
Shows on your player|Hiện trên người cầu thủ
For your collection|Dành cho bộ sưu tập
Take off|Tháo ra
Buy now|Mua ngay
Material|Chất liệu
Feature|Điểm mạnh
All of it|Toàn cảnh
Detail|Cận cảnh
Mastered|Đã thành thạo
MEDAL|Huy chương
Past|Đã qua
W   •   SET Δ   •   PTS Δ|Thắng   •   Hiệu số ván   •   Hiệu số điểm
W    Δ|thắng    Δ
now|hiện tại
Bad state|Lỗi
Unsupported save version|Phiên bản bản lưu chưa được hỗ trợ
Unknown activity|Hoạt động không xác định
Keep playing|Chơi tiếp
Ranking points|Điểm xếp hạng
F   Drive|F   Tạt
F|Chung kết
Language|Ngôn ngữ
Settings|Cài đặt
Auto|Tự động
Menu language|Ngôn ngữ menu
Display|Hiển thị
Match controls size|Kích thước điều khiển trận
Scoreboard and buttons during matches|Bảng điểm và các nút trong trận
Compact|Gọn
Standard|Tiêu chuẩn
Large|Lớn
Point banner|Thông báo sau mỗi điểm
Rally result over the court|Kết quả từng điểm trên sân
Sound|Âm thanh
Shots, footsteps and crowd|Tiếng đánh cầu, bước chân, khán giả
Crowd chants|Khán giả cổ vũ
Chants and claps in career|Hò reo, vỗ tay trong trận sự nghiệp
Controls|Điều khiển
Vibration|Rung
Light buzz when your aim goes out|Rung nhẹ khi hướng đánh đi ra ngoài
Back|Quay lại
Badminton Career   ·   Sound effects by freesfx.co.uk|Badminton Career   ·   Hiệu ứng âm thanh từ freesfx.co.uk
Device language|Theo thiết bị
Home|Sự nghiệp
Calendar|Lịch đấu
Can enter now|Có thể đăng ký ngay
In competition|Đang thi đấu
Next chapter event|Giải mục tiêu sắp tới
Recommended|Gợi ý
Full schedule|Toàn bộ lịch
Finish your current event before entering another.|Hãy hoàn thành giải đang đấu trước khi đăng ký giải khác.
No event is available to enter this week. Check the full schedule for requirements.|Tuần này chưa có giải nào bạn có thể đăng ký. Xem toàn bộ lịch để chuẩn bị cho giải tiếp theo.
This week|Tuần này
Completed chapters|Mốc đã hoàn thành
World ranking|Hạng thế giới
Player|Tay vợt
Invitation|Suất mời
Season race|Xếp hạng mùa giải
Event standings|Xếp hạng giải đấu
Top 3 in the world|Top 3 thế giới
Points to reach|Điểm cần để lên
Current points|Điểm hiện tại
No event in progress|Chưa có giải đang thi đấu
Enter an event from the calendar to see its standings here.|Đăng ký một giải trong lịch thi đấu để xem bảng xếp hạng tại đây.
Won–lost|Thắng–thua
W–L|T–B
Sets|Hiệp
Players left|Còn lại
Status|Trạng thái
Racket tier|Bậc vợt
Shoes tier|Bậc giày
Kit tier|Bậc trang phục
Accessory tier|Bậc phụ kiện
Week booked|Trùng lịch
Registration open|Đang mở đăng ký
Opens next week|Mở đăng ký tuần sau
Opens in|Mở đăng ký sau
Your event|Giải đang đấu
Play this week|Thi đấu tuần này
Short by|Còn thiếu
Eligible to enter|Đủ điều kiện đăng ký
Currently eligible|Hiện đủ điều kiện
Register now|Đăng ký ngay
Entry requirements|Điều kiện tham dự
Missing requirements|Điều kiện còn thiếu
Entry fee|Lệ phí
Travel cost|Đi lại
Current / required|Hiện tại / Yêu cầu
Eligibility is checked again when registration opens.|Điều kiện sẽ được kiểm tra lại khi giải mở đăng ký.
Store|Cửa hàng
Rankings|Xếp hạng
Journal|Thành tích
Tour map|Bản đồ
Domestic circuit|Trong nước
Club to trials|Từ câu lạc bộ tới tuyển chọn
International|Quốc tế
Futures to continental|Từ giải trẻ tới châu lục
World tour|World Tour
World elite|Đỉnh cao
World #1|Số 1 thế giới
Rest one week (+45)|Nghỉ một tuần (+45)
Rest before competing|Hãy nghỉ để hồi thể lực
Play this week|Thi đấu tuần này
On court|Trang bị thi đấu
None|Chưa có
Starter gear|Trang bị cơ bản
Advance to event|Tới tuần thi đấu
Skip ahead|Tua nhanh
Weeks to skip|Số tuần bỏ qua
No prize money or points while you skip. Eligibility is checked on arrival.|Trong thời gian này bạn không nhận tiền thưởng hay điểm. Điều kiện dự giải sẽ được kiểm tra khi đến tuần thi đấu.
Skip|Bỏ qua
weeks without competing. No prize money or points, and Form drops a star each week. Check eligibility on arrival.|tuần không thi đấu. Bạn không nhận tiền thưởng hay điểm, và Phong độ giảm một sao mỗi tuần. Điều kiện dự giải sẽ được kiểm tra lại khi đến tuần thi đấu.
All milestones complete|Đã vượt qua mọi cột mốc
Next milestone|Mục tiêu tiếp theo
Upcoming events|Giải đấu sắp tới
Confirm entry|Xác nhận đăng ký
This is a grassroots club event, where the dreams of so many legends first took root. Give it everything you have, because every great badminton career starts with matches like these.|Đây là giải đấu phong trào cấp câu lạc bộ, nơi nuôi dưỡng ước mơ và khát khao thuở ban đầu của biết bao huyền thoại. Hãy thi đấu hết mình, vì mọi sự nghiệp cầu lông vĩ đại đều bắt đầu từ những trận đấu như thế này.
This is the district championship, where the best grassroots players of the area meet. Prove yourself here and become the name everyone in the area talks about.|Đây là giải đấu cấp quận, nơi những tay vợt phong trào xuất sắc nhất khu vực so tài cùng nhau. Hãy khẳng định bản thân để trở thành cái tên được cả khu vực nhắc đến.
This is the provincial championship, where the strongest players of the region meet and the selectors look for new talent. Play with conviction and open the door to the national stage.|Đây là giải vô địch cấp tỉnh, đấu trường quy tụ những tay vợt mạnh nhất vùng và là nơi các nhà tuyển chọn tìm kiếm tài năng. Hãy thi đấu thật thuyết phục để mở ra cánh cửa bước lên sân chơi quốc gia.
This is the national club championship, bringing together the finest talents from every corner of the country. Show them who you are, because this is your first step from local hero to national star.|Đây là giải đấu toàn quốc dành cho các câu lạc bộ, nơi hội tụ những tài năng tiêu biểu từ khắp mọi miền đất nước. Hãy tự tin thể hiện mình, đây là bước đầu tiên để từ người hùng địa phương trở thành ngôi sao quốc gia.
This is the national under-17 championship, where the country discovers and nurtures the future stars of badminton. Play your heart out and earn your place in the national junior team.|Đây là giải vô địch quốc gia lứa tuổi U17, nơi phát hiện và ươm mầm những ngôi sao tương lai của cầu lông nước nhà. Hãy thi đấu hết mình để ghi tên vào đội tuyển trẻ quốc gia.
This is the last junior event before the senior game, where the finest young talents compete one final time. Close your junior years with a title and step confidently into the senior ranks.|Đây là giải đấu trẻ cuối cùng trước khi bước vào sân chơi chuyên nghiệp, nơi những tài năng trẻ xuất sắc nhất tranh tài lần cuối. Hãy khép lại tuổi trẻ bằng một danh hiệu để tự tin bước vào hàng ngũ người lớn.
This is the national championship, the most prestigious stage in the country, where the very best fight for a single title. Fight for glory, for the winner earns the honour of wearing the national team shirt.|Đây là giải vô địch quốc gia, đấu trường danh giá nhất của cầu lông trong nước, nơi những tay vợt giỏi nhất cùng tranh một ngôi vô địch. Hãy chiến đấu vì vinh quang, người chiến thắng sẽ có vinh dự khoác áo đội tuyển quốc gia.
These are the National Games, a great festival of sport bringing together athletes from every province. Compete for the pride of your home region, for a gold medal here is the finest gift to everyone who has supported you.|Đây là Đại hội thể thao toàn quốc, ngày hội lớn quy tụ vận động viên từ mọi tỉnh thành trên cả nước. Hãy thi đấu vì niềm tự hào của quê hương, tấm huy chương vàng nơi đây là món quà ý nghĩa nhất dành cho những người luôn ủng hộ bạn.
This is the first level of the international tour, where hungry young players from many countries chase their chance. Stay patient and determined, because every point here builds the foundation of your climb up the world ranking.|Đây là cấp độ khởi đầu của đấu trường quốc tế, nơi những tay vợt trẻ đầy khát khao từ nhiều quốc gia tìm kiếm cơ hội. Hãy kiên trì và bền bỉ, từng điểm số ở đây là nền móng cho hành trình chinh phục bảng xếp hạng thế giới.
This is an international series event, where you will face many different styles from around the world. Learn and adapt, and prove that you belong on this stage.|Đây là giải đấu quốc tế hệ Series, nơi bạn sẽ đối đầu với nhiều lối chơi và phong cách khác nhau đến từ khắp nơi trên thế giới. Hãy học hỏi và thích nghi để chứng minh bạn thuộc về đấu trường này.
This is the top challenger event, the last gate before the world tour. Overcome this test and earn the ranking to play in the famous Open events.|Đây là giải Challenger cao nhất, cánh cửa cuối cùng trước khi bước vào hệ thống giải đấu thế giới. Hãy vượt qua thử thách này để có đủ thứ hạng góp mặt tại các giải Open danh tiếng.
This is an Open 100, your first step onto the world tour alongside seasoned professionals. Savour the moment and give everything, because every win brings you closer to the top.|Đây là giải Open 100, lần đầu tiên bạn bước chân vào hệ thống giải đấu thế giới cùng những tay vợt chuyên nghiệp dày dạn kinh nghiệm. Hãy tận hưởng khoảnh khắc này và thi đấu hết mình, mỗi chiến thắng đều đưa bạn tiến gần hơn tới đỉnh cao.
This is an Open 300, gathering ranked players from all five continents. Play with courage, because strong results here bring you closer to the prestigious Masters events.|Đây là giải Open 300, nơi quy tụ những tay vợt có thứ hạng cao đến từ khắp năm châu. Hãy thi đấu bản lĩnh, thành tích tốt ở đây sẽ đưa bạn đến gần hơn với các giải Masters danh giá.
This is a Masters 500, where the top players in the world compete in front of packed stands. Shine here and the whole world will start to know your name.|Đây là giải Masters 500, nơi những tay vợt hàng đầu thế giới tranh tài trước những khán đài chật kín. Hãy tỏa sáng ở đây để cả thế giới bắt đầu biết đến tên tuổi của bạn.
This is a Masters 750, where almost every top star of the game takes part. Keep a will of steel, for only the very best last until the final day.|Đây là giải Masters 750, nơi gần như mọi ngôi sao hàng đầu đều góp mặt. Hãy giữ vững tinh thần thép, bởi chỉ những người xuất sắc nhất mới có thể trụ vững đến ngày cuối cùng.
This is a Masters 1000, one of the crown jewels of world badminton. Conquer it, for this title becomes the mark that defines your whole career.|Đây là giải Masters 1000, một trong những viên ngọc quý nhất của làng cầu lông thế giới. Hãy chinh phục nó, bởi danh hiệu này sẽ trở thành dấu ấn định hình cả sự nghiệp của bạn.
These are the Tour Finals, closing the season for only the eight best players of the year. Prove that a whole season of hard work deserves the highest crown.|Đây là Tour Finals, giải đấu khép lại mùa giải chỉ dành cho tám tay vợt xuất sắc nhất năm. Hãy chứng minh cả một mùa giải nỗ lực của bạn xứng đáng với ngôi vương cao nhất.
This is the continental championship, where you play for your flag against the strongest rivals of the region. Fight for the pride of your nation and carry your country to the top of the continent.|Đây là giải vô địch châu lục, nơi bạn thi đấu vì màu cờ sắc áo trước những đối thủ mạnh nhất khu vực. Hãy chiến đấu vì niềm tự hào dân tộc và đưa quốc gia của bạn lên đỉnh châu lục.
This is the intercontinental event, where champions from all five continents meet to decide who is the strongest. Make history with a rare title that very few players have ever touched.|Đây là giải đấu liên châu lục, nơi các nhà vô địch từ khắp năm châu hội ngộ để phân định ai là người mạnh nhất. Hãy viết nên lịch sử với một danh hiệu hiếm hoi mà rất ít tay vợt từng chạm tới.
This is the world championship, the summit every player dreams of conquering in their lifetime. Pour your heart into every shot and become champion of the world.|Đây là giải vô địch thế giới, đỉnh cao mà mọi tay vợt đều mơ ước được chinh phục trong đời. Hãy dồn hết tâm huyết vào từng đường cầu để trở thành nhà vô địch thế giới.
These are the World Games, the greatest sporting event on the planet, held only once every four years. Compete for your country, for a gold medal here carves your name into history forever.|Đây là Đại hội thể thao thế giới, sự kiện thể thao vĩ đại nhất hành tinh, bốn năm mới diễn ra một lần. Hãy thi đấu vì quốc gia, tấm huy chương vàng nơi đây sẽ khắc tên bạn vào lịch sử mãi mãi.
Total cost|Tổng chi phí
Matches to win|Số trận để vô địch
Home players only|Chỉ tay vợt trong nước
Players of your continent|Chỉ tay vợt cùng châu lục
Best of the season|Tốt nhất mùa giải
All five continents|Đủ năm châu lục
Best of every country|Tốt nhất mỗi nước
players|tay vợt
Opponents ranked|Đối thủ hạng
groups, winners go on|bảng, lấy nhất bảng
groups, top two go on|bảng, lấy hai người đầu
Test yourself|Thử thách bản thân
Prove your mettle|Khẳng định bản lĩnh
Wear the flag|Khoác áo đội tuyển
Rise beyond borders|Vươn tầm châu lục
Take on the world|Vươn tầm thế giới
Write your legend|Ghi danh lịch sử
Gear required|Trang bị cần có
Needed for|Cần cho
Open store|Mở cửa hàng
Withdraw from event|Rút lui khỏi giải
Fee not refunded|Lệ phí không hoàn
Withdrawal fine|Phạt rút lui
The event stays open: you can enter again from the first round.|Giải vẫn mở: bạn có thể đăng ký lại từ vòng đầu.
Hold to withdraw|Giữ để rút lui
Hold to reset|Giữ để xóa dữ liệu
Hold to delete|Giữ để xóa tất cả
Reset tournament data|Xóa dữ liệu giải đấu
Start the road again?|Bắt đầu lại hành trình?
Road milestones|Cột mốc hành trình
Money on hand|Tiền hiện có
Cups and medals|Cúp và huy chương
Results and ranking points|Kết quả và điểm xếp hạng
Items won at events|Vật phẩm nhận từ giải đấu
Calendar and season|Lịch thi đấu và mùa giải
Your player and appearance|Cầu thủ và ngoại hình
Every item bought in the store|Mọi vật phẩm đã mua ở cửa hàng
Training progress|Tiến độ tập luyện
This cannot be undone. Think it over before you decide.|Không thể hoàn tác. Hãy cân nhắc kỹ trước khi quyết định.
Delete all data|Xóa toàn bộ dữ liệu
Erase everything?|Xóa sạch mọi thứ?
Badminton Career goes back to a fresh install.|Badminton Career sẽ trở về như lúc mới cài đặt.
Your player profile|Hồ sơ cầu thủ
All career progress|Toàn bộ tiến trình sự nghiệp
All items and money|Toàn bộ vật phẩm và tiền
App settings|Cài đặt ứng dụng
Will be deleted|Sẽ bị xóa
Will be kept|Được giữ lại
Nothing|Không có gì
Save data|Dữ liệu lưu
Cups, medals, results and event rewards|Cúp, huy chương, kết quả và phần thưởng giải
Items bought in the store are never deleted|Không xóa vật phẩm đã mua ở cửa hàng
Everything, back to a fresh install|Mọi thứ, như lúc mới cài đặt
Reset|Xóa
Delete|Xóa hết
Completed|Hoàn thành
Milestones left|Cột mốc còn lại
Milestones completed|Cột mốc đã hoàn thành
Unlock requirements|Điều kiện mở khóa
Win milestone|Vô địch cột mốc
No milestone completed yet|Chưa hoàn thành cột mốc nào
Win in the calendar to see it here|Vô địch trong lịch đấu để ghi danh ở đây
Every milestone is behind you|Mọi cột mốc đã ở phía sau bạn
You completed the career road|Bạn đã hoàn thành hành trình sự nghiệp
Required|Bắt buộc
Next week|Tuần sau
weeks to go|tuần nữa
to unlock milestone|để mở cột mốc
to finish the road|để hoàn thành hành trình
Milestone cleared|Đã vượt mốc
Could not load results|Chưa tải được kết quả
Runner-up|Á quân
Semifinal|Bán kết
Quarterfinal|Tứ kết
Bronze medal|Huy chương đồng
Withdrawn|Rút lui
Use|Dùng
Titles|Danh hiệu
Road|Hành trình
Quick Match|Đấu nhanh
Choose one player to keep using for your career.|Hãy chọn một tuyển thủ để gắn bó trong suốt sự nghiệp.
Offline Career|Sự nghiệp ngoại tuyến
Your player|Tuyển thủ của bạn
Next opponent|Đối thủ tiếp theo
Player name|Tên tuyển thủ
Men|Nam
Women|Nữ
Right-handed|Tay phải
Left-handed|Tay trái
Look|Diện mạo
Begin career|Bắt đầu sự nghiệp
Choose nation|Chọn quốc gia
Search country|Tìm quốc gia
No country found|Không tìm thấy quốc gia
Asia|Châu Á
Europe|Châu Âu
Americas|Châu Mỹ
Oceania|Châu Đại Dương
Africa|Châu Phi
Create player|Tạo tuyển thủ
New player|Tuyển thủ mới
Nation|Quốc gia
Division|Nội dung
Racket hand|Tay cầm vợt
Right|Phải
Left|Trái
World rank|Hạng thế giới
Purse|Tiền
Milestones|Cột mốc
Enter a name to begin|Nhập tên để bắt đầu
Full|Cả cây
Front|Mặt trước
Side|Cạnh bên
Head|Đầu vợt
Throat|Cổ vợt
Grip|Cán vợt
Smash speed|Tốc độ đập
Late control|Kiểm soát
Attacking|Tấn công
Precise|Chính xác
Already owned|Đã có
Stop turning|Dừng tự xoay
Turn by itself|Tự xoay
owned|đang có
All gear|Tất cả
Basic|Phổ thông
Advanced|Nâng cao
Premium|Cao cấp
Ultra premium|Siêu cao cấp
Zoom in|Phóng to
Zoom out|Thu nhỏ
Reset view|Về ban đầu
Drag to rotate|Kéo để xoay
Full body|Toàn thân
Close-up|Cận cảnh
Start at world no. 500 with $100 and a borrowed racket. Earn a national shirt and fight for the top spot.|Khởi đầu ở hạng 500 thế giới với 100 đô và một cây vợt mượn. Giành suất lên tuyển và chinh phục ngôi số một.
Continue|Tiếp tục
Retry|Thử lại
Unable to save|Không thể lưu
Cannot load energy bottles.|Không tải được số bình năng lượng.
Bottle count could not be saved.|Không lưu được số bình năng lượng.
You win|Bạn thắng
You lose|Bạn thua
You win the set|Bạn thắng ván
Opponent wins set|Đối thủ thắng ván
Play again|Đấu lại
Continue career|Tiếp tục sự nghiệp
Up next|Tiếp theo
Save failed|Lưu thất bại
Week complete|Hoàn thành tuần
Drill complete|Hoàn thành bài tập
Keep practicing|Tiếp tục luyện tập
Paused|Tạm dừng
on target|trúng đích
of 5 played|/ 5 lượt
Retry save|Lưu lại
Resume|Tiếp tục
Try again|Thử lại
Back to competition|Về màn hình thi đấu
Back to career|Về sự nghiệp
Back to drills|Về bài tập
Match finished|Kết thúc trận
Retry before closing.|Thử lại trước khi đóng.
Save & exit|Lưu và thoát
Main menu|Menu chính
Play as|Chọn vai
Woman|Nữ
Man|Nam
Sound effects|Hiệu ứng âm thanh
Drag to rotate|Kéo để xoay
Clear|Phông
Drop|Bỏ nhỏ
Smash|Đập
Drive|Tạt
Trickshot|Đánh lừa
Normal|Vừa
Hard|Khó
Pro|Cao thủ
Expert|Bậc thầy
Set|Ván
Not played|Chưa đấu
Your pair|Đội bạn
You|Bạn
Rivals|Đối thủ
Opponent|Đối thủ
Serving|Giao cầu
Your shot|Lượt bạn
Partner|Đồng đội
Mute sound|Tắt âm
Enable sound|Bật âm
Pause|Tạm dừng
Aim left|Nhắm trái
Aim right|Nhắm phải
Smash now|Đập ngay
Short serve|Giao ngắn
Long serve|Giao dài
Short|Ngắn
Long|Dài
Double|Hai nhịp
Smash feint|Giả đập
Net|Lưới
Out|Ngoài
You score|Bạn ghi điểm
Opponent scores|Đối thủ ghi điểm
Singles|Đánh đơn
Men’s|Đôi nam
Women’s|Đôi nữ
Mixed|Hỗn hợp
Doubles|Đánh đôi
Reflexes|Phản xạ
Start Match|Bắt đầu trận
Exhibition · offline|Giao hữu · ngoại tuyến
Match setup|Thiết lập trận
Your pair|Cặp của bạn
Guest|Khách
CPU|Máy
Max form|Phong độ tối đa
100 stamina|100 thể lực
Mythic gear|Trang bị thần thoại
Strengths|Điểm mạnh
Slow tempo|Nhịp chậm
Few smashes|Ít đập cầu
Quick feet|Chân nhanh
Punishes short lifts|Bắt lốp ngắn
Heavy smash|Đập mạnh
Few errors|Ít lỗi
Top speed|Tốc độ tối đa
No free points|Không cho điểm dễ
Serve|Giao cầu
Deep clear|Phông sâu
Hold Clear, then release before red. Land in the last 1.5 m.|Giữ Phông, thả trước khi chuyển đỏ. Đưa cầu vào 1,5 m cuối sân.
Net drop|Bỏ nhỏ sát lưới
Tap Drop to land inside the short service line.|Chạm Bỏ nhỏ để cầu rơi trước vạch giao cầu gần.
Overhead smash|Đập trên cao
Hold Smash as the shuttle rises. Hit high and land in court.|Giữ Đập khi cầu bay lên. Đón cầu trên cao và đánh vào sân.
Missed|Đánh hụt
Try|Lượt
On target|Trúng đích
Too short|Quá ngắn
Too deep|Quá sâu
hits|lần trúng
Hit now|Đánh ngay
Get ready|Chuẩn bị
Watch the landing|Quan sát điểm rơi
General info|Thông tin chung
Your rank|Hạng của bạn
Your level|Trình độ của bạn
Ranks|Hạng
Novice|Yếu
Intermediate|Trung bình
Skilled|Khá
Stake|Mức cược
Back to your room|Về phòng của bạn
Already passed|Đã vượt qua
Places to climb: {n}|Cần lên {n} hạng nữa
Find opponent|Tìm đối thủ
Daily gifts|Quà mỗi ngày
Day {n}|Ngày {n}
Days in a row|Số ngày liên tiếp
Today's tasks|Nhiệm vụ hôm nay
Play an event match|Đánh một trận giải
Win an event match|Thắng một trận giải
Play a mini game|Chơi một mini game
All three|Xong cả ba
Mini games|Mini game
{n} games, prizes every day|{n} trò chơi, thưởng mỗi ngày
Free spin waiting|Có lượt quay miễn phí
Lucky wheel|Vòng quay may mắn
One free spin today|Hôm nay có 1 lượt miễn phí
One free spin a day|Mỗi ngày một lượt miễn phí
Spin again tomorrow|Mai quay tiếp nhé
Every slice has the same chance.|Mọi ô có cơ hội trúng như nhau.
You won|Bạn trúng
Hit the target|Đánh cầu trúng đích
Land it in the ring|Đưa cầu vào vòng tròn
Smash power|Đập cầu tốc độ
Smash into the gap|Đập vào chỗ trống
Fastest|Nhanh nhất
Winners|Ăn điểm
Smash defence|Đỡ đập
Return 18 smashes|Đỡ 18 cú đập
A new storm tomorrow|Mai lại có cơn mưa đập mới
Not one got through!|Không lọt quả nào!
Returned|Đỡ được
Perfect|Hoàn hảo
Longest streak|Chuỗi dài nhất
Gear pairs|Lật thẻ dụng cụ
Remember where they lie|Nhớ vị trí từng cặp
Remember the cards!|Ghi nhớ các thẻ!
Watch them move!|Nhìn thẻ đổi chỗ!
One round a day|Mỗi ngày một lượt
A new round tomorrow|Mai có lượt mới
Each pair: +$1|Mỗi cặp đúng +$1
{n} turns left|Còn {n} lần mở
Time's up!|Hết giờ!
Game over|Game over
Best today|Cao nhất hôm nay
Beat today's best to earn up to {n} more|Vượt điểm hôm nay để nhận thêm tối đa {n}
Today's prize is all yours. Play for fun!|Bạn đã nhận trọn thưởng hôm nay. Chơi cho vui nhé!
Play for fun|Chơi cho vui
Back tomorrow|Mai chơi tiếp
Three new shots tomorrow|Mai có thêm 3 cú đánh mới
Play round|Vào chơi
Watch an ad|Xem quảng cáo
Coming soon|Sắp có
Take gifts|Nhận quà
Received|Đã nhận
In an event match, tap the bottle button to drink. It also lifts every rally until the set ends.|Vào trận giải, bấm nút chai nước để uống. Uống xong còn khỏe hơn ở mỗi pha cầu đến hết ván.
All taken. Come back tomorrow!|Đã nhận hết. Mai quay lại nhé!
Taken|Đã nhận
Next round|Chơi tiếp
Your best|Kỷ lục
New record!|Kỷ lục mới!
New top speed!|Tốc độ kỷ lục mới!
Round over|Kết thúc lượt
You earned|Bạn nhận được
Online play is coming soon. No money was taken.|Chế độ online sắp có. Bạn chưa bị trừ tiền.
Online  ·  Men's singles|Online  ·  Đơn nam
Online  ·  Women's singles|Online  ·  Đơn nữ
Owned gear|Vật phẩm sở hữu
Friends|Bạn bè
Match times|Thời gian
No match timed yet|Chưa có trận nào được tính giờ
The clock starts with the first serve of your next match.|Đồng hồ chạy từ cú phát cầu đầu tiên của trận tới.
Average match|Trung bình mỗi trận
Average set|Trung bình mỗi hiệp
Tournaments|Giải đấu
Longest|Dài nhất
Shortest|Ngắn nhất
Time on court|Tổng thời gian
Latest matches|Các trận gần đây
Match won|Thắng
Match lost|Thua
Age|Tuổi
Won – lost|Thắng – thua
Prize money|Tiền thưởng
Latest results|Kết quả gần đây
No tournament played yet|Chưa đấu giải nào
You own nothing of this kind yet|Bạn chưa có món nào loại này
In your bag|Có trong túi
Stamina counts|Vẫn tính thể lực
After the event|Đổi sau giải
No friends connected yet|Chưa kết bạn với ai
Your friends will show here once online play opens.|Bạn bè sẽ hiện ở đây khi chế độ online mở.
Add friend  ·  Coming soon|Thêm bạn  ·  Sắp có
Offline|Ngoại tuyến
Nationality|Quốc tịch
Height|Chiều cao
World rank|Hạng thế giới
Career best|Hạng cao nhất
Points|Điểm
Racket hand|Tay thuận
Rating|Trình độ
Rally energy|Năng lượng pha cầu
Fitness|Thể lực
Power|Sức mạnh
Aim|Nhắm
Energy|Năng lượng
Style|Lối chơi
Speed|Tốc độ
Reaction|Phản xạ
Block delay|Độ trễ đỡ đập
Accuracy|Độ chính xác
Your record|Bạn thắng – thua
Profile|Hồ sơ
Match plan|Chiến thuật
Vary your smash direction and cover the block.|Đổi hướng đập và sẵn sàng đón cú chặn lưới.
Serve deep and take away the early drive.|Giao sâu để hạn chế cú tạt sớm.
Keep lifts deep. Block the smash across court.|Vớt sâu cuối sân. Chặn chéo sân khi đỡ đập.
Avoid tight net exchanges. Push to both rear corners.|Hạn chế đấu lưới. Ép cầu về hai góc cuối sân.
Wait for contact before committing to a side.|Đợi đối thủ chạm cầu rồi mới chọn hướng di chuyển.
Move them diagonally before attacking.|Kéo đối thủ di chuyển chéo sân trước khi tấn công.
Draw them forward with a short drop.|Dùng cú bỏ nhỏ để kéo đối thủ lên lưới.
Change pace and probe the backhand corner.|Đổi nhịp và thử đánh vào góc trái tay.
Counter|Phản công
Striker|Tấn công
Retriever|Phòng thủ bền bỉ
Rush|Đánh nhanh
Sculptor|Kiểm soát lưới
Anchor|Trụ cuối sân
AllRound|Toàn diện
All-round|Toàn diện
Deceiver|Biến hóa
Scouted|Đã bắt bài
Order of play|Lịch thi đấu
Draw|Sơ đồ giải
Groups|Bảng đấu
Group|Bảng
Group F|Bảng F
Qualifier|Vòng loại
Bronze match|Tranh giải ba
Final|Chung kết
Semi-final|Bán kết
Quarter-final|Tứ kết
Round of|Vòng
Draw opens after entry|Sơ đồ sẽ có sau khi đăng ký
Group stage before knockout|Đấu bảng trước vòng loại trực tiếp
Tournament archive|Lịch sử giải đấu
Titles conquered|Danh hiệu đã chinh phục
View draw|Sơ đồ giải
Next four weeks|Bốn tuần tới
Week|Tuần
week|tuần
Year|Năm
year|năm
Work|Làm thêm
Train|Tập luyện
Rest|Nghỉ
A match|Mỗi trận
between rounds|giữa các vòng
after the event|sau giải
Not yet|Để sau
A string snaps in the warm-up hall. The draw locks in an hour.|Vợt đứt dây khi khởi động. Còn một giờ trước khi chốt danh sách.
Nothing you own is damaged.|Trang bị của bạn vẫn nguyên vẹn.
Change racket first|Đổi vợt trước
Borrow one with the same balance|Mượn vợt có cùng điểm cân bằng
The delay leaves time for one thing before the draw.|Tàu trễ. Bạn chỉ kịp làm một việc trước khi bốc thăm.
Sleep|Ngủ
Watch the top seed on tape|Xem băng hạt giống số một
Skip to|Tua tới
weeks away|tuần nữa
The tour plays on while you are away. Your ranking points are protected and you arrive fully rested.|Các giải vẫn diễn ra. Điểm xếp hạng được bảo lưu, bạn sẽ hồi đầy thể lực.
You earn no money or points in those weeks. When you arrive you enter the event and go straight to your first match.|Bạn không nhận tiền hay điểm trong các tuần đã tua. Khi đến nơi, bạn sẽ vào thẳng trận đầu tiên.
Cancel|Hủy
Play the weeks instead|Chơi từng tuần
Skip & play|Tua và đấu
Travelling to|Đang đến
Arrived at|Đã tới
Plan next cycle|Lập kế hoạch mùa tới
Simulate|Mô phỏng
weeks to|tuần tới
Your agent enters the best open tournament each week for ranking points, rests below 50 Fitness and works when nothing is open.|Mỗi tuần, quản lý chọn giải tốt nhất để tích điểm, cho bạn nghỉ nếu thể lực dưới 50 và làm thêm khi không có giải.
Matches are simulated from your level and still cost Fitness. They earn no spin tickets.|Trận mô phỏng dựa theo cấp độ, vẫn tốn thể lực và không có vé quay.
events are left for you to play.|sẽ để bạn tự thi đấu.
Stops at that week, when cash drops below|Dừng ở tuần đó, khi số dư dưới
or when you press Stop.|hoặc khi bạn nhấn Dừng.
Start|Bắt đầu
Starting|Đang bắt đầu
To|Tới
Stopping after this event|Dừng sau giải này
Stop|Dừng
complete|hoàn thành
Stopped. Cash is below|Đã dừng. Số dư dưới
Stopped in week|Dừng ở tuần
Racket|Vợt
Shoes|Giày
Kit|Trang phục
Accessory|Phụ kiện
Drink|Nước tăng lực
National shirt|Áo tuyển
Appearance only. Equipped bonuses stay active.|Chỉ đổi ngoại hình. Vẫn giữ chỉ số cộng thêm.
Race|Đua điểm
pts|điểm
Career journal|Nhật ký sự nghiệp
Recent activity|Hoạt động gần đây
Your first tournament awaits.|Giải đấu đầu tiên đang chờ bạn.
Court six key|Chìa khóa sân số sáu
Return ticket|Vé khứ hồi
Scout’s notes|Ghi chú của tuyển trạch viên
Trials invitation|Thư mời tuyển chọn
National shirt & passport|Áo tuyển và hộ chiếu
The misspelled sign|Tấm biển sai tên
Volunteer’s tally sheet|Phiếu đếm cầu
Spare grip|Quấn cán dự phòng
Qualifier wristband|Vòng tay vòng loại
Team photo|Ảnh đội tuyển
Practice racket|Vợt tập
Team bench towel|Khăn đội tuyển
Four-week planner|Lịch bốn tuần
Rival’s notebook|Sổ tay đối thủ
Cut-line clipping|Mẩu báo chốt suất
Late train ticket|Vé tàu muộn
White jacket|Áo khoác trắng
Floodlight pass|Thẻ vào sân đêm
Games medal|Huy chương đại hội
Crown trophy|Cúp vương miện
Framed draw sheet|Sơ đồ lồng khung
Tuesday bus video|Video xe buýt thứ Ba
The key, handed on|Trao lại chìa khóa
Act|Chặng
Empty frame|Khung trống
Chapter|Mốc
Open kit|Mở trang phục
Found along the way|Kỷ vật hành trình
Lucky spin|Vòng quay may mắn
Tier|Bậc
No tickets|Hết vé
Spin|Quay
1 ticket|1 vé
Claimed|Đã nhận
Close|Đóng
played|lượt
Goal|Mục tiêu
of 5|/ 5
Court|Sân
Free training|Tập tự do
Weekly training|Tập hằng tuần
First Night|Đêm đầu tiên
Finish five feeds to spend one week. Each week adds Stamina, and it never fades. Paused drills expire at the end of this week.|Đánh đủ 5 lượt cầu là tập xong một tuần. Mỗi tuần tập tăng Thể lực và không bao giờ giảm. Bài tập đang dở sẽ hết hạn vào cuối tuần này.
Finish five feeds to spend one week on your free court, which doubles the gain. Each week adds Stamina, and it never fades. Paused drills expire at the end of this week.|Đánh đủ 5 lượt cầu là tập xong một tuần, và sân miễn phí của bạn nhân đôi phần tăng. Mỗi tuần tập tăng Thể lực và không bao giờ giảm. Bài tập đang dở sẽ hết hạn vào cuối tuần này.
Finish five feeds to spend one week|Hoàn tất 5 lượt cầu trong một tuần
 on your free court, which doubles the gain| trên sân miễn phí, nhận gấp đôi
. Resilience makes your energy drain more slowly in every rally, and it never fades. Paused drills expire at the end of this week.|. Độ dẻo dai giúp thể lực tụt chậm hơn trong mỗi pha cầu và không bao giờ giảm. Bài tập tạm dừng sẽ hết hạn vào cuối tuần.
All drills mastered. Citrus Boost added to your locker.|Đã hoàn thành mọi bài tập. Citrus Boost đã vào tủ đồ.
Master all three for a Citrus Boost. Training costs no weeks or fitness.|Hoàn thành cả ba bài để nhận Citrus Boost. Tập tự do không tốn tuần.
Skip training|Bỏ qua tập luyện
Resilience|Độ dẻo dai
Start training|Vào tập luyện
Event level|Cấp giải
Entry fee|Lệ phí
FREE COURT ×2|SÂN MIỄN PHÍ ×2
Finish the drill|Hoàn thành bài tập
Resilience at maximum|Độ dẻo dai đã tối đa
Stamina|Thể lực
Stamina: the least energy every rally starts with. Better kit raises it.|Thể lực: năng lượng tối thiểu khi bắt đầu mỗi pha cầu. Quần áo càng xịn càng cao.
Match energy|Thể lực trận
Style only|Chỉ trang trí
MEN'S SINGLES|ĐƠN NAM
WOMEN'S SINGLES|ĐƠN NỮ
Rally energy|Thể lực trong pha cầu
Resilience: how slowly your energy drains in a rally. Train each week to raise it.|Độ dẻo dai: thể lực tụt chậm hay nhanh trong pha cầu. Tập mỗi tuần để tăng.
Train this week|Tập tuần này
free court|sân miễn phí
WORLD|THẾ GIỚI
pts to|điểm lên
World No. 1. Best 10 results in the last 52 weeks.|Số 1 thế giới. Tính 10 kết quả tốt nhất trong 52 tuần.
Points needed to pass the player ranked one place above you. Best 10 results in the last 52 weeks.|Số điểm cần để vượt người xếp ngay trên bạn. Tính 10 kết quả tốt nhất trong 52 tuần.
required|cần có
Best 10 results in the last 52 weeks|10 kết quả tốt nhất trong 52 tuần gần nhất
Reach top|Vào tốp
No open event before the cut. Defend your points next window.|Không còn giải trước hạn chốt. Hãy bảo vệ điểm ở đợt sau.
Points still in reach|Điểm còn có thể giành
Equip|Trang bị
Buy & equip|Mua và trang bị
Gear and entry|Trang bị và phí dự giải
short. Work at the club for +$35.|còn thiếu. Làm thêm ở CLB để nhận 35 đô.
Head to head|Đối đầu
They remember your last match|Đối thủ nhớ trận gần nhất
You studied them on tape. Their|Bạn đã xem băng. Lối chơi
pattern holds no surprise.|không còn bất ngờ.
Before the last group match|Trước trận cuối vòng bảng
Club|Câu lạc bộ
District|Cấp quận
Province|Cấp tỉnh
National|Quốc gia
Trials|Tuyển chọn
They return down the middle. Push deep, then play a drop.|Đối thủ trả cầu giữa sân. Ép sâu rồi bỏ nhỏ.
Expect a drive off a short serve. Mix in a long serve.|Đối thủ hay tạt khi bạn giao ngắn. Xen kẽ giao dài.
Cover your|Bọc lót góc
backhand corner. Switch your returns from one side to the other.|trái tay. Luân phiên trả cầu sang hai biên.
Win the first two rounds to earn a place at trials.|Thắng hai vòng đầu để giành suất tuyển chọn.
Finish in the top two of your group to earn the national shirt.|Vào tốp hai của bảng để giành áo tuyển.
Saved score|Tỉ số đã lưu
Play match|Vào trận
Continue match|Tiếp tục trận
Top two advance|Hai vị trí đầu đi tiếp
Withdraw from|Rút khỏi
You leave before your first match. The fee is not refunded and nothing is paid.|Bạn rút trước trận đầu, không được hoàn phí hay nhận thưởng.
The fee is not refunded. You keep the last completed round, at most the round of 32 share, and this cannot complete a chapter.|Không hoàn phí. Bạn được thưởng theo vòng đã xong, tối đa bằng vòng 32 và không thể hoàn thành mốc.
Withdraw|Rút lui
wins to the title|trận thắng nữa để vô địch
Endless Tour|Hành trình vô tận
milestones complete|cột mốc đã qua
The key has a new keeper. Every chapter is complete. Your locker, titles and ranking carry on.|Chìa khóa đã có chủ mới. Bạn đã hoàn thành mọi chương, vẫn giữ tủ đồ, danh hiệu và thứ hạng.
Weeks at #1|Số tuần giữ ngôi đầu
Next|Tiếp theo
No|Không còn
event is left this season. Skip ahead or play other events for points.|trong mùa này. Tua tiếp hoặc đấu giải khác để tích điểm.
Road map|Bản đồ hành trình
milestones|cột mốc
drills|bài tập
Skip to the next chapter event|Tua tới giải của chương tiếp theo
Rematch Night|Đêm tái đấu
Free|Miễn phí
World|Thế giới
Lv.|Cấp
Spend one week|Hoạt động trong tuần
Free court|Sân miễn phí
Crowd noise|Âm thanh khán đài
Applause and sighs in career matches|Tiếng vỗ tay và tiếc nuối trong trận đấu
Tickets|Vé
more matches for a ticket|trận nữa để nhận vé
Spin wheel|Quay thưởng
Last points lost|Các điểm vừa thua
Recovery|Phục hồi
Entries|Suất
Winner|Vô địch
Fee|Phí
Gear|Trang bị
Enter|Đăng ký
Already entered this week|Đã đăng ký tuần này
Match in progress|Đang thi đấu
Equipped|Đã trang bị
Buy|Mua
Lights Out|Tắt đèn
One hour before the hall closes|Một giờ trước khi đóng cửa
Going Alone|Độc hành
The first passport stamps|Những con dấu đầu tiên
The Calendar|Lịch trình
Every week has a price|Cái giá của mỗi tuần
The Last Light|Ánh đèn cuối
Four arenas and one key|Bốn đấu trường và một chìa khóa
Win the title|Vô địch
Reach the final|Vào chung kết
Reach the semi-final|Vào bán kết
Reach the quarter-final|Vào tứ kết
Win a medal|Giành huy chương
Reach world #1|Lên số một thế giới
Hold #1 for 13 weeks|Giữ ngôi đầu 13 tuần
Whole road|Toàn bộ
Pro Tour|Pro Tour
Legend collection|Bộ sưu tập huyền thoại
Super Grand Slam|Super Grand Slam
LEGEND  ·  Super Grand Slam Champion|HUYỀN THOẠI  ·  Nhà vô địch Super Grand Slam
Local circuit|Địa phương
Club Cup to Metro Cup|Từ Cúp CLB tới Cúp Đô thị
Junior nationals|Trẻ quốc gia
Club Nationals to Junior U19|Từ Giải CLB Toàn quốc tới Giải Trẻ U19
National elite|Quốc gia
National Open and Games|Giải Quốc gia Mở rộng và Đại hội
Rookie Cup to Challenger 200|Từ Cúp Tân binh tới Challenger 200
Open 100 to the World Games|Từ Open 100 tới Đại hội Thế giới
Local|Địa phương
National junior|Trẻ quốc gia
Intercontinental|Liên lục địa
Won|Đã vô địch
You won this title|Bạn đã vô địch giải này
Win the title to unlock milestone|Vô địch để mở khóa cột mốc
Win the title to finish the road|Vô địch để hoàn thành hành trình
Milestone bonus|Thưởng cột mốc
Go to registration|Tới đăng ký
Win the earlier milestones first|Hãy vượt các cột mốc trước
Locked|Chưa mở
Weeks|Tuần
Cleared|Đã qua
Now|Hiện tại
Bonus|Thưởng
Rival style|Lối chơi đối thủ
Cleared in week|Hoàn thành ở tuần
Tournaments this year|Giải trong năm
No event at this tier in your region this year.|Năm nay khu vực của bạn không có giải ở cấp này.
Open calendar|Mở lịch
Finish chapter 22, then top the ranking at a weekly update.|Vượt qua mốc 22 và dẫn đầu khi cập nhật bảng xếp hạng tuần.
Hold world #1 for 13 straight weekly updates.|Giữ hạng nhất thế giới 13 tuần liên tiếp.
Played|Đã đấu
Open now|Đang mở
Career road|Hành trình sự nghiệp
Training at maximum|Tập luyện đã tối đa
Stamina: the energy every rally starts with and how slowly it drains. Raise it with a better kit and weekly training.|Thể lực: năng lượng đầu mỗi pha cầu và tốc độ tụt trong pha. Tăng bằng quần áo tốt hơn và tập luyện hằng tuần.
. Each week adds Stamina, and it never fades. Paused drills expire at the end of this week.|. Mỗi tuần tập cộng Thể lực và không bao giờ giảm. Bài tập tạm dừng sẽ hết hạn vào cuối tuần.
Work at the club  +$35|Làm thêm ở CLB  +$35
Buy a racket|Mua vợt
Buy racket|Mua vợt
Buy kit|Mua trang phục
Chest|Ngực áo
Rear|Mặt sau
Sleeve|Tay áo
Shorts|Quần
Outfit|Cả bộ
Energy drain|Tụt sức
JADE MARBLE|CẨM THẠCH
TWO FACES|HAI MẶT
BLADE CUTS|VẾT CHÉM
MELTING ICE|BĂNG TAN
LIVING LAVA|DUNG NHAM
NIGHT SKY|TRỜI SAO
RING OF LIGHT|VÒNG SÁNG
TOTAL ECLIPSE|NHẬT THỰC
CLUB SHIRT|ÁO CÂU LẠC BỘ
CLUB SHOES|GIÀY CÂU LẠC BỘ
Footwork|Bộ chân
Pair|Cả đôi
Toe|Mũi giày
Heel|Gót giày
From above|Nhìn từ trên
Sole|Đế giày
Buy shoes|Mua giày
Laces|Dây buộc
Dials|Núm vặn
Main colour|Màu chủ đạo
Change colour|Đổi màu
Colour|Màu sắc
Original|Nguyên bản
Ruby|Đỏ ruby
Amber|Cam
Gold|Vàng kim
Lime|Xanh chanh
Emerald|Lục bảo
Teal|Ngọc lam
Sky|Xanh trời
Royal|Xanh hoàng gia
Violet|Tím
Pink|Hồng
Graphite|Than chì
Lid open|Mở nắp
Lid closed|Đóng nắp
Buy a kit|Mua quần áo
Only the champion is paid. Enter again to replay the event from the first round.|Chỉ nhà vô địch mới nhận thưởng. Đăng ký lại để đánh lại giải từ vòng đầu.
More events in the Calendar|Xem thêm giải trong Lịch đấu
Nothing is paid and the fee is not refunded. The event stays open: enter again any time and play it from the first round.|Không nhận thưởng và không hoàn lệ phí. Giải vẫn mở: đăng ký lại bất cứ lúc nào và đánh lại từ vòng đầu.
Badminton Career|Badminton Career
Current form|Phong độ
Attack|Tấn công
Live|Đang đấu
Group stage|Vòng bảng
Main draw|Vòng chính
Champion|Nhà vô địch
Cast in gold|Đúc bằng vàng
Cast in silver|Đúc bằng bạc
Cast in bronze|Đúc bằng đồng
Bronze and gold|Đồng và vàng
Silver and gold|Bạc và vàng
Platinum and gold|Bạch kim và vàng
Black steel and platinum|Thép đen và bạch kim
Black steel and gold|Thép đen và vàng
Swipe to explore|Kéo để xem các nhánh
Drag to explore|Kéo để xem các nhánh
Team score|Tỉ số đồng đội
Set scores|Tỉ số từng ván
QF|Tứ kết
SF|Bán kết
QUAL|Vòng loại
WD|Rút lui
National team|Đội tuyển
Kit locked|Trang phục đang khóa
National shirt on|Đã mặc áo tuyển
Club colours restored|Đã mặc lại màu áo câu lạc bộ
Rest before training|Nghỉ trước khi tập
Invalid practice attempt|Lượt tập không hợp lệ
Reopen your profile|Vui lòng mở lại hồ sơ
Practice progress changed|Tiến độ tập đã thay đổi
Training|Tập luyện
Practice reward|Thưởng tập luyện
Match|Trận đấu
Complete chapter|Vượt qua mốc
Reach level|Đạt cấp
Missed qualifying cut|Không đủ điều kiện dự giải
racket|vợt
shoes|giày
kit|trang phục
accessory|phụ kiện
tier|bậc
needed|cần có
Need|Cần
Top 8 in Race needed|Cần vào tốp 8 đua điểm
Save changed. Please reopen your profile.|Bản lưu đã thay đổi. Vui lòng mở lại hồ sơ.
Still missing|Còn thiếu
Money left|Còn lại
Good up to milestone|Dự được tới mốc
Buy and equip|Mua và dùng ngay
You have|Bạn có
Got it|Đã hiểu
Price: low to high|Giá: thấp đến cao
Price: high to low|Giá: cao đến thấp
Low price|Giá thấp
High price|Giá cao
Most power|Sức mạnh cao nhất
Most accuracy|Chính xác cao nhất
Every style|Mọi lối chơi
Affordable|Đủ tiền mua
Nothing here fits your money yet|Chưa có món nào vừa túi tiền
Nothing matches these filters|Không có món nào hợp bộ lọc
Clear filters|Xóa bộ lọc
On the body|Đeo trên người
Bags|Túi & balo
Courtside|Đồ dùng bên sân
Light boost|Hồi nhẹ
Strong boost|Hồi mạnh
Top boost|Hồi cực mạnh
Owned|Đang có
Taste|Hương vị
Slim can|Lon cao
Squeeze bottle|Bình bóp
Drink pouch|Túi nước
Energy shot|Chai cô đặc
Aluminium bottle|Chai nhôm
Twist bottle|Chai xoắn
Lime and lemon|Chanh vàng xanh
Fresh mint|Bạc hà tươi
Wild berries|Dâu rừng
Hot ginger|Gừng cay
Ice and blue citrus|Cam xanh mát lạnh
Chilli and orange|Cam ớt
Not now|Để sau
Racket needed|Cần vợt
or better|trở lên
Cannot use this item|Không thể dùng vật phẩm này
Used|Đã dùng
Insufficient funds|Không đủ tiền
Purchase|Mua hàng
Duplicate|Trùng vật phẩm
Finish the tournament first|Hãy hoàn thành giải trước
Qualified for|Đủ điều kiện dự
Missed the|Không đạt chuẩn
cut|khi chốt suất
Milestone|Cột mốc
World #1 at the weekly update|Đứng đầu bảng xếp hạng tuần
13 weeks at world #1|13 tuần số một thế giới
Entered|Đã đăng ký
Not eligible|Không đủ điều kiện
Knockout|Loại trực tiếp
Entry|Đăng ký
Before the draw|Trước khi bốc thăm
Watched the tape of the top seed on the late train.|Đã xem băng hạt giống số một trên chuyến tàu muộn.
Slept on the late train.|Đã ngủ trên chuyến tàu muộn.
A string broke in warm-up. Borrowed a racket with the same balance.|Đứt dây khi khởi động. Đã mượn vợt cùng điểm cân bằng.
Bronze|Huy chương đồng
Simulated match|Trận mô phỏng
Revenge on|Phục thù trước
Tape of the net player|Băng hình tay vợt chuyên đánh lưới
Match review|Phân tích trận
Team|Đội
Counter-attack report|Báo cáo phản công
stays on court with you after the Trials.|ở lại sân cùng bạn sau vòng tuyển chọn.
Their note: you won the rallies you started. Start more of them.|Lời khuyên của họ là bạn thắng khi chủ động, hãy giành thế chủ động thường xuyên hơn.
Their note on your last lost points:|Nhận xét về những điểm bạn vừa thua
Recover to the centre before their reply, then attack the second shot.|Trở về giữa sân trước khi đối thủ trả cầu, sau đó tấn công ở cú tiếp theo.
Withdrew|Đã rút
No tournament to leave|Không có giải để rút
The team needs you until the tie is over|Đội cần bạn tới khi kết thúc lượt đấu
Prize|Tiền thưởng
Keepsake|Kỷ vật
Lose|Thua
Win|Thắng
Through|Đi tiếp
Through if|Đi tiếp nếu
beats|thắng
Depends on set and point difference|Tùy hiệu số ván và điểm
You are Lv|Bạn đang ở cấp
Games places go to the top 16 at the cut. You are|Suất đại hội dành cho tốp 16 khi chốt danh sách. Hạng của bạn
Games places are fixed at week 26 of a Games year from the world ranking: top 16, at most two per nation. You are|Đại hội chốt suất tuần 26 trong năm tổ chức, lấy tốp 16 thế giới và tối đa hai người mỗi nước. Hạng của bạn
Top|Tốp
You are|Bạn đang ở hạng
before you play.|trước khi đấu.
Entry and travel cost|Phí đăng ký và đi lại
drops|hết hạn
matches|trận
in qualifying|ở vòng loại
Tournament|Giải đấu
Court six is yours for one training week. No Fitness cost.|Bạn được tập miễn phí một tuần ở sân sáu mà không tốn thể lực.
your next weekly training costs no Fitness.|buổi tập tuần sau không tốn thể lực.
Next draw|Lần bốc thăm tới
next year|năm sau
No open event|Không có giải mở
pts drop|điểm hết hạn
on your free court|tại sân miễn phí
and 8 Fitness|và tiêu hao 8 thể lực
at|tại
left|trái
right|phải
middle|giữa
into the net|vào lưới
wide|ra ngoài biên
long|quá dài
Missed swing against|Đánh hụt khi đỡ
unreturned|không đỡ được
clear|phông
smash|đập
drive|tạt
drop|bỏ nhỏ
Starter|Khởi đầu
Common|Thường
Uncommon|Ít gặp
Rare|Hiếm
Elite|Tinh anh
Epic|Sử thi
Legendary|Huyền thoại
Mythic|Thần thoại
Immortal|Bất tử
Challenge|Thử thách
Continental|Châu lục
Crown|Vương miện
Finals|Chung kết mùa
Future|Triển vọng
Games|Đại hội
Nations|Đồng đội quốc gia
Series|Chuỗi giải
Ranking|Xếp hạng
vs|gặp
Sets won|Số ván thắng
you|bạn
opponent|đối thủ
Drink to restore 30 rally energy|Uống để hồi 30 năng lượng
bottles left|bình còn lại
MS|Đơn nam
WS|Đơn nữ
Eight Lights|Tám ngọn đèn
Spring Club Cup|Cúp CLB mùa Xuân
Summer Club Cup|Cúp CLB mùa Hè
Autumn Club Cup|Cúp CLB mùa Thu
Winter Club Cup|Cúp CLB mùa Đông
City Cup North|Cúp Thành phố phía Bắc
City Cup South|Cúp Thành phố phía Nam
City Cup East|Cúp Thành phố phía Đông
City Cup West|Cúp Thành phố phía Tây
Metro Cup|Cúp Đô thị
Metro Cup Autumn|Cúp Đô thị mùa Thu
Club Nationals|Giải CLB Toàn quốc
Junior U17 Cup|Giải Trẻ U17
Junior U19 Cup|Giải Trẻ U19
National Open|Giải Quốc gia Mở rộng
National Games|Đại hội Thể thao Toàn quốc
Thames Cup|Cúp Sông Thames
Shires Club League|Giải CLB Shires
Albion Open|Giải Mở rộng Albion
Lionheart Games|Đại hội Lionheart
Harbour Cup|Cúp Bến Cảng
Viking Club League|Giải CLB Viking
Nordlys Open|Giải Mở rộng Nordlys
Midsummer Games|Đại hội Giữa Hè
Seine Cup|Cúp Sông Seine
Hexagone Club League|Giải CLB Hexagone
Tricolore Open|Giải Mở rộng Tricolore
Riviera Games|Đại hội Riviera
Yangtze Cup|Cúp Trường Giang
Dragon Club League|Giải CLB Rồng
Jade Dragon Open|Giải Mở rộng Ngọc Long
Great Wall Games|Đại hội Vạn Lý
Sakura Cup|Cúp Hoa Anh Đào
Shogun Club League|Giải CLB Shogun
Rising Sun Open|Giải Mở rộng Mặt Trời Mọc
Fuji Games|Đại hội Phú Sĩ
Han River Cup|Cúp Sông Hàn
Taebaek Club League|Giải CLB Taebaek
Morning Calm Open|Giải Mở rộng Bình Minh
Halla Games|Đại hội Halla
Ganges Cup|Cúp Sông Hằng
Monsoon Club League|Giải CLB Gió Mùa
Peacock Open|Giải Mở rộng Chim Công
Himalaya Games|Đại hội Himalaya
Java Cup|Cúp Java
Garuda Club League|Giải CLB Garuda
Archipelago Open|Giải Mở rộng Quần Đảo
Nusantara Games|Đại hội Nusantara
Straits Cup|Cúp Eo Biển
Hibiscus Club League|Giải CLB Dâm Bụt
Tiger Open|Giải Mở rộng Mãnh Hổ
Rainforest Games|Đại hội Rừng Xanh
Chao Phraya Cup|Cúp Chao Phraya
Siam Club League|Giải CLB Xiêm
Golden Elephant Open|Giải Mở rộng Voi Vàng
Orchid Games|Đại hội Hoa Lan
Red River Cup|Cúp Sông Hồng
Mekong Club League|Giải CLB Mê Kông
Lotus Open|Giải Mở rộng Hoa Sen
Lac Hong Games|Đại hội Lạc Hồng
Southeast Asia Rookie Cup|Cúp Tân binh Đông Nam Á
East Asia Rookie Cup|Cúp Tân binh Đông Á
South Asia Rookie Cup|Cúp Tân binh Nam Á
Northern Europe Rookie Cup|Cúp Tân binh Bắc Âu
Western Europe Rookie Cup|Cúp Tân binh Tây Âu
Africa Rookie Cup|Cúp Tân binh châu Phi
North America Rookie Cup|Cúp Tân binh Bắc Mỹ
Oceania Rookie Cup|Cúp Tân binh châu Đại Dương
South Asia Challenger 100|Challenger 100 Nam Á
Northern Europe Challenger 100|Challenger 100 Bắc Âu
Western Europe Challenger 100|Challenger 100 Tây Âu
Africa Challenger 100|Challenger 100 châu Phi
North America Challenger 100|Challenger 100 Bắc Mỹ
Oceania Challenger 100|Challenger 100 châu Đại Dương
Western Europe Challenger 200|Challenger 200 Tây Âu
Africa Challenger 200|Challenger 200 châu Phi
North America Challenger 200|Challenger 200 Bắc Mỹ
Oceania Challenger 200|Challenger 200 châu Đại Dương
Central Asia Challenger 200|Challenger 200 Trung Á
Southern Europe Challenger 200|Challenger 200 Nam Âu
East Asia Open 100|Open 100 Đông Á
South Asia Open 100|Open 100 Nam Á
Northern Europe Open 100|Open 100 Bắc Âu
Western Europe Open 100|Open 100 Tây Âu
Africa Open 100|Open 100 châu Phi
North America Open 100|Open 100 Bắc Mỹ
Oceania Open 100|Open 100 châu Đại Dương
Central Asia Open 100|Open 100 Trung Á
Southeast Asia Open 300|Open 300 Đông Nam Á
East Asia Open 300|Open 300 Đông Á
South Asia Open 300|Open 300 Nam Á
Northern Europe Open 300|Open 300 Bắc Âu
Western Europe Open 300|Open 300 Tây Âu
Africa Open 300|Open 300 châu Phi
North America Open 300|Open 300 Bắc Mỹ
Oceania Open 300|Open 300 châu Đại Dương
Central Asia Open 300|Open 300 Trung Á
Southern Europe Open 300|Open 300 Nam Âu
Latin America Open 300|Open 300 Mỹ Latinh
Northern Europe Masters 500|Masters 500 Bắc Âu
Western Europe Masters 500|Masters 500 Tây Âu
Africa Masters 500|Masters 500 châu Phi
North America Masters 500|Masters 500 Bắc Mỹ
Oceania Masters 500|Masters 500 châu Đại Dương
Central Asia Masters 500|Masters 500 Trung Á
Southern Europe Masters 500|Masters 500 Nam Âu
Latin America Masters 500|Masters 500 Mỹ Latinh
West Asia Masters 500|Masters 500 Tây Á
Africa Masters 750|Masters 750 châu Phi
North America Masters 750|Masters 750 Bắc Mỹ
Oceania Masters 750|Masters 750 châu Đại Dương
Central Asia Masters 750|Masters 750 Trung Á
Southern Europe Masters 750|Masters 750 Nam Âu
Latin America Masters 750|Masters 750 Mỹ Latinh
Royal Classic 1000|Royal Classic 1000
Pacific Masters 1000|Masters 1000 Thái Bình Dương
Eastern Masters 1000|Masters 1000 phương Đông
Grand Masters 1000|Grand Masters 1000
Nordic Masters 1000|Masters 1000 Bắc Âu
Tour Finals|Chung kết Pro Tour
Asia Crown|Giải Vô địch châu Á
Asia Games|Đại hội châu Á
Europe Crown|Giải Vô địch châu Âu
Europe Games|Đại hội châu Âu
Africa Crown|Giải Vô địch châu Phi
Africa Games|Đại hội châu Phi
Americas Crown|Giải Vô địch châu Mỹ
Americas Games|Đại hội châu Mỹ
Oceania Crown|Giải Vô địch châu Đại Dương
Oceania Games|Đại hội châu Đại Dương
Intercontinental Cup|Cúp Liên lục địa
World Crown|Giải Vô địch Thế giới
World Games|Đại hội Thế giới
''';
