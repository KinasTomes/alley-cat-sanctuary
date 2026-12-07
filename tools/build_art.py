"""Generate editable Roblox-native cat coats and scenery. No external assets required."""
from math import cos, radians, sin
from pathlib import Path
from xml.etree.ElementTree import Element, SubElement, ElementTree, indent

ASSETS = Path(__file__).resolve().parents[1] / "assets"
MATERIALS = {
    "plastic": 272, "neon": 288, "wood": 512, "planks": 528,
    "slate": 800, "concrete": 816, "brick": 848, "cobble": 880,
    "metal": 1088, "grass": 1280, "sand": 1296, "fabric": 1312,
}
REFERENT = 0


def property_of(parent, kind, name, value):
    SubElement(parent, kind, name=name).text = str(value)


def item(parent, kind, name):
    global REFERENT
    REFERENT += 1
    node = SubElement(parent, "Item", {"class": kind, "referent": f"Art{REFERENT}"})
    props = SubElement(node, "Properties")
    property_of(props, "string", "Name", name)
    return node, props


def rgb(hex_color):
    return int("ff" + hex_color, 16)


def vector(props, name, coordinates):
    vec = SubElement(props, "Vector3", name=name)
    for axis, value in zip("XYZ", coordinates):
        SubElement(vec, axis).text = str(value)


def part(parent, name, center, size, color, material="plastic", shape="block", yaw=0, roll=0, alpha=0):
    node, props = item(parent, "WedgePart" if shape == "wedge" else "Part", name)
    property_of(props, "Color3uint8", "Color3uint8", rgb(color))
    property_of(props, "token", "Material", MATERIALS[material])
    if shape != "wedge":
        property_of(props, "token", "shape", {"ball": 0, "block": 1, "cylinder": 2}[shape])
    for key, value in (("Anchored", "true"), ("CanCollide", "false"), ("CanTouch", "false"), ("CanQuery", "false")):
        property_of(props, "bool", key, value)
    if alpha:
        property_of(props, "float", "Transparency", alpha)
    vector(props, "size", size)
    frame = SubElement(props, "CoordinateFrame", name="CFrame")
    y, z = radians(yaw), radians(roll)
    rotation = (cos(y)*cos(z), -cos(y)*sin(z), sin(y), sin(z), cos(z), 0,
                -sin(y)*cos(z), sin(y)*sin(z), cos(y))
    fields = list("XYZ") + [f"R{row}{column}" for row in range(3) for column in range(3)]
    for field, value in zip(fields, (*center, *rotation)):
        SubElement(frame, field).text = f"{value:.6f}"
    return node


def sign(parent, name, position, width, text, palette):
    board = part(parent, name, position, (width, 1.5, 0.23), palette, "planks")
    for face in (2, 5):
        gui, props = item(board, "SurfaceGui", "Lettering")
        property_of(props, "token", "Face", face)
        property_of(props, "float", "PixelsPerStud", 48)
        label, props = item(gui, "TextLabel", "Caption")
        property_of(props, "float", "BackgroundTransparency", 1)
        property_of(props, "bool", "TextScaled", "true")
        color = SubElement(props, "Color3", name="TextColor3")
        for channel, value in zip("RGB", (255, 241, 201)):
            SubElement(color, channel).text = str(value / 255)
        property_of(props, "string", "Text", text)
        size = SubElement(props, "UDim2", name="Size")
        for tag, value in (("XS", 1), ("XO", 0), ("YS", 1), ("YO", 0)):
            SubElement(size, tag).text = str(value)


