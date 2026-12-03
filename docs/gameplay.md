# Core Gameplay & Minigames — Alley Cat Sanctuary

## 1. Hệ thống Thu phục Mèo (Hybrid Gacha System)

Tách biệt thành 2 cơ chế để vừa **dễ farm số lượng lớn**, vừa tạo **kịch tính & cảm giác săn bắn** cho mèo hiếm.

### Khởi đầu tại The Alley

Profile mới có nhà Lv.1, Z1, bát ăn đầy, ví và kho trống. Tặng Dried Sardine bằng số slot Crew khởi đầu một lần. Khi hết mồi cơ bản, giữ tương tác tại đống carton Z1 như Scavenging để lấy một Dried Sardine miễn phí. Mỗi lượt kiểm tra lại kho. Từ Phase 2 có thể chọn nhặt một Scrap thay cho mồi. Gỗ, vải và carton cùng cộng vào một số Scrap.

Mèo mới tự vào Crew nếu còn chỗ. Kho tính cả mèo đã xếp đội. Mỗi uid chỉ ở một đội hoặc dự bị. Khi đầy, cho đổi đội hoặc thả thủ công mèo dự bị chưa khóa sau xác nhận. Bản thử dùng sức chứa bằng tổng slot hai đội ở tier tối đa, chưa bán mở rộng.

### A. Sanctuary Lure (Gacha nhanh tại Khu trú ẩn)
* **Mục đích:** Farm nhanh các giống **Common – Rare** (và tỉ lệ rất nhỏ ra Epic), săn Weight/Mutation hoặc hoàn thành Cat Index.
* **Luồng hoạt động:**
  1. Đặt **Bait** vào bát mồi tại Sanctuary (có thể mở nhiều bát cùng lúc bằng nâng cấp hoặc Gamepass).
  2. Thùng carton / bụi cây rung lắc trong 10 giây -> Hiện kết quả server đã roll khi đặt mồi (**Breed + Weight + Mutation + Trait**).
  3. Mèo nhảy ra -> Bấm tương tác để nhận luôn (hoặc **Auto-Collect** nếu có Gamepass).
* **Tối ưu trải nghiệm:** Hỗ trợ **Auto-Delete / Auto-Release** theo độ hiếm hoặc cân nặng để tránh đầy kho khi treo máy (AFK).

### B. Wild Encounter & Taming Minigame (Săn mèo ngoài thành phố & Event)
* **Mục đích:** Thu phục mèo **Epic, Legendary, Secret** xuất hiện ngoài map hoặc trong **Server Event**.
* **Luồng hoạt động:**
  1. **Phát hiện:** Mèo hiếm xuất hiện ngẫu nhiên tại khu vực tương ứng (kèm hiệu ứng ánh sáng/âm thanh báo hiệu).
  2. **Đặt mồi & Kích hoạt:** Người chơi tiến lại gần và chọn **Bait** để dụ (theo điều kiện vùng trong progression.md).
  3. **Taming Minigame (3–6 giây, kiểu *Fisch*):**
     * Màn hình hiện thanh **Bond Bar** (thanh độ thân thiết) và một biểu tượng **Mèo** di chuyển lên/xuống ngẫu nhiên.
     * Người chơi giữ/nhả chuột (hoặc chạm màn hình trên mobile) để giữ vùng xanh (**Petting Zone**) bám theo biểu tượng Mèo.
     * **Độ khó scale theo chỉ số:** Rarity càng cao -> tốc độ đổi hướng càng gắt; Weight càng nặng -> thanh tiến độ đầy càng chậm; Mutation hiếm -> có hiệu ứng giật/nhiễu nhẹ.
  4. **Kết quả:**
     * **Thắng:** Mèo vào kho theo quy tắc khởi đầu, hiện bảng khoe chỉ số (Rarity, Weight, Mutation, Trait) kèm thông báo toàn server nếu là Legendary/Secret.
     * **Thua:** Mèo chạy mất, tiêu hao 1 mồi. *(Anti-frustration: Người chơi vẫn nhận 1 chút Scrap hoặc điểm Pity tăng nhẹ độ rộng Petting Zone cho lần sau).*

