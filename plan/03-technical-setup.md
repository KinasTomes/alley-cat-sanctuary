# Kế Hoạch Kỹ Thuật & Kiến Trúc Code (Technical Setup)

Đây là kim chỉ nam trước khi bạn gõ dòng code đầu tiên. 

## 1. Công cụ & Môi trường (Cần tải khi có mạng)
- **Visual Studio Code:** Trình soạn thảo chính. Cài Extension `Luau` (để báo lỗi code) và `Rojo` (để đồng bộ).
- **Git & GitHub:** Quản lý mã nguồn. Mỗi khi hoàn thành 1 Phase, commit lên Github để tránh mất code nếu máy tính có vấn đề.
- **Roblox Studio:** Cài plugin Rojo từ Creator Store.

## 2. Các thư viện cốt lõi (Via Wally)
Quên việc tự viết lại từ đầu đi, hãy dùng các thư viện đã được kiểm chứng bởi cộng đồng Roblox:
- **ProfileStore (bắt buộc):** Thay thế DataStoreService mặc định. Nó có "Session Locking" (khóa phiên bản) giúp bạn không bị lỗi nhân bản đồ (Dupe) khi làm khu vực Trading sau này.
- **Trove hoặc Janitor:** Dùng để dọn dẹp bộ nhớ (Memory Management). Khi người chơi rời server hoặc hủy minigame, Trove sẽ dọn sạch các connection/event để server không bị lag (Memory Leak) sau vài ngày chạy.
- **ByteNet (Tùy chọn nâng cao):** Một thư viện gửi nhận RemoteEvent siêu tối ưu, dùng để đồng bộ vị trí của hàng trăm con mèo.

## 3. Phân chia trách nhiệm

Theo [tech spec](../docs/tech-spec.md). Server quản lý dữ liệu và kết quả, client hiển thị. Đo FPS, bộ nhớ và lưu lượng khi đủ người và đội hình trước khi quyết định tối ưu mạng.
