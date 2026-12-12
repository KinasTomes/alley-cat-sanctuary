"""Replace the two street blockouts with stocked timber market stalls.

Reuses the uploaded Blender awning and fish crate; no new cloud assets.
"""
import json
import math
from pathlib import Path
from xml.etree.ElementTree import SubElement

from build_art import item, property_of, vector
from district_style import child, name, prop, xyz
from neighborhood_style import detail

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/maps/market-v1"


def apply(district):
    uploaded = json.loads((ROOT / "art/maps/district-style-v1/uploaded-assets.json").read_text())
    bounds = {m["name"]: m for m in json.loads(
        (ROOT / "art/maps/district-style-v1/mesh-validation.json").read_text())["meshes"]}
    placements = []

    def shared(parent, master, origin, scale=(1, 1, 1), yaw=0):
        b = bounds[master]
        lo, hi = b["min_metres"], b["max_metres"]
        offset = ((lo[0]+hi[0])/.56*scale[0], (lo[2]+hi[2])/.56*scale[1],
                  -(lo[1]+hi[1])/.56*scale[2])
        a = math.radians(yaw)
        center = (origin[0]+math.cos(a)*offset[0]+math.sin(a)*offset[2],
                  origin[1]+offset[1], origin[2]-math.sin(a)*offset[0]+math.cos(a)*offset[2])
        s = b["size_metres"]
        node = detail(parent, master, center, (s[0]/.28*scale[0], s[2]/.28*scale[1], s[1]/.28*scale[2]),
                      "ffffff", yaw=yaw)
        node.set("class", "MeshPart")
        props = node.find("Properties")
        props.remove(props.find('token[@name="shape"]'))
        vector(props, "InitialSize", (s[0], s[2], s[1]))
        property_of(props, "token", "RenderFidelity", 0)
        for key, url in (("MeshId", "rbxassetid://"+uploaded["meshes"][master]), ("TextureID", uploaded["texture"])):
            SubElement(SubElement(props, "Content", name=key), "url").text = url
        return node

    scenery = child(district, "P01 Scenery")
    stalls = [n for n in scenery.findall("Item") if any(
        name(v) == "asset" and v.findtext('Properties/string[@name="Value"]') == "S01"
        for v in n.findall("Item"))]
    assert len(stalls) == 2, "Expected the bait and mackerel street stalls"
    for model in stalls:
        x, ground, z = xyz(child(model, "Pivot"))
        bait = x < 265
        key = "Bait Stall" if bait else "Mackerel Counter"
        width = 13.2 if bait else 10.8
        accent = "536e60" if bait else "526e79"
        for n in list(model.findall("Item")):
            if n.get("class") in {"Part", "WedgePart", "MeshPart"} and name(n) != "Pivot":
                model.remove(n)
        _, marker = item(model, "StringValue", "Market Counter")
        property_of(marker, "string", "Value", key)

        def p(label, pos, dimensions, color, material="plastic", **options):
            return detail(model, label, (x+pos[0], ground+pos[1], z+pos[2]), dimensions, color, material, **options)

        def lettering(board, text, color="f2dfb4"):
            gui_node, gui = item(board, "SurfaceGui", "Market Lettering")
            property_of(gui, "token", "Face", 2)  # +Z faces the street.
            property_of(gui, "float", "PixelsPerStud", 48)
            property_of(gui, "token", "SizingMode", 1)
            property_of(gui, "float", "LightInfluence", 1)
            _, label = item(gui_node, "TextLabel", "Caption")
            property_of(label, "float", "BackgroundTransparency", 1)
            property_of(label, "bool", "TextScaled", "true")
            property_of(label, "string", "Text", text)
            property_of(label, "token", "Font", 16)  # SourceSansSemibold.
            rgb = SubElement(label, "Color3", name="TextColor3")
            for channel, value in zip("RGB", (int(color[i:i+2], 16)/255 for i in (0, 2, 4))):
                SubElement(rgb, channel).text = str(value)
            size = SubElement(label, "UDim2", name="Size")
            for axis, value in (("XS", 1), ("XO", 0), ("YS", 1), ("YO", 0)):
                SubElement(size, axis).text = str(value)

        # One hidden collision volume, leaving small decorations out of physics/query work.
        p("Counter collision", (0, 1.55, .35), (width, 3.1, 4.7), "715b45", solid=True, alpha=1)
        p("Cabinet shadow", (0, 1.55, .35), (width-.25, 2.9, 4.45), "665744", "wood")
        for i in range(10 if bait else 8):
            count = 10 if bait else 8
            xx = (i-(count-1)/2)*(width-.3)/count
            p("Front timber board", (xx, 1.62, 2.65), ((width-.3)/count-.045, 2.65, .16),
              ("ad8d64", "b7976d", "a98760")[i%3], "wood")
        for side in (-1, 1):
            p("Counter stile", (side*(width/2-.16), 1.7, 2.76), (.3, 3, .25), accent, "wood")
            p("Counter side panel", (side*(width/2-.09), 1.6, .35), (.18, 2.6, 4.4), "ad8b62", "planks")
            p("Side diagonal brace", (side*(width/2+.02), 1.6, .35), (.2, .24, 4.7), "78664b", yaw=0)
        p("Counter foot rail", (0, .35, 2.8), (width+.2, .28, .28), accent, "wood")
        p("Counter front rail", (0, 2.92, 2.8), (width+.2, .2, .28), accent, "wood")
        for i in range(5):
            p("Worktop plank", (0, 3.2, -1.7+i*.94), (width+.55, .22, .89),
              "c6aa7d" if i%2 else "d0b68b", "wood")
        p("Worktop front edge", (0, 3.15, 2.8), (width+.65, .24, .22), "d5bf96", "wood")

        # Slender rear frame and a continuous curved, scalloped Blender canvas.
        for side in (-1, 1):
            xx = side*(width/2-.15)
            p("Rear upright", (xx, 4.3, -3.1), (.32, 8.6, .32), "735e45", "wood")
            p("Front upright", (xx, 3.45, 2.95), (.28, 6.9, .28), "735e45", "wood")
            p("Post stone foot", (xx, .2, 2.95), (.48, .4, .48), "a49e85", "concrete")
            p("Post cap", (xx, 8.56, -3.1), (.46, .16, .46), "b49b70", "wood")
            strut = p("Canopy side strut", (xx, 7.65, -.1), (.18, .18, 6.27), "8f7956", "wood")
            frame = strut.find('Properties/CoordinateFrame[@name="CFrame"]')
            angle = math.atan2(1.41, 6.05)
            for axis, value in (("R11", math.cos(angle)), ("R12", math.sin(angle)),
                                ("R21", -math.sin(angle)), ("R22", math.cos(angle))):
                frame.find(axis).text = str(value)
            p("Canopy knee brace", (xx-side*.45, 7.89, -3.1), (1.35, .2, .22), "8f7956", "wood", roll=side*43)
        p("Rear canopy beam", (0, 8.38, -3.1), (width+.45, .24, .3), "89724e", "wood")
        shared(model, "CafeAwning", (x, ground+8.42, z-3.42), ((width+1.15)/6, 1.6, 3.2))
        p("Front canopy beam", (0, 6.97, 2.95), (width+.65, .18, .22), "9e865e", "wood")
        # Low sign lets the cloth silhouette remain visible; proper lettering replaces the blank board.
        board = p("Hanging shop sign", (0, 6.4, 2.99), (width*.62, .95, .18), accent, "wood")
        lettering(board, "ALLEY BAIT & TACKLE" if bait else "MORNING CATCH")
        for side in (-1, 1):
            p("Sign suspension", (side*width*.23, 7.05, 2.98), (.055, .65, .055), "665c46", "metal")
        for height in (3.96, 5.12):
            p("Rear stock shelf", (0, height, -2.49), (width-.65, .18, .96), "ae8b60", "wood")
        for xx in (-width*.32, width*.32):
            p("Shelf upright", (xx, 4.15, -2.92), (.18, 2.4, .18), "7a684c", "wood")

        def tin(xx, yy, zz, color, label=False):
            p("Stock tin", (xx, yy+.36, zz), (.72, .55, .55), color, roll=90, shape="cylinder")
            p("Tin lid", (xx, yy+.74, zz), (.08, .59, .59), "b6ad8d", "metal", roll=90, shape="cylinder")
            if label:
                p("Tin paper label", (xx, yy+.37, zz+.275), (.3, .32, .025), "dfd0a6")

        for i in range(7 if bait else 5):
            xx = (i-(3 if bait else 2))*(1.2 if bait else 1.45)
            tin(xx, 5.21, -2.4, ("84917a", "b68863", "687d79")[i%3], True)
        for xx in (-width*.3, 0, width*.3):
            p("Wrapped stock sack", (xx, 4.48, -2.45), (1.0, .85, .68), "c5b18a")
            p("Sack fold", (xx, 4.89, -2.45), (.88, .13, .27), "8b7755")

        def tray(xx, ww, color):
            p("Display tray bottom", (xx, 3.39, .7), (ww, .16, 2.3), color, "wood")
            for side in (-1, 1):
                p("Display tray rim", (xx+side*(ww/2-.08), 3.64, .7), (.14, .42, 2.3), "ad8f65", "wood")
                p("Display tray rim", (xx, 3.64, .7+side*1.08), (ww, .42, .14), "c6ab7e", "wood")

        if bait:
            for i, xx in enumerate((-3.8, 0, 3.8)):
                tray(xx, 3.3, "9c835b")
                if i == 0:
                    for j in range(5):
                        tin(xx+(j%3-1)*.81, 3.5, .1+j//3*.8, "8c9c7d", True)
                elif i == 1:
                    for j in range(3):
                        bx = xx+(j-1)*.82
                        p("Worm bait tub", (bx, 3.76, .7), (.58, .7, .7), "a87957", roll=90, shape="cylinder")
                        p("Bait soil", (bx, 4.07, .7), (.035, .6, .6), "5b5140", roll=90, shape="cylinder")
                        p("Worm coil", (bx-.06, 4.1, .72), (.25, .065, .13), "bd8a71", shape="ball", yaw=35)
                else:
                    for j in range(4):
                        px, pz = xx+(j%2-.5)*1.15, .2+j//2*.85
                        p("Bait paper pouch", (px, 3.88, pz), (.83, .85, .62), "d4bb8b")
                        p("Pouch folded top", (px, 4.31, pz), (.8, .09, .3), "ab9168")
            menu_text = "WORMS  /  LURES  /  FEED"
        else:
            for i, xx in enumerate((-2.75, .2)):
                tray(xx, 2.65, "798f8e")
                p("Crushed ice bed", (xx, 3.55, .7), (2.32, .2, 1.94), "b9c9c1", shape="ball")
                for j in range(3):
                    fx, fz = xx, .05+j*.65
                    p("Mackerel body", (fx, 3.77, fz), (1.8, .28, .4), "8caaa7", shape="ball")
                    p("Mackerel back", (fx, 3.895, fz), (1.5, .06, .2), "536f75", shape="ball")
                    p("Mackerel tail", (fx-1, 3.79, fz), (.32, .09, .49), "718e90", shape="wedge", yaw=90)
                    p("Fish eye", (fx+.65, 3.87, fz+.15), (.07, .055, .07), "343e3c", shape="ball")
                    p("Fish gill", (fx+.45, 3.81, fz+.18), (.035, .15, .04), "536f75")
            p("Scale base", (3.7, 3.47, .55), (1.4, .22, 1.35), "536c68", "metal")
            p("Scale column", (3.7, 3.87, .45), (.25, .7, .25), "a6b4a3", "metal")
            p("Scale weighing pan", (3.7, 4.26, .45), (1.65, .16, 1.4), "c0bd9d", "metal", shape="ball")
            p("Scale dial", (3.7, 3.89, .91), (.62, .62, .14), "d8d1ab", shape="ball")
            p("Scale pointer", (3.7, 3.92, 1), (.035, .25, .04), "6a6452", roll=-28)
            shared(model, "FishCrate", (x-width/2-1.55, ground+.1, z+.4), (.95, .8, .95), -9)
            menu_text = "FRESH MACKEREL  /  DAILY"

        plaque = p("Counter product plaque", (0, 1.8, 2.89), (width*.54, .93, .12), accent, "wood")
        lettering(plaque, menu_text)
        for side in (-1, 1):
            p("Plaque brass pin", (side*width*.24, 1.8, 2.98), (.09, .09, .05), "c9b67e", "metal", shape="ball")
        # Compact side chalkboard and lantern add asymmetry without narrowing the street.
        bx = width/2+1.25 if bait else -width/2-1.4
        board = p("Street chalkboard", (bx, 1.7, 3.05), (1.85, 2.4, .18), "3d5149", "wood", yaw=-8)
        lettering(board, "BAIT\n&\nTACKLE" if bait else "FRESH\nTODAY", "e5d7b5")
        for side in (-1, 1):
            p("Chalkboard leg", (bx+side*.88, 1.35, 3.05), (.14, 2.7, .25), "a98a60", "wood")
        p("Chalkboard top trim", (bx, 2.96, 3.05), (2.1, .16, .28), "b49a71", "wood")
        lx, ly, lz = -width/2+.8, 6.25, 2.15
        p("Lantern chain", (lx, ly+.7, lz), (.045, .65, .045), "536459", "metal")
        p("Lantern glass", (lx, ly, lz), (.5, .65, .5), "dcc998")
        for side in (-1, 1):
            p("Lantern cap", (lx, ly+side*.36, lz), (.7, .13, .7), "536459", "metal")
            for edge in (-1, 1):
                p("Lantern frame", (lx+side*.27, ly, lz+edge*.27), (.055, .69, .055), "536459", "metal")
        parts = [n for n in model.iter("Item") if n.get("class") in {"Part", "WedgePart", "MeshPart"}]
        assert len(parts) < 175
        placements.append(dict(counter=key, model=name(model), origin=[x, ground, z], width=width,
                               parts=len(parts), meshes=sum(n.get("class") == "MeshPart" for n in parts)))
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "placements.json").write_text(json.dumps(dict(stalls=placements, new_cloud_assets=0), indent=2)+"\n", encoding="utf8")
