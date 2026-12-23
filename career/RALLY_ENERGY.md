# Thanh thể lực trên đầu vận động viên

Một pha cầu kéo dài từ lúc phát đến khi phân định điểm. Một lượt là một lần vợt đánh trúng cầu, kể cả phát cầu. Mất 1 điểm trên thanh 100 nghĩa là từ 80 còn 79. Đây là các hệ số cân bằng của game.

**Mỗi lần chạm cầu, mỗi người trên sân mất 0,22 điểm.** Người đánh trả thêm chi phí động tác. Mọi người trả riêng chi phí chạy theo quãng đường của mình, kể cả đồng đội trong đánh đôi. Đứng yên không mất điểm theo thời gian. Không trừ cho bước chạy theo quán tính sau khi pha cầu kết thúc.

## Mỗi cú đánh tốn bao nhiêu?

Bảng tính cho người đánh khi còn sung sức, chưa có tích lũy mỏi, hệ số trang bị bằng 1. Đã cộng phần chung, chưa cộng chạy. Mặc định thuận tay, đánh thẳng, không phải với ngang hay hạ thấp. P là lực sau khi game xử lý thao tác, R là tầm xa chuẩn hóa, J là mức bật. R = 0,5 tương ứng quãng đường 7 m trên mặt sân, R = 1 từ 12 m trở lên.

| Động tác | Điều kiện ví dụ | Trước | Mới |
|---|---|---:|---:|
| Phát ngắn | | 0,280 | 0,250 |
| Phát dài | | 0,325 | 0,295 |
| Bỏ nhỏ | P = 0,30, R = 0,50 | 0,292 | 0,262 |
| Chặn đập bằng bỏ nhỏ | Như trên, cầu tới 16 m/s | 0,280 | 0,290 |
| Tạt | P = 0,65, R = 0,50 | 0,328 | 0,298 |
| Phông sâu | P = 0,90, R = 1 | 0,412 | 0,382 |
| Đỡ đập bằng phông sâu | Như trên, cầu tới 16 m/s | 0,412 | 0,422 |
| Vớt sát đất rồi phông sâu | P = 0,90, R = 1, L = 1 | 0,538 | 0,508 |
| Đập đứng hết sức | P = 1, R = 0,50, J = 0 | 0,871 | 0,841 |
| Nhảy đập nửa lực | P = 0,50, R = 0,50, J = 1 | 0,735 | 0,705 |
| Nhảy đập hết sức | P = 1, R = 0,50, J = 1 | 1,143 | 1,113 |
| Nhảy đập chéo hết sức | Như trên, lệch ngang ≥ 4,5 m | 1,143 | 1,143 |

### Cách bào sức

- **Ép trước sau.** Phông về cuối sân rồi bỏ sát lưới khi đối thủ còn lùi. Họ phải phanh, tăng tốc và hạ người. Nếu họ vớt bổng, phông lại vào góc xa buộc họ quay về.
- **Đánh vào khoảng trống.** Phông chéo 90% lực lệch ngang 4,5 m tốn thêm 0,0282 điểm nếu giữ nguyên R. Buộc đối thủ chạy thêm 3 m ở tốc độ 6,5 m/s tốn khoảng 0,150 điểm riêng cho quãng chạy, chưa tính phanh.
- **Tránh tự bào sức.** Cùng tầm xa và cùng độ bật, đập hết lực tốn thêm 0,408 điểm so với nửa lực. Khi bị ép, chặn ngắn đỡ tốn hơn phông sâu. Phông sâu có thể cho bạn thời gian giảm tốc, nhưng không tự nạp lại thanh xanh.

## Di chuyển

Tâm vận động viên chạy từ cách lưới 0,55 m đến 6,60 m trên nửa sân của mình. Một chiều dài 6,05 m, đi về 12,10 m. Chạy chéo tính theo đường thực đi.

