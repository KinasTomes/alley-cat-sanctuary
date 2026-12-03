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

## 3. Kiến Trúc Client - Server (Quy tắc "Không tin ai")
- **Server (Kẻ phán xử):**
    - Lưu giữ toàn bộ Data, tiền tệ, số lượng mèo.
    - Code thuật toán quay Gacha, quyết định thời điểm/vị trí spawn mèo hiếm ngoài map.
    - Duyệt và kiểm tra tốc độ chơi Minigame. Nếu Client báo thắng minigame trong 1 giây (trong khi game quy định mất 3 giây) -> Hủy và chặn (Anti-exploit).
- **Client (Kẻ hiển thị):**
    - Bấm nút và gửi yêu cầu (RemoteEvent) lên Server (Ví dụ: "Tôi muốn mở cái Bát thức ăn này").
    - Render 3D và Hiệu ứng.

## 4. Tối ưu hóa Model Mèo (Render Optimization)
Roblox rất lag nếu có quá nhiều NPC chạy trên server. Giải pháp:
- **Server:** Chứa 1 Part vô hình (khối vuông nhỏ) đại diện cho vị trí con mèo. Nó sẽ di chuyển, tìm đường... nhưng server tuyệt đối không chứa Mesh/Texture/Animation.
- **Client:** Khi Client nhận thông tin vị trí khối vuông vô hình, nó sẽ tải Model 3D con mèo (đã lưu sẵn trong bộ nhớ của người chơi) ốp lên vị trí đó, tự tính toán Animation đi bộ bằng thư viện `RunService.Heartbeat`. Điều này giúp Server lúc nào cũng nhẹ nhàng 60 FPS kể cả có 200 con mèo.