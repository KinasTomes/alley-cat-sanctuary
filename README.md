# Alley Cat Sanctuary

Phase 1 chạy ở The Alley. Người chơi mới có 4 Dried Sardine. Đặt một mồi ở Lure Bowl, chờ 10 giây rồi bấm **Collect cat** gần bát. Mèo tự vào Crew nếu còn chỗ và bắt đầu kiếm Paw Coins. Khi hết mồi, giữ tương tác ở Cardboard Pile để lấy một mồi.

## Mở trong Roblox Studio

1. Tạo file từ repo bằng `rojo build -o AlleyCatSanctuary-Phase1.rbxlx`.
2. Mở file `AlleyCatSanctuary-Phase1.rbxlx` trong Roblox Studio và bấm **Play**. Map và HUD được tạo khi chạy.
3. Nhận một mèo, xem xu tăng và mở **Roster** để thử đổi đội. Dùng **Release** rồi **Confirm release** để thả một mèo dự bị.

Để sửa code với Studio đang mở, chạy `rojo serve` rồi kết nối qua plugin Rojo. ProfileStore đã nằm trong `vendor/` cùng phiên bản nguồn và giấy phép, nên build chỉ cần Rojo.

## Kiểm tra

- `luau tests/phase1.luau` chạy kiểm tra luật thu phục, nguồn mồi, giới hạn kho, đội hình, RNG và thu nhập trên Linux. Đây là kiểm tra logic Luau, không chạy engine Roblox.
- Studio mặc định dùng ProfileStore Mock. Kho này tồn tại trong một phiên server Studio, không lưu qua lần **Stop** rồi **Play**.
- Để thử lưu thật, dùng một experience test riêng đã publish và bật **Enable Studio Access to API Services**. Khi đang ở Edit, thêm attribute Boolean `UseStudioDataStore = true` vào `Workspace`. Bấm **Play**, đặt mồi, dừng, rồi bấm **Play** lại. Sau khi đến hạn, bát phải trao đúng một mèo với mồi đã trừ. Kiểm tra tiếp số xu, tiến độ Cat Index và Crew sau lần vào lại. Studio dùng kho `AlleyCatSanctuary_Studio_v1`, tách khỏi kho của server chạy game.
- Trong Studio, chạy **Server & Clients** với hai người chơi. Mỗi nhân vật phải xuất hiện tại plot riêng sau khi tải dữ liệu và quay lại đúng plot sau **Reset Character**. Mỗi người chỉ dùng được bát của mình. Kiểm tra HUD, tương tác bằng chuột hoặc cảm ứng, và kho đầy giữ nguyên mèo đang chờ.
- Đặt và nhận mồi cập nhật cùng một profile đang mở. ProfileStore tự lưu định kỳ và lưu khi kết thúc phiên. Nếu server dừng đột ngột trước lần lưu tiếp theo, tiến độ chưa lưu có thể mất.

Đọc [roadmap](plan/01-master-roadmap.md) để xem phạm vi từng Phase.
