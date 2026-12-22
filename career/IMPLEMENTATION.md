# Hợp đồng triển khai Career v1

Để cập nhật trang tra cứu sau khi biên tập CSV, chạy `python3 career/tools/viewer.py` từ thư mục gốc. Trình duyệt đọc trực tiếp HTML không cần mở server.

Đọc cùng [kịch bản](README.md). Dữ liệu ở data/ là đầu vào chính thức của bản game mẫu. Tên sự kiện, điểm, chi phí là cân bằng trò chơi, có thể chỉnh khi chơi thử. Tách hoàn toàn Quick Match. Career chạy không mạng, không cần Firebase. Không ghi SQLite từ hàm paint hoặc theo từng frame.

## 1. Kinh tế có lối thoát

- Dùng USD ảo nguyên, không đổi tiền thật. Lv là mức cao nhất (tối đa 60) có XP ≥ 25 × (Lv − 1) × (Lv + 6), mỗi cấp tốn thêm 50 XP so với cấp trước. Thắng một trận nhận 100 XP và $10, thua khi hoàn tất nhận 45 XP và $4. Bỏ cuộc không có XP hoặc tiền trận. Nhận ngay khi chốt trận, không trả lại lúc quyết toán giải.
- Chỉ một kết quả cuối mỗi giải. Nhân prize và points theo hai cột dưới rồi làm tròn gần nhất, .5 làm tròn lên. Kết quả bảng của Finals dùng GROUP nếu bị loại, Trials dùng cùng quy tắc với điểm của giải. Thua vòng đầu KO dùng hàng đúng vòng vừa thua. Chỉ vô địch mới nhận first_item trong lần đầu vô địch mã giải đó, mọi lần vô địch sau nhận repeat_item × qty. Nếu first_item đã sở hữu, đổi thành 25% giá niêm yết. Thua chung kết nhận 1 chai D1. Tính thêm bonus chương đúng một lần.

| Kết quả | Tiền | Điểm |
|---|---:|---:|
| WIN |100%|100%|
| F |55%|85%|
| BRONZE |40%|75%|
| SF hoặc hạng tư |30%|70%|
| QF |16%|55%|
| R16 |8%|40%|
| R32 |4%|25%|
| R64 |2%|10%|
| GROUP |8%|20%|
| Thua vòng loại |1%|5%|
| Bỏ cuộc trước trận đầu |0|0|

- Thanh toán phí khi xác nhận đăng ký. Khóa trang bị cả giải. Không bán đồ, không mất độ bền trong v1. Không trừ phí khi chỉ xem giải. Rút sau bốc thăm không hoàn phí, chốt ở vòng trước đã xong, tối đa phần R32, không tính mục tiêu chương. Không cho nhận lại phần thưởng khi tắt ứng dụng.
- Fitness trước giải độc lập với năng lượng pha cầu. Mỗi trận hoàn tất trừ 5 + 2 nếu ba set + 2 nếu có rally trên 60 lượt. Hồi 3 giữa hai trận, hồi 16 cuối tuần thi đấu. Fitness đầu trận dưới 40 giảm tối đa 6% tốc độ chạy theo tỷ lệ thiếu, không khóa giữa giải. Mỗi pha vẫn bắt đầu max(60,100−3×số pha đã xong), mục tiêu 200 lượt ở 100. Dùng một chai ngay trước trận hoặc giữa hai trận để cộng recovery vào Fitness, tối đa 100, không dùng ở 100. Không dùng kho 1.000 chai thử nghiệm của Quick Match.
- Tuần nghỉ hồi 45. Tuần tập nhận 60 XP, tiêu 8 Fitness, chọn một bài tập ở phần mở đầu. Tuần làm việc tại CLB hồi 18 và nhận $35. **Rematch Night** dùng mẫu T00-01 vào mọi tuần, phí 0, tính là Club, chung khóa thưởng với T00-01. Nếu kẹt tiền hoặc thể lực, hai nút Work/Rest luôn mở khi chưa vào giải. Mọi mốc đều qua được khi offline.
- Xem quảng cáo thưởng là tùy chọn khi có mạng, tối đa 3 lần mỗi ngày địa phương trên hồ sơ, mỗi lần chọn trước $25 hoặc 1 vé. Chỉ cấp sau callback xác nhận, token lưu journal. Mất mạng vẫn chơi bình thường. Không đưa SDK quảng cáo vào bản dọc đầu tiên.
- Hoàn tất 3 trận thật nhận một vé quay, giữ phần dư, mô phỏng không tính. Tối đa 5 vé từ trận mỗi tuần. Quay dùng số nguyên 0–9999. 0–3499 $15, 3500–5999 D0, 6000–7799 $40, 7800–8999 D2, 9000–9799 một món tier 1–2, 9800–9979 tier 3, 9980–9999 tier 4. Chọn đều trong nhóm đồ bền, đổi trùng 25%. Ghi vé đã tiêu và kết quả trước animation. Công khai tỉ lệ và lịch sử, không bán vé tiền thật.

