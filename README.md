# Alley Cat Sanctuary

Phase 1 chạy ở The Alley. Người chơi mới có 4 Dried Sardine. Đặt một mồi ở Lure Bowl, chờ 10 giây rồi bấm **Collect cat** gần bát. Mèo tự vào Crew nếu còn chỗ và bắt đầu kiếm Paw Coins. Khi hết mồi, giữ tương tác ở Cardboard Pile để lấy một mồi.

Trong **Cats**, chọn **Equip Best** để tối đa hóa thu nhập Crew từ các mèo ở nhà và trong Reserve. Squad vẫn đi theo bạn. HUD hiện tổng xu/phút. Từng mèo Crew hiện thu nhập thực tế, còn các mèo khác hiện mức cơ bản nếu vào Crew.

Đưa ít nhất một mèo vào **Squad**, đến gần điểm Scrap có viền xanh và bấm **Send Squad**. Đứng trong phạm vi 26 stud đến khi mèo đào xong. Mỗi người có lượt riêng, dùng chung thời gian hồi giữa lục tay và sai mèo. Squad kiếm xu theo nhiệm vụ và không cộng vào thu nhập thụ động. Từ City Park, Squad còn có thể tìm ra mèo hoang trong 60 giây. Bạn cần mồi để thuần hóa như thường.

## Phase 2 · City Park

1. Giữ tương tác ở các thùng **Scrap Crate** ngoài phố. Nâng Sanctuary tại chỗ trú với **350 Paw Coins + 25 Scrap**. Lv.2 có hai bát dụ và bảy chỗ Crew.
2. Đến cổng **City Park** ở cuối phố. Mở cổng với **650 Paw Coins**. Sau đó vào lại miễn phí.
3. Tại hồ, chọn **Cast line**, rồi bấm nút hoặc Space khi vạch qua vùng xanh để lấy một Fresh Mackerel. Có thể mua mồi ở **Bait Stall**.
4. Chọn một mèo hoang trong công viên, dùng một Fresh Mackerel rồi giữ hoặc nhả nút để giữ vạch trong vùng xanh. Mỗi người có một lượt với mỗi lần mèo xuất hiện. Xếp mèo vào **Squad** trong Roster để mèo đi theo bạn.