---

## 2. Hoạt động Kiếm Tài nguyên (Active Gathering)

Thay cho việc "đập hòm/đánh quái", người chơi kiếm **Bait** và **Scrap** qua 3 hoạt động nhẹ trong thành phố:

* **Câu cá (Fishing):** Tương tác tại các điểm câu (Cảng cá, Hồ công viên) -> minigame bấm đúng nhịp 1–2 giây để lấy cá tươi làm **Bait** (cá thường -> cá hồi -> cá ngừ đại dương).
* **Lục tìm (Scavenging):** Tìm các đống thùng carton, bãi phế liệu hồi sinh định kỳ quanh map -> bấm giữ 1 giây (hoặc để mèo trong đội hình tự chạy tới lục) để lấy **Scrap** (gỗ, carton, vải).
* **Nhiệm vụ vặt (NPC Errands):** Các NPC trong khu phố (bà bán cá, chủ tiệm cà phê) giao quest ngắn (tìm đồ thất lạc, giao cá, chụp ảnh mèo) -> thưởng **Paw Coins** và **Golden Catnip**.

---

## 3. Quản lý Khu trú ẩn (Sanctuary Loop)

* **Đồ trang trí (Furniture):** Dùng **Scrap + Paw Coins** chế tạo/nâng cấp (Hộp giấy -> Đệm ấm -> Nhà cây -> Biệt thự mèo). Mỗi món đóng góp vào tổng bonus Furniture Mood dùng trong công thức thu nhập ở [economy.md](economy.md).
* **Bát ăn (Food Bowl — Soft Upkeep):** Đổ thức ăn để duy trì thanh no (đầy bát 100% dùng được 4 giờ). Khi thanh no về 0, mèo chuyển sang trạng thái *Ngủ gật* (giảm 50% sản lượng, không bao giờ bỏ đi hay chết).
* **Phân bổ đội hình:**
  * **Active Squad (3 slot ở Lv.1–2, 4 ở Lv.3, 5 ở Lv.4, 6 ở Lv.5):** Mèo đi theo người chơi ngoài thành phố để kích hoạt **Kỹ năng bản năng** (nhảy cao, tìm rương, mang vác) và khoe (Flex).
  * **Sanctuary Crew (4–18 slot):** Mèo ở nhà tự động chạy quanh Sanctuary và tha **Paw Coins** về định kỳ (hoạt động cả khi Offline).

---

## 4. Kỹ năng Bản năng theo Giống (Breed Passives)

Mỗi nhóm giống có 1 kỹ năng thực dụng để phục vụ khám phá map và farm *(không cộng dồn khi lắp trùng nhóm kỹ năng trong Active Squad — chỉ tính 1 con nhằm khuyến khích phối hợp đa dạng giống mèo)*:

| Nhóm / Giống tiêu biểu | Kỹ năng (Passive) | Công dụng thực tế |
| :--- | :--- | :--- |
| **Maine Coon / Norwegian Forest** | *Heavy Lifter* | Dự kiến tăng sức chứa khi Scavenging. Chưa bật khi chưa đo sức chứa. |
| **Bengal / Savannah F1** | *High Jumper* | Cho phép người chơi nhảy cao / leo lên các khu vực mái nhà bị khóa. |
| **Sphynx / Russian Blue** | *Treasure Sense* | Hiện viền phát sáng (highlight) rương ẩn, đống rác xịn và mèo Secret gần đó. |
| **Siamese / Ragdoll** | *Charm* | Dự kiến mở rộng vùng xanh (Petting Zone) khi chơi Taming Minigame. |
| **Orange Cat** | *One Braincell* | Random mỗi 2 phút: 85% không làm gì, 15% tự đào ra Scrap hoặc Bait (tối đa bằng bậc Zone cao nhất đã mở khóa, không bao giờ ra Premium Bait). |