## 2. Thiết kế vật phẩm và hình ảnh

4 ô cố định Racket, Shoes, Kit, Accessory. Mỗi ô 22 mẫu gồm một mẫu cấp 0 và ba hướng Force, Line, Endure mỗi cấp 1–7. Sáu loại đồ uống riêng. Giá bằng giá gốc nhóm × hệ số cấp hiếm × hệ số thiết kế. Dùng giá nguyên trong items.csv, không tính lại trên client. Tìm theo ngưỡng cấp, sắp giá tăng dần, so sánh trước/sau và cho xem thử hai phía nhân vật. Sản phẩm đã sở hữu có **Equip** thay **Buy**.

- Hai màu trong colors là nền/nhấn dạng RGB hex. Arc dùng vòng cung, Slash dùng dải xiên, Orbit dùng chấm theo quỹ đạo. detail 1–9 là số vạch khắc. Thân vợt chỉ đổi đường bao nhìn thấy. Oval bo tròn, Box vai vuông, Isometric đỉnh dẹt, Aero viền mảnh. Không đổi điểm neo, độ dài hay tâm lưới trong lib/equipment.dart. Phân biệt từng mẫu ngay cả khi tắt màu bằng số vạch và hình đầu. Giày Pivot đế tròn, Glide gót vát, Flex rãnh đôi, Dash mũi nhọn. Kit thay thân, tay và viền quần. Accessory dùng đầu, cổ tay, tay áo hoặc băng gối, chỉ một món.
- P,A,E là tổng chỉ số loadout. Công suất smash/clear nhân 1 + min(.08,.003×P) cho vận tốc dự kiến bằng cách chia thời gian bay tương ứng trước khi tạo Flight. Không tăng cự ly đích vượt ngưỡng người chơi cố ý đánh out. Accuracy giảm sai lệch do mệt lúc đánh trễ bằng hệ số 1−min(.5,.018×A). Sai lệch gốc chỉ áp dụng Career khi lệch tư thế hơn .4 m, tối đa 12 cm về phía giữa sân, không đổi các cú chủ động out, không thêm nhiễu vào cú chuẩn. Endurance nhân chi phí footwork và swingCost với 1−min(.15,.005×E), không nhân chi phí chung mỗi lượt. Kiểm tra trần cả hai phía. Mặc đồ đẹp vẫn có thể thua vì sai nhịp.
- Chân dung nguyên bản theo face_seed, jaw 1–12, eyes 1–8, brows 1–6, hair 1–9. Lấy cùng seed để sinh màu da, tóc, khoảng cách mắt, mũi và gò má, không suy diễn các đặc điểm đó từ quốc tịch. Tạo atlas portrait và mesh thấp chi tiết dùng cùng tham số. Gắn vào Body trong lib/model.dart và kiểm tra tóc/đầu không cắt vợt ở góc 0°, 45°, 90° và sau lưng. Giữ height_cm là thông tin hồ sơ đến khi có rig phân tỉ lệ đồng nhất. Các mã hiện là thông số thiết kế, chưa có mesh mới.

## 3. Xếp hạng và độ khó

