# Map, Progression & RNG Balancing — Alley Cat Sanctuary

## 1. Lộ trình Khu vực (Zone Progression)

Mở map kết hợp **Paw Coins + Yêu cầu kỹ năng/tiến độ** để giữ đúng tinh thần khám phá thay vì chỉ cày tiền mua cổng.

| Zone | Tên EN (Source) | Điều kiện mở khóa | Mèo đặc trưng | Hoạt động chính |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **The Alley** | Mặc định | Tabby, Orange Cat, Tuxedo (Common) | Lục thùng rác (Scrap cơ bản), khu Sanctuary khởi đầu |
| **2** | **City Park** | 650 Paw Coins + Sanctuary Lv.2 | Siamese, British Shorthair, Persian (Uncommon) | Hồ câu cá (Bait cơ bản), NPC Errands |
| **3** | **Old Town** | 25,000 Paw Coins + 6 giống trong Cat Index | Maine Coon, Ragdoll, Russian Blue, Scottish Fold (Rare) | Tiệm cà phê, rương ẩn (*Treasure Sense*) |
| **4** | **Fisherman's Pier** | 250,000 Paw Coins + Sanctuary Lv.4 | Sphynx, Bengal, Munchkin, Norwegian Forest (Epic) | Cảng câu cá xịn (Cá hồi/Cá ngừ), nơi diễn ra *Fish Truck Spill* |
| **5** | **Mansion Rooftops** | 2,500,000 Paw Coins + có mèo **High Jumper** trong Active Squad | Savannah F1, Lykoi, Sokoke, Peterbald (Legendary) + **Secret** | Leo mái nhà, săn mèo đột biến ban đêm & *Blood Moon* |

---

## 2. Cấp độ Khu trú ẩn (Sanctuary Tiers)

Nâng cấp bằng **Paw Coins + Scrap**. Mỗi cấp thay đổi ngoại hình căn cứ và mở rộng giới hạn vận hành:

| Tier | Tên EN (Source) | Chi phí nâng cấp | Lure Bowls (Bát dụ) | Sanctuary Crew (Mèo cày) | Active Squad | Tier Buff |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **Lv.1** | Cardboard Shelter | Mặc định | 1 | 4 | 3 | x1.0 |
| **Lv.2** | Cozy Hideout | 350 Paw Coins + 25 Scrap | 2 | 7 | 3 | x1.15 |
| **Lv.3** | Cat Tree Park | 10,000 Paw Coins + 90 Scrap | 3 | 10 | 4 | x1.35 |
| **Lv.4** | Luxury Cat Villa | 80,000 Paw Coins + 140 Scrap | 4 | 14 | 5 | x1.6 |
| **Lv.5** | Royal Cat Mansion | 1,200,000 Paw Coins + 250 Scrap | 5 *(+2 Gamepass)* | 18 | 6 | x2.0 |

Luồng khởi đầu hướng tới bát mồi trước, sau đó đủ 4 Crew, mua Cardboard Cushion,
nâng Cozy Hideout và mở City Park. Quà nhận một lần, lưu trong profile:
First friend: 100 xu + 5 Scrap; đủ 4 Crew: 250 xu + 10 Scrap;
Cardboard Cushion: 150 xu + 10 Scrap; Cozy Hideout: 350 xu + 5 Scrap.
Profile cũ đủ điều kiện cũng nhận mỗi mốc một lần. Các giá khu/cấp sau giữ nguyên.

### Đồ trang trí Khu trú ẩn (Furniture — Trần tổng +60% Mood)

Mỗi món mua 1 lần và cộng dồn vào `Furniture Mood` trong công thức thu nhập ở [economy.md](economy.md):

| Tier | Tên EN (Source) | +Furniture Mood | Giá Paw Coins | Giá Scrap |
| :--- | :--- | :---: | :---: | :---: |
| **T1** | Cardboard Cushion | +5% | 50 | 15 |
| **T2** | Cozy Pet Bed | +8% | 800 | 40 |
| **T3** | Wooden Cat Tree | +12% | 10,000 | 90 |
| **T4** | Fisherman Hammock | +15% | 110,000 | 180 |
| **T5** | Royal Velvet Throne | +20% | 1,300,000 | 350 |

---

## 3. Bảng Tỉ lệ & Hệ số (RNG & Multipliers)

### A. Độ hiếm (Rarity) & Thu nhập gốc
Đây là trọng số gốc. Với Lure, dùng cấp thấp hơn giữa vùng đã mở cao nhất và vùng của mồi. Giữ các giống từ Z1 đến cấp đó theo bảng vùng. Legendary và Secret luôn bị loại khỏi Lure. Mồi Z5 không cải thiện Lure so với Z4 nên chỉ dùng ngoài map.

