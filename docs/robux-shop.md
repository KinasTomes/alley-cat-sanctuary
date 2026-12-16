# Shop Robux

[Ảnh shop khi thử trong Studio](../art/audits/2026-12-16/ShopPasses.jpg)

Bản local dùng ProfileStore.Mock. Trong Play, mở Shop, chọn Passes, Catnip hoặc Styles rồi nhấn Try. Chỉ server Studio dùng kho giả mới cấp thử. Dừng phiên để xóa quyền lợi thử. Decor vẫn dùng Paw Coins, Scrap và Golden Catnip.

## Cấu hình khi có experience chính

Tạo pass và developer product trong đúng experience trên Creator Dashboard. Gán ID dạng số dương vào các thuộc tính Workspace tương ứng trong cấu hình Rojo của bản phát hành. Mỗi món dùng ID riêng. Bảng dưới là giá đề xuất để thử. Roblox quyết định giá hiển thị cho từng người chơi qua GetProductInfoAsync. Không có ID thì món đó ẩn. Nếu không có ID nào, chỉ hiện Decor.

| Thuộc tính Workspace | R$ | Quyền lợi |
|---|---:|---|
| StarterPassId | 79 | 25 Golden Catnip + 30 Scrap một lần |
| VIPPassId | 399 | Tiêu đề VIP vàng và thêm 25% thu nhập Crew |
| AutoCollectPassId | 149 | Tự nhận mèo từ bát đã sẵn sàng khi còn chỗ |
| DoubleCoinsPassId | 299 | Nhân đôi thu nhập Crew |
| BowlsPassId | 199 | Thêm 2 bát, tối đa 7 |
| SquadPassId | 249 | Thêm 2 chỗ Squad, tối đa 10 khi cộng nâng cấp bằng Paw Coins |
| StoragePassId | 99 | Thêm 50 chỗ, tối đa 90 khi cộng nâng cấp bằng Paw Coins |
| RoseHousePassId | 149 | Tường nhà hồng |
| HaloPassId | 49 | Vòng sáng cho mèo Crew và Squad |
| CatnipProductId | 49 | 50 Golden Catnip |
| Catnip250ProductId | 199 | 250 Golden Catnip |
| Catnip1000ProductId | 699 | 1.000 Golden Catnip |

Hai hệ số Crew nhân với nhau thành 2,5 lần, áp dụng cả khi offline. Quà mốc, giao dịch và doanh thu Marketplace giữ nguyên. Styles cho phép bật và tắt từng món. Các gói Catnip mua lặp dùng ProcessReceipt và chỉ xác nhận sau khi lưu PurchaseId. Catnip hiện dùng cho vòng cổ vàng giá 10.

Khi thử thanh toán tích hợp, dùng đúng ID của experience thử và kho dữ liệu thử riêng. Phiên QA local đã thử với hồ sơ giả lập, chưa xác minh thanh toán Roblox thật.
