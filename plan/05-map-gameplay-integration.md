# Nháp triển khai sau bản review map P01

Ngày 10/12/2026. Bản nháp để chốt thứ tự làm, chưa bắt đầu chuyển gameplay.

## Hiện trạng

- Bộ component nằm ở commit `91e3cac`. Bản ráp map và sửa đường đi nằm ở `d823327`.
- Có 6 khu, 12 plot, 36 mẫu component và 5.705 Part hình học. Xem [phối cảnh](../art/maps/review-v1/index.html).
- Kiểm tra trong Studio đã đi qua 814 điểm bằng raycast và probe va chạm. Đây là kiểm tra trong Edit mode, chưa xác nhận cầu thang, nhảy, camera hoặc nhiều người chơi bằng nhân vật thật.
- Build mặc định vẫn lấy map cũ từ `assets/AlleyDistrict.rbxmx`. Các model mới nằm trong `assets/MapDesignReview.rbxmx` và thư viện `assets/MapComponentsNative.rbxmx`.
- `src/server/Alley.luau` tìm object theo tên và loại cụ thể. Bản review hiện chưa cung cấp đủ spawn, prompt, marker và cấu trúc plot cho code này.

## Thứ tự đề xuất

| Bước | Công việc | Điều kiện hoàn thành |
| --- | --- | --- |
| 1 | Làm The Alley và một plot hoạt động trên layout mới trong bản build test riêng. | Spawn đúng chỗ, lấy mồi, đặt và nhận mèo, cho ăn, nâng Sanctuary và hiển thị Crew đều chạy. |
| 2 | Nhân cấu trúc đã chạy sang 12 plot, nối City Park rồi Old Town và Pier. | Hai client có plot riêng, không dùng nhầm bát; shop, câu cá, mèo hoang, rương và các cổng hoạt động đúng vị trí. |
| 3 | Hoàn thiện tuyến Rooftops và đưa layout Trading Plaza vào sub-place hiện có. | Kiểm tra chạy, bậc thang, rơi và nhảy với nhân vật thật; vào/ra Plaza và giao dịch hai client vẫn đúng. |
| 4 | Đưa một mèo rig mới vào game trước, sau đó áp dụng cho các giống còn lại. | Một Tabby chạy được trong Crew, Squad và màn hình xem mèo; idle/walk, kích thước, mutation và phụ kiện hoạt động. |
| 5 | Đo hiệu năng, hoàn thiện phần nhìn và chuyển build mặc định. | Đã kiểm tra hai client, thiết bị yếu và vòng chơi từ profile mới; build lại từ repo vẫn giữ đủ map và tương tác. |

## Việc nên làm ngay

Tạo một bản build tích hợp The Alley để kiểm tra toàn bộ vòng chơi trên một plot. Giữ các tên và điểm truy cập đang dùng trong `Alley.luau` khi có thể. Tách phần hình học trang trí khỏi điểm tương tác để thay model mà không phải đổi logic kinh tế hay dữ liệu người chơi.

Đối chiếu cả `Main.server.luau` và `CatVisuals.luau` khi thay plot. Code hiện dùng pivot plot làm `SanctuaryOrigin`, thay màu/vật liệu nhà trú theo cấp, bật số bát tương ứng và đặt Crew theo tọa độ quanh plot. Cần đưa các vị trí này về đúng mặt bằng L-02, đồng thời giữ vùng Crew đủ chỗ ở cấp cao.

Sau khi một plot chạy ổn mới triển khai 12 plot và nối khu tiếp theo. Kiểm tra reset nhân vật, rời/vào lại và quyền sở hữu prompt trước khi chuyển sang khu khác.

## Những điểm cần xác nhận khi chơi thử

- Rooftops đang có hai nhịp nhảy đề xuất cách ngang 8 stud và tăng cao 4 stud. Đo với cả JumpPower 50 và 68 đang dùng trong code. Chưa kết luận tuyến này tạo khác biệt rõ cho High Jumper.
- Trading Plaza trong bản review được đặt gần các khu để so sánh. Khi tích hợp, tiếp tục dùng sub-place và luồng giao dịch hiện có trong `Trading.luau` cùng `tools/build_plaza.py`.
- Mèo FBX chưa thay thế renderer hiện tại. `CatModel.luau` và `CatVisuals.luau` đang xử lý bộ phận Part; cần kiểm tra một rig trước khi nhập cả bộ. Với Chimera có cánh, xác nhận cách gặp và độ hiếm trước khi thêm vào bảng roll.
- Đo hiệu năng trước khi đổi cách dựng hàng loạt. Bát native có nhiều segment, còn lan can mái lặp nhiều lần. Nếu chúng là điểm tốn tài nguyên, thay bằng mesh FBX dùng chung từ thư viện đã có.

## Phạm vi để sau

Chưa thêm khu mới, cơ chế mới, tỷ lệ roll mới hoặc thiết kế riêng cho từng quầy/ghế/cây. Hoàn thiện biển chỉ dẫn, ánh sáng và chi tiết nhận diện từng khu sau khi các vị trí tương tác ổn định. Chỉ thay build mặc định khi bản test chơi được, có thể tái tạo từ repo và đã qua kiểm tra hồi quy.
