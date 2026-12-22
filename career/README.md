# Rally Court · The Last Court

[Mở trang tra cứu offline](index.html) · Tải thư mục về máy rồi mở index.html trong trình duyệt. Trang này chứa cả dữ liệu tham chiếu, không đưa vào bản game phát hành.

**Từ chiếc chìa khóa sân số 6 đến ngôi số một.** Tài liệu sản xuất v1, ưu tiên offline trên iOS, Android và macOS. UI, tên hư cấu và thoại trong game dùng tiếng Anh. Đây là thiết kế mục tiêu. Bản Flutter đã có Career và SQLite trên macOS, Android và iOS. Xem [tiến độ và giới hạn hiện tại](PROGRESS.md).

| Muốn tra | Mở |
|---|---|
| Hành trình, cách đấu, điểm, điều kiện, thua và chơi tiếp | Tài liệu này |
| Toàn bộ 24 cảnh, mục tiêu, thoại thắng/thua, thưởng lần đầu | [Chapters](data/chapters.csv) |
| 107 giải, lịch, phí, vật phẩm, điều kiện từng giải | [Events](data/events.csv) |
| 94 sản phẩm, giá, chỉ số, hình dáng và bảng màu | [Items](data/items.csv) |
| 500 đối thủ hư cấu mỗi nội dung | [Opponents](data/opponents.csv) |
| 1.010 hồ sơ ngoài đời, tách khỏi bản phát hành | [Ranking 22/12/2026](reference/rank-2026-12-22.csv) |
| Tên giải ngoài đời tương ứng, nguồn, giới hạn | [Đối chiếu](reference/events.csv) · [Nguồn](reference/README.md) |
| Công thức gameplay, lưu & tiếp tục, phân việc AI | [Implementation](IMPLEMENTATION.md) · [SQLite](schema.sql) · [DB mẫu](catalog.sqlite) |

## Trải nghiệm đầu tiên

Máy quay lướt qua năm dãy đèn đã tắt. Người trông sân mở lại một dãy. Trên mặt ghế là vé xe buýt, một cây vợt quấn cán lần hai và chiếc chìa khóa có số 6. Không cần biết người chơi là ai trước khi tới đây. Họ chỉ có một giờ trước khi đóng cửa.

1. **New Career** → chọn tên, quốc gia, đơn nam hoặc đơn nữ, tay thuận, diện mạo. Xác nhận bảng khu vực trước khi bắt đầu. Quốc gia đổi cờ, đội tuyển, lịch khu vực và đối thủ nội địa. Không cộng chỉ số theo giới hoặc quốc tịch. Mỗi hồ sơ có một nội dung đơn, bảng 500 riêng. Quick Match đơn/đôi vẫn độc lập.
2. **First Night** → ba bài tự chọn, mỗi bài 5 quả. Đưa 3 quả phông vào 1,5 m cuối sân, đánh 2 quả bỏ nhỏ qua lưới, đập đúng 2 quả trên cao. Hiện dấu rơi sau khi chạm sân, cho thử lại miễn phí hoặc Skip. Hoàn thành cả ba nhận D0 một lần. Không trừ tuần.
3. **Home** → tên và hạng #500, $100, Lv.1, Fitness 100, tuần 1. Một nút chính **Enter Lantern Hall**. Thẻ giải lớn **Emerald Arch** bên dưới có ổ khóa, bấm để xem mục tiêu dài hạn. Mọi điều kiện thiếu có nút đến nguồn khắc phục rẻ nhất. Đừng ép mở cửa hàng trước trận.
4. Thắng 3 trận đầu nhận $40, R10, $15 tiền chương, $30 tiền trận và 300 XP. Tổng $185 và Lv.2 khi bỏ qua tutorial. Trang bị R10, tuần 2 tập hoặc nghỉ, tuần 3 đủ điều kiện District. Nếu thua ngay, có $104 và 45 XP. Chọn Rematch Night để thử một giải CLB mới tuần tới. Không quay lại nhánh cũ để sửa kết quả.
5. Màn **Home** về sau ưu tiên **Continue Match**, **Next Round**, **Claim Result**, **Next Milestone** theo đúng thứ tự. Các tab còn lại **Calendar / Rankings / Locker / Store / Journal**. Không mở lời thoại trong rally. Chuyển cảnh 1–3 giây, bỏ qua được, xem lại từ Journal.

## Kịch bản chiến dịch