# Body, lighter coat, markings, eyes, silhouette, coat pattern.
COATS = {
    "Tabby": ("ad846c", "efd8b6", "564337", "a9b264", "classic", "stripe"),
    "OrangeCat": ("dc8a46", "f7d7a6", "9f5733", "a1ac68", "classic", "stripe"),
    "Tuxedo": ("353343", "fff1d9", "232330", "cbd079", "classic", "socks"),
    "Siamese": ("e4c6a0", "f3d9b1", "473747", "8ccee6", "lean", "points"),
    "BritishShorthair": ("778897", "b8c2ca", "596673", "dcad61", "round", "solid"),
    "Persian": ("eee1cb", "fff5e1", "b99f8a", "9ab99d", "fluffy", "solid"),
    "MaineCoon": ("8f654b", "ecd0a8", "4b3c31", "d9af59", "fluffy", "stripe"),
    "Ragdoll": ("e3c9ae", "fff2db", "63536a", "92d0e5", "fluffy", "points"),
    "RussianBlue": ("657888", "a6b1bc", "465566", "82b77e", "lean", "solid"),
    "ScottishFold": ("a2958d", "e6d4c2", "675b59", "d5ae6c", "fold", "stripe"),
    "Sphynx": ("ceaaa0", "e3bcad", "a67e78", "92bdaf", "hare", "solid"),
    "Bengal": ("c78c4f", "f5d4a5", "55382e", "a4ae5e", "lean", "spot"),
    "Munchkin": ("ae765c", "f4dec0", "6e4b40", "d09e5b", "short", "socks"),
    "NorwegianForest": ("9699a6", "e6dfd4", "57586a", "a8bf83", "fluffy", "stripe"),
    "SavannahF1": ("d6ae72", "f4dfbc", "4b392f", "aab06c", "hare", "spot"),
    "Lykoi": ("787386", "aaa2a7", "4c445e", "c8b55c", "hare", "mask"),
    "Sokoke": ("a37c53", "e3c8a4", "503d32", "a7b185", "lean", "stripe"),
    "Peterbald": ("c8a79f", "e3c2b2", "9e7e85", "90bfb4", "hare", "points"),
    "MaleCalico": ("ece0c7", "fff3d9", "5a4850", "dba164", "classic", "calico"),
    "Chimera": ("c08352", "f3cf9f", "4d4257", "9ecedb", "classic", "mask"),
    "KhaoManee": ("eee9df", "fff7e8", "cfc7c8", "8ed2e1", "lean", "solid"),
}


def cat(parent, name, coat):
    base, fur, dark, eyes, build, pattern = coat
    rig, _ = item(parent, "Model", name)
    body_width, body_length, limbs, ears = {
        "classic": (1, 1.5, .43, .42), "round": (1.17, 1.43, .38, .36),
        "lean": (.83, 1.53, .58, .48), "fluffy": (1.28, 1.67, .48, .46),
        "fold": (1.12, 1.39, .36, .22), "hare": (.81, 1.58, .68, .63),
        "short": (1.08, 1.55, .26, .36),
    }[build]
    h = limbs + .37
    face = h + .39
    feet = dark if pattern == "points" else fur
    part(rig, "Body", (0, h, .28), (body_width, .94, body_length), base, shape="ball")
    part(rig, "Chest", (0, h - .02, -.32), (body_width*.72, .86, .6), fur, shape="ball")
    part(rig, "Head", (0, face, -.58), (1.18, .88, .92), dark if pattern in ("points", "mask") else base, shape="ball")
    if build == "fluffy":
        for side in (-1, 1):
            part(rig, "Ruff", (side*.43, h+.11, -.57), (.41, .69, .77), fur, shape="ball", roll=side*12)
    for side in (-1, 1):
        x = side * .36
        for z in (-.23, .73):
            part(rig, "Leg", (x, limbs*.65, z), (.30, limbs+.20, .33), base, shape="ball")
            part(rig, "Paw", (x, .10, z-.06), (.34, .20, .38), feet, shape="ball")
        part(rig, "Ear", (side*.38, face+.34+ears*.35, -.54), (.36, ears, .31), dark if pattern == "points" else base,
             shape="wedge", yaw=180, roll=side*9)
        part(rig, "Inner Ear", (side*.38, face+.32+ears*.35, -.663), (.19, ears*.63, .12), "db9b9a",
             shape="wedge", yaw=180, roll=side*9)
        part(rig, "Muzzle", (side*.14, face-.15, -.993), (.34, .24, .20), fur, shape="ball")
        part(rig, "Eye Liner", (side*.27, face+.045, -1.005), (.23, .27, .11), "292637", shape="ball")
        iris = "e2b458" if name in ("KhaoManee", "Chimera") and side == 1 else eyes
        part(rig, "Eye", (side*.27, face+.041, -1.056), (.166, .206, .054), iris, shape="ball")
        part(rig, "Pupil", (side*.27, face+.04, -1.079), (.051, .16, .020), "292637", shape="ball")
        part(rig, "Eye Glint", (side*.27-.036, face+.095, -1.091), (.038, .043, .016), "fff4df", shape="ball")
        for step in (-1, 1):
            part(rig, "Whisker", (side*.41, face-.19+step*.045, -1.038), (.31, .017, .019), fur, roll=side*step*9)
        if pattern in ("stripe", "spot", "calico"):
            for k in range(3):
                offset = (.05, .36, .66)[k]
                tint = dark if pattern != "calico" or (k+side) % 2 else "d28b53"
                size = (.085, .36, .13) if pattern == "stripe" else (.105, .24, .26)
                part(rig, "Coat Marking", (side*.46*body_width, h+.14-(k%2)*.13, offset), size, tint, shape="ball", roll=side*-15)
    part(rig, "Nose", (0, face-.085, -1.10), (.19, .12, .075), "ca8290", shape="ball")
    if pattern in ("calico", "mask"):
        part(rig, "Forehead Patch", (.27, face+.235, -.923), (.38, .34, .17), "d28b53" if pattern=="calico" else base, shape="ball")
    thickness = .26 if build == "fluffy" else .17
    part(rig, "Tail", (0, h+.05, 1.14), (thickness, thickness+.04, .68), base, shape="ball", yaw=16)
    part(rig, "Tail Curve", (.16, h+.19, 1.48), (thickness, thickness+.25, .56), base, shape="ball", yaw=22)
    part(rig, "Tail Tip", (.28, h+.36, 1.68), (thickness, thickness+.18, .38), dark, shape="ball", yaw=32)


