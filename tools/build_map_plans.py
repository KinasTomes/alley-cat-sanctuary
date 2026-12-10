"""Draw the proposed map design as coordinated SVG, PDF, PNG and placement data."""
import csv
import json
import math
from pathlib import Path
from xml.etree.ElementTree import Element, SubElement, ElementTree

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/maps/design-v1"
OUT.mkdir(parents=True, exist_ok=True)

W, H = 1684, 1191
C = {
    "paper": "#f8f5ed", "ink": "#283b3b", "muted": "#617473", "grid": "#dddcd0",
    "ground": "#e4decf", "paving": "#e9e4d9", "walk": "#f7f0df", "edge": "#929c8b",
    "grass": "#c5d1ac", "tree": "#98b487", "tree2": "#b2c59a", "leaf": "#78986e",
    "water": "#b8d3d6", "wave": "#86b7bd", "wood": "#ceac82", "roof": "#c89276",
    "roof2": "#deb194", "roof3": "#b47d65", "accent": "#ae633c",
    "high": "#b5adc5", "shadow": "#a6a69a", "event": "#796a97", "gold": "#b99252",
}
ASSETS = {
    "B01": ("Nhà phố module", (32, 24, 24), "Tường, mái dốc, mặt tiền; cửa nhìn ra phố."),
    "B02": ("Cat café", (44, 32, 18), "Cửa 6 stud, quầy salmon và mái hiên riêng."),
    "B03": ("Kho cảng", (66, 34, 22), "Khung thép, mái tôn, cửa cuốn mở ra sân xe."),
    "B04": ("Nhà Sanctuary", (14, 14, 12), "5 cấp ngoại hình trong cùng footprint."),
    "B05": ("Chòi công viên", (18, 16, 12), "Mái nhẹ, bốn trụ; mặt đất thông thoáng."),
    "B06": ("Nhà kỹ thuật mái", (24, 16, 12), "Cửa lên mái; tách khỏi vùng lấy đà."),
    "P01": ("Lô Sanctuary", (48, 48, 0.6), "Xem sheet L-02; lặp 12 lần ở The Alley."),
    "T01": ("Cây tán tròn", (12, 12, 20), "3 biến thể tán; pivot ở gốc."),
    "T02": ("Bồn cây", (12, 4, 2), "Viền gạch, đất, bụi; scale chiều dài."),
    "T03": ("Hàng rào bụi", (12, 3, 3), "Module thẳng và góc, giữ lối đi hở."),
    "S01": ("Quầy mồi / bán cá", (12, 8, 7), "Đổi bảng hiệu và vật liệu theo khu."),
    "S02": ("Kiosk giao dịch", (16, 10, 9), "Mái vải, quầy thấp, khoảng đứng trước quầy."),
    "S03": ("Bảng chỉ dẫn", (6, 2, 7), "Mặt hướng đường tiếp cận."),
    "S04": ("Bảng xếp hạng", (30, 4, 14), "3 bảng hiển thị; vị trí đọc đứng ngoài luồng chính."),
    "S05": ("Cổng khu", (14, 4, 12), "Khoảng thông thủy 10 stud."),
    "F01": ("Ghế công viên", (8, 3, 3), "Thanh gỗ và khung; mặt ghế hướng vào cảnh quan."),
    "F02": ("Đèn đường", (2, 2, 14), "Chân 2 stud; đèn không che điểm tương tác."),
    "F03": ("Bàn café + ghế", (8, 8, 4), "Một cụm 4 ghế; giữ khoảng đi giữa các cụm."),
    "F04": ("Thùng carton / Scrap", (6, 5, 4), "Có silhouette riêng và mặt gắn prompt."),
    "F05": ("Bát dụ mèo", (3, 3, 1), "Pivot chạm sàn; prompt trên bát."),
    "F06": ("Bát ăn", (4, 4, 1), "Tách vị trí khỏi dãy bát dụ."),
    "F07": ("Cat Tree", (6, 6, 9), "Ba tầng; không lấn hành lang giữa plot."),
    "F08": ("Đệm / giường mèo", (6, 5, 1), "Đổi mẫu theo tier đồ nội thất."),
    "F09": ("Võng / ngai mèo", (7, 5, 5), "Một vị trí trưng bày đồ cấp cao."),
    "D01": ("Sàn cầu gỗ", (12, 8, 1), "Tấm ván lặp; pillar mỗi 12 stud."),
    "D02": ("Lan can", (8, 1, 3), "Thẳng / góc; ngắt ở bến câu và bậc lên."),
    "D03": ("Cầu thang", (10, 18, 4), "Footprint và độ cao theo từng instance."),
    "D04": ("Cầu gỗ nhỏ", (12, 28, 2), "Dầm, ván, tay vịn; pivot ở chân cầu."),
    "R01": ("Mái biệt thự", (82, 54, 2), "Mặt chơi phẳng; diềm mái tách mesh."),
    "R02": ("Ống thông gió", (6, 6, 6), "Không đặt trong vùng chạy đà."),
    "E01": ("Xe chở cá", (22, 10, 10), "Khoang chở và thùng cá; đỗ ngoài đường chính."),
    "E02": ("Thùng cá", (4, 4, 3), "3 mẫu vỡ / đóng / mở."),
    "E03": ("Vòng sàn sự kiện", (28, 28, 0.2), "Hoa văn sàn; tâm đặt beacon / spawn."),
    "E04": ("Rương ẩn", (4, 3, 3), "Giữ mặt trước có khoảng tiếp cận 6 stud."),
    "E05": ("Thuyền neo", (10, 26, 6), "Chỉ trang trí; đặt ngoài mép cầu."),
    "H01": ("Plot Crew lawn", (30, 16, 0.2), "Thảm nghỉ cho Crew; nối từ hành lang chính."),
}
PLACEMENTS, ZONES = [], []


def fmt(n):
    return f"{n:.2f}".rstrip("0").rstrip(".")


class Drawing:
    def __init__(self):
        self.root = Element("svg", xmlns="http://www.w3.org/2000/svg", width=str(W), height=str(H),
                            viewBox=f"0 0 {W} {H}")
        self.rect(0, 0, W, H, C["paper"])

    def add(self, tag, **attrs):
        return SubElement(self.root, tag, {k.replace("_", "-"): str(v) for k, v in attrs.items()})

    def rect(self, x, y, w, h, fill="none", stroke="none", sw=1, r=0, dash=None):
        item = self.add("rect", x=fmt(x), y=fmt(y), width=fmt(w), height=fmt(h), rx=r,
                        fill=fill, stroke=stroke, stroke_width=sw)
        if dash:
            item.set("stroke-dasharray", dash)
        return item

    def line(self, x1, y1, x2, y2, color=C["ink"], sw=1, dash=None):
        item = self.add("line", x1=fmt(x1), y1=fmt(y1), x2=fmt(x2), y2=fmt(y2),
                        stroke=color, stroke_width=sw)
        if dash:
            item.set("stroke-dasharray", dash)
        return item

    def poly(self, pts, fill="none", stroke=C["ink"], sw=1):
        return self.add("polygon", points=" ".join(f"{fmt(x)},{fmt(y)}" for x, y in pts),
                        fill=fill, stroke=stroke, stroke_width=sw, stroke_linejoin="round")

    def path(self, pts, stroke=C["ink"], sw=1, dash=None):
        item = self.add("polyline", points=" ".join(f"{fmt(x)},{fmt(y)}" for x, y in pts),
                        fill="none", stroke=stroke, stroke_width=sw,
                        stroke_linejoin="round", stroke_linecap="round")
        if dash:
            item.set("stroke-dasharray", dash)
        return item

    def circle(self, x, y, r, fill="none", stroke="none", sw=1, dash=None):
        item = self.add("circle", cx=fmt(x), cy=fmt(y), r=fmt(r), fill=fill,
                        stroke=stroke, stroke_width=sw)
        if dash:
            item.set("stroke-dasharray", dash)
        return item

    def text(self, x, y, text, size=15, color=C["ink"], weight="normal", anchor="start"):
        item = self.add("text", x=fmt(x), y=fmt(y), fill=color, font_family="Arial",
                        font_size=size, font_weight=weight, text_anchor=anchor)
        item.text = str(text)
        return item

    def paragraph(self, x, y, text, max_width=356, size=15, line=22, color=C["ink"]):
        from reportlab.pdfbase.pdfmetrics import stringWidth
        words, rows, row = text.split(), [], ""
        for word in words:
            attempt = f"{row} {word}".strip()
            if stringWidth(attempt, "Arial", size) > max_width and row:
                rows.append(row)
                row = word
            else:
                row = attempt
        if row:
            rows.append(row)
        for i, row in enumerate(rows):
            self.text(x, y+i*line, row, size, color)
        return y+len(rows)*line

    def save(self, filename):
        ElementTree(self.root).write(filename, encoding="utf-8", xml_declaration=True)


