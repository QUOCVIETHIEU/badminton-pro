# Thể lực trong một pha cầu

Đơn vị là điểm trên thanh 100. Mất 1 điểm khi đang có 80 thì còn 79. Một lượt là một lần vợt đánh cầu, kể cả phát cầu. Đây là hệ số cân bằng trong game, không quy đổi ra calo hay nhịp tim.

## Đọc nhanh

Cả sân mất 0,20 điểm **mỗi người** mỗi lần có người đánh trúng cầu. Riêng người đánh chịu thêm chi phí động tác. Mọi người tự trả chi phí chạy theo đường mình đi, kể cả đồng đội không chạm cầu. Bảng dưới đã cộng 0,20 cho người đánh, chưa cộng chạy. Giả sử vừa vào pha, không có trang bị hỗ trợ, thuận tay, không với xa, chạm đủ cao, đánh thẳng. P là lực từ 0 đến 1, R là hệ số tầm xa, J là mức bật nhảy.

| Cú đánh | Điều kiện mẫu | Điểm người đánh mất |
|---|---|---:|
| Giao ngắn / giao dài | | 0,230 / 0,275 |
| Bỏ nhỏ | P = 0,30, R = 0,50 | 0,242 |
| Chặn đập nhẹ | Cùng cú bỏ nhỏ, cầu tới ≥ 16 m/s | 0,275 |
| Tạt | P = 0,65, R = 0,50 | 0,278 |
| Phông sâu | P = 0,90, R = 1 | 0,362 |
| Vớt sát đất phông sâu | Như trên, thấp tối đa, không với ngang | 0,488 |
| Đập tại chỗ | P = 1, R = 0,50, J = 0 | 0,821 |
| Nhảy đập nửa lực | P = 0,50, R = 0,50, J = 1 | 0,685 |
| Nhảy đập hết lực | P = 1, R = 0,50, J = 1 | 1,093 |

Muốn bào sức, hãy đổi từ cuối sân sang sát lưới khi đối thủ còn chạy lùi. Vừa phải phanh, họ còn phải lao lên và hạ thấp người. Khi bị ép, chặn ngắn tiết kiệm sức tay. Phông cao sâu đắt hơn nhưng cho thời gian giảm tốc và hồi phục sau chuỗi nước rút.

## Mức đầu pha và cách trừ

- Đếm n là tổng số điểm hai bên đã đánh xong trong toàn trận, kể cả các hiệp trước. Đấu nhanh và bot bắt đầu với max(80, 100 − n). Pha 1 có 100, pha 2 có 99, từ pha 21 có 80. Trong pha vẫn có thể xuống 0.
- Trong sự nghiệp, với chỉ số bền bỉ D từ trang bị, sàn = min(97, 80 + floor(1,5D)). Mức đầu pha = min(100, max(sàn, 100 − n × clamp(1 − 0,05D, 0,3, 1)) + thưởng nước). Nước hồi ngay theo vật phẩm, cộng nửa mức hồi cao nhất đã dùng trong hiệp cho đầu các pha còn lại của hiệp. Đấu nhanh chỉ hồi ngay 30.
- Mục tiêu 200 lượt tương ứng trung bình 0,50 điểm/người/lượt ở mức đầu pha 100. Trong đó 0,20 là phần chung và khoảng 0,30 là phần vận động trung bình. Không có giới hạn số lượt cố định. Mức đầu 80 với cùng nhịp tiêu hao tương ứng khoảng 160 lượt.
- Với mỗi lần vận động, trừ K × [E × (1 + 0,12S) + 0,60X]. Sau đó S = min(1, S + 0,56E). E là công cơ bản, X là phần bùng nổ, S là độ căng tích lũy bắt đầu bằng 0. K = 1, riêng người chơi sự nghiệp K = 1 − 0,0035 × resilience. Phần chung 0,20 tính riêng, không nhân K. Thanh không âm.
- Không mất thêm điểm chỉ vì đứng chờ. Khi di chuyển chậm, S giảm nhanh hơn. S giảm không tự bù điểm đã tiêu.

## Cách tính cú đánh

Gọi e(a,b,x) = t²(3 − 2t), với t = clamp((x − a)/(b − a), 0, 1). Dùng mét và giây. R = e(2,12, khoảng cách ngang từ điểm chạm đến đích trên mặt sân). H = e(0,65; 1,35; tầm với ngang / 0,95). L = 1 − e(0,42; 1,42; độ cao chạm / 0,95). Hệ số 0,95 là tỉ lệ mô hình người. Các dấu chấm phẩy trong hàm phân cách tham số.

Dùng lực P đã xử lý từ nút. Nếu không có lực nút, lấy theo bảng với V là tốc độ cầu ngay sau khi rời vợt.

| Cú | Công tay A | P tự tính |
|---|---|---|
| Bỏ | 0,018 + 0,022P + 0,034R | 0,16 + 0,35R |
| Tạt | 0,042 + 0,056P² + 0,024R | 0,35 + 0,65e(8,38,V) |
| Phông | 0,047 + 0,060P² + 0,066R + 0,022L | 0,35 + 0,65R |
| Đập | 0,065 + 0,34P² + 0,024R | 0,60 + 0,40e(16,55,V) |

