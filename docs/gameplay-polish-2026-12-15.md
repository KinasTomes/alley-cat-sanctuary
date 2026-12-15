# Gameplay polish — 15/12/2026

Backup trước thay đổi: `AlleyCatSanctuary-BeforeGameplayPolish.rbxlx` và
`.tools/BeforeGameplayPolish-Source.zip`, giữ tại repo và không đưa vào Git.

## Thay đổi

- Đồng bộ lại model khi cùng UID đổi breed, scale, trait, mutation hoặc collar.
  OddEyed dùng hai lớp màu trong suốt trên mắt đã vẽ, giữ highlight gốc.
- Treasure Sense khoanh model rương thực trong Approved Zones thay vì proxy trong suốt.
- Nhận mèo qua prompt E cập nhật ngay model Crew/Squad, cùng đường nhận qua UI.
- Bước đầu hướng tới bát mồi, đếm ngược và nhận mèo; tiếp theo Crew, cushion,
  nâng nhà và cổng công viên. Quà từng mốc lưu trong profile, không nhận lặp khi Sync.
  Spawn quay vào bát đầu tiên thay vì quay ra đường; thu vùng tương tác carton
  để không giành phím E với bát.
- Giảm giá Lv.2 xuống 350 xu + 25 Scrap, City Park còn 650 xu.
  Các giá cấp/vùng sau giữ nguyên. Chi tiết và giả định trong progression.md/balance.md.
- Reveal dùng đúng scale, trait, mutation, cân nặng và rarity của kết quả đã sẵn sàng.
  Bảng nhận mèo không khóa điều khiển; Legendary/Secret thông báo trong server.
- Âm bấm/nhận mèo/thưởng/lỗi; HUD hiện phần tài nguyên tăng hoặc giảm.
  Care có Sound và Effects, tôn trọng thiết lập Reduce Motion của Roblox.
- Cats/Care trên điện thoại ưu tiên danh sách mèo và trạng thái bát; thu gọn ô tìm,
  ẩn HUD khi menu mở, đưa nút đóng vào trong header và tránh PlayerList che nút.
- 12 plot dùng lại kit đã duyệt, mỗi plot có spawn, bát, đồ nội thất và đèn riêng.
  Reveal xa camera dừng cập nhật chuyển động và bỏ model mèo hiển thị ở xa.
- Hai cụm ngắm mèo trên rooftop dùng lại Bench, Planter, FishCrate; chừa tâm sân săn.
- Chimera Secret dùng bản có cánh đã có trong repo, 15.040 tam giác / 27 bone.
  Chung 23 bone cơ bản, thêm 4 bone cánh; giữ nguyên bảng roll và độ hiếm.

## Nguồn âm thanh

Các mục miễn phí tìm qua Creator Store; đã xác nhận Sound tải được trong Play.
Volume chỉ đổi trên Sound của game, không đổi volume/mute hệ thống.

| Cue | Asset | Creator | Volume |
|---|---|---|---:|
| Bấm | [ui-simple-button-click](https://create.roblox.com/store/asset/88442833509532) | AmbientSorcery | .12 |
| Thưởng | [Success_Chime](https://create.roblox.com/store/asset/99465753537158) | LosPalmosLLC | .18 |
| Mèo | [cat-meow short](https://create.roblox.com/store/asset/134699420140804) | xIittlekitx | .18 |
| Từ chối | [digi_error_short](https://create.roblox.com/store/asset/4436348714) | Mwakidu!! | .10 |

Chimera upload vào tài khoản thinhdztocomr: model `111231873949852`, mesh
`108178905975376`, texture `112389129473110`. Chỉ thêm quyền upload thư mục
`art/models/winged-chimera`, theo xác nhận của người dùng. Nguồn Blender không sửa.

## Kiểm tra

Đã kiểm tra trong Play bằng ProfileStore.Mock, không đọc/ghi profile hay
DataStore production:

- Hai client Studio nhận Plot 1 và Plot 2, spawn riêng, đặt/nhận mèo độc lập.
  Gọi prompt của chủ khác và gọi Collect khi đứng ngoài phạm vi bát của mình
  đều không lấy được mèo. Nhận bằng prompt hiện ngay model trên cả hai client.
- Đổi Chonky trên cùng UID thay model cũ, thân rộng đúng ×1,35.
  Treasure Sense khoanh hình học rương nhìn thấy và tắt sau khi bỏ passive.
  Bone cánh, chân trước và đuôi Chimera đều đổi Transform trong renderer Crew.
- Galaxy A06 mô phỏng: bấm mở/đóng Cats và Care qua Computer Use; danh sách
  và bát hiện ngay. Camera 705×338, game khóa ngang, dùng CoreUISafeInsets.
  Bản build cuối cũng xác nhận mở menu tự ẩn PlayerList và đóng menu trả lại
  thiết lập PlayerList trước đó. Đã dừng Play, trả viewport mặc định và chế độ Test.
- Cả bốn Sound tải được; cue mèo dài 0,862 giây, thưởng 1,8 giây,
  click 0,034 giây, báo lỗi 0,287 giây.
- Luồng có một mèo → đủ 4 Crew → cushion → 25 Scrap → Lv.2 → City Park qua.
  Ba lượt mồi tiếp theo mất 33,4 giây với countdown thật. Gom Scrap bằng giữ
  prompt và chờ cooldown thật, không cấp tài nguyên bằng code.
  Mốc mở park ở 321,2 giây tính từ sau mèo đầu tiên, có cả thời gian thao tác QA.
  Có teleport để chuyển điểm test; đây **không phải** số đo người chơi thực.
  Sync sau đó không cấp lại quà mốc.
- Mẫu desktop, cửa sổ Studio ở trước: 12 plot, hai client, 24 mèo cosmetic của
  một client + 4 Crew của client kia. 301 frame / 5,015 giây: trung bình 16,66 ms,
  median 16,64 ms, p95 19,43 ms (khoảng 60 FPS), viewport 1096×660.
  Stats báo 1349 MiB cho tiến trình Studio này; không phải RAM ứng dụng Roblox
  trên điện thoại. Đây không phải benchmark 12 người chơi đầy Crew.

Kết quả máy đọc được và ảnh ở [thư mục polish](../art/audits/2026-12-15/polish).
24 kiểm tra Python và 10 suite Luau qua; toàn bộ source Luau compile được.
Chưa chạy lại hai tài khoản thật/ProfileStore thật, chưa đo GPU điện thoại.