Mỗi chương có một điều kiện cần đạt ở đúng hạng giải trong chapters.csv. Cột chapter ở events là **số chương đã hoàn thành**, không phải chương đang chơi. Có thể chọn bất kỳ giải cùng hạng phù hợp khu vực. Hoàn thành tối đa một chương tại lúc quyết toán một giải, vẫn được đánh hết giải dù đã đạt mục tiêu. QF, SF, F tính theo vòng đã vào, WIN phải vô địch. MEDAL gồm vàng/bạc/đồng. Vô địch sớm không bỏ qua chương khác. Chương đã qua giữ vĩnh viễn dù tụt hạng.

### Hồi I · Một giờ trước khi tắt đèn
| Chương | Cửa ải | Biến cố, cách chơi và hậu quả |
|---|---|---|
| 1 | Club · vô địch | Đối thủ chỉ trả cầu giữa. Học đẩy sâu rồi bỏ nhỏ. Cầm chìa khóa sau trận, mỗi lần quay về sân nhà thấy thêm một kỷ vật. |
| 2 | District · bán kết | Bạn đánh đôi đưa vé xe khứ hồi. Chọn tập giao ngắn hay phông chéo. Đối thủ ép giao cầu. Thua vẫn giữ vé và có sân tập miễn phí. |
| 3 | Province · chung kết | Tuyển trạch viên đánh dấu góc trái tay. Đối thủ lặp đường cầu đó đến khi bạn đổi hướng. Mở hồ sơ phân tích ba cú mất điểm gần nhất. |
| 4 | National · tứ kết | Đơn xin đặc cách bị từ chối. Qua hai vòng chính bằng thực lực, nhận thư mời tập trung. Nếu trượt, thư ghi rõ kỳ thi tiếp theo. |
| 5 | Trials · bán kết | Bạn cùng phòng tranh suất cuối. Hai người có thể cùng đi tiếp. Khi vào bán kết, mở áo đội và hộ chiếu. Nếu bị loại, tập cùng người thắng để nhận báo cáo về nhịp phản công. |

### Hồi II · Đi một mình
| Chương | Cửa ải | Biến cố, cách chơi và hậu quả |
|---|---|---|
| 6 | Future · tứ kết | Lần đầu trả chi phí quốc tế. HLV chỉ đi cùng bằng tin nhắn. Sau giải, hiển thị điểm mới và tuần điểm ấy hết hạn. |
| 7 | Series · chung kết | Khán đài trống. Không gợi ý chiến thuật sau mỗi set nếu chọn Solo. Hạ được tay vợt chặn lưới sẽ mở băng ghi hình. |
| 8 | Challenge · vô địch | Trở lại nhà thi đấu nơi mình từng nhặt cầu. Đối thủ chuyên smash. Tập đỡ chéo trước giải hoặc giữ thể lực để đánh ba set. |
| 9 | Lift100 · tứ kết | Người xếp thấp phải đánh vòng loại. Vào vòng chính vẫn giữ mệt tích lũy. Cuối tuần cho xem số trận chơi nhiều hơn hạt giống. |
| 10 | Continental · bán kết | Tranh huy chương khu vực theo quốc gia đã chọn. Cổ động viên đồng hương xuất hiện. Mở ảnh đội tuyển trong Journal. |

### Hồi III · Cái giá của lịch thi đấu
| Chương | Cửa ải | Biến cố, cách chơi và hậu quả |
|---|---|---|
| 11 | Lift300 · tứ kết | Đứt dây trong đoạn phim khởi động. Chọn mượn vợt giống chỉ số hiện tại hoặc tự đổi vợt hợp lệ trước khi khóa đội hình. Không phá món đồ đã mua. |
| 12 | Nations · bán kết | Đồng đội cũ trở lại. Đánh một trận đơn mỗi cuộc đối đầu, xem mô phỏng các trận còn lại. Thắng cá nhân nhưng đội bị loại vẫn nhận XP và tiền trận. |
| 13 | Lift500 · bán kết | Có ba chuyến đi gần nhau. Lập lịch 4 tuần, hiện riêng thể lực dự kiến và điểm sắp rơi. Nếu lỡ giải thì luyện lại ở hạng dưới. |
| 14 | Lift500 · vô địch | Kình địch nhớ hướng đánh quyết định. Đánh hai nhịp và đổi góc để phá thói quen. Tặng đoạn phim cùng bạn cũ xem lại băng. |
| 15 | Lift750 · tứ kết | Top 32, không vòng loại. Cảnh nhìn tên mình sát đường cắt. Nếu tụt hạng trước hạn chốt, lịch tự đề xuất hai giải còn kịp giành điểm. |
| 16 | Lift750 · chung kết | Chuyến tàu muộn chỉ đủ một buổi khởi động. Chọn xem video đối thủ hoặc hồi 5 Fitness, ghi lựa chọn trước khi bốc thăm. |

