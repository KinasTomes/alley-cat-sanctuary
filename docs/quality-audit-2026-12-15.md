# Rà soát chất lượng game ngày 15/12/2026

Rà trên main tại commit 2a4a830 và bản AlleyCatSanctuary.rbxlx đang mở.
Đây là báo cáo đề xuất. Chưa thay đổi gameplay, giá, asset hay UI.

Áp dụng checklist từ roblox-dev-skill, roblox-character-design,
roblox-blender-export, roblox-store-art-pack, roblox-feel-audio-vfx và
roblox-fun-effects. Hướng dẫn của skill là đầu vào đánh giá. Các thông số
trải nghiệm trong skill không phải tiêu chuẩn bắt buộc cho game này.
Metadata MSayib ghi lần cập nhật 6/12/2026. Không cập nhật gói hay coi các
khẳng định về phiên bản engine của gói là phiên bản hiện tại.

## Phạm vi đã kiểm tra

- Đọc các tài liệu gameplay, progression, world-systems và balance.
- Đọc các đường code tạo mèo, cập nhật ngoại hình, lure, hoạt động ngoài map,
  nhận thưởng, âm thanh và bố cục menu.
- Chạy một client trong Studio với profile Mock. Workspace không có thuộc
  tính UseStudioDataStore. Không thử giao dịch trên DataStore thật.
- Quan sát lần vào game mới, các mẫu mèo và điểm câu trong đêm có sương.
- Kiểm tra HUD và bố cục Cats/Care bằng preset Galaxy A06, landscape.
  Camera viewport đo được 705 x 338, vùng GUI 705 x 280 sau inset.
- Tạm tạo sáu mẫu mèo trên client để so sánh. Tất cả bị loại bỏ khi dừng Play.
- Chạy 5 kiểm tra approved_cats.py và 17 kiểm tra map_gameplay.py, đều đạt.
- Đã dừng Play, tắt Device Simulator, giữ nguyên camera Edit và map gốc.

## Việc nên làm theo mức ảnh hưởng