1. Khi tạo save, chỉ nạp bảng cùng division. 499 đối thủ đầu + SELF ở vị trí 500, người thứ 500 làm dự bị, có thể thay đối thủ giải nghệ sau mùa. Điểm SELF ban đầu 0. Chia start_points mỗi bot thành mười phần nguyên gần đều, cộng dư vào phần đầu ở tuần −48, −43, …, −3, event NULL, race 0. Đây là điểm khởi tạo mô phỏng. Không cập nhật thứ hạng thật giữa save.
2. Sau mỗi trận cập nhật H2H, XP, tiền, nhánh và dự báo hạng. Khi chốt tuần W, cộng tối đa một kết quả mỗi người mỗi tuần trong [W−51,W], lấy tổng **10 kết quả cao nhất** trong khoảng này cho từng người. Trận thua không tự trừ điểm. Tụt hạng do hết hạn hoặc người khác vượt. Hòa xét kết quả tốt nhất rồi tốt thứ hai đến thứ mười, tiếp tới hạng tuần trước và ID. Đầu mùa đặt Race về 0 còn điểm thế giới giữ nguyên. Hạng cao nhất là min(best_rank,rank). Không trộn MS và WS.
3. Mỗi tuần bốc thăm và mô phỏng cả các giải khác đang diễn ra, mỗi bot tối đa một giải. Ưu tiên giải đặc biệt, sau đó giải điểm cao phù hợp nhất. Quy định max_rank, chương, Lv và đồ chỉ là cổng của người chơi. Bot chọn theo thứ hạng hiện tại, khu vực, suất và tình trạng nghỉ. Nếu thiếu giải cho nhóm dưới, tổ chức nhánh vệ tinh Future/Series/Challenge cho bot, khoảng 1 lần mỗi 4 tuần theo nhóm hạng 301–500/161–300/96–160. Lấp chỗ trống bằng khách địa phương, không chèn khách vào bảng 500. Chống lạm phát bằng giới hạn 1 kết quả/tuần và 10 kết quả trong 52 tuần. Ghi cả sự kiện hết hạn vào Journal để giải thích thay đổi.
4. Bot mô phỏng mỗi rally với xác suất A thắng 1/(1+10^((B−A)/55)). A,B là rating + form (−4..4) − phạt mệt tối đa 5. Dùng luật set hiện có, cập nhật form ±1 sau mỗi trận và kéo về 0 một đơn vị cuối tuần nghỉ. Hạt giống ngẫu nhiên ổn định theo profile, tuần, event, round và cặp ID. Dùng PRNG có thể lưu trạng thái, không dùng hashCode hoặc Random() mặc định cho logic sự nghiệp. Những trận người chơi trực tiếp phải do Match phân xử.
5. Trận thật lấy hệ số u = clamp((rating−42)/56 + .025×số vòng đã qua,0,1). Nội suy từng thông số difficulties trong lib/match.dart ở chỉ số 3u. Với rating dưới 55 cộng thêm tối đa .08 giây phản ứng và giảm tốc tối đa 10%. Cấm đọc nút chưa đánh. Mỗi phong cách điều chỉnh trọng số trước chuẩn hóa, không thay quỹ đạo sau khi vợt chạm cầu.

| Phong cách | Hành vi | Điểm có thể khai thác |
|---|---|---|
| Retriever | Tăng phông sâu 35%, ưu tiên giữ sức | kéo lên lưới hai lần |
| Counter | Giảm trễ block 8%, trả chéo nhiều hơn 25% | đập nhẹ giả rồi bỏ |
| Striker | Tăng đập 40% khi kịp đặt chân | đẩy sâu liên tục để hao sức |
| Sculptor | Bỏ nhỏ tăng 40% khi đối phương đứng sâu | tạt nhanh vào người |
| Deceiver | Đánh hai nhịp tăng 35%, có hồi chiêu | giữ vị trí giữa |
| AllRound | Cân bằng, đổi góc khi bị đọc hai lần | chủ động thay nhịp |
| Rush | Ép giao ngắn, drive tăng 35% | phông qua đầu |
| Anchor | Giảm 20% cú mạo hiểm sau 10 lượt | đổi góc rộng rồi tăng tốc |

## 4. SQLite và lưu dở

Chạy python3 career/tools/catalog.py để tái sinh CSV catalog từ snapshot tham chiếu, chapters.csv biên tập riêng. Chạy python3 career/tools/pack.py khi chưa có catalog.sqlite. Đóng gói bản sạch đó, không đóng gói reference hay các công cụ. Sao chép lần đầu vào thư mục dữ liệu ứng dụng. Không bao giờ thay file đã chơi bằng bản seed. Mở mỗi kết nối với foreign_keys=ON, WAL, synchronous=FULL, busy_timeout=3000. Đọc user_version trước migration, backup trước nâng phiên bản, giữ ID cũ cho vật phẩm đã mua. Chỉ một writer tuần tự.

