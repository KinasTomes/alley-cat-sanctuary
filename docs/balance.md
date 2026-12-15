# Kiểm tra cân bằng

Tạo lại bằng `python3 balance.py`. Đầu vào từ progression.md và economy.md. Các số dưới đây là kết quả mô hình, chưa đo trên người chơi.

Hệ số cân nặng kỳ vọng là 1.215. Giả sử Crew đầy, mỗi mèo được lấy độc lập từ bát đúng cấp vùng (Z5 dùng bát với mồi Z4, giá so sánh vẫn là Golden Koi cho Wild), Luck cơ bản, đủ ăn, không chọn lọc, không Mood, Trait hay Mutation. Cấp nhà bằng số vùng chỉ là kịch bản so sánh.

| Vùng | Common / Uncommon / Rare / Epic (%) | Xu/phút kỳ vọng cả Crew | Phút thu đủ giá một mồi |
|---|---|---:|---:|
| Z1 | 100.00 / 0.00 / 0.00 / 0.00 | 48.60 | 1.03 |
| Z2 | 72.22 / 27.78 / 0.00 / 0.00 | 165.73 | 3.62 |
| Z3 | 65.99 / 25.38 / 8.63 / 0.00 | 423.80 | 14.63 |
| Z4 | 65.00 / 25.00 / 8.50 / 1.50 | 876.36 | 75.31 |
| Z5 | 65.00 / 25.00 / 8.50 / 1.50 | 1408.43 | 511.21 |

Z1 → Z2 cần 1000 xu và 25 Scrap. Nếu dùng tốc độ trung bình cố định và bổ sung đủ Common ngay khi nâng nhà, phần tích xu mất 7.20 + 6.65 = 13.85 phút. Chưa tính thời gian bắt mèo, kiếm Scrap hoặc chi tiêu khác. Đây không phải kỳ vọng thời gian mở vùng.

Mô hình trên chưa trừ quà các mốc khởi đầu: tổng 850 xu + 30 Scrap. Cushion tốn 50 xu + 15 Scrap. Thực tế người chơi nhận quà theo từng bước, nên cần tính cả thứ tự nhận, cooldown và giá mồi trước khi suy ra thời gian mở khu.

## Xác suất không có Mutation

| Thời tiết | Ngày | Đêm | Blood Moon |
|---|---:|---:|---:|
| Khô | 98% | 93% | 83% |
| Rain | 86% | 81% | 71% |
| Snow | 88% | 83% | 73% |

## Luck trên bảng Wild đầy đủ

- Luck ×1 cho Secret 0.300% khi mọi bậc đều hợp lệ.
- Luck ×8 cho Secret 0.607% khi mọi bậc đều hợp lệ.
