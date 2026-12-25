# TÀI LIỆU DỮ LIỆU GAME: HỆ THỐNG GIẢI ĐẤU, QUY TẮC TÍNH ĐIỂM & LỘ TRÌNH VĐV

Tài liệu này đã được chuẩn hóa toàn bộ tên gọi (phiên bản giả tưởng an toàn bản quyền, ngắn gọn, dễ hiểu) để làm dữ liệu đầu vào (context / specification) cho các công cụ AI Dev xây dựng game cầu lông thương mại.

---

## 1. TỔ CHỨC & HỆ THỐNG GIẢI ĐẤU

- **Tổ chức thế giới:** `WBL` (*World Badminton League*)
- **Hệ thống chuyên nghiệp thường niên:** `Pro Tour`
- **Hệ thống giải quốc gia:** `National League`

### 1.1. Major Events (Các giải đấu danh giá nhất)
Không nằm trong chu kỳ Pro Tour thường niên:
- **World Games** (Đại hội Thế giới – 4 năm/lần, 5 nội dung: Đơn nam, Đơn nữ, Đôi nam, Đôi nữ, Đôi nam nữ)
- **World Crown** (Giải Vô địch Thế giới – hàng năm, trừ năm có World Games)
- **Intercontinental Cup** (Cúp Liên lục địa)
- **Men's World Cup** (Cúp Đồng đội Nam thế giới)
- **Women's World Cup** (Cúp Đồng đội Nữ thế giới)
- **Mixed Nations Cup** (Cúp Đồng đội Hỗn hợp thế giới – thi đấu đủ 5 nội dung)
- **Asia Games** (Đại hội Châu Á – 4 năm/lần)
- **Asia Cup / Asia Crown** (Giải Vô địch Châu Á)
- Khác: Giải Trẻ thế giới (`World Junior Cup`).

### 1.2. Pro Tour & Challenger (Hệ thống tích lũy điểm thường niên)

| Phân nhóm | Tên giải (Tier) | Số lượng / năm (gợi ý) | Điểm thưởng Vô địch | Tiền thưởng tối thiểu (USD) | Đặc điểm & Điều kiện |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **Pro Tour** | **Tour Finals** | 1 | 12.000 | 1.500.000 | Chung kết năm – Top 8 VĐV/cặp đôi |
| **Pro Tour** | **Masters 1000** | 4 | 12.000 | 1.000.000 | Đỉnh cao thường niên (gồm **Royal Classic 1000**) |
| **Pro Tour** | **Masters 750** | 6 | 11.000 | 750.000 | Quy tụ hầu hết các tay vợt top đầu |
| **Pro Tour** | **Masters 500** | 9 | 9.200 | 420.000 | Giải đấu hạng cao, cạnh tranh lớn |
| **Pro Tour** | **Open 300** | 11 | 7.000 | 210.000 | Giải mở rộng hạng trung |
| **Pro Tour** | **Open 100** | Tùy mùa | 5.500 | ~100.000 | Cửa ngõ từ Challenger lên Pro Tour |
| **Challenger** | **Challenger 200** | Tùy mùa | ~4.000 | — | Bước đệm quan trọng lên Pro Tour |
| **Challenger** | **Challenger 100** | Tùy mùa | ~2.500 | — | Cọ xát khu vực |
| **Challenger** | **Rookie Cup** | Tùy mùa | ~1.700 | — | Giải khởi đầu để kiếm điểm đầu tiên |

---

## 2. QUY TẮC TÍNH ĐIỂM

### 2.1. Cách tính điểm xếp hạng thế giới (WBL World Ranking)
- **Chu kỳ:** 52 tuần gần nhất (cập nhật hàng tuần). Hết 52 tuần, điểm giải cũ bị trừ đi (bảo vệ điểm).
- **Số lượng giải tính điểm:** Tối đa **10 giải có số điểm cao nhất** trong vòng 52 tuần. (Nếu thi đấu ≤ 10 giải thì cộng tất cả).
- **Nguyên tắc:** Càng vào vòng sâu điểm càng cao. Các con số (`1000`, `750`, `500`, `300`, `100`) là cấp độ giải, không phải điểm thưởng trực tiếp.

### 2.2. Luật tính điểm trên sân đấu (Chuẩn mới 3×15)
*Gợi ý cho game: Dùng trực tiếp thể thức **3×15** (hoặc tùy chọn **1 set 15 điểm** / **3 set chạm 11** cho chế độ chơi nhanh trên mobile).*

| Tiêu chí | Luật chuẩn mới (3×15) |
| :--- | :--- |
| **Số ván đấu** | 3 ván thắng 2 |
| **Điểm thắng 1 ván** | **15 điểm** (tính điểm trực tiếp mỗi pha cầu) |
| **Khi hòa (Deuce)** | **14–14** (phải thắng cách biệt 2 điểm) |
| **Điểm chạm trần (tối đa)** | **21** (hòa 20–20 ai ghi điểm 21 thắng) |
| **Nghỉ giữa ván (60s)** | Khi 1 bên đạt **8 điểm** |
| **Đổi sân ở ván 3** | Khi 1 bên đạt **8 điểm** |
| **Nghỉ giữa 2 ván** | 120 giây |

---

## 3. BẢN ĐỒ LỘ TRÌNH VĐV (ROADMAP 5 CHẶNG)

