# Master Roadmap — Alley Cat Sanctuary

Bản chuẩn cho thứ tự triển khai. Dùng [gameplay](../docs/gameplay.md) cho luật chơi, [progression](../docs/progression.md) cho RNG và giới hạn, [economy](../docs/economy.md) cho giá và thu nhập, [world](../docs/world-systems.md) cho thời gian, [tech spec](../docs/tech-spec.md) cho dữ liệu.

Bản review map P01 đã có nguồn 3D và asset native. Thứ tự công việc tiếp theo được đề xuất trong [nháp tích hợp map vào gameplay](05-map-gameplay-integration.md).

Các thông số thiết kế kế thừa từ Git `67dcbd9` trong bảng và mục tương ứng, chưa được xác nhận bằng playtest. Các quy tắc mới về mồi, kho và lọc vùng là lựa chọn cho prototype. Chạy `python3 balance.py` sau khi chỉnh bảng và xem [báo cáo](../docs/balance.md). Các tính năng chưa có hệ số cụ thể như Premium Bait, bonus kỹ năng, Pity, buff Index, tăng slot trả phí và nâng trần offline chỉ là đề xuất, chưa bật.

Dự án được chia làm 4 giai đoạn chính để đảm bảo tiến độ, có thể test sớm (Playable build) và không bị ngợp khối lượng công việc.

## Phase 1: Core Loop & Foundation (Xây móng)
**Mục tiêu:** Chạy được vòng lặp cốt lõi (Kiếm mồi -> Dụ mèo -> Lưu dữ liệu).
- [x] Tạo project Rojo + Luau và blockout của Sanctuary tại The Alley.
- [x] Tích hợp ProfileStore với kho test riêng trong Studio.
- [x] Nhận mồi, đặt mồi và ghi kết quả ngay, nhận sau 10 giây và ghi giống vào Cat Index.
- [x] Cộng Paw Coins theo thời gian thực, đổ đầy bát ăn, đổi đội và thả mèo dự bị.
- [x] Chạy kiểm tra Luau và build file bằng Rojo trên Linux.
- [ ] Chơi thử trong Roblox Studio. Kiểm tra UI, hai plot và lưu qua hai phiên theo [README](../README.md).

## Phase 2: Active Gameplay & Map (Trải nghiệm tương tác)
**Mục tiêu:** Người chơi có lý do để chạy ra khỏi khu trú ẩn và tương tác với thành phố.
- [x] Dựng blockout The Alley và City Park.
- [x] Nhặt Scrap ngoài phố, mở shop mồi, nâng nhà Lv.2 và mở cổng Z2.
- [x] Câu cá ở hồ và thu phục mèo hoang, mỗi người một lượt trên mỗi lần spawn.
- [x] Hiển thị và di chuyển mèo Crew và Active Squad trên client.
- [x] Kiểm tra logic, chuyển dữ liệu từ Phase 1 và xuất build Rojo trên Linux.
- [ ] Kiểm tra trong Studio với hai người chơi và màn hình cảm ứng. Ghi các mốc từ profile mới đến mèo đầu, đủ Crew, đủ Scrap, mở cổng và các lượt bỏ dở từ Output.

## Phase 3: Progression & Events (Giữ chân người chơi)
**Mục tiêu:** Tạo chiều sâu, cảm giác cày cuốc nâng cấp và yếu tố bất ngờ.
- [x] Mở Old Town (Z3) và Sanctuary Lv.3. Thêm mèo Rare, Smoked Salmon, Cat Tree và rương ẩn.
- [x] Mở Z4–Z5, Trait và các cấp Sanctuary còn lại. Dùng tài nguyên đổi giao diện (Hộp giấy -> Nhà cây -> Biệt thự). Mở rộng thêm slot mèo và bát thức ăn.
- [x] Môi trường động (WorldState). Chu kỳ ngày đêm, nắng, mưa, tuyết, sương và Mood khi trời nắng.
- [x] Đột biến theo thời tiết, đêm và Blood Moon.
- [x] Fish Truck Spill, Blood Moon, Beacon và lịch mở Traveling Merchant.
- [x] Quyết toán thu nhập offline và thông báo khi quay lại.

## Phase 4 · Hoàn thiện và cộng đồng

- [x] 21 mẫu mèo, cảnh quan cho 5 vùng, vật liệu, họa tiết và chuyển động trên client.
- [x] File nguồn texture và âm thanh. Bản build có vật liệu Roblox, còn âm thanh gốc cần ID asset sau khi nhập vào experience.
- [x] Cat Index, nội thất, cửa hàng mỹ phẩm, Auto-Collect và ba bảng xếp hạng.
- [x] Trading Plaza, xác nhận hai bước, thuế và đối soát khi vào lại.
- [ ] Chơi thử, kiểm tra hai client và dữ liệu thật trong experience test. Gắn ID âm thanh và sản phẩm nếu mở các tính năng này.
- [ ] Quyết định riêng về vật phẩm trả phí thay đổi xác suất. Bản hiện tại chỉ hỗ trợ mua hàng có kết quả cố định.