Giữ phím tương tác 1 giây tại một trong [35 điểm lục đồ](docs/balance.md#scrap). Mỗi điểm hồi riêng cho từng người sau 45–90 giây. Đội có Nimble giảm thời gian chờ 15%. Một lượt câu kéo dài 2 giây, vùng bấm hợp lệ rộng 0,36 giây và mỗi người cách nhau ít nhất 10 giây giữa hai lần thả câu. Thu phục kéo dài 6 giây. Server yêu cầu giữ đúng vùng từ 2,4 đến 3,2 giây tùy cân nặng, tính theo bước 0,05 giây. Công viên có 3 mèo hoang cùng lúc, mỗi con xuất hiện trong 3–5 phút.

## Phase 3 · Old Town và Sanctuary Lv.3

- Ở City Park, đi đến cổng **Old Town**. Cổng mở với **25.000 Paw Coins + 6 giống đã ghi trong Cat Index**. Sau khi mở, vào lại hoặc quay về City Park miễn phí.
- Tại quầy café, mua **Smoked Salmon** với **6.200 Paw Coins**. Kho có 12 mồi mỗi cửa sổ 15 phút theo tài khoản. Dùng mồi ở Old Town hoặc chọn nó trên HUD để dụ mèo Rare ở Sanctuary. Nếu trong Squad có **Russian Blue**, rương ẩn phát viền khi đến gần.
- Từ Sanctuary Lv.2, nâng thành **Cat Tree Park** với **10.000 Paw Coins + 90 Scrap**. Lv.3 mở bát dụ thứ ba, 10 chỗ Crew, 4 chỗ Squad và hệ số sản lượng ×1,35. Bát thứ ba dùng phím **G** khi đứng gần.
- Trong Edit mode, chỉnh phố tại `Workspace > Alley District > Old Town`. Bát thứ ba và Cat Tree nằm trong từng plot. Bốn mẫu mèo Rare nằm trong `ReplicatedStorage > CatTemplates`.

## Ngày đêm và thời tiết

HUD hiển thị ngày hoặc đêm cùng thời tiết hiện tại. Mỗi vòng có 12 phút ngày và 8 phút đêm. Server roll thời tiết sau mỗi 10–15 phút. Sunny cộng 10 điểm phần trăm Mood vào thu nhập Crew. Các thông số dùng tỷ lệ 55% Sunny, 25% Rain, 15% Snow và 5% Fog.

Trong Edit mode, chỉnh mưa và tuyết tại `ReplicatedStorage > WorldState > WeatherParticles` và chỉnh khí quyển tại `Lighting > WorldAtmosphere`. Đèn, HUD và hạt thời tiết cập nhật khi chạy game.

## Bản hoàn thiện · Sự kiện và cộng đồng

- **Fish Truck Spill** và **Blood Moon** luân phiên theo lượt roll toàn server. Xem thông báo trên HUD và cột sáng ở khu sự kiện. Có thể gặp biến thể Drenched, Frosted, Gilded và Spectral. Rooftops có mèo Secret khi có sương hoặc Blood Moon.
- **Welcome back** hiện xu Crew đã kiếm khi vắng mặt, tính tối đa 8 giờ. Xu được cộng khi tải dữ liệu. Bát thức ăn và phần xu lẻ được lưu cùng ví.
- Mở **Roster → Cat Index** để chuyển giữa giống, đột biến và Colossal. Mốc 25%, 50%, 75% và 100% của 21 giống cho lần lượt 5, 10, 15 và 25 Golden Catnip, danh hiệu và hệ số Luck 1,05 / 1,08 / 1,12 / 1,15 ở bát dụ.
- Mở **Community** để mua nội thất bằng Paw Coins và Scrap, đổi Gold Collar bằng 10 Golden Catnip, hoặc xem bảng xếp hạng Paw Coins, mèo nặng nhất và tổng giống đã sưu tầm.
- Trong **Community → Enter Plaza**, tìm người chơi cùng khu vực. Mỗi người có thể đề nghị một mèo dự bị chưa khóa và/hoặc Paw Coins. Sau khi bên kia chấp nhận lời mời, bấm **Update offer**, đợi 3 giây, bấm **Review offer** rồi **Confirm trade**. Thuế 5% trên mỗi khoản Paw Coins được làm tròn lên. Cả hai bên có thể nhận kết quả đúng một lần sau khi vào lại.

### Asset và công cụ

Bộ thiết kế map P01 nằm ở [bản vẽ 2D](art/maps/design-v1/index.html), [thư viện component](art/maps/components-v1/index.html) và [bản review 3D](art/maps/review-v1/index.html). Mở `AlleyCatMapReview.rbxlx` để xem sáu khu độc lập. Trong place gameplay đang chỉnh, bản review nằm tại `Workspace > Map Design P01`, lệch +1800 stud theo X. Thư viện native nằm tại `ServerStorage > Shared Map Components`.

Xuất lại theo thứ tự `python tools/build_map_plans.py`, chạy `tools/build_map_components.py`, `tools/build_map_review.py` và `tools/render_map_review.py` bằng Blender background. `tools/check_map_components.py` kiểm tra FBX sau khi nhập lại. Asset XML được lưu ở `assets/MapComponentsNative.rbxmx` và `assets/MapDesignReview.rbxmx`. Bản review chưa nối prompt, teleport, mèo và dữ liệu gameplay vào bố cục mới. Build mặc định vẫn dùng map gameplay hiện tại.

### Bản test gameplay P01

Lượt chỉnh hiện tại giữ cây, nhà và bố cục map, dùng [7 model Creator Store cho carton và đồ sân mèo](art/maps/sanctuary-props-v1/README.md). UI đã tách thành Cats, Sanctuary, Shop và Social; roster có tìm kiếm, lọc đội, ảnh mèo và phân trang, shop có ảnh đồ nội thất và điều kiện mua. Nguồn model sạch script nằm ở `assets/SanctuaryPropMasters.rbxmx`; backup đầy đủ trước lượt chỉnh là `AlleyCatSanctuary-BeforeCreatorStore-20261213.rbxlx`.

Chạy `python tools/build_map_gameplay.py` để tạo `AlleyCatSanctuary-P01.rbxlx`. Script cần Rojo trong PATH hoặc `.tools/rojo.exe`, lấy hình học từ bộ review và tạo `assets/AlleyDistrictP01.rbxmx` cùng `p01-gameplay.project.json`. Sau khi chỉ sửa Luau, dùng `rojo build p01-gameplay.project.json -o AlleyCatSanctuary-P01.rbxlx`. Tất cả file build nằm trong repo.

Bản này có The Alley theo mặt bằng mới và một plot hoạt động. Mười một lô còn lại mới là mặt bằng dự phòng, nên chỉ dùng một người chơi để thử vòng lấy mồi, dụ/nhận mèo, bát ăn và nâng nhà. City Park, Old Town, Fisherman’s Pier và Mansion Rooftops đã được chỉnh theo màu lì của P01, dùng chung 8 mesh Blender ở 63 vị trí; cơ chế tương tác giữ nguyên. Bộ model và hướng dẫn rebuild nằm trong `art/maps/district-style-v1/README.md`. Crew có điểm nghỉ riêng trên thảm, còn prompt nằm trên các Part điều khiển ẩn để thay model mà giữ logic cũ. Chạy `python tests/map_gameplay.py` để kiểm tra cấu trúc và vị trí. Build mặc định không chuyển sang P01.

Trong phiên Studio đã tích hợp, bản trước nằm tại `ServerStorage > Before P01 Integration`; file backup nằm ở `AlleyCatSanctuary-BeforeP01.rbxlx`. File backup và place build được bỏ qua bởi Git; nguồn XML và cấu hình project được lưu trong repo để tái tạo.

P01 dùng một mái dốc có hàng ngói nổi, khung cửa sâu, chân tường và tán cây nhiều cụm. Villa thêm gờ mái, Mansion thêm huy hiệu vương miện và thảm mỏng; các cấp dùng cùng bảng màu lì. Lối lát có dốc nối vỉa hè với sân và bậc vào nhà. Các chi tiết này được sinh từ `tools/build_map_gameplay.py`; `Matte Finish` giữ vật liệu tường khi nâng cấp. Bản trước lần chỉnh này được giữ ở `AlleyCatSanctuary-BeforeP01Style.rbxlx`.

Lượt chỉnh cây và nhà tiếp theo dùng [bộ botanical neighborhood](art/maps/neighborhood-v1/README.md): 14 cây có thân/cành/lá, 8 mặt tiền có cửa chớp và ban công xen kẽ, 9 mái dùng chung mesh ngói đất nung. Đã ráp vào `AlleyCatSanctuary.rbxlx` và bản P01; bản cũ giữ ở `AlleyCatSanctuary-BeforeNeighborhood.rbxlx` và `ServerStorage > Before Botanical Neighborhood`. Dùng `p01-gameplay.project.json` để build lại map này; `default.project.json` vẫn trỏ map mặc định cũ.

Mẫu mèo đã duyệt nằm ở `ReplicatedStorage > CatTemplates > Coats`, dùng 21 mesh và coat từ Blender, chung cấu trúc 23 xương. Cả build mặc định và P01 lấy `assets/ApprovedCats.rbxmx`; xem [nguồn và cách rebuild mèo](art/models/cat-variants/README.md). Cảnh quan nằm ở `Workspace > Alley District > Scenery`. `tools/build_art.py` vẫn tạo bộ mèo hình khối cũ để tham khảo, không ghi đè thư viện đang dùng.

Ba bản texture PNG gốc nằm ở [art/textures](art/textures) và có thể nhập làm colormap. Bản build dùng vật liệu Roblox ngay cả khi chưa nhập PNG. Chạy `python3 tools/build_textures.py` với Pillow để tạo lại PNG.

Ba bản âm thanh WAV gốc nằm ở [art/audio](art/audio). Sau khi nhập WAV vào experience, đặt các attribute Number `AmbienceSoundId`, `AdoptSoundId` và `EventSoundId` trên `ReplicatedStorage > WorldState` theo thứ tự nhạc nền, tiếng nhận mèo và tiếng báo sự kiện. Dùng `python3 tools/build_audio.py` để tạo lại WAV.

### Kiểm thử sub-place và cấu hình thương mại

Chạy `python3 tools/build_plaza.py` để tạo `AlleyCatTradingPlaza.rbxlx`. Có thể thử giao dịch hai client trong bản chính bằng Studio Mock, không cần teleport. Để kiểm tra teleport thật, publish hai file dưới hai place thuộc **cùng một experience test**, đặt `TradingPlazaPlaceId` và `SanctuaryPlaceId` dưới dạng attribute Number trên `Workspace`, rồi chạy trong Roblox app. Kiểm tra rời game giữa chừng bằng kho dữ liệu test riêng.

Shop có bốn mục Passes, Catnip, Styles và Decor. Studio mặc định chạy với ProfileStore.Mock, nút Try chỉ mô phỏng và không trừ Robux. Khi phát hành, shop chỉ hiện các gói đã cấu hình ID trên Workspace và lấy giá trực tiếp từ Roblox cho từng người chơi. Xem [cấu hình shop](docs/robux-shop.md).

## Mở trong Roblox Studio

1. Mở `AlleyCatSanctuary.rbxlx` trong Roblox Studio. Nếu chưa có file place, tạo từ repo bằng `rojo build -o AlleyCatSanctuary.rbxlx`.
2. Map, plot, mẫu mèo và HUD có sẵn trong Edit mode. Bấm **Play** để thử tương tác.
3. Nhận một mèo, xem xu tăng và mở **Roster** để thử đổi đội. Dùng **Release** rồi **Confirm release** để thả một mèo dự bị.

Trong Explorer, chỉnh map tại `Workspace > Alley District`, HUD tại `StarterGui > Sanctuary` và mẫu mèo tại `ReplicatedStorage > CatTemplates`. Để xem Roster hoặc Park Activity trong Edit mode, bật `Visible` của panel tương ứng và ẩn `HudCard` khi xem bố cục. Đưa các panel về trạng thái ban đầu trước khi chơi.

Sau khi chỉnh asset trong Studio, lưu place. Để thay đổi theo vào bản `rojo build` tiếp theo, xuất các cây tương ứng dưới dạng model XML (`.rbxmx`) vào `assets/`. Giữ tên các object mà script dùng để tìm prompt, điểm dịch chuyển và thành phần HUD.

Để sửa code với Studio đang mở, chạy `rojo serve` rồi kết nối qua plugin Rojo. ProfileStore đã nằm trong `vendor/` cùng phiên bản nguồn và giấy phép, nên build chỉ cần Rojo.

## Kiểm tra

- Trên Linux, chạy `for test in tests/*.luau; do luau "$test" || break; done`. Bộ kiểm tra bao gồm chuyển dữ liệu, thu nhập, tỷ lệ, minigame, thưởng offline, hóa đơn và đối soát giao dịch. Roblox Studio vẫn cần để thử giao diện, mô hình, âm thanh và nhiều người chơi.
- Chạy `python tests/session_lifecycle.py` để kiểm tra respawn/minigame trong lúc khóa giao dịch bằng profile giả. Cần `luau` trong PATH hoặc `.tools/luau.exe`; test không kết nối Roblox hay DataStore.
- Khi mở profile mới trong Studio, lọc từ khóa `[Phase 2]` ở **Output** để ghi các mốc mèo đầu tiên, đủ Crew khởi đầu, đủ Scrap và mở City Park. Thoát trước khi mở cổng sẽ ghi thời gian đã chơi.
- Để thử công viên nhanh, mở một bản sao riêng của file build trong Studio. Trong `ServerScriptService.Server.Sanctuary`, tạm đổi số dư trong `newProfile()` thành 4.000 Paw Coins và 50 Scrap rồi bấm **Play** với kho Mock. Dùng bản build gốc khi đo thời gian chơi từ đầu.
- Studio mặc định dùng ProfileStore Mock. Kho này tồn tại trong một phiên server Studio, không lưu qua lần **Stop** rồi **Play**.
- Để thử lưu thật, dùng một experience test riêng đã publish và bật **Enable Studio Access to API Services**. Khi đang ở Edit, thêm attribute Boolean `UseStudioDataStore = true` vào `Workspace`. Bấm **Play**, đặt mồi, dừng, rồi bấm **Play** lại. Sau khi đến hạn, bát phải trao đúng một mèo với mồi đã trừ. Kiểm tra tiếp số xu, tiến độ Cat Index và Crew sau lần vào lại. Studio dùng kho `AlleyCatSanctuary_Studio_v1`, tách khỏi kho của server chạy game.
- Trong Studio, chạy **Server & Clients** với hai người chơi. Mỗi nhân vật phải xuất hiện tại plot riêng sau khi tải dữ liệu và quay lại đúng plot sau **Reset Character**. Mỗi người chỉ dùng được bát của mình. Thử cho cả hai mở công viên và tương tác cùng một mèo hoang. Mỗi người phải chơi được một lượt, và không ai được bắt lại con đó trong lần xuất hiện hiện tại. Dùng Device Simulator để thử câu cá, giữ/nhả và HUD trên màn hình cảm ứng. Kiểm tra mèo Squad đi theo khi qua cổng và hiện lại sau khi reset.
- Đặt và nhận mồi cập nhật cùng một profile đang mở. ProfileStore tự lưu định kỳ và lưu khi kết thúc phiên. Nếu server dừng đột ngột trước lần lưu tiếp theo, tiến độ chưa lưu có thể mất.

Profile Phase 1 được chuyển sang schema 2 khi tải lần đầu, giữ nguyên mèo đang chờ ở bát, số xu và phần xu lẻ. Dùng experience test riêng trước khi chạy trên kho đang có người chơi.

Đọc [roadmap](plan/01-master-roadmap.md) để xem phạm vi từng Phase.
