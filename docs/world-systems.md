# World Systems & Social — Alley Cat Sanctuary

## 1. Kiến trúc Server & Multi-Place

Tách game thành 2 Place trong cùng 1 Universe (Roblox tự động scale số lượng server):

* **Main Game Place (8–10 người/server):**
  * Đủ đông để tạo không khí sự kiện và khoe mèo (Flex), nhưng vẫn nhẹ để mỗi người sở hữu 1 lô đất (Plot) làm **Sanctuary** mà không gây lag.
  * Khi người chơi rời server, lô đất được giải phóng ngay cho người mới vào.
* **Trading Plaza Place (30–50 người/server):**
  * Sub-place riêng, không load thành phố hay Sanctuary -> tối ưu hiệu năng cho chợ giao dịch đông người.
  * Người chơi dịch chuyển sang qua cổng/nút **Trading Plaza** trên UI (dùng `TeleportService`).

---

## 2. Cơ chế Spawn ngoài Map (Per-Player Claim)

**Không dùng cơ chế "ai nhanh thì nhặt"** để tránh exploit teleport cướp mèo gây ức chế.

* **Cách hoạt động:** Khi mèo hiếm hoặc mèo Event spawn tại một vị trí (tồn tại 3–5 phút), mọi người chơi trong server đều thấy và có thể chạy tới.
* **Giới hạn mỗi người:** Mỗi người chơi có **1 lượt tương tác / Taming Minigame** cho mỗi điểm spawn đó.
* **Đồng bộ trạng thái:** Server lưu danh sách `claimedUserIds` cho từng điểm spawn. Sau khi người chơi bắt thành công hoặc thất bại, Client ẩn con mèo đó đi với riêng họ; những người chơi khác vẫn tương tác bình thường đến khi hết giờ.

---

## 3. Chu kỳ Ngày/Đêm & Thời tiết (Day/Night & Weather)

Đồng bộ toàn server qua các Attributes trên `ReplicatedStorage.WorldState`:

* **Chu kỳ Ngày/Đêm (20 phút/vòng):**
  * **Ban ngày (12 phút):** Tầm nhìn rõ, mèo trong Sanctuary hồi năng lượng/giảm tốc độ tụt thanh no (Food Bowl). Phù hợp câu cá và lục tìm.
  * **Ban đêm (8 phút):** Giảm tỉ lệ Common, tăng tỉ lệ xuất hiện mèo **Epic/Legendary** ngoài map và mở khóa đột biến **Spectral**.
* **Hệ thống Thời tiết (đổi mỗi 10–15 phút, hoặc bị ghi đè bởi Server Boost):**
  * **Sunny (Nắng — 55%):** Mặc định, cộng 10 điểm phần trăm vào bonus Mood khi online.
  * **Rain (Mưa — 25%):** Mở khóa đột biến **Drenched (12%)**, tăng tốc độ cắn câu khi Fishing.
  * **Snow (Tuyết — 15%):** Mở khóa đột biến **Frosted (10%)**, xuất hiện thêm mèo *Norwegian Forest / Russian Blue*.
  * **Fog / Starry Night (Sương mù / Đêm sao — 5%):** Tăng nhẹ tỉ lệ gặp **Secret** và **Odd-Eyed**.

---

## 4. Sự kiện Toàn Server (Server-wide Events)

Cứ **20–30 phút** server tự kích hoạt 1 sự kiện ngẫu nhiên (tồn tại 5 phút), kèm thông báo banner + cột sáng chỉ đường (Beacon) trên map:

