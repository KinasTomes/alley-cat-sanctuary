"""Run python3 balance.py to regenerate docs/balance.md from design tables."""
from pathlib import Path
import re
from math import isclose

docs = Path(__file__).resolve().parent / "docs"


def rows(name, section):
    part = (docs / (name + ".md")).read_text(encoding="utf8").split(section, 1)[1]
    table = re.search(r"(?m)(?:^\|.*\n?)+", part)[0]
    return [[s.strip().replace("*", "") for s in line.strip("|").split("|")]
            for line in table.splitlines()[2:]]


def number(cell):
    return float(re.search(r"\d+(?:\.\d+)?", cell.replace(",", ""))[0])


rarities = rows("progression", "### A. Độ hiếm")
weights = rows("progression", "### B. Cân nặng")
tiers = rows("progression", "## 2. Cấp độ")
zones = rows("progression", "## 1. Lộ trình")
bait = rows("economy", "### A. Mồi")
lure, wild, base = [[number(r[i]) for r in rarities] for i in (1, 2, 3)]
for pool in (lure, wild, [number(r[2]) for r in weights],
             [number(r[1]) for r in rows("progression", "### D. Nội tại")]):
    assert sum(pool) == 100
assert sum(number(r[2]) for r in rows("progression", "### Đồ trang trí")) == 60
weight = sum(number(r[2])*number(r[4]) for r in weights)/100
assert len(zones) == len(tiers) == len(bait) == 5
out = ["# Kiểm tra cân bằng", "",
       "Tạo lại bằng `python3 balance.py`. Đầu vào từ progression.md và economy.md. Các số dưới đây là kết quả mô hình, chưa đo trên người chơi.", "",
       f"Hệ số cân nặng kỳ vọng là {weight:.3f}. Giả sử Crew đầy, mỗi mèo được lấy độc lập từ bát đúng cấp vùng (Z5 dùng bát với mồi Z4, giá so sánh vẫn là Golden Koi cho Wild), Luck cơ bản, đủ ăn, không chọn lọc, không Mood, Trait hay Mutation. Cấp nhà bằng số vùng chỉ là kịch bản so sánh.", "",
       "| Vùng | Common / Uncommon / Rare / Epic (%) | Xu/phút kỳ vọng cả Crew | Phút thu đủ giá một mồi |",
       "|---|---|---:|---:|"]
rates = []
for i, (tier, shop) in enumerate(zip(tiers, bait)):
    pool = [p if j <= min(i, 3) else 0 for j,p in enumerate(lure)]
    odds = [p/sum(pool) for p in pool]
    assert isclose(sum(odds), 1) and not any(odds[4:])
    rate = sum(p*b for p,b in zip(odds,base))*weight*number(tier[4])*number(tier[6])
    rates.append(rate)
    dist = " / ".join(f"{p*100:.2f}" for p in odds[:4])
    out.append(f"| Z{i+1} | {dist} | {rate:.2f} | {number(shop[2])/rate:.2f} |")

upgrade = number(tiers[1][2])
gate = number(zones[1][2])
second = rates[0]*number(tiers[1][4])*number(tiers[1][6])/number(tiers[0][4])/number(tiers[0][6])
out += ["", f"Z1 → Z2 cần {upgrade+gate:g} xu và {number(tiers[1][2].split('+')[1]):g} Scrap. Nếu dùng tốc độ trung bình cố định và bổ sung đủ Common ngay khi nâng nhà, phần tích xu mất {upgrade/rates[0]:.2f} + {gate/second:.2f} = {upgrade/rates[0]+gate/second:.2f} phút. Chưa tính thời gian bắt mèo, kiếm Scrap hoặc chi tiêu khác. Đây không phải kỳ vọng thời gian mở vùng.", "",
        "Mô hình trên chưa trừ quà các mốc khởi đầu: tổng 850 xu + 30 Scrap. Cushion tốn 50 xu + 15 Scrap. Thực tế người chơi nhận quà theo từng bước, nên cần tính cả thứ tự nhận, cooldown và giá mồi trước khi suy ra thời gian mở khu.", "",
        "## Xác suất không có Mutation", "",
        "| Thời tiết | Ngày | Đêm | Blood Moon |", "|---|---:|---:|---:|"]
rain,snow,gold,ghost = rows("progression","### C. Đột biến")[1:]
night,event = map(int,re.findall(r"(\d+)%",ghost[2]))
for label, extra in [("Khô",0),("Rain",number(rain[2])),("Snow",number(snow[2]))]:
    none = [100-number(gold[2])-extra-g for g in (0,night,event)]
    assert min(none)>=0
    out.append("| "+label+" | "+" | ".join(f"{p:g}%" for p in none)+" |")
out += ["", "## Luck trên bảng Wild đầy đủ", ""]
for luck in (1,8):
    k = 1 + .5*(luck-1)
    secret = wild[-1]*k/(sum(wild[:2])+k*sum(wild[2:]))
    out.append(f"- Luck ×{luck} cho Secret {secret:.3%} khi mọi bậc đều hợp lệ.")
(docs/"balance.md").write_text("\n".join(out)+"\n", encoding="utf8")
