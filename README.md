# Alley Cat Sanctuary

Phase 1 chạy ở The Alley. Người chơi mới có 4 Dried Sardine. Đặt một mồi ở Lure Bowl, chờ 10 giây rồi bấm **Collect cat** gần bát. Mèo tự vào Crew nếu còn chỗ và bắt đầu kiếm Paw Coins. Khi hết mồi, giữ tương tác ở Cardboard Pile để lấy một mồi.

## Phase 2 · City Park

1. Giữ tương tác ở các thùng **Scrap Crate** ngoài phố. Nâng Sanctuary tại chỗ trú với **1.500 Paw Coins + 50 Scrap**. Lv.2 có hai bát dụ và bảy chỗ Crew.
2. Đến cổng **City Park** ở cuối phố. Mở cổng với **2.500 Paw Coins**. Sau đó vào lại miễn phí.
3. Tại hồ, chọn **Cast line**, rồi bấm nút hoặc Space khi vạch qua vùng xanh để lấy một Fresh Mackerel. Có thể mua mồi ở **Bait Stall**.
4. Chọn một mèo hoang trong công viên, dùng một Fresh Mackerel rồi giữ hoặc nhả nút để giữ vạch trong vùng xanh. Mỗi người có một lượt với mỗi lần mèo xuất hiện. Xếp mèo vào **Squad** trong Roster để mèo đi theo bạn.

Thông số cho bản chơi thử: mỗi thùng cho 1 Scrap và hồi sau 10 giây theo người chơi. Một lượt câu kéo dài 2 giây, vùng bấm hợp lệ rộng 0,36 giây và mỗi người cách nhau ít nhất 10 giây giữa hai lần thả câu. Thu phục kéo dài 6 giây. Server yêu cầu giữ đúng vùng từ 2,4 đến 3,2 giây tùy cân nặng, tính theo bước 0,05 giây. Một mèo hoang ở công viên luân phiên giữa hai vị trí, xuất hiện trong 3–5 phút mỗi lần. Các thông số này dùng để đo và chỉnh sau khi chơi thử.

## Mở trong Roblox Studio

1. Tạo file từ repo bằng `rojo build -o AlleyCatSanctuary-Phase2.rbxlx`.
2. Mở file `AlleyCatSanctuary-Phase2.rbxlx` trong Roblox Studio và bấm **Play**. Map và HUD được tạo khi chạy.
3. Nhận một mèo, xem xu tăng và mở **Roster** để thử đổi đội. Dùng **Release** rồi **Confirm release** để thả một mèo dự bị.

Để sửa code với Studio đang mở, chạy `rojo serve` rồi kết nối qua plugin Rojo. ProfileStore đã nằm trong `vendor/` cùng phiên bản nguồn và giấy phép, nên build chỉ cần Rojo.

## Kiểm tra

- Chạy `luau tests/phase1.luau` và `luau tests/phase2.luau` để kiểm tra logic trên Linux. Phase 2 có bài kiểm tra chuyển dữ liệu từ Phase 1, mở cổng, giá và tồn kho, hai bát, RNG và cách server chấm điểm.
- Khi mở profile mới trong Studio, lọc từ khóa `[Phase 2]` ở **Output** để ghi các mốc mèo đầu tiên, đủ Crew khởi đầu, đủ Scrap và mở City Park. Thoát trước khi mở cổng sẽ ghi thời gian đã chơi.
- Để thử công viên nhanh, mở một bản sao riêng của file build trong Studio. Trong `ServerScriptService.Server.Sanctuary`, tạm đổi số dư trong `newProfile()` thành 4.000 Paw Coins và 50 Scrap rồi bấm **Play** với kho Mock. Dùng bản build gốc khi đo thời gian chơi từ đầu.
- Studio mặc định dùng ProfileStore Mock. Kho này tồn tại trong một phiên server Studio, không lưu qua lần **Stop** rồi **Play**.
- Để thử lưu thật, dùng một experience test riêng đã publish và bật **Enable Studio Access to API Services**. Khi đang ở Edit, thêm attribute Boolean `UseStudioDataStore = true` vào `Workspace`. Bấm **Play**, đặt mồi, dừng, rồi bấm **Play** lại. Sau khi đến hạn, bát phải trao đúng một mèo với mồi đã trừ. Kiểm tra tiếp số xu, tiến độ Cat Index và Crew sau lần vào lại. Studio dùng kho `AlleyCatSanctuary_Studio_v1`, tách khỏi kho của server chạy game.
- Trong Studio, chạy **Server & Clients** với hai người chơi. Mỗi nhân vật phải xuất hiện tại plot riêng sau khi tải dữ liệu và quay lại đúng plot sau **Reset Character**. Mỗi người chỉ dùng được bát của mình. Thử cho cả hai mở công viên và tương tác cùng một mèo hoang. Mỗi người phải chơi được một lượt, và không ai được bắt lại con đó trong lần xuất hiện hiện tại. Dùng Device Simulator để thử câu cá, giữ/nhả và HUD trên màn hình cảm ứng. Kiểm tra mèo Squad đi theo khi qua cổng và hiện lại sau khi reset.
- Đặt và nhận mồi cập nhật cùng một profile đang mở. ProfileStore tự lưu định kỳ và lưu khi kết thúc phiên. Nếu server dừng đột ngột trước lần lưu tiếp theo, tiến độ chưa lưu có thể mất.

Profile Phase 1 được chuyển sang schema 2 khi tải lần đầu, giữ nguyên mèo đang chờ ở bát, số xu và phần xu lẻ. Dùng experience test riêng trước khi chạy trên kho đang có người chơi.

Đọc [roadmap](plan/01-master-roadmap.md) để xem phạm vi từng Phase.
