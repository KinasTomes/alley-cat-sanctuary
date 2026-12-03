# Master Roadmap — Alley Cat Sanctuary

Dự án được chia làm 4 giai đoạn chính để đảm bảo tiến độ, có thể test sớm (Playable build) và không bị ngợp khối lượng công việc.

## Phase 1: Core Loop & Foundation (Xây móng)
**Mục tiêu:** Chạy được vòng lặp cốt lõi (Kiếm mồi -> Dụ mèo -> Lưu dữ liệu).
- [ ] Thiết lập dự án: Cài VS Code, Github, và Rojo (khi có mạng).
- [ ] Code kiến trúc Dữ liệu: Tích hợp thư viện `ProfileStore` để load/save.
- [ ] Chức năng Gacha (Sanctuary Lure): Nút tương tác trừ mồi -> chạy delay 10s -> Random ra mèo theo thuật toán RNG (Độ hiếm + Cân nặng).
- [ ] Hệ thống Economy ngầm (Idle): Code hàm loop cứ 5-10 giây tự tính toán chỉ số mèo trong "Sanctuary Crew" để cộng Paw Coins.

## Phase 2: Active Gameplay & Map (Trải nghiệm tương tác)
**Mục tiêu:** Người chơi có lý do để chạy ra khỏi khu trú ẩn và tương tác với thành phố.
- [ ] Dựng Map Blockout cơ bản: The Alley, City Park (chỉ dùng khối xám/màu cơ bản).
- [ ] Hệ thống Scavenging: Nhấn giữ E tại đống rác -> Nhận Scrap.
- [ ] Hệ thống Fishing: Tương tác tại hồ nước -> Chơi minigame nhịp điệu lấy Bait (mồi).
- [ ] Chức năng Wild Encounter: Random xuất hiện 1 con mèo ngoài map.
- [ ] Taming Minigame: Minigame giữ chuột để thu phục mèo hoang (kiểu game Fisch).
- [ ] Render Client: Hiển thị 3D model mèo chạy quanh khu trú ẩn hoặc đi theo sau lưng người chơi.

## Phase 3: Progression & Events (Giữ chân người chơi)
**Mục tiêu:** Tạo chiều sâu, cảm giác cày cuốc nâng cấp và yếu tố bất ngờ.
- [ ] Nâng cấp Sanctuary: Dùng tài nguyên đổi giao diện (Hộp giấy -> Nhà cây -> Biệt thự). Mở rộng thêm slot mèo và bát thức ăn.
- [ ] Môi trường động (WorldState): Chu kỳ ngày/đêm và thời tiết (Mưa, Tuyết).
- [ ] Biến dị (Mutations): Cập nhật thuật toán cho phép rớt mèo đột biến theo thời tiết.
- [ ] Server Events: Code thông báo và hiệu ứng cho sự kiện "Xe chở cá lật", "Đêm trăng máu".
- [ ] Tiến độ Offline: Ghi nhận thời gian thoát game để tính tiền AFK khi người chơi quay lại.

## Phase 4: Polish, Monetization & Social (Ra mắt thương mại)
**Mục tiêu:** Hoàn thiện đồ họa, âm thanh, chống hack và kiếm tiền.
- [ ] Đập đi xây lại Asset (Polish): Thay khối xám bằng 3D Model xịn, add Animation, UI/UX bóng bẩy, SFX (tiếng kêu, nhạc nền).
- [ ] Sổ tay sưu tầm (Cat Index): UI hiển thị tiến độ sưu tầm, nhận thưởng.
- [ ] Cửa hàng (Monetization): Code các Gamepass (Auto-Collect, Luck Pass) và Dev Products (Golden Catnip, Server Boost).
- [ ] Khu Trading (Sub-place): Dựng khu vực để người chơi trao đổi mèo, tích hợp cơ chế Atomic Swap chống lừa đảo.
- [ ] Leaderboards: Bảng xếp hạng (Đại gia Paw Coins, Mèo nặng nhất server).