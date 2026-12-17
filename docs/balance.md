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

## Scrap

Một vòng tính mỗi điểm một lần, chưa tính điểm hồi lại trong lúc di chuyển.

| Khu | Điểm | Scrap mỗi điểm | Trung bình mỗi vòng | Mồi thưởng (5%) |
|---|---:|---|---:|---|
| The Alley | 8 | 7 thùng × 2 và 1 túi × 1 | 15 | Dried Sardine |
| City Park | 6 | 1–2 | 9 | Dried Sardine |
| Old Town | 8 | 7 điểm × 2–3 và rương × 3 | 20,5 | Fresh Mackerel |
| Fisherman's Pier | 7 | 2–4 | 21 | Smoked Salmon |
| Mansion Rooftops | 6 | 3–5 | 24 | Bluefin Tuna |

Sau mốc 4 mèo, mua đệm và nhận quà, người chơi còn 10 Scrap. Một vòng The Alley đủ bù 15 Scrap để lên Lv.2. Với giá 90/140/250 Scrap cho Lv.3/4/5, nếu đã mở lần lượt 2/3/4 khu và bắt đầu từ 0, cần tương đương 3,75 / 3,15 / 3,82 vòng qua các khu đã mở. Đây là tỷ lệ theo sản lượng trung bình, chưa tính thời gian đi bộ, tiền xu, mua nội thất hay nguồn Scrap khác.

## Xác suất không có Mutation

| Thời tiết | Ngày | Đêm | Blood Moon |
|---|---:|---:|---:|
| Khô | 98% | 93% | 83% |
| Rain | 86% | 81% | 71% |
| Snow | 88% | 83% | 73% |

## Luck trên bảng Wild đầy đủ

- Luck ×1 cho Secret 0.300% khi mọi bậc đều hợp lệ.
- Luck ×8 cho Secret 0.607% khi mọi bậc đều hợp lệ.