### CHẶNG 1: PHONG TRÀO & ĐỊA PHƯƠNG (`level: local`)
- **1.1. Club Cup:** Giải nội bộ câu lạc bộ / trường học.
- **1.2. City Cup:** Giải cấp quận / huyện.
- **1.3. Metro Cup:** Giải vô địch tỉnh / thành phố.
- **Mốc mở khóa (Unlock):** Vào đội năng khiếu, mở khóa hệ thống giải Trẻ Quốc gia.

### CHẶNG 2: GIẢI TRẺ QUỐC GIA (`level: national_junior`)
*Đơn vị tổ chức: National League*
- **2.1. Club Nationals:** Giải các câu lạc bộ toàn quốc.
- **2.2. Junior U15 / U17:** Giải thiếu niên theo nhóm tuổi.
- **2.3. Junior U19:** Giải trẻ quốc gia (sân chơi quan trọng nhất lứa trẻ).
- **Mốc mở khóa (Unlock):** Giành huy chương U17/U19 → Vào **Đội tuyển Trẻ Quốc gia**.

### CHẶNG 3: ĐỈNH CAO QUỐC GIA (`level: national_senior`)
- **3.1. National Team Cup:** Giải vô địch đồng đội quốc gia (nam, nữ, hỗn hợp).
- **3.2. National Open:** Giải cá nhân quốc gia (tranh vị trí số 1 trong nước ở 5 nội dung).
- **3.3. National Games:** Đại hội thể thao toàn quốc (chu kỳ 4 năm/lần).
- **Mốc mở khóa (Unlock):** Lọt vào nhóm dẫn đầu → Lên **Đội tuyển Quốc gia**, mở khóa suất dự giải quốc tế.

### CHẶNG 4: ĐẤU TRƯỜNG CẤP THẤP (`level: international_challenger`)
- **4.1. Rookie Cup:** Cấp độ khởi điểm để kiếm những điểm xếp hạng đầu tiên.
- **4.2. Challenger 100:** Cọ xát và tích lũy điểm khu vực.
- **4.3. Challenger 200:** Bước đệm cao nhất của nhóm Challenger.
- **Mốc mở khóa (Unlock):** Tích lũy điểm đạt khoảng **Top 100 – 150 thế giới** để đủ điều kiện đăng ký `Pro Tour`.

### CHẶNG 5: ĐỈNH CAO THẾ GIỚI (`level: international_pro_major`)
- **5.1. Cửa ngõ Pro Tour:** `Open 100` → `Open 300`.
- **5.2. Tầng cao Pro Tour:** `Masters 500` → `Masters 750` → `Masters 1000` (gồm `Royal Classic 1000`).
- **5.3. Chung kết năm:** `Tour Finals` (chỉ dành cho Top 8 thế giới cuối năm).
- **5.4. Major Events (Đỉnh cao sự nghiệp):**
  - Đồng đội thế giới: `Men's World Cup`, `Women's World Cup`, `Mixed Nations Cup`.
  - Khu vực Châu Á: `Asia Cup / Asia Crown`, `Asia Games`.
  - Cúp Liên lục địa: `Intercontinental Cup`.
  - Vô địch Thế giới: `World Crown`.
  - Đỉnh cao 4 năm/lần: `World Games`.

---

## 4. CHẾ ĐỘ BỘ SƯU TẬP: 'SUPER GRAND SLAM' (`mode: super_grand_slam`)

Đây là chế độ thử thách thành tựu cao nhất sự nghiệp (End-game Achievement / Trophy Room), yêu cầu người chơi thu thập đủ **9 danh hiệu đỉnh cao** ở cấp độ thế giới và châu lục để trở thành huyền thoại.

| STT | Tên an toàn trong game | Loại giải / Chu kỳ | Ghi chú vai trò |
| :-: | :--- | :--- | :--- |
| 1 | **World Games** (Đại hội Thế giới) | 4 năm/lần | Đỉnh cao nhất |
| 2 | **World Crown** (Vô địch Thế giới) | Thường niên (trừ năm có World Games) | Danh hiệu cá nhân lớn nhất hàng năm |
| 3 | **Intercontinental Cup** | Cúp Liên lục địa | Đấu trường liên lục địa |
| 4 | **Men's World Cup** *(hoặc Women's World Cup)* | Đồng đội Nam / Nữ | Giải đồng đội theo giới tính |
| 5 | **Mixed Nations Cup** | Đồng đội Hỗn hợp | Giải đồng đội 5 nội dung |
| 6 | **Asia Games** (Đại hội Châu Á) | 4 năm/lần | Đỉnh cao cấp độ châu lục |
| 7 | **Asia Cup / Asia Crown** | Vô địch Châu Á | Giải cá nhân vô địch châu lục |
| 8 | **Royal Classic 1000** *(hoặc London Masters 1000)* | Thường niên (Masters 1000) | Giải lâu đời nhất hệ thống Masters 1000 |
| 9 | **Tour Finals** | Cuối năm (Top 8) | Chung kết mùa giải Pro Tour |

- **Điều kiện hoàn thành:** Giành chức vô địch ít nhất **1 lần** ở mỗi giải đấu trong danh sách 9 cúp trên trong cùng một hồ sơ sự nghiệp (Career Mode).
- **Gợi ý thiết kế cho AI Dev:** Hiển thị dạng **Trophy Room / Lưới 9 ô cúp** (cúp chưa đạt hiển thị bóng mờ + điều kiện mở khóa, cúp đã đạt sáng màu vàng kim + ghi nhận năm vô địch). Khi đạt 9/9 cúp, mở khóa danh hiệu **Legend / Super Grand Slam Champion**.