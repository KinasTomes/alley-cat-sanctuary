# Approved game cats

`CatVariants.blend` và `Coats/` là bộ 21 giống đã duyệt, theo ảnh `Cat-Variants.png`: thân khối bo tròn, bốn bàn chân, tai và đuôi cuộn. Không chỉnh file Blender gốc khi xuất.

Hai project Rojo dùng `assets/ApprovedCats.rbxmx` tại `ReplicatedStorage/CatTemplates/Coats`. Mỗi giống có một MeshPart `Body`, texture riêng, và 23 Bone. `CatModel.create()` dùng thư viện này cho mèo hoang, Crew và Squad; giống chưa biết dùng mesh Tabby. `CatVisuals` điều khiển bốn xương chân trên và xương đuôi gốc ở 24 Hz, giữ giới hạn hiển thị 110 stud.

Model upload đã xác nhận: `132469591299513` (`Alley Cat | Breeds`), trong experience test riêng tư. `studio-cats.json` giữ MeshId, TextureID và kích thước import cho từng giống. Không cần upload lại để build.

Rebuild trong repo:

1. Chạy Blender background với `--python tools/export_approved_cats.py` để xuất GLB và `roblox-export-validation.json` từ nguồn đã duyệt. Chỉ cần bước này khi đổi nguồn Blender.
2. Chạy `python tools/build_approved_cats.py` để tạo thư viện XML từ metadata nguồn và các asset đã upload.
3. Chạy `python tools/build_map_gameplay.py` cho P01, hoặc `rojo build default.project.json -o AlleyCatSanctuary.rbxlx` cho map mặc định. Build mặc định sẽ tạo lại map mặc định; file game đang ráp thủ công cần giữ backup riêng.
4. Chạy `python tests/approved_cats.py` và `python tests/map_gameplay.py`.

Studio gộp tên xương giống nhau khi import cả gallery 21 rig. Thư viện game vì vậy dựng lại một skeleton riêng cho từng mesh từ nguồn Blender. Phải giữ `InitialSize`, `HasSkinnedMesh=true`, và trục Y dọc xương của importer; chỉ chép tên Bone hoặc dùng trục mesh cho Bone sẽ làm sai biến dạng. Thay geometry hoặc skin trong Blender cần import/upload asset mới rồi cập nhật registry.

Đã kiểm tra ngày 2026-12-12: mở lại P01 vẫn giữ skin và kích thước đúng; tạo đủ 21 giống; đối chiếu hai pha bước chân và đuôi trên mesh; chạy Crew và Squad trong Play. Squad đi thì chân đổi pha, dừng thì chân về rest trong khi đuôi tiếp tục đổi góc. Console không có lỗi gameplay mới. Kiểm thử dùng profile Mock, không ghi dữ liệu người chơi.

Bản trước tích hợp được giữ tại `AlleyCatSanctuary-BeforeApprovedCats.rbxlx`; trong place chính có `ServerStorage/Before Approved Cats` chứa bộ cũ và hai script cũ. Các file place/backup cục bộ không vào Git.

Giới hạn hiện tại: trait `OddEyed` chưa có coat phụ để đổi riêng màu hai mắt trên mesh đã vẽ texture; KhaoManee vẫn có hai màu mắt trong coat gốc. Chưa đo lại hiệu năng trên điện thoại hoặc thử nhiều client sau lần thay mesh này.