def lamp(parent, x, y, z, warm="ffe2a4"):
    part(parent, "Lantern Post", (x, y+2.8, z), (.34, 5.6, .34), "39454b", "metal")
    part(parent, "Lantern Cap", (x, y+6.05, z), (1.05, .22, 1.05), "39454b", "metal")
    lamp_head = part(parent, "Lantern Glass", (x, y+5.6, z), (.76, .76, .76), warm, "neon")
    _, props = item(lamp_head, "PointLight", "Lantern Glow")
    property_of(props, "float", "Brightness", .48)
    property_of(props, "float", "Range", 13)


def planter(parent, x, y, z, pot, leaves):
    part(parent, "Terracotta Planter", (x, y+.40, z), (2.5, .8, 1.5), pot, "brick")
    for index in range(3):
        part(parent, "Plant Canopy", (x+(index-1)*.58, y+.90, z), (.93, 1.3, .84), leaves, "grass", "ball")


def scenery(parent):
    alley, _ = item(parent, "Folder", "The Alley")
    for i, x in enumerate(range(-6, 157, 13)):
        part(alley, "Paving Inset", (x, .422, -22), (10.9, .03, 1.7), "777478" if i%2 else "6d696e", "cobble")
    for x in (10, 52, 92, 134):
        lamp(alley, x, .4, -38)
    for x, wall in ((-13, "a77569"), (21, "b68c74"), (57, "927f88"), (87, "a36f68"), (133, "c39578")):
        part(alley, "Street Facade", (x, 6.1, -41.2), (17, 11.4, 3), wall, "brick")
        part(alley, "Cornice", (x, 11.88, -40.8), (17.4, .38, 3.2), "eee0c8", "concrete")
        for dx in (-4.6, 0, 4.6):
            part(alley, "Window Frame", (x+dx, 7.7, -39.64), (2.5, 3.4, .21), "514a57", "wood")
            part(alley, "Window Pane", (x+dx, 7.7, -39.48), (2.04, 2.89, .13), "e9bf84")
            part(alley, "Window Mullion", (x+dx, 7.7, -39.36), (.16, 2.89, .15), "655059")
    for dx in (-4, 4):
        part(alley, "Market Post", (106+dx, 4.8, -29), (.26, 5.1, .26), "6a5743", "wood")
    for index in range(10):
        part(alley, "Striped Canopy", (101.6+index*.97, 6.03, -28), (.97, .25, 6.8),
             "e9d7b8" if index%2 else "b86665", "fabric")
    sign(alley, "Bait Stall Sign", (106, 7.08, -25), 7.6, "BAIT STALL", "436153")

    park, _ = item(parent, "Folder", "City Park")
    for x in (61, 82):
        for z in (-132, -157):
            planter(park, x, .5, z, "ac7664", "5b916a")
            lamp(park, x+2.2, .5, z-2.7)
    for x in (51, 88):
        part(park, "Bench Seat", (x, 1.36, -126), (5.4, .25, 1.5), "967057", "planks")
        part(park, "Bench Back", (x, 2.1, -126.68), (5.4, 1, .18), "ae8966", "planks")
        for offset in (-1.75, 1.75):
            part(park, "Bench Foot", (x+offset, .85, -126), (.33, .7, 1.05), "434f51", "metal")
    for index in range(15):
        x, z = 89 + index%5 * 4.1, -158 + index//5 * 8.7
        part(park, "Lily Pad", (x, .695, z), (.075, 1.06, 1.15), "678169", "grass", "cylinder", roll=90)
        if index%3 == 0:
            part(park, "Water Lily", (x, .76, z), (.52, .23, .52), "f4bea7", "plastic", "ball")
    sign(park, "Park Welcome Sign", (72, 4.5, -121), 8, "CITY PARK", "456a58")

    town, _ = item(parent, "Folder", "Old Town")
    for index in range(11):
        tint = "e9dbc3" if index%2 else "a65f59"
        for x in (197, 215):
            part(town, "Cafe Canvas Stripe", (x-2.7+index*.54, 7.10, -138.92), (.54, .12, 2.35), tint, "fabric")
    for x in (182, 231):
        planter(town, x, .5, -152, "9c7665", "718664")
    for x in (183, 228):
        sign(town, "Old Town Shopfront", (x, 4, -130.4), 7, "OLD TOWN", "765750")

    harbor, _ = item(parent, "Folder", "Fisherman's Pier")
    for z in range(-177, -128, 5):
        part(harbor, "Dock Seam", (335, .53, z), (69, .04, .12), "554640", "wood")
        part(harbor, "Mooring Bollard", (366, 1.3, z), (1.5, .55, .55), "706052", "wood", "cylinder", roll=90)
    for x in (301, 324, 345):
        lamp(harbor, x, .5, -174, "f8dda5")
    for index, (x, yaw) in enumerate(((368, 16), (375, -9), (380, 24))):
        z = -143 - index * 11
        part(harbor, "Fishing Skiff Hull", (x, .12, z), (4.4, 1.1, 8.5), "3e6874" if index%2 else "9f6757", "wood", "ball", yaw=yaw)
        part(harbor, "Fishing Skiff Gunwale", (x, .68, z), (3.6, .22, 6.6), "c09a76", "planks", "ball", yaw=yaw)
        part(harbor, "Oar", (x, .8, z), (5.2, .18, .23), "7f6151", "wood", yaw=yaw+25)
    sign(harbor, "Pier Welcome Sign", (331, 5.35, -177.2), 10, "FISHERMAN'S PIER", "395761")

    roofs, _ = item(parent, "Folder", "Mansion Rooftops")
    for x in (296, 362):
        for z in (-277, -247):
            planter(roofs, x, 28.5, z, "b29b8c", "547a70")
            lamp(roofs, x+2, 28.5, z, "ffcf96")
    for x in (298, 362):
        part(roofs, "Roof parapet", (x, 29.2, -261), (.48, 1.4, 43), "c7aea8", "concrete")
        for z in range(-280, -242, 6):
            part(roofs, "Parapet finial", (x, 30.08, z), (.54, .8, .54), "95786f", "metal", "ball")
    for x in range(300, 365, 8):
        part(roofs, "Ceramic Tile Inset", (x, 28.54, -257), (7.8, .04, 9), "b99091" if x%3 else "a98087", "brick")
    sign(roofs, "Rooftops Welcome Sign", (330, 32.7, -237.2), 11, "MANSION ROOFTOPS", "655067")


def write(file, name, build):
    root = Element("roblox", version="4")
    folder, _ = item(root, "Folder", name)
    build(folder)
    indent(root, space="  ")
    ElementTree(root).write(ASSETS / file, encoding="utf-8", xml_declaration=False)


def coats(parent):
    for name, style in COATS.items():
        cat(parent, name, style)


if __name__ == "__main__":
    write("PolishedCoats.rbxmx", "Coats", coats)
    write("DistrictScenery.rbxmx", "Scenery", scenery)