Wild dùng vùng của điểm spawn và các vùng trước đó. Chỉ thêm Secret ở Z5 khi có Blood Moon hoặc Fog / Starry Night. Lykoi cần Blood Moon. Fish Truck Spill dùng riêng nhóm Epic và Legendary tại Z4, vẫn áp dụng điều kiện của Lykoi. Blood Moon áp dụng hiệu ứng toàn map, giữ điều kiện vùng.

Loại bậc không còn giống, áp dụng Luck rồi chuẩn hóa. Chọn đều giữa các giống hợp lệ trong bậc. Pool rỗng thì hủy trước khi trừ mồi. Wild roll giống chung khi spawn, chỉ dùng Luck toàn server. Mồi khi bắt phải đạt cấp vùng của điểm spawn. Luck cá nhân chỉ dùng ở Lure. Xem [kết quả tính](balance.md).

| Rarity | Sanctuary Lure | Wild Encounter | Base Income (Paw Coins/phút) |
| :--- | :---: | :---: | :---: |
| **Common** | 65% | 35% | 10 |
| **Uncommon** | 25% | 30% | 35 |
| **Rare** | 8.5% | 20% | 120 |
| **Epic** | 1.5% | 11% | 450 |
| **Legendary** | 0% *(chỉ ngoài map)* | 3.7% | 1,800 |
| **Secret** | 0% *(chỉ Event/Weather)* | 0.3% | 8,000 |

### B. Cân nặng (Weight Tiers)
Roll hạng trước, sau đó chọn đều theo bước 0,1 kg trong khoảng đóng của hạng. Cân nặng ảnh hưởng trực tiếp tới **kích thước model (Scale)** và **hệ số thu nhập**:

| Hạng cân | Khoảng cân | Tỉ lệ gốc | Model Scale | Weight Multiplier |
| :--- | :---: | :---: | :---: | :---: |
| **Tiny** | 1.5 – 2.5 kg | 10% | 0.75x | x1.2 *(hiếm để sưu tầm)* |
| **Normal** | 2.6 – 6.0 kg | 68% | 1.0x | x1.0 |
| **Heavy** | 6.1 – 10.0 kg | 16% | 1.3x | x1.5 |
| **Giant** | 10.1 – 15.0 kg | 5% | 1.75x | x2.5 |
| **Colossal** | 15.1 – 20.0 kg | 1% | 2.3x | x5.0 |

### C. Đột biến (Mutations)
Roll độc lập với Rarity bằng một lượt chọn giữa các kết quả đủ điều kiện. Blood Moon thay mức Spectral ban đêm. Xem [bảng None](balance.md). Mỗi con mèo chỉ có tối đa 1 Mutation:

| Mutation | Điều kiện xuất hiện | Tỉ lệ | Mutation Multiplier |
| :--- | :--- | :---: | :---: |
| **None** | Mặc định | Phần còn lại đến 100% | x1.0 |
| **Drenched** | Trời mưa (Rain) | 12% | x1.8 |
| **Frosted** | Trời tuyết (Snow) | 10% | x2.2 |
| **Gilded** | Mọi lúc | 2% | x4.0 |
| **Spectral** | Ban đêm / *Blood Moon* | 5% *(15% khi Event)* | x3.5 |

### D. Nội tại (Traits — có thể Reroll)
Dùng cùng phân phối với Reroll nếu có Trait. Roll khi thu phục (20% cơ hội có Trait sẵn, 80% không có). Dùng **Golden Catnip** hoặc **Trait Reroll** để đổi:

| Trait | Tỉ lệ khi Reroll | Hiệu ứng |
| :--- | :---: | :--- |
| **Chonky** | 40% | +25% thu nhập bản thân, tăng ngoại hình chiều ngang |
| **Lazy** | 30% | Bản thân ngủ nhiều (-20% thu nhập cá nhân), mỗi con +3% Mood cho Sanctuary Crew (tối đa +15% từ 5 con) |
| **Nimble** | 20% | Giảm 15% thời gian hồi Scavenging & tăng tốc chạy |
| **Odd-Eyed** | 8% | +50% thu nhập + hiệu ứng mắt 2 màu phát sáng |
| **Midas Paw** | 2% | x2.5 thu nhập bản thân (chưa bật rơi Catnip vì thiếu xác suất) |

---

## 4. Công thức Luck (Chống hỏng toán khi cộng dồn)

Không nhân trực tiếp tỉ lệ % (dễ vượt quá 100%). Dùng hệ thống **Weighted Pool**:
* Mỗi độ hiếm có trọng số $W_i$. Khi có **Total Luck** ($L = \text{Luck Pass} \times \text{Bait} \times \text{Server Boost}$), chỉ tăng trọng số của nhóm từ **Rare trở lên** theo hệ số tuyến tính:
  $$W_{\text{rare}+}' = W_{\text{rare}+} \times (1 + 0.5 \times (L - 1))$$
* Sau khi áp dụng hệ số, chia trọng số từng bậc cho tổng trọng số của các bậc đủ điều kiện. Các hệ số chưa định lượng mặc định là phần tử trung hòa ×1. Xem [kiểm tra Luck](balance.md).