| Tốc độ | Trước mỗi mét | Mới mỗi mét | 6,05 m đều | 12,10 m đều | 12,10 m có tăng tốc và phanh |
|---|---:|---:|---:|---:|---:|
| 1,5 m/s | 0,0110 | 0,0110 | 0,067 | 0,133 | ≈ 0,141 |
| 4 m/s | 0,0234 | 0,0284 | 0,172 | 0,344 | ≈ 0,387 |
| 6,5 m/s | 0,0400 | 0,0500 | 0,303 | 0,605 | ≈ 0,703 |

Các cột chạy đều chỉ tính quãng đường ở mức mỏi bằng 0. Cột cuối là ví dụ tính số theo công thức bên dưới, xuất phát đứng yên, tăng tốc và phanh thẳng ở 32 m/s², dừng ở mỗi đầu rồi quay lại ngay, có tích lũy mỏi. Trận thật còn phụ thuộc hướng chạy, gia tốc và vận tốc từng bước. Không cộng cả hai cột đi về cho cùng một lần chạy.

## Công thức để đối chiếu mã

Các biểu thức bên dưới dùng dấu chấm thập phân. Khoảng cách tính bằng mét, thời gian bằng giây. Hàm e(a,b,x) dùng t = clamp((x−a)/(b−a), 0, 1) và trả về t²(3−2t).

### 1. Trừ điểm cá nhân

Với mỗi động tác hoặc bước di chuyển, E là công cơ bản, X là phần bùng nổ, C là khoản chỉ trừ vào thanh. S là mức mỏi ngắn hạn bắt đầu ở 0, K là hệ số tiêu hao mặc định bằng 1.

```
chi phí cá nhân = K × (E × (1 + 0.12S) + 0.60X + C)
S sau động tác = min(1, S + 0.56E)
thanh còn lại = max(0, thanh trước − chi phí cá nhân)
```

Phần chung 0,22 trừ riêng trước khi tính cú đánh, không nhân K. Trước đây phần chung là 0,25 và C bằng 0. C không làm tăng S. Mục tiêu khoảng 200 lượt ở mức đầu 100 tương ứng mỗi người trung bình mất 0,22 chung và 0,28 cá nhân mỗi lượt. Mức đầu 80 tương ứng khoảng 160 lượt cùng nhịp. Không có giới hạn cứng.

### 2. Vung vợt

- R = e(2,12,d), với d là khoảng cách từ chỗ chạm cầu đến đích trên mặt sân.
- H = e(0.65,1.35,tầm với ngang / 0.95). L = 1 − e(0.42,1.42,độ cao chạm / 0.95). Hệ số 0,95 là tỉ lệ mô hình người.
- Lấy P từ lực nút đã xử lý. Nếu không có lực nút, dùng cột cuối với V là tốc độ đầu ra tính bằng m/s.

| Cú | Công tay A | P tự tính |
|---|---|---|
| Bỏ | 0.018 + 0.022P + 0.034R | 0.16 + 0.35R |
| Tạt | 0.042 + 0.056P² + 0.024R | 0.35 + 0.65e(8,38,V) |
| Phông | 0.047 + 0.060P² + 0.066R + 0.022L | 0.35 + 0.65R |
| Đập | 0.065 + 0.34P² + 0.024R | 0.60 + 0.40e(16,55,V) |

- Chặn đập bằng bỏ nhỏ nhân A với 0,72. Đỡ đập được tính khi cú trước là đập, cú trả không phải đập, không bị đánh dấu lỗi lưới và độ sâu dự kiến không quá 6,70 m.
- Với và hạ người U = 0.055H + 0.065L. Trái tay cộng T = 0.038 nếu cao trên 1,85 m trong mô hình, còn lại 0.014. Thuận tay T = 0.
- Bật và tiếp đất G = 0.17J khi đập, giả đập hoặc Trickshot. Còn lại G = 0.
- Chuẩn bị M chỉ tính một mức, theo thứ tự Trickshot 0.100, hai nhịp 0.055, giả đập 0.045, bình thường 0. Giả đập dưới 32% lực dùng công tay bỏ nhỏ.
- Điều hướng dựa vào độ lệch ngang tuyệt đối b từ vị trí chạm đến đích thực tế. Đánh dọc biên lệch dưới 35 cm không tốn thêm. Chỉ giữ nút không mất sức.