- profile.id là UUID cục bộ. Tạo profile trong cùng giao dịch với standing và result khởi tạo. Trigger welcome tự cấp $100, bốn đồ và hai D0. Không cộng lần hai trong Dart. balance là tổng ledger, không lưu ví thứ hai. calendar là kiểm tra cơ bản, cần áp danh sách chốt, lịch sử đã đăng ký và điều kiện đặc biệt tại service.
- Mọi lệnh dùng BEGIN IMMEDIATE, đọc revision mong đợi, ghi journal với token duy nhất, cập nhật dữ liệu, tăng revision, COMMIT rồi mới đổi UI. Trùng token thì rollback và trả kết quả cũ. Ví dụ buy/UUID, match/tuần/id, settle/tuần, spin/UUID, ad/providerId. Không dùng REPLACE cho profile. Mua kiểm tra sở hữu, giá từ item, trừ ledger, ghi kho. Đổi đồ tháo ô cũ trước khi gắn ô mới. Không cho qty âm. Trạng thái vé, lựa chọn, H2H và kỷ vật lưu bằng journal, fold theo rowid khi mở.
- entry chuyển entered → drawn → playing → finished → paid, hoặc withdrawn. bracket_json lưu danh sách dự giải, seed, nhánh, bảng, trận mô phỏng, vị trí vòng hiện tại, trạng thái hạng và đồ đã khóa. Tắt lúc bốc thăm phải dựng lại cùng nhánh. Khi chốt tuần ghi đồng thời kết quả tất cả bot, ranking, tiền/đồ, chapter, tuần kế và trạng thái paid. Không trả tiền hai lần nếu mất điện sau commit.
- Checkpoint khi giao, sau từng cú đánh, sau mỗi điểm, hết set, pause, app inactive và mỗi 1 giây trong rally. Snapshot bất biến, ghi nền ngoài tick, giữ hai seq cuối hợp lệ và một bản đầu pha. state_json lưu phase, server, set và tỉ số, cầu và tham số dựng Flight, elapsed, contactTime, standingTime, target, receiver, hits, stamina, tư thế, vị trí/vận tốc, AI memory, shot, trạng thái nạp lực đã khóa, PRNG, queue, timers và phiên bản engine. Không lưu đối tượng UI, âm thanh hay ID ngón tay. Resume ở trạng thái Paused, khóa mức lực lúc lưu, bỏ con trỏ cũ, đếm 3–2–1, không tính thời gian app đóng. Nếu snapshot hỏng dùng seq trước, nếu khác engine về đầu pha với đúng tỉ số. Crash đột ngột có thể mất chuyển động từ checkpoint gần nhất, không mất giao dịch đã commit.

## 5. Thứ tự giao việc cho AI

1. Thêm SQLite cho ba nền tảng, repository, migration, seed, tạo hồ sơ, Home, Continue. Tách Match khỏi phần vẽ qua adapter, giữ Quick Match mặc định. Khóa nội dung ở Career Singles.
2. Hoàn thiện đường chơi dọc chặng 1–5 trước. Giao dịch mua, đồ, lịch, bracket, lập lại save. Nối Phase.over vào kết quả duy nhất trước khi reset, tắt đổi độ khó giữa giải. Khởi chạy lại app sau từng vòng vẫn hiện đúng đối thủ.
3. Nối 52 tuần, Race, điểm hết hạn, AI, giải đội và các suất đặc biệt. Kiểm tra đường đến hạng 1 bằng MS, WS ở cả 5 khu vực, hướng không quảng cáo, mùa hụt Games, hòa điểm và đứt chuỗi.
4. Nối đồ 3D, chân dung nguyên bản, giải đấu có sân riêng, cốt truyện, vé quay. Bổ sung quảng cáo tùy chọn cuối cùng. Kiểm tra máy thật khi đang smash, hết pin, mua trùng, kill app lúc quay, chuyển mùa và nâng DB. Online nằm ngoài phạm vi v1.