| Ưu tiên | Phát hiện và bằng chứng | Ảnh hưởng | Đề xuất |
| --- | --- | --- | --- |
| Trước khi test nhiều người | Chỉ có một model trong Workspace.Alley District.Plots. Main.server.luau dòng 518–522 kết thúc session và kick khi không lấy được plot tiếp theo. Đây là giới hạn đã biết của bản P01. | Người thứ hai không có khu trú ẩn để chơi. | Nhân các plot chơi được theo layout đã duyệt, cấp và thu hồi độc lập. Test hai client vào, thoát rồi vào lại. |
| Sửa lỗi | Ngoại hình đang hiện không đổi sau reroll trait. CatVisuals.luau dòng 35–40 chỉ dựng lại khi collar đổi, còn visual.cat giữ dữ liệu trước đó. Probe cùng UID đổi từ không trait sang Chonky cho chiều ngang trước và sau đều 1.7000, trong khi tạo mới Chonky là 2.2950. | Trait có hiệu lực nhưng người chơi không thấy thay đổi cho đến khi model được tạo lại. | So sánh các trường ảnh hưởng ngoại hình và cập nhật hoặc dựng lại đúng model. Không sửa kết quả roll. |
| Sửa lỗi | Treasure Sense tìm Highlight tên Treasure Sense dưới proxy Hidden Chest. Runtime proxy trong suốt, chỉ có một ProximityPrompt và không có Highlight. approved_world.py dòng 232–238 đã bỏ các con khác khi chuyển proxy. | Passive không hiện viền rương như mô tả. | Gắn Highlight vào model rương nhìn thấy trong Approved Zones, giữ proxy riêng cho tương tác. |
| Sửa lỗi hình ảnh | OddEyed tìm BasePart tên Eye trong CatModel.luau dòng 22. Mèo đã duyệt chỉ có một MeshPart Body và xương. Probe không tìm thấy Eye. README của thư viện mèo cũng ghi giới hạn này. | Trait tăng thu nhập nhưng không hiện mắt hai màu như tài liệu. | Làm coat phụ hoặc cơ chế đổi vùng texture riêng cho mắt, tái dùng rig và hình dáng đã duyệt. |
| Trước vòng test người mới | HUD lần đầu chỉ dẫn tìm Scrap và nâng nhà, dù ví trống, Crew trống và người chơi được tặng mồi. Không có bước hướng tới bát mồi đầu tiên. | Người mới có thể chưa trải nghiệm hành động chính mà đã đi nhặt Scrap. | Dẫn qua đặt mồi, mèo nhảy ra, nhận mèo và thấy thu nhập đầu tiên. Sau đó mới hướng sang Scrap và nâng nhà. |
| Trước vòng test người mới | docs/balance.md có kịch bản Z1 → Z2 mất 56.42 phút tích xu với Crew đầy và bổ sung Common ngay sau nâng cấp. Chưa tính bắt mèo, Scrap và chi tiêu khác, cũng chưa tính Mood, Trait, Mutation và chọn lọc. | Có nguy cơ lặp bát mồi và chờ tiền khá lâu trước khi thấy khu mới. | Chơi và ghi lại 10 phút đầu, thời gian mèo đầu, đồ trang trí đầu, nhà Lv.2 và cổng công viên. Từ số đo đó mới quyết định quà khởi đầu, quest hoặc giá. Không coi 56.42 phút là thời gian chơi thực tế đã đo. |
| Cảm giác nhận thưởng | Audio.client.luau chỉ tạo âm thanh khi WorldState có AmbienceSoundId, AdoptSoundId và EventSoundId hợp lệ. Cả ba đang thiếu trong Play, SoundService không có âm thanh do game tạo. | Đặt mồi, nhận mèo và các phần thưởng hiện chủ yếu trả lời bằng chữ. | Chọn âm thanh có quyền sử dụng cho đặt mồi, sột soạt, nhận mèo, nhận xu và từ chối thao tác. Thêm chỉnh âm lượng. |
| Cảm giác nhận thưởng | syncLures chỉ truyền deadline và breed. LureReveal luôn clone coat và ScaleTo(.8), không áp dụng weight, trait hay mutation của kết quả thật. Nhận mèo trả về một câu thông báo. Chưa có trình diễn theo rarity hoặc thông báo bắt Legendary/Secret toàn server. | Con hiếm hoặc đột biến thiếu điểm nhấn. Mèo hiện trước lúc collect có thể không giống mèo sau khi nhận. | Gửi dữ liệu hiển thị khi mèo đã ready, tạo qua CatModel và dùng cùng bảng rarity. Giữ Common gọn, làm nổi bật mutation, ngoại cỡ và lần khám phá mới. Kết quả và quyền nhận vẫn do server giữ. |
| UI điện thoại | Khung Cats trên Galaxy A06 cao 200 px. Header, số lượng, ô tìm kiếm và bộ lọc chiếm hết phần nội dung lúc mở. Khung Care cũng chỉ hiện hướng dẫn và Food, bát mồi nằm phía dưới. | Người chơi phải cuộn trước khi thấy mèo hoặc trạng thái bát, dù cửa sổ khá rộng. | Rút gọn phần đầu trên điện thoại, đưa danh sách mèo và bát lên ưu tiên. Cho ô tìm kiếm/bộ lọc thu gọn và tránh lồng nhiều vùng cuộn. |
| Asset đặc biệt | Chimera trong thư viện 21 giống đang dùng thân không cánh, cùng kích thước 1.7 x 1.699 x 2.172 stud. Bản WingedChimera có Blender, FBX, texture và các animation riêng trong art/models/winged-chimera, chưa được nối vào thư viện game. | Nội dung super ultra rare người dùng từng yêu cầu chưa xuất hiện bằng model có cánh. | Hoàn thiện đường tích hợp WingedChimera, giữ hình dáng mèo đã duyệt, kiểm tra cánh/rig/pivot và nguồn spawn. Không tự thay thế Chimera thường khi chưa chốt vai trò hai bản. |
| Bố cục và khám phá | Các mái sau khu vườn có mảng sàn lớn lặp lại, chủ yếu có vent và điểm spawn. Mèo nhỏ có thể khó tìm từ góc chơi xa. | Khu cuối ít điểm định hướng hoặc phần thưởng nhìn thấy ngoài event. | Dùng asset sẵn có tạo vài cụm có mục đích tại điểm săn, landmark và biển chỉ dẫn. Chừa đường đi và không rải đồ phủ kín sàn. |

## Bản đồ phản hồi

Điểm 1 nghĩa là hiện có một kênh hình ảnh. 2a nghĩa là có cả hình và âm thanh
nhưng chưa phân mức phần thưởng. Chưa có hàng nào được chấm 3 vì chưa đo
phản hồi theo từng frame trên điện thoại. Tần suất trong 10 phút chưa được đo.