- Đỡ đập bằng bỏ nhỏ nhân A với 0,72. Trả đập bằng cú không phải đập, không chủ ý vào lưới hoặc quá dài, cộng hấp thụ B = 0,045e(4,16,tốc độ cầu tới). Các cú khác B = 0.
- Điều hướng C = e(0,35; 4,5; độ lệch ngang tuyệt đối giữa điểm chạm và đích) × (0,018 + 0,022P). Đánh dọc biên lệch dưới 35 cm không thêm phí. Đánh chéo 4,5 m trở lên thêm tối đa 0,040 khi P = 1. Giữ phím không tự trừ.
- Với và hạ người U = 0,055H + 0,065L. Trái tay cộng T = 0,038 khi độ cao trong mô hình trên 1,85 m, còn lại 0,014. Thuận tay T = 0.
- Bật và tiếp đất G = 0,17J với đập, giả đập hoặc Trickshot. Các cú khác G = 0. Chuẩn bị M chỉ lấy một mức theo thứ tự Trickshot 0,100, hai nhịp 0,055, giả đập 0,045, bình thường 0. Giả đập dưới 32% lực dùng công tay bỏ nhỏ.
- E = A + B + C + U + T + G + M. X = G + U + 0,34P² với đập thật, còn lại X = G + U. Giao cầu dùng riêng E = 0,030 hoặc 0,075 và X = 0.
- Vung hụt không tính phí chung. Không có đường cầu ra nên R và C bằng 0. Dùng lực đã chọn hoặc 1 nếu không có. Trickshot hụt dùng riêng E = 0,18 và X = 0.

Ví dụ nhảy đập hết lực trong bảng có E = 0,065 + 0,34 + 0,012 + 0,17 = 0,587 và X = 0,51. Tổng mất 0,20 + 0,587 + 0,60 × 0,51 = 1,093. Đối thủ mất 0,20 cộng chi phí di chuyển của họ.

## Bộ pháp

Mỗi bước mô phỏng dài dt giây, đo quãng d thực sự di chuyển sau khi giới hạn vị trí trong sân. Gọi u và w là vectơ vận tốc trước và sau bước. v = (|u| + |w|)/2, Δ = |w| − |u|, r = e(1,5; 6,5; v).

1. Giảm S bằng cách nhân exp(−dt × (0,045 + 0,39 × (1 − r))).
2. Công chạy Q = d × (0,013 + 0,023r).
3. Công đổi tốc và đổi hướng Z = v × [k × |Δ| + 0,00145 × max(0, |w − u| − |Δ|)]. k là 0,00125 khi tăng tốc và 0,0008 khi phanh. Đổi hướng dù giữ nguyên tốc độ vẫn tốn sức.
4. Tính E = Q + Z và X = Z + rQ rồi áp dụng công thức chung. Dừng tính khi pha kết thúc.

Tâm nhân vật di chuyển từ 0,55 đến 6,60 m tính từ lưới. Một chiều là 6,05 m, đi về 12,10 m. Ví dụ dưới giữ tốc độ đều, S = 0, K = 1, chỉ tính quãng đường.

| Tốc độ | Mỗi mét | Một chiều | Đi về |
|---|---:|---:|---:|
| ≤ 1,5 m/s | 0,0130 | 0,079 | 0,157 |
| 4 m/s | 0,03185 | 0,193 | 0,385 |
| ≥ 6,5 m/s | 0,0576 | 0,348 | 0,697 |

Nếu tăng từ đứng yên lên 6,5 m/s rồi phanh hẳn theo đường thẳng, riêng Z sau khi tính phần bùng nổ tốn thêm khoảng 0,069 điểm. Phần chạy lúc tăng giảm tốc phải tính theo vận tốc từng bước. Chạy chéo tính theo đường thực đi. Ví dụ hai góc cách ngang 5,18 m và dọc 6,05 m cách nhau khoảng 7,96 m.

## Thể lực ảnh hưởng tới pha sau

Trong cùng pha, đặt a = 1 − e(2,91,điểm còn lại), F = a + (1 − a) × 0,08S. Hệ số tốc độ chạy là 1 − 0,81F, gia tốc là 1 − 0,84F và khả năng bật là 1 − 0,72F. Khi còn tối đa 2 điểm, ba hệ số lần lượt là 19%, 16% và 28%.

Độ sâu mục tiêu nhân (1 − bF²), thời gian bay nhân (1 + cF). Cặp (b, c) lần lượt là phông (0,38 và 0,12), tạt (0,32 và 0,40), đập (0,22 và 0,71), bỏ (0,09 và 0,09). Giao cầu, lỗi lưới chủ ý và đích quá 6,70 m không giảm độ sâu. Phản lực khi đỡ đập và trang bị còn tác động riêng.

Mã đối chiếu trong lib/match.dart gồm Player.swingCost, Player.footwork, Player._work và Match.hit. Phần sự nghiệp nằm trong lib/career_match.dart. Pha đang lưu theo mô hình cũ chơi hết pha theo phiên bản đó để giữ đúng diễn biến khi mở lại.
