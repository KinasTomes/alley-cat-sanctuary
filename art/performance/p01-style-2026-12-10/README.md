# Đo hiệu năng P01 — 10/12/2026

Bản chỉnh hình học tại `5fed3f6` giữ khoảng 60 FPS ở hai góc nhìn trong lượt Studio chạy phía trước. Chưa thấy giảm độ mượt so với hình học tại `e9aa987` trên máy này. Đây là phép đo thăm dò, chưa chứng minh bản mới nhanh hơn hoặc còn đủ sức chạy 12 plot.

Máy đo: Ryzen 7 6800H, RAM khả dụng 15,25 GiB, RTX 3060 Laptop, Direct3D11, Windows 10. GPU được xác nhận từ log renderer của Studio. Studio phiên bản `0.750.0.7502041`; viewport của hai lượt dùng so sánh là **1516 × 812**, rendering Level21, client saved quality 10.

Hai biến thể dùng cùng code gameplay hiện tại, một người chơi Mock mới, Sanctuary Lv.1, chưa có mèo Crew. Chỉ thay hai nhánh hình học `P01 Scenery` và `Plots` bằng dữ liệu nguồn tương ứng; đây không phải so sánh toàn bộ hai bản build lịch sử. Cả hai dùng ánh sáng ngày 14:00, Brightness 1,5 và cùng cấu hình bóng, phản xạ. Mỗi góc nghỉ 4 giây, lấy mẫu 10 giây qua `RunService.PreRender` và `Stats`; truy vấn render pass qua `SceneAnalysisService` sau khoảng đo.

| Góc nhìn / chỉ số | Trước — e9aa987 | Sau — 5fed3f6 |
| --- | ---: | ---: |
| Tổng quan plot: số khung hình | 600 | 601 |
| Tổng quan plot: FPS trung bình | 59,90 | 60,00 |
| Tổng quan plot: frame time p95 | 18,41 ms | 18,21 ms |
| Tổng quan plot: CPU dựng hình trung bình | 10,30 ms | 10,00 ms |
| Tổng quan plot: GPU trung bình | 2,33 ms | 2,21 ms |
| Tổng quan plot: draw call / tam giác cảnh | 31 / 22.392 | 27 / 19.440 |
| Đường phố: số khung hình | 601 | 601 |
| Đường phố: FPS trung bình | 60,00 | 60,00 |
| Đường phố: frame time p95 | 18,28 ms | 18,09 ms |
| Đường phố: CPU dựng hình trung bình | 10,29 ms | 10,07 ms |
| Đường phố: GPU trung bình | 2,26 ms | 2,09 ms |
| Đường phố: draw call / tam giác cảnh | 31 / 24.364 | 33 / 27.616 |
| Khung hình trên 33,33 ms, cả hai góc | 0 / 1.201 | 0 / 1.202 |

FPS tính bằng `1000 / trung bình khoảng cách giữa các frame`; p95 nghĩa là 95% frame không lâu hơn số đó. Các chênh lệch CPU/GPU nhỏ trong bảng không đủ để kết luận tăng tốc. Draw call và tam giác là số theo góc nhìn, mức chi tiết và culling tại thời điểm đo, không phải tổng số polygon cố định của asset. Số cảnh lấy từ `Stats.SceneDrawcallCount` / `SceneTriangleCount`; bản chụp các render pass trong JSON giữ riêng Shadows, không cộng Shadows vào bảng này.

Số Part dưới đây đếm trực tiếp từ XML nguồn, gồm cả đồ nâng cấp đang ẩn; không chịu ảnh hưởng bởi góc nhìn hoặc asset avatar đang tải.

| Phạm vi | Trước | Sau | Thêm |
| --- | ---: | ---: | ---: |
| Plot 1 | 228 | 311 | 83 |
| P01 Scenery dùng chung | 458 | 646 | 188 |
| Toàn AlleyDistrictP01.rbxmx, gồm khu cũ giữ lại | 764 | 1.035 | 271 |

Studio báo khoảng **1.992–1.995 MB** bộ nhớ tiến trình trong lượt bản mới dùng so sánh. Không dùng mức giảm/tăng của số này để suy ra chi phí map: tiến trình gồm editor, công cụ, cache và các DataModel. Workspace Studio còn nhánh `Map Design P01` có **6.335 Part**; nhánh review này không nằm trong build Rojo `p01-gameplay.project.json`. Các memory tag cũng không được cộng lại để thay cho bộ nhớ tiến trình.

Truy vấn riêng các script có thể quy về Instance trong DataModel ở bản mới báo khoảng **1,85 MiB** phía client và **0,86 MiB** phía server. Phần client lớn nhất chủ yếu là Animate, Freecam, chat và PlayerModule; `Client.Main` khoảng 46,4 KiB. Số này không bao gồm toàn bộ bộ nhớ Studio/Luau hiển thị trong Stats. Server lấy 240 Heartbeat: khoảng cách trung bình 16,67 ms, scheduler trung bình 0,019 ms và physics trung bình 0,004 ms, với một người chơi đứng yên.

Lượt đầu chạy nền chỉ khoảng 15 FPS. Lượt lặp sau cũng bị chuyển nền và một lượt đổi viewport thành 556 × 812; chúng được giữ trong `diagnostics` của [results.json](results.json), nhưng không đưa vào bảng so sánh. Lượt lặp bị gián đoạn còn có một giá trị GPU vô hạn từ engine; không dùng giá trị đó để kết luận. Roblox cũng ghi nhận việc chạy nền có thể giảm FPS và chất lượng hiển thị tự động ([thảo luận kỹ thuật](https://devforum.roblox.com/t/studio-playtesting-distant-objects-forcefield-effect-disappear-when-switching-windows-or-taking-screenshots/4959999)).

Chưa đo điện thoại, Roblox client đã publish, nhiều người chơi, đủ 12 plot, Crew đông, thời tiết khác hoặc tích lũy bộ nhớ dài hạn. Mỗi biến thể chỉ có một lượt chạy phía trước hợp lệ cho mỗi góc; avatar tải khác nhau giữa phiên. FPS đang sát mức giới hạn 60 nên chưa suy ra được hiệu năng khi bỏ giới hạn. LibMP không có trong phiên Studio này; CPU/GPU lấy từ Stats, chưa có phân tích MicroProfiler theo từng scope. Hướng dẫn Roblox cũng lưu ý số đo trong Studio chịu chi phí của chính editor ([hướng dẫn đo hiệu năng](https://create.roblox.com/docs/performance-optimization/identify)).

Script đo ở [tools/profile_p01.luau](../../../tools/profile_p01.luau), chạy qua MCP `execute_luau` trên **Client** sau khi nhân vật đã tải. Script giữ camera, thời gian ngày và chất lượng cố định; chỉ thay đổi trong phiên test, không thêm script vào build. Bản script lưu kèm đưa avatar ra ngoài góc nhìn và bỏ mẫu counter NaN/vô hạn; hai lượt chính trong bảng được lấy trước lần bổ sung đó, avatar giữ ở spawn. Vì vậy khi đo tiếp nên lấy lại cả hai biến thể bằng cùng phiên bản script.

Đã phục hồi hình học bản mới trong Studio, dừng Play và trả rendering quality về Automatic. Không thay đổi code gameplay, profile hoặc file place đã lưu để tạo kết quả đo.