class Plan:
    def __init__(self, code, slug, title, subtitle, width, depth, origin, base_y=0):
        self.d = Drawing()
        self.code, self.slug, self.title = code, slug, title
        self.width, self.depth, self.origin, self.base_y = width, depth, origin, base_y
        self.scale = min(1010 / width, 718 / depth)
        self.ox = 98+(1070-width*self.scale)/2
        self.oy = 214+(744-depth*self.scale)/2
        self.markers, self.paths, self.items, self.transitions = [], [], [], []
        self.surfaces=[]
        self.in_asset=False
        self.sheet_header(subtitle)
        self.ground("ground", 0, 0, width, depth)
        for x in range(0, width+1, 20):
            self.d.line(*self.xy(x, 0), *self.xy(x, depth), C["grid"], .55)
            if x % 40 == 0:
                self.d.text(self.xy(x, 0)[0], self.oy-12, str(x), 11, C["muted"], anchor="middle")
        for z in range(0, depth+1, 20):
            self.d.line(*self.xy(0, z), *self.xy(width, z), C["grid"], .55)
            if z % 40 == 0:
                self.d.text(self.ox-13, self.xy(0, z)[1]+4, str(z), 11, C["muted"], anchor="end")
        self.d.text(98, 184, "MẶT BẰNG / TOP VIEW", 13, C["muted"])
        self.d.text(1190, 184, "X →   Z ↓   N = -Z", 13, C["muted"], anchor="end")
        self.dim_h(0, width, depth+30/self.scale, str(width)+" stud")
        self.dim_v(0, depth, -34/self.scale, str(depth)+" stud")
        ZONES.append(dict(code=code, name=title, size_x=width, size_z=depth,
                          origin_x=origin[0], origin_z=origin[1], base_y=base_y,
                          coordinate_rule="local X right, Z down; coordinates measured in studs",
                          proposed=True))

    def sheet_header(self, subtitle):
        d = self.d
        d.text(46, 41, "ALLEY CAT SANCTUARY", 13, C["muted"], "bold")
        d.text(46, 87, self.title, 38, C["ink"], "bold")
        d.text(48, 117, subtitle, 17, C["muted"])
        d.text(1637, 43, self.code, 21, C["accent"], "bold", "end")
        d.text(1637, 77, "PHƯƠNG ÁN P01", 15, C["accent"], anchor="end")
        d.text(1637, 106, "10.12.2026  /  A2 LANDSCAPE", 12, C["muted"], anchor="end")
        d.line(46, 137, 1638, 137, C["ink"], 1.2)
        d.line(1229, 165, 1229, 1047, C["grid"], 1)
        d.line(46, 1082, 1638, 1082, C["ink"], 1.1)
        d.text(46, 1108, "ĐƠN VỊ STUD • KÍCH THƯỚC THIẾT KẾ ĐỀ XUẤT • HỆ TỌA ĐỘ ROBLOX", 12, C["muted"])
        d.text(1638, 1108, self.code+"  |  ALLEY DISTRICT / DESIGN DEVELOPMENT", 12, C["muted"], anchor="end")
        d.text(46, 1141, "Nguồn chức năng: docs/progression.md, docs/world-systems.md, src/server/Alley.luau.", 12, C["muted"])
        d.text(46, 1160, "Tọa độ và footprint dùng để blockout; kiểm tra chạy, nhảy và va chạm trong Studio khi triển khai.", 12, C["muted"])

    def xy(self, x, z):
        return self.ox+x*self.scale, self.oy+z*self.scale

    def ground(self, kind, x, z, w, h, r=0):
        if not self.in_asset:
            self.surfaces.append(dict(kind=kind,points=[[x,z],[x+w,z],[x+w,z+h],[x,z+h]]))
        self.d.rect(*self.xy(x, z), w*self.scale, h*self.scale, C[kind], C["edge"], .75, r*self.scale)

    def polygon(self, kind, pts, sw=.9):
        if not self.in_asset:
            self.surfaces.append(dict(kind=kind,points=pts))
        self.d.poly([self.xy(*p) for p in pts], C[kind], C["edge"], sw)

    def walkway(self, points, width, label=None, y=None):
        self.d.path([self.xy(*p) for p in points], C["edge"], (width+.6)*self.scale)
        self.d.path([self.xy(*p) for p in points], C["walk"], width*self.scale)
        self.paths.append(dict(points=points, width=width, y=self.base_y if y is None else y))
        if label:
            x, z = points[len(points)//2]
            self.label(x, z, label, 13)

    def label(self, x, z, title, size=13, color=None):
        self.d.text(*self.xy(x, z), title, size, color or C["ink"], "normal", "middle")

    def dim_h(self, x1, x2, z, label=None):
        d = self.d
        a, b = self.xy(x1, z), self.xy(x2, z)
        d.line(*a, *b, C["muted"], .7)
        for x, y in (a, b):
            d.line(x-3, y+4, x+3, y-4, C["muted"], .8)
        d.text((a[0]+b[0])/2, a[1]-5, label or f"{x2-x1} stud", 12, C["muted"], anchor="middle")

    def dim_v(self, z1, z2, x, label=None):
        d = self.d
        a, b = self.xy(x, z1), self.xy(x, z2)
        d.line(*a, *b, C["muted"], .7)
        for u, v in (a, b):
            d.line(u-4, v+3, u+4, v-3, C["muted"], .8)
        d.text(a[0]-7, (a[1]+b[1])/2, label or f"{z2-z1} stud", 12, C["muted"], anchor="end")

    def item(self, asset, x, z, w=None, depth=None, height=None, y=None, tag=True, rotation=0, status="build"):
        self.in_asset=True
        name, default, _ = ASSETS[asset]
        w, height, depth = w or default[0], height if height is not None else default[2], depth or default[1]
        y = self.base_y if y is None else y
        x0, z0 = x-w/2, z-depth/2
        d, s = self.d, self.scale
        start=len(d.root)
        if asset == "P01":
            d.rect(*self.xy(x0,z0),w*s,depth*s,"none",C["leaf"],1)
        elif asset.startswith("B") or asset in ("S01", "S02", "B06"):
            self.ground("shadow", x0+1.4, z0+1.9, w, depth, .5)
            self.ground("roof", x0, z0, w, depth, .8)
            self.polygon("roof2", [(x0,z0),(x0+w,z0),(x0+w,z),(x0,z)])
            d.line(*self.xy(x0+1,z), *self.xy(x0+w-1,z), C["roof3"], 1.35)
            for u in range(3, int(w)-2, 5):
                d.line(*self.xy(x0+u,z0+1), *self.xy(x0+u,z0+depth-1), C["roof3"], .45)
            self.ground("walk", x-3, z0+depth-.7, 6, 1.1)
            if asset in ("B02","S01","S02"):
                self.ground("wood", x0+1, z0+depth, w-2, 2)
                for u in range(2, int(w)-1, 4):
                    self.ground("paper", x0+u, z0+depth, 1.8, 2)
        elif asset == "T01":
            self.ground("shadow", x0+1.4,z0+1.6,w,depth,w/2)
            for dx,dz,r in ((-.17,-.04,.31),(.17,-.05,.31),(0,.18,.30),(0,-.19,.29)):
                d.circle(*self.xy(x+dx*w,z+dz*depth), r*w*s, C["tree"], C["leaf"], .7)
            d.circle(*self.xy(x-.1*w,z-.13*depth),w*.22*s,C["tree2"],C["leaf"],.55)
            d.circle(*self.xy(x,z),.48*s,C["wood"])
        elif asset in ("T02","T03"):
            self.ground("wood", x0-.4,z0-.4,w+.8,depth+.8,.6)
            self.ground("grass",x0,z0,w,depth,1)
            for u in range(2,int(w),3):
                d.circle(*self.xy(x0+u,z),min(depth*.45,2)*s,C["tree"],C["leaf"],.6)
        elif asset == "F01":
            self.ground("wood",x0,z0,w,depth,.4)
            for dz in (.8,1.6):
                d.line(*self.xy(x0+.6,z0+dz),*self.xy(x0+w-.6,z0+dz),C["roof3"],.65)
        elif asset == "F02":
            d.circle(*self.xy(x,z),1.0*s,C["ink"])
            d.circle(*self.xy(x,z),2.2*s,"none",C["gold"],.65)
        elif asset == "F03":
            d.circle(*self.xy(x,z),2.5*s,C["wood"],C["ink"],.7)
            for dx,dz in ((0,-3.2),(0,3.2),(-3.2,0),(3.2,0)):
                self.ground("roof",x+dx-.9,z+dz-.9,1.8,1.8,.6)
        elif asset in ("F05","F06"):
            d.circle(*self.xy(x,z),w*.5*s,C["wood"],C["ink"],.8)
            d.circle(*self.xy(x,z),w*.32*s,C["paper"],C["roof3"],.65)
            d.circle(*self.xy(x,z),w*.14*s,C["accent"])
        elif asset == "F07":
            self.ground("wood",x0,z0,w,depth,.5)
            d.circle(*self.xy(x-.9,z-1),1.6*s,C["roof"],C["ink"],.6)
            d.circle(*self.xy(x+.7,z+.7),1.5*s,C["roof2"],C["ink"],.6)
        elif asset in ("F08","F09","H01"):
            self.ground("grass" if asset=="H01" else "roof2",x0,z0,w,depth,1)
            if asset!="H01":
                d.rect(*self.xy(x0+.5,z0+.5),(w-1)*s,(depth-1)*s,"none",C["roof3"],.6,1)
        elif asset in ("D01","D04","R01"):
            self.ground("high" if asset=="R01" else "wood",x0,z0,w,depth,.4)
            step = 6 if asset=="R01" else 3
            for u in range(2,int(w)-1,step):
                d.line(*self.xy(x0+u,z0+1),*self.xy(x0+u,z0+depth-1),C["edge"],.5)
            d.rect(*self.xy(x0+1,z0+1),(w-2)*s,(depth-2)*s,"none",C["muted"],.6)
        elif asset=="D02":
            self.ground("wood",x0,z0,w,depth,.15)
            for u in range(0,int(w)+1,4):
                d.circle(*self.xy(x0+u,z),.45*s,C["ink"])
        elif asset=="D03":
            self.ground("paving",x0,z0,w,depth)
            for v in range(2,int(depth),2):
                d.line(*self.xy(x0,z0+v),*self.xy(x0+w,z0+v),C["muted"],.8)
            d.line(*self.xy(x,z0+depth-2),*self.xy(x,z0+2),C["ink"],1)
            d.poly([self.xy(x,z0+2),self.xy(x-1,z0+5),self.xy(x+1,z0+5)],C["ink"],"none")
        elif asset=="E01":
            self.ground("shadow",x0+1,z0+1,w,depth,1)
            self.ground("roof",x0,z0,w,depth,.8)
            self.ground("paper",x0+w-5,z0+.4,4.3,depth-.8,.6)
            self.ground("water",x0+w-4.3,z0+1,1.6,depth-2,.4)
            for xx in (x0+3,x0+w-3):
                for zz in (z0-.6,z0+depth-.2):
                    self.ground("ink",xx,zz,2,1)
        elif asset=="E05":
            self.polygon("paper",[(x,z0),(x0,z0+6),(x0+1,z0+depth-4),(x,z0+depth),
                                  (x0+w-1,z0+depth-4),(x0+w,z0+6)])
            self.ground("wood",x0+2,z0+7,w-4,depth-13,1)
            d.line(*self.xy(x,z0+2),*self.xy(x,z0+depth-2),C["edge"],.6)
        elif asset=="E03":
            d.circle(*self.xy(x,z),w*.5*s,"none",C["event"],1.3)
            d.circle(*self.xy(x,z),w*.37*s,"none",C["event"],.65)
            d.poly([self.xy(x,z-w*.32),self.xy(x+w*.32,z),
                    self.xy(x,z+w*.32),self.xy(x-w*.32,z)],"none",C["event"],.7)
        elif asset=="S05":
            for xx in (x0,x0+w-2):
                self.ground("roof3",xx,z0,2,depth)
            d.line(*self.xy(x0+2,z),*self.xy(x0+w-2,z),C["accent"],1.5,"4 3")
        elif asset in ("S03","S04"):
            self.ground("wood",x0,z0,w,depth,.3)
            for xx in (x0+1,x0+w-1):
                d.circle(*self.xy(xx,z),.45*s,C["ink"])
        else:
            self.ground("wood" if asset!="R02" else "roof3",x0,z0,w,depth,.5)
            d.line(*self.xy(x0+.6,z0+.6),*self.xy(x0+w-.6,z0+depth-.6),C["roof3"],.7)
        if rotation:
            shapes=list(d.root)[start:]
            px,py=self.xy(x,z)
            group=d.add("g",transform=f"translate({px} {py}) rotate({-rotation}) translate({-px} {-py})")
            for shape in shapes:
                d.root.remove(shape)
                group.append(shape)
        instance = f"{self.code}-{len(self.items)+1:03}"
        radians=math.radians(rotation)
        footprint_x=abs(w*math.cos(radians))+abs(depth*math.sin(radians))
        footprint_z=abs(depth*math.cos(radians))+abs(w*math.sin(radians))
        row = dict(map=self.code, instance=instance, asset=asset, name=name, x=round(x,3), y=y,
                   z=round(z,3), size_x=w, size_y=height, size_z=depth, rotation_y=rotation,
                   footprint_x=round(footprint_x,3),footprint_z=round(footprint_z,3),status=status)
        if status != "illustration":
            self.items.append(row)
            PLACEMENTS.append(row)
        if tag and self.scale*min(w,depth)>22:
            self.label(x,z+.9,asset,11,C["ink"])
        self.in_asset=False
        return row

    def tree(self, x, z, size=12):
        self.item("T01",x,z,size,size,20 if size>=12 else 15,tag=False)

    def point(self, x, z, title, kind="interaction", leader=None, y=None):
        letter = chr(65+len(self.markers))
        target = (x,z)
        if leader:
            self.d.path([self.xy(x,z),self.xy(*leader)],C["muted"],.85)
            x,z=leader
        px,py=self.xy(x,z)
        color=C["event"] if kind in ("event","wild") else C["accent"]
        if kind=="wild":
            self.d.poly([(px,py-10),(px+10,py),(px,py+10),(px-10,py)],C["paper"],color,1.5)
        else:
            self.d.circle(px,py,10.5,C["paper"],color,1.4)
        self.d.text(px,py+4,letter,12,color,"bold","middle")
        self.markers.append(dict(id=letter,label=title,kind=kind,x=target[0],
                                 y=self.base_y if y is None else y,z=target[1]))

    def notes(self, concept, facts, anchors, models, notes):
        d=self.d
        x,y=1260,185
        d.text(x,y,"Ý ĐỒ KHÔNG GIAN",13,C["accent"],"bold")
        y=d.paragraph(x,y+30,concept,360,16,23)+17
        for label,value in facts:
            d.text(x,y,label,13,C["muted"])
            d.text(1626,y,value,15,C["ink"],"bold","end")
            y+=26
        y+=19
        d.line(x,y-11,1630,y-11,C["grid"],.8)
        d.text(x,y+8,"ĐIỂM CHỨC NĂNG",13,C["accent"],"bold")
        y+=36
        for marker in self.markers:
            d.circle(x+9,y-5,9,C["paper"],C["event"] if marker["kind"] in ("wild","event") else C["accent"],1)
            d.text(x+9,y-1,marker["id"],11,C["ink"],"bold","middle")
            y=d.paragraph(x+29,y,marker["label"],330,14,19)+10
        y+=8
        d.text(x,y,"MODEL ĐẶC TRƯNG",13,C["accent"],"bold")
        y+=27
        for asset,description in models[:5]:
            d.text(x,y,asset,13,C["accent"],"bold")
            y=d.paragraph(x+40,y,description,318,14,19)+10
        y+=7
        d.text(x,y,"GHI CHÚ DỰNG",13,C["accent"],"bold")
        y+=26
        for note in notes:
            y=d.paragraph(x,y,"• "+note,360,13,18)+8
        assert y<1057,(self.code,"sidebar overflow",y)
        self.finish()

    def finish(self):
        d=self.d
        s=self.scale
        sx,sy=95,1032
        unit=10 if self.width<=60 else 20
        for i in range(4):
            d.rect(sx+i*unit*s,sy,unit*s,7,C["ink"] if i%2==0 else C["paper"],C["ink"],.65)
        d.text(sx,sy+23,"0",11,C["muted"])
        d.text(sx+4*unit*s,sy+23,str(unit*4)+" stud",11,C["muted"],anchor="end")
        d.text(1260,1026,"Vòng chữ A-G  /  Điểm chức năng",12,C["muted"])
        d.text(1260,1045,"Mã B01, F01, T01...  /  Loại model trong CSV",12,C["muted"])
        d.text(1190,1034,"GRID 20 STUD" if self.width>60 else "KÍCH THƯỚC LOCAL",11,C["muted"],anchor="end")
        self.d.save(OUT/(self.slug+".svg"))
        self.data=dict(sheet=self.code,title=self.title,size_x=self.width,size_z=self.depth,
                       origin_x=self.origin[0],origin_z=self.origin[1],base_y=self.base_y,
                       placements=self.items,interactions=self.markers,circulation=self.paths,
                       vertical_connections=self.transitions,surfaces=self.surfaces)
        return self.data


def alley():
    p=Plan("L-01","01-the-alley","THE ALLEY","Khu khởi đầu, phố mồi và 12 sân Sanctuary",400,280,(0,280))
    p.ground("paving",0,76,400,51)
    p.walkway([(0,110),(400,110)],24)
    p.walkway([(200,110),(200,259)],16)
    p.walkway([(8,188),(392,188)],12)
    p.walkway([(8,252),(392,252)],10)
    for i,(x,w) in enumerate(((26,38),(74,42),(123,36),(170,28),(231,36),(278,38),(326,38),(373,32))):
        p.item("B01",x,33,w,30,24+4*(i%3))
    for i,(x,z) in enumerate([(x,z) for z in (132,196) for x in (20,76,132,220,276,332)]):
        p.ground("grass",x,z,48,48,1.5)
        p.d.rect(*p.xy(x+1,z+1),46*p.scale,46*p.scale,"none",C["leaf"],.6)
        p.item("P01",x+24,z+24,48,48,.6,tag=False,status="repeat L-02")
        p.item("B04",x+37,z+11,14,14,12,tag=False,status="illustration")
        p.ground("grass",x+8,z+27,30,16,1)
        p.walkway([(x+24,z),(x+24,z+25)],5)
        p.label(x+17,z+17,f"P{i+1:02}",12)
        for bx,bz in ((8,12),(14,12),(20,12),(11,18),(17,18)):
            p.item("F05",x+bx,z+bz,3,3,1,tag=False,status="illustration")
    # The plot placeholder is a site footprint, not a decorative mesh.
    for obj in p.items:
        if obj["asset"]=="P01":
            obj["status"]="plot footprint; use L-02"
    for x in (54,134,307):
        p.item("F04",x,68)
    p.item("S01",252,66,16,8,8)
    p.item("S01",277,66,12,8,8)
    p.item("S03",201,88,8,2,7,tag=False)
    p.item("S04",201,266,22,3,10)
    p.item("S05",391,110,14,4,12,tag=False,rotation=90)
    for x,z in ((12,90),(113,90),(189,130),(211,130),(390,140),(390,262),(12,262),(194,258)):
        p.item("F02",x,z,tag=False)
    for x,z in ((15,63),(190,28),(211,28),(385,62),(11,161),(389,164),(187,222),(213,222),(60,268),(332,268)):
        p.tree(x,z,9 if x in (187,213) else 12)
    p.item("F01",187,264,tag=False)
    p.item("F01",216,264,tag=False)
    p.label(200,118,"PHỐ MỒI / 24 STUD",14)
    p.dim_h(20,68,128,"48")
    p.dim_h(76,124,128,"48")
    p.point(200,110,"Sân hướng dẫn, bảng chỉ dẫn và hướng tới Sanctuary.")
    p.point(252,66,"Hai quầy Dried Sardine / Fresh Mackerel.")
    p.point(391,110,"Cổng City Park ở cuối trục phố.")
    p.point(200,223,"Trục sân chung; nhánh vào 12 plot.")
    p.point(201,266,"Bảng xếp hạng và chỉ dẫn vào Trading Plaza.")
    p.notes("Một phố ngắn dễ nhận hướng, dẫn từ nhà tới quầy mồi và cổng Park. Sân chung mở ở cuối cụm nhà.",
        [("Kích thước","400 × 280"),("Plot Sanctuary","12 × 48 × 48"),("Đường chính / nhánh","24 / 12")],[],[
        ("B01","Nhà phố modular, cao 24-32 stud."),
        ("S01","2 quầy mồi; bảng hiệu đổi nội dung."),
        ("P01","Lô 48 × 48 theo mặt bằng L-02."),
        ("S04","Bảng xếp hạng ở cuối sân.")],
        ["Cụm plot giữ đúng 12 lô như asset hiện tại.","Cổng tại local (391, 110), nối Park qua dải phố 20 stud."])
    return p.data


def plot():
    p=Plan("L-02","02-sanctuary-plot","SANCTUARY PLOT","Một lô mẫu 48 × 48 stud; dùng để dựng cả 12 Sanctuary",48,48,(0,0))
    p.ground("grass",1,1,46,46,.9)
    p.ground("paving",2,3,44,20,1)
    p.walkway([(24,0),(24,42)],5)
    p.walkway([(5,24),(43,24)],4)
    p.item("B04",37,11,14,14,12)
    p.item("F04",7,5,6,5,4)
    p.item("H01",23,35,30,16,.2)
    for x,z in ((8,12),(14,12),(20,12),(11,18),(17,18)):
        p.item("F05",x,z,3,3,1,tag=False)
    for x in (8,20):
        p.d.circle(*p.xy(x,18),1.5*p.scale,"none",C["accent"],1,"4 3")
    p.item("F06",33,20,tag=False)
    p.item("F07",42,32)
    p.item("F08",10,33,6,5,1)
    p.item("F08",16,39,6,5,1,tag=False)
    p.item("F09",39,42,7,5,5)
    p.item("T02",9,45,14,2,2,tag=False)
    p.item("T02",45,13,2,16,2,tag=False)
    p.item("S03",28.5,2.5,4,1,5,tag=False)
    p.label(23,33,"CREW",17)
    for x,z in ((20,30),(26,30),(32,30),(20,35),(26,35),(32,35),(26,40),(32,40)):
        p.d.circle(*p.xy(x,z),.7*p.scale,"none",C["leaf"],.6)
    p.dim_h(30,44,2,"14")
    p.dim_h(21.5,26.5,28,"5")
    p.dim_h(8,38,47,"30")
    p.point(24,1,"Lối vào plot, điểm đặt Sanctuary Spawn.",leader=(24,-2))
    p.point(7,5,"Đống carton lấy mồi cơ bản.")
    p.point(14,14,"5 bát dụ; 2 vị trí nét đứt dự phòng.")
    p.point(37,11,"Nhà trú nâng cấp 5 tier trong footprint 14 × 14.")
    p.point(33,20,"Bát ăn ở sân bên cạnh nhà trú.")
    p.point(28,38,"Thảm Crew 30 × 16, Cat Tree và nội thất.")
    p.notes("Không gian thao tác ở nửa trước. Nhà trú và khu nghỉ nhìn thấy ngay từ lối vào, dễ mở rộng theo tier.",
        [("Lô đất","48 × 48"),("Hành lang giữa","5 stud"),("Nhà trú","14 × 14 × 12")],[],[
        ("B04","Một footprint, 5 bộ vỏ nâng cấp."),
        ("F05","Bát dụ 3 × 3, tâm cách nhau 6 stud."),
        ("F07","Cat Tree 6 × 6 × 9."),
        ("F09","Chỗ võng / ngai 7 × 5.")],
        ["2 vị trí dự phòng cần đối chiếu gamepass khi triển khai.","Crew là vùng nghỉ; cần thử đủ 18 mèo ở tier cao."])
    return p.data


def park():
    p=Plan("L-03","03-city-park","CITY PARK","Đường dạo vòng hồ, bến câu và hai vùng mèo hoang",240,220,(420,280))
    p.ground("grass",0,0,240,220)
    p.polygon("water",[(87,117),(67,120),(48,123),(25,132),(0,134),
                       (0,144),(28,143),(51,133),(69,131),(89,127)])
    ring=[(28,110),(48,66),(99,42),(164,42),(207,76),(218,130),(179,171),(106,187),(50,165),(28,110)]
    p.walkway(ring,12)
    p.walkway([(0,110),(28,110)],16)
    p.walkway([(207,76),(240,70)],16)
    p.walkway([(50,165),(73,142),(73,113),(99,108)],6)
    p.polygon("water",[(93,80),(119,67),(153,72),(179,91),(186,120),(170,145),(136,153),(103,141),(84,115)])
    for z in (90,104,128):
        p.d.path([p.xy(106,z),p.xy(122,z-1),p.xy(139,z)],C["wave"],.8)
    p.item("D01",188,109,40,14,1)
    p.item("D04",73,124,12,24,2)
    p.item("D04",39,138,14,18,2,tag=False)
    p.item("B05",194,32,18,16,12)
    p.item("S03",25,94,6,2,7)
    p.item("S05",230,72,14,4,12,tag=False,rotation=90)
    p.ground("grass",38,136,32,29,8)
    p.ground("grass",168,164,32,30,8)
    for x,z in ((17,24),(39,24),(64,22),(88,15),(154,16),(224,26),(223,48),(15,65),(17,157),(23,192),
                (58,199),(89,204),(145,204),(190,201),(219,184),(225,155),(76,81),(66,151),(180,190)):
        p.tree(x,z,12 if z%2 else 14)
    for x,z in ((69,52),(158,54),(203,87),(158,176),(78,173)):
        p.item("F01",x,z,tag=False)
    for x,z in ((34,80),(79,47),(174,52),(213,101),(199,158),(115,183),(45,155)):
        p.item("F02",x,z,tag=False)
    for x,z,w in ((54,140,15),(178,184,18),(202,49,16)):
        p.item("T02",x,z,w,3,2,tag=False)
    p.label(134,111,"HỒ / Y -1",15,C["muted"])
    p.dim_h(178,190,159,"Lối 12")
    p.point(2,110,"Lối về The Alley; nhìn thẳng thấy vòng hồ.")
    p.point(230,72,"Cổng Old Town.")
    p.point(195,109,"Bến câu 40 × 14; mặt thao tác nhìn vào hồ.")
    p.point(54,151,"Mèo hoang trong bụi cây phía tây.",kind="wild")
    p.point(184,178,"Mèo hoang ở vườn phía nam.",kind="wild")
    p.notes("Vòng dạo ôm hồ giúp nhìn thấy hoạt động câu cá. Hai nhánh vườn yên tĩnh mở ra điểm mèo mà vẫn quay về đường chính.",
        [("Kích thước","240 × 220"),("Vòng dạo / nhánh","12 / 6 stud"),("Mặt nước","Y -1")],[],[
        ("T01","Cây 12-14 stud, 3 biến thể tán."),
        ("D01","Bến gỗ 40 × 14; lan can ngắt chỗ câu."),
        ("B05","Chòi nghỉ 18 × 16 × 12."),
        ("D04","Cầu nhỏ trên nhánh vườn.")],
        ["Vùng tương tác câu cần sàn thoáng ít nhất 10 × 10.","Đặt prompt và mèo ở khoảng hở, tránh sau tán cây."])
    return p.data


def town():
    p=Plan("L-04","04-old-town","OLD TOWN","Phố café, quảng trường nhỏ và hẻm khám phá Treasure Sense",260,240,(680,280))
    p.ground("paving",0,0,260,240)
    p.walkway([(0,70),(90,70),(126,111),(188,111),(208,170),(260,170)],18)
    p.ground("walk",100,82,74,68,1.2)
    for x in range(103,174,6):
        p.d.line(*p.xy(x,84),*p.xy(x,148),C["ground"],.55)
    for z in range(85,149,6):
        p.d.line(*p.xy(102,z),*p.xy(172,z),C["ground"],.55)
    p.walkway([(40,91),(24,91),(24,202),(113,202),(113,171),(137,150)],8)
    for x,z,w,h in ((44,34,38,28),(95,31,36,28),(150,30,34,28),(216,36,43,35),
                     (225,97,30,26),(160,209,38,28),(216,210,43,28),(45,221,38,18)):
        p.item("B01",x,z,w,h,24+4*(int(x)%2))
    p.item("B02",70,143,44,32,18)
    p.ground("wood",48,103,44,22)
    for x in (58,78):
        p.item("F03",x,114,tag=False)
    p.item("S01",72,127,12,6,6,tag=False)
    p.item("T02",87,181,27,4,3,tag=False)
    p.item("T03",52,190,3,23,3,tag=False)
    p.item("E04",64,187)
    for x,z in ((120,94),(164,94),(103,171),(191,150),(22,133),(123,224)):
        p.item("F02",x,z,tag=False)
    for x,z in ((111,84),(161,84),(179,145),(194,59),(9,213),(111,221),(242,143)):
        p.tree(x,z,10)
    p.item("F01",129,140,tag=False)
    p.item("F01",154,140,tag=False)
    p.item("S05",250,170,14,4,12,tag=False,rotation=90)
    p.label(137,121,"QUẢNG TRƯỜNG",13)
    p.dim_h(100,174,156,"74")
    p.dim_v(82,150,178,"68")
    p.point(3,70,"Lối về City Park.")
    p.point(72,127,"Café, quầy Smoked Salmon và sân bàn ngoài trời.")
    p.point(137,115,"Quảng trường nhìn được các hướng rẽ.")
    p.point(64,187,"Rương ẩn sau hàng cây; lối vào rộng 8 stud.",kind="interaction",leader=(77,191))
    p.point(194,163,"Mèo hoang ở đầu hẻm.",kind="wild")
    p.point(250,170,"Cổng Fisherman's Pier.")
    p.point(36,114,"Mèo hoang ở sân vườn café.",kind="wild")
    p.notes("Phố gãy nhẹ để mở dần tầm nhìn. Café và sân đá là mốc chính; hẻm phía sau có rương, vòng về quảng trường.",
        [("Kích thước","260 × 240"),("Phố / hẻm","18 / 8 stud"),("Quảng trường","74 × 68")],[],[
        ("B02","Café 44 × 32, có mái hiên và sân."),
        ("B01","8 module nhà phố; đổi mái và biển hiệu."),
        ("F03","2 cụm bàn ghế sân café."),
        ("E04","Rương 4 × 3, chừa khoảng đứng 6 stud.")],
        ["Nhà phố chủ yếu là vỏ ngoài, mặt tiền hướng đường.","Giữ 2 điểm Wild có sẵn; vị trí thứ hai ở sân vườn café."])
    return p.data


def pier():
    p=Plan("L-05","05-fishermans-pier","FISHERMAN'S PIER","Cảng cá, bến câu và sân sự kiện Fish Truck Spill",300,240,(960,280))
    p.ground("water",0,0,300,240)
    p.polygon("paving",[(0,0),(180,0),(180,79),(169,79),(169,134),(181,134),(181,219),(161,240),(0,240)])
    for z in (30,98,174):
        p.item("D01",222 if z!=98 else 228,z+10,114 if z!=98 else 126,20,1,tag=False)
        for x in (180,204,228,252,276):
            p.d.circle(*p.xy(x,z+20),.8*p.scale,C["ink"])
    p.walkway([(40,0),(40,170),(0,170)],18)
    p.walkway([(40,110),(165,110)],14)
    p.walkway([(40,198),(150,198),(150,208)],10)
    p.ground("walk",61,132,87,55,1.5)
    for x in (67,78,89):
        p.d.line(*p.xy(x,133),*p.xy(x,148),C["edge"],.7)
    p.item("B03",105,50,66,34,22)
    p.item("B01",98,222,46,24,18)
    p.item("S01",96,92,20,10,8)
    p.item("S01",126,92,20,10,8)
    p.item("E01",125,148)
    for z in (30.5,49.5,98.5,174.5,193.5):
        p.item("D02",222,z,110,1,3,tag=False)
    for x,z in ((78,178),(123,174),(135,153),(155,58),(158,71),(189,42),(198,40)):
        p.item("E02",x,z,tag=False)
    for x,z in ((246,75),(226,148),(261,218)):
        p.item("E05",x,z,10,26,6,tag=False)
    for x,z in ((12,30),(28,82),(54,129),(55,201),(164,145),(164,216),(277,110)):
        p.item("F02",x,z,tag=False)
    p.item("S05",40,8,14,4,12,tag=False)
    p.item("S03",51,115,6,2,7,tag=False)
    for x,z in ((84,120),(135,120)):
        p.item("F01",x,z,tag=False)
    for z in (22,125,203):
        for x in (210,255):
            p.d.path([p.xy(x,z),p.xy(x+9,z-1),p.xy(x+18,z)],C["wave"],.8)
    p.label(103,141,"SÂN XE CÁ",12)
    p.dim_h(168,294,127,"Bến câu 126 × 20")
    p.dim_h(61,148,191,"87")
    p.point(3,170,"Lối về Old Town.")
    p.point(110,92,"Chợ cá và quầy Bluefin Tuna.")
    p.point(105,169,"Sân Fish Truck Spill; thùng nhặt ở mép sân.",kind="event")
    p.point(276,108,"Bến câu chính; 16 stud mép tiếp cận nước.")
    p.point(208,40,"Mèo hoang ở cầu gỗ phía bắc.",kind="wild")
    p.point(40,8,"Lối lên Mansion Rooftops.")
    p.point(150,207,"Mèo hoang ở mép kho.",kind="wild")
    p.notes("Chợ cá và sân xe nằm ở bờ, bến câu vươn ra biển. Người câu cá có lối riêng, tách khỏi khu nhặt cá sự kiện.",
        [("Kích thước","300 × 240"),("Đường chính","18 stud"),("Sân sự kiện","87 × 55")],[],[
        ("B03","Kho 66 × 34; cửa mở về sân cá."),
        ("E01","Xe cá 22 × 10; đỗ sát rìa sân."),
        ("D01","3 ngón cầu gỗ, rộng 20 stud."),
        ("E05","Thuyền neo; đặt ngoài luồng đi.")],
        ["Mặt nước Y -1.2; mặt sàn cảng Y 0.","Điểm Wild thứ hai ở mép kho (150, 207)."])
    return p.data


def rooftops():
    p=Plan("L-06","06-mansion-rooftops","MANSION ROOFTOPS","Mặt bằng mái nhiều cao độ, vùng nhảy và sân Blood Moon",280,220,(960,40),28)
    p.ground("paving",0,0,280,220)
    for x in range(-220,281,12):
        a,b=max(0,-x),min(220,280-x)
        if a<b:
            p.d.line(*p.xy(x+a,a),*p.xy(x+b,b),C["grid"],.65)
    decks=[(62,178,100,56,28),(167,178,90,48,28),(144,113,100,46,32),
           (145,55,82,54,36),(231,61,74,66,40),(237,160,56,46,40)]
    for x,z,w,h,y in decks:
        p.item("R01",x,z,w,h,2,y=y,tag=False)
        level_label={(62,178):(66,182),(167,178):(181,190),(144,113):(145,119),
                     (145,55):(143,57),(231,61):(239,83),(237,160):(233,176)}[(x,z)]
        p.label(*level_label,f"Y +{y}",16)
        p.d.rect(*p.xy(x-w/2+2,z-h/2+2),(w-4)*p.scale,(h-4)*p.scale,
                 "none",C["muted"],.8)
    p.item("D01",117,178,10,14,1,y=28,tag=False)
    p.item("D03",149,145,12,18,4,y=28,tag=False)
    p.item("D01",231,115.5,12,43,1,y=40,tag=False)
    p.item("B06",45,165,24,16,12,y=28)
    p.item("B06",119,110,22,14,10,y=32)
    for x,z,y in ((189,171,28),(172,130,32),(173,45,36),(256,43,40),(251,171,40)):
        p.item("R02",x,z,6,6,6,y=y,tag=False)
    p.item("S01",159,178,12,8,7,y=28)
    p.item("E03",231,61,28,28,.2,y=40,tag=False)
    p.item("S05",40,211,14,4,12,y=28,tag=False)
    p.item("D01",40,213,14,14,1,y=28,tag=False)
    p.walkway([(40,220),(40,196),(84,196),(84,178),(149,178),(149,154)],8,y=28)
    p.walkway([(149,136),(149,98)],8,y=32)
    p.transitions.extend([
        dict(kind="stairs",start=[149,28,154],end=[149,32,136],width=12),
        dict(kind="jump",start=[149,32,90],end=[149,36,82],horizontal_gap=8,landing_width=16),
        dict(kind="jump",start=[186,36,55],end=[194,40,55],horizontal_gap=8,landing_width=16),
    ])
    p.d.path([p.xy(149,98),p.xy(149,70),p.xy(176,55),p.xy(216,55)],C["event"],2,"7 5")
    for x,z in ((149,87),(190,55)):
        p.d.circle(*p.xy(x,z),4*p.scale,"none",C["event"],1,"3 2")
    for x,z,w,h in ((141,73,16,9),(141,91,16,9),(175,47,10,16),(195,47,10,16)):
        p.d.rect(*p.xy(x,z),w*p.scale,h*p.scale,"none",C["event"],1,0,"4 3")
    p.dim_v(82,90,184,"8")
    p.dim_h(186,194,23,"8")
    p.item("T02",73,157,19,3,3,y=28,tag=False)
    p.item("T02",164,198,18,3,3,y=28,tag=False)
    p.point(40,211,"Lối về Pier, mái vào Y +28.")
    p.point(159,178,"Golden Koi; tuyến thấp rộng 8 stud.")
    p.point(149,143,"Cầu thang rộng 12, tăng Y +28 lên +32.")
    p.point(149,87,"Nhịp nhảy 8 stud, tăng cao 4 stud.",kind="event",y=32)
    p.point(231,61,"Sân Blood Moon Y +40 và điểm mèo hoang thứ nhất.",kind="wild",y=40)
    p.point(237,161,"Điểm mèo hiếm thứ hai trên mái cao.",kind="wild",y=40)
    p.notes("Đường thấp phục vụ mua mồi và quay lại. Tuyến nhảy qua hai mái tách biệt dẫn đến sân sự kiện cao nhất.",
        [("Kích thước","280 × 220"),("Cao độ mái","28 / 32 / 36 / 40"),("Khoảng nhảy đề xuất","8 stud, +4 Y")],[],[
        ("R01","6 mảng mái, parapet cao 3 stud."),
        ("B06","2 nhà kỹ thuật / cửa lên mái."),
        ("D03","Thang 12 × 18, nâng 4 stud."),
        ("E03","Vòng sàn Blood Moon 28 stud.")],
        ["Ngắt parapet tại vùng nhảy nét đứt; giữ trống chỗ chạy đà.","Khoảng nhảy cần đo với High Jumper thực tế trước khi chốt."])
    return p.data


def plaza():
    p=Plan("L-07","07-trading-plaza","TRADING PLAZA","Place xã hội riêng; sân giao dịch, quầy và chỗ ngồi",240,240,(0,0))
    p.ground("grass",0,0,240,240)
    p.ground("paving",12,12,216,216,9)
    p.d.circle(*p.xy(120,120),65*p.scale,C["walk"],C["edge"],1)
    p.d.circle(*p.xy(120,120),47*p.scale,"none",C["edge"],.8)
    p.walkway([(120,240),(120,170)],18)
    p.walkway([(12,120),(58,120)],14)
    p.walkway([(182,120),(228,120)],14)
    for x,z in ((37,64),(37,98),(37,153),(37,187),(203,64),(203,98),(203,153),(203,187)):
        p.item("S02",x,z,16,10,9,rotation=90 if x<120 else -90)
    p.item("S04",120,25,30,4,14)
    p.item("S03",143,211,6,2,7,tag=False)
    for x,z in ((81,56),(159,56),(69,173),(171,173),(64,199),(177,199)):
        p.item("F01",x,z,tag=False)
    for x,z in ((17,20),(40,22),(70,20),(170,20),(200,22),(224,20),(18,212),(47,219),(193,219),(223,211)):
        p.tree(x,z,12)
    for x,z in ((69,81),(173,81),(69,158),(173,158),(102,213),(138,213)):
        p.item("F02",x,z,tag=False)
    for x,z in ((72,37),(168,37),(20,133),(220,133)):
        p.item("T02",x,z,12,4,2,tag=False)
    p.label(120,109,"TRADE COURT",18)
    p.label(120,127,"R = 40 STUD",12)
    p.d.circle(*p.xy(120,120),40*p.scale,"none",C["accent"],1.15,"5 4")
    p.dim_h(80,160,137,"Vùng giao dịch Ø 80")
    p.point(120,218,"Điểm đến từ Community; hướng nhìn vào sân.")
    p.point(120,120,"Tâm sân, vùng giao dịch bán kính đề xuất 40 stud.")
    p.point(37,98,"4 kiosk phía tây.",leader=(50,111))
    p.point(203,98,"4 kiosk phía đông.",leader=(190,111))
    p.point(120,25,"Cụm bảng xếp hạng.")
    p.notes("Sân giữa rộng cho việc xem đội mèo và gặp người giao dịch. Kiosk, ghế và cây đặt quanh mép để giữ tầm nhìn.",
        [("Kích thước","240 × 240"),("Kiosk giao dịch","8 × 16 × 10"),("Vùng giao dịch","R = 40 stud")],[],[
        ("S02","8 kiosk; 2 màu mái vải dùng chung mesh."),
        ("S04","3 bảng xếp hạng trong khung 30 stud."),
        ("F01","6 ghế ở vùng nghỉ ngoài vòng giao dịch."),
        ("T01","10 cây dọc mép sân.")],
        ["Đề xuất cho place riêng 30-50 người theo tài liệu.","Khi dựng cần cập nhật plazaCenter và tradeZone trong Trading.luau."])
    return p.data


def overview():
    p=Plan("L-00","00-district-masterplan","DISTRICT MASTERPLAN","Tổng mặt bằng liên kết và danh mục bộ bản vẽ",1260,560,(0,0))
    p.ground("paper",0,0,1260,560)
    zone_rects=[
        (0,280,400,280,"THE ALLEY","L-01","grass"),
        (420,280,240,220,"CITY PARK","L-03","grass"),
        (680,280,260,240,"OLD TOWN","L-04","ground"),
        (960,280,300,240,"FISHERMAN'S PIER","L-05","wood"),
        (960,40,280,220,"MANSION ROOFTOPS","L-06","high"),
    ]
    for x,z,w,h,name,code,fill in zone_rects:
        p.ground(fill,x,z,w,h,1)
    for points in ([(400,390),(420,390)],[(660,350),(680,350)],[(940,450),(960,450)]):
        p.walkway(points,12)
    p.d.path([p.xy(1000,260),p.xy(1000,280)],C["event"],1.5,"5 3")
    p.transitions.append(dict(kind="gate teleport",start=[1000,0,280],end=[1000,28,260]))
    # Building and garden footprints repeat the intent of the detailed plans.
    for x in (20,76,132,220,276,332):
        for z in (412,476):
            p.ground("paper",x,z,48,48)
    for x in (26,74,123,170,231,278,326,373):
        p.ground("roof",x-13,298,26,25)
    p.walkway([(0,390),(400,390)],24)
    p.walkway([(200,390),(200,540)],16)
    p.polygon("water",[(513,360),(550,346),(590,367),(603,400),(580,432),(530,430),(504,395)])
    for x,z in ((455,322),(464,468),(626,315),(640,451)):
        p.d.circle(*p.xy(x,z),9*p.scale,C["tree"],C["leaf"],.7)
    for x,z,w,h in ((710,300,40,28),(770,302,36,28),(824,300,34,28),(885,301,42,34),
                     (728,408,44,32),(825,475,38,28)):
        p.ground("roof",x,z,w,h)
    p.walkway([(680,350),(770,350),(810,391),(868,391),(888,450),(940,450)],18)
    p.ground("water",1140,280,120,240)
    for z in (310,378,454):
        p.ground("wood",1125,z,115,20)
    p.ground("roof",1032,314,66,34)
    p.ground("walk",1021,412,87,55)
    for x,z,w,h in ((972,190,100,56),(1082,194,90,48),(1054,130,110,46),(1064,68,82,54),(1154,68,74,66)):
        p.ground("roof",x,z,w,h)
    for x,z,w,h,name,code,fill in zone_rects:
        p.label(x+w/2,z-12,code+" · "+name,12,C["ink"])
    p.ground("paper",40,40,260,172,6)
    p.d.rect(*p.xy(40,40),260*p.scale,172*p.scale,"none",C["event"],1.2,0,"6 4")
    p.label(170,68,"TRADING PLAZA",16)
    p.label(170,92,"L-07 / PLACE RIÊNG",12)
    p.d.circle(*p.xy(170,146),36*p.scale,C["paving"],C["edge"],.75)
    for x in (68,244):
        for z in (112,151):
            p.ground("roof",x,z,20,12)
    p.d.path([p.xy(170,212),p.xy(170,265)],C["event"],1.5,"5 5")
    p.label(312,169,"Community",12,C["event"])
    p.point(200,390,"The Alley - khởi đầu, 12 plot và quầy mồi.")
    p.point(540,390,"City Park - hồ câu, mèo Uncommon.")
    p.point(805,392,"Old Town - café, rương ẩn, mèo Rare.")
    p.point(1090,450,"Fisherman's Pier - cá, event, mèo Epic.")
    p.point(1100,150,"Mansion Rooftops - High Jumper, Blood Moon.")
    p.point(170,143,"Trading Plaza - sub-place xã hội độc lập.")
    p.notes("Thành phố đọc theo tuyến Alley - Park - Old Town - Pier. Rooftops nằm trên khối biệt thự cuối cảng, có chênh cao rõ ràng.",
        [("Khung Main Place","1260 × 560"),("Bản vẽ chi tiết","7 mặt bằng"),("Kết nối giữa khu","Dải rộng 12-20")],[],[
        ("L-01","The Alley 400 × 280."),
        ("L-02","Sanctuary plot 48 × 48."),
        ("L-03","City Park 240 × 220."),
        ("L-04","Old Town 260 × 240."),
        ("L-05","Pier 300 × 240; L-06 mái 280 × 220.")],
        ["Lên mái qua gate dịch chuyển như cơ chế hiện tại.","CSV và JSON cung cấp footprint, pivot và vị trí dựng."])
    return p.data


def write_data(plans):
    document = {
        "revision": "P01", "units": "stud", "status": "proposed layout for review",
        "axes": {"x": "right/east", "z": "down/south", "y": "up"},
        "pivot_rule": "placement x,z is footprint center; y is bottom surface; rotation_y in degrees",
        "model_front": "+Z at rotation_y=0; rotation_y follows the right-hand rule around +Y",
        "plot_rule": "L-01 P01 entries instantiate the entire L-02 layout. Plot furniture shown on L-01 is illustrative and not listed twice.",
        "world_rule": "world x,z = local x,z + sheet origin; L-02 is a repeatable local detail; L-07 is another Place",
        "sheets": plans,
    }
    (OUT/"placements.json").write_text(json.dumps(document, ensure_ascii=False, indent=2),encoding="utf-8")
    counts = {asset: {} for asset in ASSETS}
    for row in PLACEMENTS:
        if row["map"]=="L-00":
            continue
        counts[row["asset"]][row["map"]] = counts[row["asset"]].get(row["map"],0)+1
    with (OUT/"asset-schedule.csv").open("w",encoding="utf-8-sig",newline="") as file:
        writer=csv.writer(file)
        writer.writerow(["Asset ID","Tên model","W X (stud)","D Z (stud)","H Y (stud)","Số lượng theo sheet","Ghi chú dựng"])
        for asset,(name,size,note) in ASSETS.items():
            writer.writerow([asset,name,*size,"; ".join(f"{zone}={n}" for zone,n in sorted(counts[asset].items())),note])
    with (OUT/"placements.csv").open("w",encoding="utf-8-sig",newline="") as file:
        writer=csv.DictWriter(file,fieldnames=list(PLACEMENTS[0]))
        writer.writeheader()
        writer.writerows(PLACEMENTS)
    # Ensure asset references and all measured footprints remain within each map.
    for plan in plans:
        if plan["sheet"]=="L-00":
            continue
        assert len({row["instance"] for row in plan["placements"]})==len(plan["placements"])
        for row in plan["placements"]:
            assert row["asset"] in ASSETS
            assert row["size_x"]>0 and row["size_z"]>0 and row["size_y"]>=0
            assert -.1 <= row["x"]-row["footprint_x"]/2 <= plan["size_x"]
            assert -.1 <= row["z"]-row["footprint_z"]/2 <= plan["size_z"]
            assert row["x"]+row["footprint_x"]/2 <= plan["size_x"]+.1
            assert row["z"]+row["footprint_z"]/2 <= plan["size_z"]+.1


def render_outputs(plans):
    from reportlab.pdfgen.canvas import Canvas
    from reportlab.graphics import renderPDF
    from svglib.svglib import svg2rlg
    import pymupdf
    from PIL import Image
    pdf=OUT/"Alley-Cat-Map-Design-P01.pdf"
    canvas=Canvas(str(pdf),pagesize=(W,H),pageCompression=1)
    canvas.setTitle("Alley Cat Sanctuary - Map Design P01")
    canvas.setAuthor("Alley Cat Sanctuary")
    for plan in plans:
        drawing=svg2rlg(str(OUT/(plan["slug"]+".svg")))
        assert drawing is not None
        drawing.scale(W/drawing.width,H/drawing.height)
        renderPDF.draw(drawing,canvas,0,0)
        canvas.bookmarkPage(plan["sheet"])
        canvas.addOutlineEntry(plan["title"],plan["sheet"],0)
        canvas.showPage()
    canvas.save()
    doc=pymupdf.open(pdf)
    assert len(doc)==8
    thumbnails=[]
    for page,plan in zip(doc,plans):
        text=page.get_text()
        assert plan["title"] in text,plan["title"]
        pix=page.get_pixmap(matrix=pymupdf.Matrix(1.65,1.65),alpha=False)
        pix.save(str(OUT/(plan["slug"]+".png")))
        thumbnail=Image.open(OUT/(plan["slug"]+".png")).convert("RGB")
        thumbnail.thumbnail((842,596))
        thumbnails.append(thumbnail)
    doc.close()
    contact=Image.new("RGB",(1684,2384),C["paper"])
    for i,thumbnail in enumerate(thumbnails):
        contact.paste(thumbnail,((i%2)*842,(i//2)*596))
    contact.save(OUT/"sheet-index.png")
    return pdf


def write_index(plans):
    rows=[]
    for plan in plans:
        slug=plan["slug"]
        rows.append(f'<article><a href="{slug}.svg" target="_blank"><img src="{slug}.png" alt="{plan["title"]} - mặt bằng chi tiết"></a><h2>{plan["sheet"]} · {plan["title"]}</h2><p><a href="{slug}.png">PNG độ phân giải cao</a><a href="{slug}.svg">SVG vector</a></p></article>')
    html = """<!doctype html>
<html lang="vi"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Alley Cat Sanctuary · Map Design P01</title>
<style>
body{margin:0;background:#ecece3;color:#243736;font:16px/1.6 system-ui,sans-serif}
main{max-width:1500px;margin:auto;padding:42px 32px}
h1{font-size:38px;line-height:1.2;margin:0 0 14px}h2{font-size:18px;margin:15px 0 4px;font-weight:600}
p{margin:8px 0 25px;max-width:940px}a{color:#855136;text-underline-offset:4px}nav{display:flex;gap:12px 28px;flex-wrap:wrap;margin:22px 0 36px}
.grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:34px 26px}article:first-child{grid-column:1/-1}
img{display:block;width:100%;height:auto}article p{display:flex;gap:23px;margin:4px 0}
small{color:#5c706c}.notes{padding:25px 0;border-top:1px solid #b7c2b4;margin-top:35px}
@media(max-width:720px){main{padding:25px 14px}.grid{grid-template-columns:1fr}h1{font-size:29px}}
</style><main><small>PHƯƠNG ÁN P01 · 10.12.2026</small>
<h1>Alley Cat Sanctuary</h1>
<p>Bộ mặt bằng phục vụ duyệt bố cục và dựng blockout 3D. Mỗi sheet có kích thước theo stud, mã model, điểm tương tác và ghi chú cao độ. Bấm hình để mở bản vector phóng to.</p>
<nav><a href="Alley-Cat-Map-Design-P01.pdf">Toàn bộ 8 sheet PDF</a><a href="sheet-index.png">Ảnh tổng hợp 8 sheet</a><a href="asset-schedule.csv">Danh mục model CSV</a><a href="placements.csv">Tọa độ model CSV</a><a href="placements.json">Dữ liệu bố trí JSON</a></nav>
<div class="grid">"""+"".join(rows)+"""</div>
<div class="notes"><h2>Quy ước dựng</h2><p>Tất cả kích thước là phương án mới để duyệt. X đi sang phải, Z đi xuống trên bản vẽ, Y hướng lên. Tâm footprint là pivot X/Z, Y là mặt dưới model. Với Main Place, cộng origin của sheet vào tọa độ local. Plot L-02 lặp theo các ô P01-P12 trong L-01. Trading Plaza L-07 dùng Place riêng.</p>
<p>Không cộng số lượng ở L-02 lần nữa vào L-01. Mã P01 đại diện cho cụm plot hoàn chỉnh. Các lớp hoa văn sàn, mái và cây là chỉ dẫn dựng model. Đường nhảy và khoảng tiếp cận tương tác cần kiểm tra trong Studio sau khi dựng.</p>
<p>Cổng các khu giữ điều kiện mở trong game. Kích thước địa hình, plot, cao độ mái và bán kính trade là các lựa chọn thiết kế đề xuất. Winged Chimera chưa có điểm spawn mới trong bộ mặt bằng này.</p></div></main></html>"""
    (OUT/"index.html").write_text(html,encoding="utf-8")


if __name__=="__main__":
    from reportlab.pdfbase import pdfmetrics
    from reportlab.pdfbase.ttfonts import TTFont
    pdfmetrics.registerFont(TTFont("Arial","C:/Windows/Fonts/arial.ttf"))
    pdfmetrics.registerFont(TTFont("Arial-Bold","C:/Windows/Fonts/arialbd.ttf"))
    pdfmetrics.registerFontFamily("Arial",normal="Arial",bold="Arial-Bold",italic="Arial",boldItalic="Arial-Bold")
    plans=[]
    for create in (overview,alley,plot,park,town,pier,rooftops,plaza):
        before=set(OUT.glob("*.svg"))
        info=create()
        generated=list(set(OUT.glob("*.svg"))-before)
        if generated:
            info["slug"]=generated[0].stem
        else:
            info["slug"]={overview:"00-district-masterplan",alley:"01-the-alley",plot:"02-sanctuary-plot",
                          park:"03-city-park",town:"04-old-town",pier:"05-fishermans-pier",
                          rooftops:"06-mansion-rooftops",plaza:"07-trading-plaza"}[create]
        plans.append(info)
    write_data(plans)
    render_outputs(plans)
    write_index(plans)
    print(f"Created {len(plans)} sheets, {len(PLACEMENTS)} placements and {len(ASSETS)} asset types in {OUT}")