### Hồi IV · Ngọn đèn cuối cùng
| Chương | Cửa ải | Biến cố, cách chơi và hậu quả |
|---|---|---|
| 17 | Crown · bán kết | Nhà thi đấu ồn đến mức không nghe tiếng HLV. Đối thủ phản tạt giỏi. Cho tắt tiếng khán giả trong Settings. Mở World Crest. |
| 18 | World · chung kết | Sáu vòng loại trực tiếp để lên ngôi. HLV đầu tiên ngồi tầng trên. Thua chung kết vẫn hoàn tất chương và để khung ảnh trống. |
| 19 | Finals · bán kết | Top 8 cuộc đua năm. Có thể thua trận đầu rồi đi tiếp. Hiện hiệu số set, điểm và điều kiện đi tiếp trước trận cuối bảng. |
| 20 | Games · huy chương | Kỳ hội bốn năm. Thua bán kết còn trận tranh đồng. Trượt huy chương mở hành trình bảo vệ suất. Cho mô phỏng tới kỳ tới với dự báo trước, không bắt chơi hàng trăm tuần chờ. |
| 21 | Crown · vô địch | Gặp lại người từng đọc được hướng đánh. Một danh hiệu bất kỳ trong bốn sân lớn là đủ. Khán đài treo vé xe chương 2. |
| 22 | World · vô địch | Quay về giải áo trắng. Khi chiến thắng, lồng chính tờ nhánh đấu vào khung ảnh. Không mặc định có ngôi số một. |
| 23 | Hạng 1 | Sau khi hoàn tất chương 22, đứng đầu tại một lần chốt tuần mới. Nếu đã đứng nhất, bảo vệ qua lần chốt kế tiếp. Mở đoạn phim xe buýt và bảng xếp hạng sáng thứ Ba. |
| 24 | 13 tuần số 1 | Tuần đạt chương 23 tính là tuần 1. Mất ngôi chỉ đặt lại chuỗi. Trao chìa khóa cho một em nhỏ, mở Endless Tour, giữ kho đồ và bảng thành tích. |

**Đối thủ xuyên suốt.** Dùng ID cố định, không tra theo hạng hiện tại. MS393/WS393 chuyên tấn công, MS030/WS030 kiểm soát nhịp và MS001/WS001 phản công. Gặp ở sân tập nếu không cùng nhánh. Không chỉnh bốc thăm để viết lại lịch sử. Sau hai lần đối đầu, lưu H2H, tỉ lệ hướng smash và nhịp bỏ nhỏ. Báo thù sau hai thất bại mở kỷ vật, không thêm chỉ số. Bạn cùng phòng là nhân vật địa phương riêng, cùng quốc gia với người chơi.

## Lịch giải và điều kiện

Mỗi năm có 52 tuần, một hoạt động chính mỗi tuần. Giải chạy khi (năm − offset) chia hết cho period. ALL mở toàn cầu, AS châu Á, EU châu Âu, AF châu Phi, PA châu Mỹ, OC châu Đại Dương. MS/WS dùng cho cúp đội nam/nữ. Lịch là lịch game. Đổi quốc gia sau khi tạo hồ sơ cần tạo sự nghiệp khác. Dùng liên đoàn thể thao đã chọn để phân khu vực, cho phép chọn quốc gia ngoài 12 nhóm tên mẫu. Tạo đối thủ địa phương bổ sung nếu thiếu người.

Đọc từng dòng [events.csv](data/events.csv) để áp dụng **đồng thời** Lv, số chương, hạng tối đa (0 là tự do), cấp tối thiểu của từng món R/S/K/A, thể lực, phí và đi lại. Ví dụ T12-01 yêu cầu xong 16 chương, Lv.35, top 40, đồ 5/5/4/4, Fitness 75, $520. Tiền dưới đây là mức vô địch cơ sở, có biến thể theo sân. Tất cả là tiền ảo.