| Tương tác | Hiện tại | Từ chối thao tác | Quan sát trong Play | Hướng cải thiện | Công sức | Asset mới |
| --- | --- | --- | --- | --- | --- | --- |
| Bấm menu | 1, có tween/chuyển màu | Không áp dụng | Đã xem bố cục, chưa xác nhận toàn bộ thao tác chạm | Âm bấm nhẹ và tôn trọng Reduce Motion | Nhỏ | Âm thanh |
| Đặt mồi và hết countdown | 1, chữ và rung bụi cây | Có thông báo chữ từ server | Đã đọc code, lượt audit này chưa đặt mồi thật | Câu trả lời ngay lúc bấm, tiếng sột soạt và trạng thái ready rõ | Vừa | Âm thanh |
| Nhận mèo | 1, câu thông báo và cập nhật roster | Có thông báo chữ | Đã xem thư viện và code, chưa force kết quả tài khoản | Mèo và bảng chỉ số đúng kết quả, nhấn theo rarity | Vừa | Âm thanh, có thể thêm VFX |
| Thu nhập Crew | 1, số tiền đổi | Không áp dụng | Không đo session Crew lần này | Count-up và gộp một +N tại HUD, không phát âm dồn từng xu | Nhỏ | Âm thanh |
| Lục carton/rương | 1, thông báo chữ | Có cooldown bằng chữ | Probe trạng thái rương, chưa giữ tương tác lần này | Carton rung, Scrap bay ngắn tới HUD, âm riêng | Vừa | Âm thanh |
| Legendary/Secret và mở khu | 1 ở các đường đã đọc, chưa có màn riêng theo tier | Có kiểm tra server | Chưa chạy cả progression hoặc event 20–30 phút | Bảng tên/chỉ số và thông báo có giới hạn, giữ người chơi điều khiển được | Vừa | Âm thanh và VFX |

Chưa thấy UI mute/volume hoặc Reduce Effects trong source client. Đây là
điểm cần thêm cùng lúc với phản hồi mới. Không cần đưa camera shake hay
flash vào mọi hành động của game nuôi mèo.

## Những phần đang ổn

- Bộ 21 mèo đã duyệt giữ một phong cách và rig chung. Không cần làm lại cả roster.
- 5 kiểm tra thư viện mèo và 17 kiểm tra map đều qua.
- Không phát hiện Script/LocalScript/ModuleScript cài trong Workspace của map.
  Đây là kiểm tra nội dung cây map, chưa phải audit bảo mật toàn bộ code.
- Đèn ở điểm câu công viên nhìn rõ mặt ván và lối đi khi kiểm tra đêm có sương.
  59 nguồn sáng đang bật ở trạng thái đêm. Bản chỉnh ánh sáng nên được giữ lại.
- Các góc đo riêng trong Studio có khoảng 83 nghìn đến 399 nghìn tam giác
  Opaque và 26–36 draw calls Opaque. Các mẫu này không cho thấy cần giảm
  chi tiết toàn bộ map ngay.
- Map đang tắt streaming. Cần đo lại khi đủ plot và đông mèo trước khi chọn
  giải pháp tải theo vùng hoặc giảm chi tiết.

## Giới hạn kiểm tra

- Không chạy hai tài khoản thật, không kiểm chứng lại ProfileStore session lock
  hoặc giao dịch liên server trong lượt này.
- Preset điện thoại mô phỏng màn hình và input, không mô phỏng GPU/RAM điện
  thoại thật. Không có số FPS điện thoại hay đo tải đông người.
- user_mouse_input báo thành công nhưng không mở được drawer ở lần thử này.
  Vì thế các ảnh Cats/Care là preview bằng cách bật Visible của cửa sổ đã được
  game tạo trong Play. Chúng kiểm chứng bố cục, không chứng minh các nút chạm
  hoạt động hay bị lỗi.
- Chưa làm silhouette sheet đủ 21 giống, chưa chạy kit_check trên từng file
  Blender và chưa khảo sát người chơi thật.
- Không chỉnh sửa các file skill, plugin hoặc công cụ test đang chưa commit.

## Thứ tự triển khai đề xuất

1. Sửa cập nhật trait và Treasure Sense, rồi nối hình ảnh OddEyed.
2. Làm luồng mèo đầu tiên và phản hồi nhận mèo, kèm âm thanh cơ bản.
3. Thu gọn Cats/Care trên điện thoại.
4. Hoàn thiện WingedChimera và tín hiệu mèo hiếm ngoài map.
5. Làm đủ plot, kiểm tra nhiều client rồi đo lại hiệu năng và nhịp tiến triển.

Ảnh đối chiếu nằm trong [thư mục audit](../art/audits/2026-12-15).
Ảnh roster là sáu mẫu được tạo tạm trên client để so sánh hình dáng.