| Sự kiện | Địa điểm | Cơ chế & Phần thưởng |
| :--- | :--- | :--- |
| **Fish Truck Spill** *(Xe chở cá bị lật)* | Fisherman's Pier | Cá tươi rơi đầy đường (nhặt miễn phí thành Bait cao cấp) + xuất hiện đàn mèo Epic/Legendary để chơi Taming Minigame. |
| **Blood Moon** *(Đêm Trăng Máu)* | Toàn map (trọng tâm Mansion Rooftops) | Bầu trời chuyển đỏ, mở khóa tỉ lệ xuất hiện **Lykoi**, **Male Calico**, **Chimera** và tăng đột biến **Spectral** lên 15%. |
| **Traveling Merchant** *(Thương nhân lưu động)* | City Park / Old Town | *(Lịch cố định: 10 phút mỗi giờ)* Bán Mồi hiếm (High-tier Bait), đồ trang trí Sanctuary giới hạn bằng **Paw Coins** (van xả tiền Endgame). |
| **Salmon Rain** *(Server Boost — Trả phí)* | Toàn map | Kích hoạt bằng Developer Product (15 phút): x4 Luck toàn server, mưa hiệu ứng cá hồi, hiển thị tên người tài trợ toàn server. |

---

## 5. Tăng trưởng Offline (Offline Progression)

Giữ chân người chơi quay lại mỗi ngày mà không cần server chạy ngầm:

* **Tính toán:** Lưu `lastLogoutTime` khi người chơi thoát game. Khi đăng nhập lại:
  $$\text{OfflineSeconds} = \min(\text{os.time()} - \text{lastLogoutTime},\ 28800)$$
  *(Trần tối đa 8 tiếng = 28,800 giây; có thể nâng lên 12 tiếng bằng cấp Sanctuary hoặc Gamepass).*
* **Thu nhập Offline:** Chỉ nhận Paw Coins. Dùng Tier Buff, Furniture Mood và Lazy Mood tại lúc thoát, với Weather Mood bằng 0. Bát ăn đầy (`foodLevel = 100`) duy trì được 4 tiếng (`14,400 giây`) và tiếp tục vơi dần khi offline:
  * Thời gian còn thức ăn $t_{\text{fed}} = \min\left(\text{OfflineSeconds},\ \frac{\text{foodLevel}}{100} \times 14400\right)$ nhận **30%** tổng thu nhập/phút của **Sanctuary Crew**.
  * Thời gian sau khi cạn bát $t_{\text{hungry}} = \text{OfflineSeconds} - t_{\text{fed}}$ nhận **15%** tổng thu nhập/phút. Khi đăng nhập lại, `foodLevel` tự động trừ phần đã tiêu thụ.
* **Hiển thị:** Bật popup *"Welcome Back!"* liệt kê số **Paw Coins** nhận được và thời gian offline được tính thưởng, kèm nút bấm **Claim** (và tùy chọn **x2 bằng Robux/Golden Catnip**).

---

## 6. Giao dịch & Xã hội (Trading Plaza & Index)

* **Cat Index (Sổ tay sưu tầm):**
  * Ghi nhận mọi giống mèo từng sở hữu (tách tab Thường / Đột biến / Ngoại cỡ).
  * Mốc thưởng (25%, 50%, 75%, 100%): tặng **Golden Catnip**, danh hiệu (Title) hiển thị trên đầu nhân vật, và buff vĩnh viễn (+5% đến +15% Luck).
* **Luồng Giao dịch (Anti-Scam Trading):**
  * Hai người chơi gửi yêu cầu Trade -> Mở giao diện đặt mèo hoặc **Paw Coins** (áp dụng **5% Trading Tax** trên phần Paw Coins).
  * **Xác nhận 2 bước:** Khi có bất kỳ thay đổi nào trên bàn trade, nút *Accept* bị khóa 3 giây để chống lừa đảo đổi đồ phút chót.
  * Server xác thực quyền sở hữu, khóa phiên giao dịch (atomic swap) và ghi nhận **Trade Log** để chống nhân bản (dupe).
* **Bảng xếp hạng (Leaderboards):** Đặt tại khu trung tâm của Main Game & Trading Plaza, cập nhật định kỳ qua `OrderedDataStore` cho 3 mục: *Top Paw Coins*, *Heaviest Cat (Con mèo nặng nhất)*, và *Most Cat Index*.
