# Phát hành Alley Cat Sanctuary

| GitHub Environment | Universe ID | Start Place ID |
|---|---|---|
| staging | 10789229305 | 81253781283799 |
| production | 10789229500 | 77002648338575 |

Hai game Private độc lập. Trading Plaza nằm trong cùng place. Mỗi game có kho dữ liệu riêng. Đặt Max Players = 12 trong Creator Hub → Configure → Places → Start Place vì map có 12 plot. Kiểm tra lại quyền dùng âm thanh, mesh và hình ảnh trong Roblox Player trước khi mở cho người chơi. Không bật Studio API Services trên Production để thử lưu.

## Thiết lập một lần

1. Tạo hai [khóa cá nhân](https://create.roblox.com/dashboard/credentials). Mỗi khóa chỉ cấp universe → publish cho đúng game tương ứng theo [hướng dẫn Open Cloud](https://create.roblox.com/docs/cloud/guides/usage-place-publishing).
2. Tại [GitHub Environments](https://github.com/KinasTomes/alley-cat-sanctuary/settings/environments), lưu khóa trong từng environment dưới tên ROBLOX_API_KEY. Chỉ nhánh main được deploy. Production cần KinasTomes duyệt. Không đưa khóa vào file place, Git, log hoặc chat.
3. Chạy [Test and stage](https://github.com/KinasTomes/alley-cat-sanctuary/actions/workflows/ci.yml) trên main. Khi thiếu khóa Staging, bước dry run chỉ kiểm tra SHA256, commit và định dạng file. Kiểm tra có revision Roblox và artifact staged-… trước khi thử trên Roblox Player.

## Mỗi lần cập nhật

- Pull request chạy kiểm thử và build từ default.project.json. Đưa thay đổi trong Studio về src và assets trước khi push. File local .rbxlx không nằm trong Git. Repo công khai nên artifact cũng phải sạch thông tin bí mật.
- Push main sẽ chạy CI và cập nhật Staging. Nếu cần chạy lại, dùng Run workflow hoặc Re-run all jobs để tạo đủ artifact của lượt mới.
- Sau playtest, mở [Promote or roll back](https://github.com/KinasTomes/alley-cat-sanctuary/actions/workflows/release.yml) trên main. Chọn promote, production, nhập số cuối URL của lần chạy Test and stage. Đối chiếu commit khi duyệt. Job dùng đúng file đã lên Staging và ghi revision được Roblox xác nhận. Không đổi Audience hoặc tự khởi động lại server.
- Rollback dùng cùng workflow, chọn rollback và nhập ID của lượt CI đã lên Staging trước đó. Chọn môi trường đích. Đây là một revision mới của place, không phục hồi DataStore. Kiểm tra tương thích dữ liệu trước khi duyệt. Artifact giữ tối đa 90 ngày. Khi hết hạn, dùng Version History trong Studio.

## Khi CI chặn thay đổi map

Assets API có giới hạn với UnionOperation, SurfaceAppearance và một số loại khác. Pipeline chặn mọi thay đổi cây assets hoặc default.project.json so với mốc Studio trong tools/publish_place.py, kể cả thay đổi chỉ ở vị trí. Kiểm tra diff. Khi phải cập nhật bằng Studio, build file của đúng commit, đưa lên Staging, thử và duyệt trước khi lặp lại trên Production. Chỉ cập nhật BASELINE sau khi xác nhận hai nơi tương thích bằng `git rev-parse HEAD:assets HEAD:default.project.json`. Nếu hoàn tác qua mốc này, dùng Studio. Không chạy lại bộ sinh map để deploy vì có thể làm mất chỉnh sửa thủ công.
