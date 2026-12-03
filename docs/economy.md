# Economy Design — Alley Cat Sanctuary

## 1. Hệ thống Tiền tệ & Tài nguyên (Currencies & Resources)

Chỉ sử dụng **3 lớp tài nguyên** để tránh phức tạp hóa và dễ kiểm soát lạm phát khi mở Trading:

| Loại | Tên VN | Tên EN (Source) | Nguồn kiếm (Faucets) | Công dụng chính (Sinks) |
| :--- | :--- | :--- | :--- | :--- |
| **Tiền mềm (Soft — Tiền cày)** | Xu Mèo | **Paw Coins** (hoặc **Kibble**) | Mèo tha đồ về bán, nhiệm vụ NPC, thưởng Offline. | Nâng cấp Sanctuary, mở map mới, mua mồi thường/mồi hiếm (có giới hạn tồn kho theo đợt). |
| **Tài nguyên cày** | Nguyên liệu & Mồi | **Scrap & Bait** | Câu cá, lục thùng rác, nhặt trong Server Event. | Chế tạo đồ trang trí (tăng Mood), làm mồi dụ mèo hiếm. |
| **Tiền hiếm (Hard — Tiền VIP/Gem)** | Cỏ Mèo Vàng | **Golden Catnip** | Nạp Robux (chủ yếu), hoàn thành Cat Index, Server Event, Quest ngày (lượng nhỏ). | Trait Reroll, mua **Premium Bait**, mua skin/đồ giới hạn. |

---

## 2. Luồng vận hành (Economy Loop)

```text
[Hoạt động Active: Câu cá / Lục đồ / Server Event]
        ↓ (Tạo Bait & Scrap)
[Dụ & Thu phục Mèo] + [Nâng cấp Sanctuary]
        ↓ (Mèo tăng Mood -> Tự tha đồ/kiếm Paw Coins kể cả khi Offline)
[Tích lũy Paw Coins]
        ↓
  ├──> Mở khóa Khu vực mới (Progression)
  └──> Đốt Paw Coins mua Mồi hiếm / Traveling Merchant (Endgame Sink)
```

### Công thức sản lượng cốt lõi
$$\text{Income/min (1 cat)} = \text{Base (Rarity)} \times \text{Weight Multiplier} \times \text{Mutation Multiplier} \times \text{Sanctuary Buff}$$

Sanctuary Buff = Tier Buff × (1 + Furniture Mood + Weather Mood + Lazy Mood). Tier Buff lấy từ bảng Sanctuary Tiers. Furniture Mood là tổng bonus từ đồ trang trí (20% = 0,20). Lazy Mood là tổng bonus từ mèo có Trait Lazy trong Sanctuary Crew (+0,03 mỗi con, trần tối đa 0,15 từ 5 con). Khi online, Sunny cho Weather Mood = 0,10, các thời tiết khác cho 0. Khi offline, Weather Mood luôn bằng 0 (giữ nguyên Tier Buff, Furniture Mood và Lazy Mood tại lúc thoát).

---

## 3. Cơ chế đốt tiền chống lạm phát (Money Sinks)

* **Tiêu hao mồi & Giới hạn tồn kho (Bait Sink & Restock):** Mèo độ hiếm càng cao càng kén ăn. Muốn dụ Legendary/Secret buộc phải đốt lượng lớn **Paw Coins** để mua/chế tạo mồi hiếm (cửa hàng bán mồi bằng xu có giới hạn tồn kho làm mới định kỳ để tránh xả tiền quay bát vô hạn; mồi tiêu hao 1 lần dù dụ thành công hay trượt), hoặc dùng **Golden Catnip** (tiền VIP) mua **Premium Bait**.
* **Duy trì tâm trạng (Soft Upkeep):** Bát ăn đầy (`foodLevel = 100`) duy trì được 4 tiếng và vơi dần theo thời gian (cả online lẫn offline). Hết đồ ăn mèo **không chết hay bỏ đi**, chỉ giảm tốc độ kiếm xu đi 50% (online còn 50%, offline từ 30% xuống 15%) -> tạo áp lực chi tiêu nhỏ liên tục để giữ tối đa sản lượng.
* **Thương nhân lưu động (Traveling Merchant):** Xuất hiện 10 phút mỗi giờ, bán mồi độc quyền hoặc đồ trang trí hiếm với giá cao để hút Paw Coins từ người chơi endgame.
* **Thuế giao dịch (Trading Tax):** Thu phí 5% Paw Coins trên các giao dịch bằng tiền tại Trading Plaza.

---

## 4. Bảng giá Mồi Shop & Phí Đổ Bát ăn (Sinks chuẩn hóa)

### A. Mồi bán bằng Paw Coins (Restock mỗi 15 phút)

| Tên EN (Source) | Zone | Giá Paw Coins | Tồn kho / 15 phút | Nguồn bán |
| :--- | :---: | :---: | :---: | :--- |
| **Dried Sardine** *(Basic)* | Z1 | 50 | 30 | Bait Shop |
| **Fresh Mackerel** | Z2 | 600 | 20 | Bait Shop |
| **Smoked Salmon** | Z3 | 6,200 | 12 | Bait Shop |
| **Bluefin Tuna** | Z4 | 66,000 | 8 | Bait Shop |
| **Golden Koi** | Z5 | 720,000 | 5 | Traveling Merchant |

### B. Phí đổ đầy Bát ăn (`foodLevel = 100`, duy trì 4 giờ)

| Sanctuary Tier | Lv.1 | Lv.2 | Lv.3 | Lv.4 | Lv.5 |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Phí đổ đầy (Paw Coins)** | 400 | 3,000 | 20,000 | 120,000 | 800,000 |