```
E = A + G + T + U + M
X = G + U + (0.34P² nếu đập thật, còn lại 0)
C = e(0.35,4.5,b) × (0.012 + 0.018P)
    + (0.040 × e(4,16,tốc độ cầu tới) nếu đỡ đập, còn lại 0)
```

Phát cầu dùng riêng E = 0.030 hoặc 0.075, X = C = 0. Vung hụt không trừ phần chung, R = C = 0, dùng lực đã chọn hoặc 1 nếu không có. Trickshot hụt dùng riêng E = 0.18.

Ví dụ nhảy đập hết lực trong bảng có E = 0.065 + 0.34 + 0.012 + 0.17 = 0.587, X = 0.51. Tổng mất 0.22 + 0.587 + 0.60 × 0.51 = 1.113. Đối thủ mất 0,22 và chi phí chạy của họ. Nếu họ chặn lại thì tính lượt mới.

### 3. Bộ pháp từng bước

Với bước dài dt, d là quãng đường thực sau khi giới hạn vị trí trong sân. u và w là vectơ vận tốc đầu và cuối bước. k = 0.00125 khi tăng tốc, 0.0008 khi phanh.

```
v = (|u| + |w|) / 2
Δ = |w| − |u|
r = e(1.5,6.5,v)
S trước khi trừ = S × exp(−dt × (0.045 + 0.39 × (1 − r)))
Q = d × (0.011 + 0.014r)
Z = v × (k × |Δ| + 0.00145 × max(0, |w − u| − |Δ|))
E = Q + Z
X = Z + rQ
C = 0.010 × d × r
```

Z tính cả chuyển hướng khi giữ nguyên tốc độ. S giảm nhanh hơn khi đi chậm. C không tính theo số khung hình hay số lần bấm.

### 4. Đầu pha và chế độ sự nghiệp

- n là tổng điểm hai bên đã chơi qua các hiệp. Đấu nhanh và bot bắt đầu ở max(80, 100 − n). Pha 1 có 100, pha 2 có 99, từ pha 21 có 80. Trong pha vẫn có thể xuống 0.
- Trong sự nghiệp, chỉ số thể lực = min(100, 50 + 2 × endurance trang bị + điểm tập luyện). Tập luyện tối đa 26. Gọi D là phần vượt 50. K = 1 − 0.007D. Chỉ số 100 giảm 35% chi phí cá nhân.
- Mức đầu pha của người chơi sự nghiệp = min(100, max(80 + 0.34D, 100 − n × clamp(1 − 0.014D,0.3,1)) + thưởng nước). Uống hồi ngay theo vật phẩm. Nửa mức hồi cao nhất trong hiệp được cộng vào đầu các pha còn lại của hiệp. Đấu nhanh chỉ hồi ngay 30.
- Pha lưu từ phiên bản cũ tiếp tục dùng mức trừ cũ đến hết pha để phát lại đúng thao tác. Từ pha sau áp dụng mức mới.

### 5. Giới hạn thay đổi

Công thức mới chỉ cập nhật rallyEnergy. S và cách game chuyển thể lực thành mức mệt vẫn giữ nguyên. Tại cùng thể lực, mức mỏi và tình huống, vận tốc, độ sâu và quỹ đạo dùng công thức cũ. Qua nhiều lượt, hai bên có thể mệt vào thời điểm khác trước.

Mã đối chiếu nằm ở Player._work, Player.swingCost, Player.footwork và Match.hit trong lib/match.dart. Phần sự nghiệp nằm trong lib/career_match.dart và lib/career_store.dart.