| Hạng | Lv | Hạng tối đa | $ cơ sở | Điểm nhất |
|---|---:|---:|---:|---:|
|Club / District / Province|1 / 2 / 3|–|40 / 85 / 160|0 / 0 / 150|
|National / Trials|5 / 6|–|300 / 390|500 / 400|
|Future / Series / Challenge|8 / 10 / 13|– / 400 / 260|450 / 560 / 700|1.700 / 2.500 / 4.000|
|Lift100 / 300 / 500|16 / 20 / 25|160 / 95 / 80|900 / 1.150 / 1.500|5.500 / 7.000 / 8.500|
|Lift750 / Crown|30 / 35|48 / 40|2.000 / 2.800|10.000 / 12.000|
|Continental / Nations|18 / 21|120 / 85|1.000 / 1.200|7.000 / 0|
|World / Finals / Games|38 / 40 / 42|64 / 16 / 16|3.800 / 4.500 / 5.500|13.500 / 12.500 / 14.500|

Cân bằng ngày 22/12/2026 dựa trên route test: tiền thưởng từ Future trở lên giảm để đồ cấp 5–7 còn ý nghĩa, Province có 8 giải mỗi năm, Province/National/Trials cho điểm xếp hạng để rời hạng #500 sớm hơn, cổng hạng Lift500/Lift750/Crown/World nới ra.

### Bốc thăm và thi đấu

- Chốt danh sách đầu tuần. Người đủ điều kiện có suất ưu tiên trong game ngoại trừ Finals và Games. KO bốc thăm loại trực tiếp. Hạt giống 1–2 ở hai nửa, 3–4 khác phần tư, 5–8 khác phần tám. Xáo phần còn lại bằng seed đã lưu. Ở nội địa ưu tiên cùng quốc gia, Continental lọc khu vực. Bổ sung tay vợt địa phương hư cấu không điểm khi thiếu. Thắng hai set, mỗi set 15, từ 14 đều cần cách hai, 20 đều điểm kế tiếp quyết định như Quick Match.
- Lift100/300/500 có 28 vé thẳng và 4 vé vòng loại. Nếu hạng vượt 28 thì người chơi vào vòng loại. Chia q_ms hoặc q_ws thành 4 nhánh đều, chỉ người thắng nhánh vào vòng chính. Không trả hai lần tiền hay điểm. Lift750 và Crown có 32 vé thẳng. World gồm 64 người, khóa hồ sơ người chơi nghiêm hơn suất khách mời.
- PODS gồm 2 bảng 4, vòng tròn 3 lượt. Hai người đầu mỗi bảng đấu chéo bán kết. GROUP32 gồm 8 bảng 4, lấy 2 vào vòng 16, khác bảng ở vòng đầu, có tranh đồng. Bằng số trận thắng xét đối đầu nếu chỉ hai người, tiếp đến hiệu số set, hiệu số điểm, seed. Rút lui trước khi hết vòng bảng hủy kết quả bảng của người đó.
- TEAM và MIXED_TEAM có 16 đội, 4 bảng 4, hai đội mỗi bảng vào tứ kết. Một cuộc đấu gồm MS1, MD1, MS2, MD2, MS3 hoặc phiên bản nữ. Đội hỗn hợp dùng MS, WS, MD, WD, XD. Người chơi điều khiển trận đơn số 1 đúng nội dung, các trận khác mô phỏng. Vòng bảng đánh đủ năm, loại trực tiếp dừng khi đủ ba. Xếp bảng theo số cuộc thắng, đối đầu, hiệu trận, set, điểm rồi seed. Đội tuyển vào theo chương 5, gọi thi đấu khi đủ cổng Nations. Chưa yêu cầu điều khiển đôi trong Career v1.
- Finals lấy đúng 8 người có Race cao nhất sau tuần 48, còn trong top 16 thế giới ở ngày chốt, tối đa hai người mỗi quốc gia. Race tính tổng điểm Lift100–Crown cùng mùa. Games mỗi năm thứ tư, chốt tuần 26 theo điểm thế giới, tối đa hai suất mỗi nước trong top 16 rồi tối đa một suất mỗi nước khác đến đủ 32. Ưu tiên đại diện năm khu vực bằng vé còn lại, dùng khách mời nếu thiếu. Lưu danh sách chốt, khóa điều kiện hạng tại ngày đó. Cho phép thi đấu bảo vệ bằng giải thường nếu chưa đủ chương. Có nút **Plan next cycle** tự chọn giải mở để giữ hạng, nghỉ khi mệt, dừng ở tuần chốt hoặc khi tiền không đủ. Mô phỏng vẫn tính hao hụt, thu nhập và điểm, không vượt hộ chương.
