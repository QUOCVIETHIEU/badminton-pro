part of 'main.dart';

const _story = {
  "The Last Court": "Sân đấu cuối cùng",
  "A caretaker switches off every light except court six. Your borrowed shoes squeak before the first serve.":
      "Bác trông sân tắt hết đèn, chỉ chừa sân số sáu. Đôi giày mượn kêu ken két ngay trước cú giao đầu tiên.",
  "Keep the key. Tomorrow you open the hall.":
      "Giữ lấy chìa khóa. Ngày mai cháu mở cửa nhé.",
  "You have one more hour before closing. Use it.":
      "Còn một giờ mới đóng cửa. Tận dụng đi.",
  "Bus Fare": "Tiền xe",
  "Your doubles partner leaves a return ticket in your bag. The first seed attacks every short serve.":
      "Đồng đội đánh đôi để vé khứ hồi trong túi bạn. Hạt giống số một tấn công mọi cú giao ngắn.",
  "We can afford the ride home now.": "Giờ thì đủ tiền xe về rồi.",
  "I kept your seat. Tell me which serve went wrong.":
      "Tớ giữ chỗ cho cậu rồi. Kể xem cú giao nào bị bắt bài.",
  "The Long Corner": "Góc cuối sân",
  "A provincial scout circles your backhand corner on a paper draw.":
      "Trên sơ đồ thi đấu, một tuyển trạch viên của tỉnh khoanh tròn góc trái tay của bạn.",
  "She circled your name this time.": "Lần này cô ấy khoanh tên bạn.",
  "Start half a step deeper against that flick.":
      "Lùi nửa bước khi đón cú giao bất ngờ ấy.",
  "No Wild Card": "Không có suất đặc cách",
  "Your request for a direct selection is declined. The national draw arrives at midnight.":
      "Đề nghị đặc cách bị từ chối. Nửa đêm, sơ đồ giải quốc gia mới đến.",
  "You earned a trial on court.": "Bạn đã tự giành suất thử tuyển trên sân.",
  "You are still on the reserve list. There is another draw.":
      "Bạn vẫn ở danh sách dự bị. Còn một đợt bốc thăm nữa.",
  "One Red Shirt": "Một chiếc áo đỏ",
  "Eight players share two courts. Your roommate needs the same last spot.":
      "Tám người chia nhau hai sân. Bạn cùng phòng cũng cần suất cuối cùng ấy.",
  "Pack the red shirt. Leave the old one here for the next kid.":
      "Mang áo đỏ theo. Để áo cũ lại cho đàn em.",
  "Watch the replay with your roommate before you leave.":
      "Cùng bạn cùng phòng xem lại trận đấu trước khi đi.",
  "The Passport": "Hộ chiếu",
  "At the airport your name is misspelled on a sign. Nobody in this hall knows your game yet.":
      "Ở sân bay, tên bạn bị viết sai trên tấm biển. Chưa ai trong nhà thi đấu này biết lối chơi của bạn.",
  "The first points go in the book.": "Những điểm đầu tiên đã được ghi vào sổ.",
  "The return flight is paid for. Start again at home.":
      "Vé về đã thanh toán. Làm lại từ sân nhà.",
  "The Empty Stand": "Khán đài trống",
  "Your coach stays home. The front row is empty except for a volunteer counting shuttles.":
      "Huấn luyện viên ở nhà. Hàng ghế đầu chỉ có một tình nguyện viên đang đếm cầu.",
  "You found your own answers between sets.":
      "Bạn tự tìm ra lời giải giữa hai ván đấu.",
  "Write down the rally that made you rush.":
      "Ghi lại pha cầu khiến bạn mất bình tĩnh.",
  "Second Sunday": "Chủ nhật thứ hai",
  "Last year you were feeding shuttles here. This year a junior carries your bag.":
      "Năm ngoái bạn đứng phát cầu tập ở đây. Năm nay một đàn em xách túi giúp bạn.",
  "Give the junior your spare grip.": "Tặng đàn em cuộn quấn cán dự phòng đi.",
  "Keep the runner-up tag on your bag until you return.":
      "Cứ treo thẻ á quân trên túi cho tới ngày trở lại.",
  "Two Draws": "Hai lượt bốc thăm",
  "The qualifier finishes after dark. Your first main draw opponent had a day off.":
      "Vòng loại kết thúc khi trời đã tối. Đối thủ đầu tiên ở vòng chính có cả ngày để nghỉ.",
  "Now you know what two draws cost.":
      "Giờ bạn hiểu cái giá của việc phải đấu cả hai vòng.",
  "Take the recovery day. This is a long season.":
      "Nghỉ một ngày đi. Mùa giải còn dài.",
  "Home Crowd": "Khán giả nhà",
  "Flags in the stands remind you of the court you left. The defender wants thirty shots a point.":
      "Cờ trên khán đài gợi nhớ sân nhà. Đối thủ muốn kéo mỗi pha cầu tới ba mươi lần chạm.",
  "The team captain saved you a seat.": "Đội trưởng đã giữ chỗ cho bạn.",
  "Your badge is yours even after a loss.":
      "Thua một trận cũng không mất đi huy hiệu trên ngực áo.",
  "New Strings": "Dây vợt mới",
  "An early string break forces a change of rhythm in warmup.":
      "Dây đứt sớm khiến bạn phải đổi nhịp ngay khi khởi động.",
  "You trusted your hands again.": "Bạn lại tin vào đôi tay mình.",
  "Take the practice racket home. Learn the softer touch.":
      "Mang vợt tập về. Học cách chạm cầu mềm hơn.",
  "Five Matches": "Năm trận đấu",
  "Your old roommate is on the bench. For once you carry the same flag.":
      "Bạn cùng phòng ngày trước ngồi ở ghế dự bị. Lần này cả hai cùng khoác một màu cờ.",
  "Stay for the doubles. They stayed for you.":
      "Ở lại cổ vũ trận đôi. Họ đã ở lại vì bạn.",
  "Sit with the team until the last shuttle drops.":
      "Ngồi cùng đội cho đến khi quả cầu cuối cùng chạm đất.",
  "The Long Winter": "Mùa đông dài",
  "The schedule offers three cities in three weeks. Your legs say two.":
      "Lịch đấu có ba thành phố trong ba tuần. Đôi chân bạn chỉ chịu được hai.",
  "You left enough in the tank for Friday.":
      "Bạn đã để dành đủ sức cho thứ Sáu.",
  "Missing one event can save the next three.":
      "Bỏ một giải có thể cứu ba giải tiếp theo.",
  "The Tape Room": "Phòng xem băng",
  "A rival has logged every direction you chose on match point.":
      "Đối thủ ghi lại mọi hướng bạn chọn ở điểm quyết định.",
  "Now they need a new notebook.": "Giờ họ cần một cuốn sổ mới.",
  "The same return worked twice. The third time they were waiting.":
      "Cùng một cú trả cầu thành công hai lần. Lần thứ ba họ đã đón sẵn.",
  "No Qualifier": "Không có vòng loại",
  "The field closes at thirty-two. There is no second draw this week.":
      "Danh sách chốt ở 32 người. Tuần này không có lượt bốc thăm thứ hai.",
  "Your name belongs on that board.": "Tên bạn xứng đáng trên bảng đấu.",
  "Defend the points you can reach. Come back in the next window.":
      "Bảo vệ số điểm trong tầm tay. Trở lại ở đợt tiếp theo.",
  "The Last Train": "Chuyến tàu cuối",
  "A delayed train leaves one practice session. The net player across from you keeps every lift short.":
      "Tàu trễ, chỉ còn một buổi tập. Tay vợt chuyên đánh lưới bên kia khiến mọi cú vớt của bạn đều thiếu sâu.",
  "You found the length without forcing it.":
      "Bạn đã tìm đúng độ sâu mà không cần gồng tay.",
  "The first lift was short. The next one can be deep.":
      "Cú vớt đầu hơi ngắn. Cú sau vẫn có thể đi sâu.",
  "Four Arenas": "Bốn đấu trường",
  "The crowd counts down your serve. Across the net the returner hardly moves.":
      "Khán giả đếm ngược khi bạn giao cầu. Người nhận bên kia lưới gần như bất động.",
  "You made a quiet corner in a loud arena.":
      "Bạn tìm được góc tĩnh lặng giữa nhà thi đấu ồn ào.",
  "That noise will be familiar next time.":
      "Lần sau âm thanh ấy sẽ quen thuộc hơn.",
  "The White Jacket": "Áo khoác trắng",
  "The federation sends a jacket with no sponsor marks. Your first coach is in the upper tier.":
      "Liên đoàn gửi áo khoác không in tên nhà tài trợ. Người thầy đầu tiên ngồi ở tầng khán đài phía trên.",
  "You can see the whole hall from up here.":
      "Từ đây nhìn thấy cả nhà thi đấu.",
  "Keep the jacket. There is room for another year.":
      "Giữ áo nhé. Vẫn còn năm sau.",
  "Eight Lights": "Tám ngọn đèn",
  "You can lose on Tuesday and still win on Sunday. Every set counts in this group.":
      "Bạn có thể thua hôm thứ Ba mà vẫn vô địch Chủ nhật. Trong bảng này từng ván đều quan trọng.",
  "Two floodlights left. One more season to plan.":
      "Còn hai ngọn đèn. Thêm một mùa giải cần tính toán.",
  "Look at the set difference before blaming the last point.":
      "Nhìn hiệu số ván trước khi trách điểm cuối cùng.",
  "Four Years": "Bốn năm",
  "You recognise the volunteer from your first trip. This time she carries the medals.":
      "Bạn nhận ra tình nguyện viên từ chuyến đi đầu tiên. Lần này cô ấy mang huy chương.",
  "Send a picture to court six before the ceremony.":
      "Gửi ảnh về sân số sáu trước lễ trao giải.",
  "The next cycle starts with a choice. Rest or defend your points.":
      "Chu kỳ mới bắt đầu bằng một lựa chọn. Nghỉ ngơi hay bảo vệ điểm?",
  "Unfinished Business": "Việc còn dang dở",
  "An opponent from the tape room calls your favorite serve before you hit it.":
      "Đối thủ từ phòng xem băng đọc đúng cú giao sở trường trước khi bạn chạm cầu.",
  "Give them something new to remember.": "Cho họ một điều mới để nhớ.",
  "You do not owe the crowd another smash.":
      "Bạn không nợ khán giả thêm một cú đập nào.",
  "The Empty Frame": "Khung hình trống",
  "Your coach hangs an empty frame next to your first district pass.":
      "Thầy treo khung trống bên cạnh tấm thẻ dự giải quận đầu tiên của bạn.",
  "Put the draw sheet in it. Every name mattered.":
      "Đặt sơ đồ giải vào đó. Mỗi cái tên đều có ý nghĩa.",
  "Leave it empty. We have another season.":
      "Cứ để trống. Ta còn mùa giải sau.",
  "Tuesday Morning": "Sáng thứ Ba",
  "An old result expires overnight. You refresh the ranking from a seat on the first bus.":
      "Một kết quả cũ hết hạn trong đêm. Trên chuyến xe buýt đầu ngày, bạn tải lại bảng xếp hạng.",
  "World number one. The hall still opens at six.":
      "Số một thế giới. Nhà thi đấu vẫn mở lúc sáu giờ.",
  "Check which result drops next week before you enter.":
      "Trước khi đăng ký, xem tuần tới điểm nào sẽ hết hạn.",
  "The Key": "Chìa khóa",
  "The caretaker retires. A child asks how many trophies it takes to keep the key.":
      "Bác trông sân nghỉ hưu. Một đứa trẻ hỏi cần bao nhiêu chiếc cúp mới được giữ chìa khóa.",
  "Hand over the key. Keep playing if you want to.":
      "Trao lại chìa khóa. Cứ tiếp tục chơi nếu cháu muốn.",
  "The streak restarts. The work stays with you.":
      "Chuỗi tuần đứng đầu bắt đầu lại. Công sức của bạn vẫn còn.",
};
