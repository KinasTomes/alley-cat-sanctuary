# Kế Hoạch Phát Triển Asset (Tài Nguyên) — Alley Cat Sanctuary

## 1. 3D Models (Khối lượng nặng nhất)
Chiến lược MVP: **Không model từng con mèo một.** Việc này quá tốn sức và không tối ưu.
*   **Mèo (Core Asset):**
    *   Tạo **1 Base Cat Rig** (khung xương chuẩn) duy nhất theo phong cách low-poly hoặc blocky (chuẩn Roblox).
    *   **Giống mèo (Breeds):** Phân biệt bằng cách vẽ lại Texture (UV Map) - mèo mướp, ba tư, tam thể... chỉ là đổi hình ảnh dán lên cùng một model.
    *   **Cân nặng (Weight):** Code tự động `Scale` (phóng to/thu nhỏ) model theo trục XYZ. Dùng cột Model Scale trong [bảng cân nặng](../docs/progression.md).
    *   **Đột biến (Mutation):** Dùng Material có sẵn của Roblox (Neon cho mèo ma, Glass/Ice cho mèo tuyết) hoặc gắn Particle Emitter.
*   **Môi trường & Đồ vật (Environment & Props):**
    *   *Giai đoạn đầu:* Tận dụng tối đa các gói Low-Poly City miễn phí trên Creator Store (Toolbox) để dựng map.
    *   *Khu trú ẩn:* Model các món Furniture dạng hình khối đơn giản bằng Blender (Hộp giấy, Bát ăn, Đệm).

## 2. Giao diện (UI/UX - 2D Assets)
Roblox Studio hỗ trợ `UICorner`, `UIStroke`, `UIGradient` nên bạn có thể làm UI trực tiếp trong engine rất đẹp mà không cần vẽ quá nhiều bằng Photoshop.
*   **HUD Chính:** Thanh tiền (Paw Coins, Golden Catnip), nút mở Inventory, Cat Index.
*   **Minigame Taming (Khó nhất):** Thanh Bond Bar. Cần 1 icon mặt mèo 2D, 1 khung viền, và vùng xanh (Petting Zone).
*   **Gacha / Mở khóa:** Màn hình bụi cây rung rung, sau đó văng ra con mèo. Dùng `ViewportFrame` để render 3D con mèo xoay tròn trên UI.
*   **Asset nguồn:** Tận dụng icon phẳng từ *Kenney.nl* (miễn phí, bản quyền mở).

## 3. Hiệu ứng (VFX) & Âm thanh (SFX)
*   **VFX (Particle Systems):**
    *   Hào quang (Aura) phân loại theo màu: Rare (Xanh lá), Epic (Tím), Legendary (Vàng), Secret (Cầu vồng).
    *   Hiệu ứng thời tiết (Mưa, Tuyết, Lá rơi) phủ lên toàn map.
*   **SFX (Âm thanh - Quyết định độ "cuốn"):**
    *   *Tiếng mèo kêu:* Tải 3-4 âm thanh gốc. Khi code, dùng thuộc tính `PlaybackSpeed` để đổi tông (mèo mập kêu trầm, mèo tí hon kêu thanh).
    *   *Phản hồi (Feedback):* Tiếng lách cách khi nhặt Scrap, tiếng "Bling" khi thu phục thành công.
    *   *BGM (Nhạc nền):* Lo-fi chill nhẹ nhàng. Cảng cá thì thêm tiếng sóng vỗ, phố cổ thêm tiếng leng keng.

## 4. Lộ trình làm Asset (Fake it till you make it)
Đừng đợi có đủ Asset mới code, hãy làm theo các bước:
1.  **Blockout:** Dùng các khối vuông (Part) xanh, đỏ, tím vàng thay cho mèo. Dùng khối trụ thay cho bát ăn để test logic trước.
2.  **Base Rigging:** Kiếm 1 con mèo Rig sẵn (trên Sketchfab hoặc Toolbox) đưa vào test animation đi bộ, chạy, ngủ.
3.  **UI Wireframe:** Xếp các khung xám/trắng lên màn hình để chia tỷ lệ UI trước.
4.  **Polish (Đắp da thịt):** Khi game đã chạy mượt, mới bắt đầu thay Texture mèo, thêm tiếng động, ánh sáng.
