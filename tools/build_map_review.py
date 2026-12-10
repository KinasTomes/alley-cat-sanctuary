"""Assemble the P01 plans with editable native equivalents of the Blender kit.
Run in background Blender after build_map_components.py and build_map_plans.py.
"""
import copy
import json
import math
import sys
from pathlib import Path
from xml.etree.ElementTree import Element, SubElement, ElementTree, indent

from mathutils import Matrix, Vector
from mathutils.geometry import tessellate_polygon

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_art import item, part, property_of, vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/maps/review-v1"
OUT.mkdir(parents=True, exist_ok=True)
design = json.loads((ROOT / "art/maps/design-v1/placements.json").read_text(encoding="utf8"))
sheets = {sheet["sheet"]: sheet for sheet in design["sheets"]}
native = json.loads((ROOT / "art/maps/components-v1/native-components.json").read_text())
catalogue = {row["code"]: row for row in json.loads((ROOT / "art/maps/components-v1/components.json").read_text(encoding="utf8"))["components"]}
COLORS = dict(ground="d4c7af", grass="a7bc8b", paving="c8c6b5", walk="e3d6bb", water="82b7bf", wood="bc926e", paper="e9ddc4")
models = []
SHEARS = []


def piece(shape, position, size, color, rotation=None, collide=True):
    assert min(size) > 0
    return dict(shape=shape, position=list(position), size=list(size), color=color,
                rotation=[list(row) for row in (rotation if rotation is not None else Matrix.Identity(3))], collide=collide)


def triangle(a, b, c, color, thickness=.08, collide=True):
    a, b, c = (Vector(v) for v in (a, b, c))
    if (a-b).length_squared > (b-c).length_squared:
        a, c = c, a
    if (a-c).length_squared > (b-c).length_squared:
        a, b = b, a
    back = (c-b).normalized()
    foot = b + back * (a-b).dot(back)
    height = (a-foot).length
    if height < .00001:
        return []
    up = (a-foot).normalized()
    right = up.cross(back).normalized()
    result = []
    for start, direction in ((b, back), (c, -back)):
        depth = (foot-start).length
        if depth > .00001:
            rot = Matrix((right if direction == back else -right, up, direction)).transposed()
            result.append(piece("wedge", (start+a)/2, (thickness, height, depth), color, rot, collide))
    return result


def polygon(points, y, color, collide=True):
    vertices = [Vector((x, y, z)) for x, z in points]
    return [p for tri in tessellate_polygon([vertices]) for p in triangle(*(vertices[i] for i in tri), color, collide=collide)]


def matrix_piece(shape, transform, color, master):
    axes = [transform.to_3x3().col[i] for i in range(3)]
    size = [v.length for v in axes]
    unit = [v.normalized() for v in axes]
    if max(abs(unit[i].dot(unit[j])) for i, j in ((0, 1), (0, 2), (1, 2))) > .001:
        SHEARS.append(master)
    # Roblox primitives have orthogonal axes. Retain the first two directions.
    x = unit[0]
    y = (unit[1] - x * unit[1].dot(x)).normalized()
    z = x.cross(y)
    rot = Matrix((x, y, z)).transposed()
    collide = master in {"HOUSE", "PET_HOME", "PAVILION", "GATE", "SURFACE", "DECK", "RAIL", "STAIRS", "VENT", "TRUCK"}
    return piece(shape, transform.translation, size, color, rot, collide)


def component(code):
    result = []
    for source in native[code]:
        shape, color, master = source["shape"], source["color"], source["master"]
        if shape != "mesh":
            result.append(matrix_piece(shape, Matrix(source["matrix"]), color, master))
            continue
        vertices = [Vector(v) for v in source["vertices"]]
        low = Vector(tuple(min(v[k] for v in vertices) for k in range(3)))
        high = Vector(tuple(max(v[k] for v in vertices) for k in range(3)))
        size, center = high-low, (high+low)/2
        if master == "SIGN":
            result.append(piece("block", center, size, color, collide=False))
        elif master == "BOWL":
            result.append(piece("cylinder", center+Vector((0, -.38*size.y, 0)), (.2*size.y, .72*size.x, .72*size.z), color,
                                Matrix.Rotation(math.pi/2, 3, "Z"), False))
            # shortcut: 24 straight segments approximate the FBX bowl rim for native editing.
            for i in range(24):
                angle = i*2*math.pi/24
                pos = center+Vector((.43*size.x*math.cos(angle), .05*size.y, .43*size.z*math.sin(angle)))
                result.append(piece("block", pos, (.13*size.x, .8*size.y, .113*size.z), color,
                                    Matrix.Rotation(-angle, 3, "Y"), False))
        elif master == "EVENT_RING":
            for i in range(64):
                angle = i*2*math.pi/64
                pos = center+Vector((.48*size.x*math.cos(angle), 0, .48*size.z*math.sin(angle)))
                result.append(piece("block", pos, (.043*size.x, size.y, .048*size.z), color,
                                    Matrix.Rotation(-angle, 3, "Y"), False))
        elif master == "HOUSE":
            # Two solid wedges retain the gabled roof's exact silhouette.
            for side in (-1, 1):
                pos = Vector((center.x, center.y, center.z+side*size.z/4))
                result.append(piece("wedge", pos, (size.x, size.y, size.z/2), color,
                                    Matrix.Rotation(math.pi if side > 0 else 0, 3, "Y")))
        else:
            for face in source["faces"]:
                for i in range(1, len(face)-1):
                    result.extend(triangle(vertices[face[0]], vertices[face[i]], vertices[face[i+1]], color))
    assert result, code
    return result


templates = {code: component(code) for code in native}


def add_model(name, pivot, parts, zone, asset="", instance=""):
    models.append(dict(name=name, pivot=list(pivot), parts=parts, zone=zone, asset=asset, instance=instance))


def placed(row, origin, zone, instance=None):
    code = row["asset"]
    source = catalogue[code]
    factor = Vector(tuple(row[f"size_{axis}"]/source[f"size_{axis}"] for axis in "xyz"))
    rotation = Matrix.Rotation(math.radians(row["rotation_y"]), 3, "Y")
    offset = Vector((origin[0]+row["x"], row["y"], origin[1]+row["z"]))
    parts = []
    for entry in templates[code]:
        transform = Matrix.Translation(offset) @ rotation.to_4x4() @ Matrix.Diagonal((*factor, 1))
        transform = transform @ Matrix.Translation(Vector(entry["position"])) @ Matrix(entry["rotation"]).to_4x4() @ Matrix.Diagonal((*entry["size"], 1))
        output = matrix_piece(entry["shape"], transform, entry["color"], code)
        output["collide"] = entry["collide"]
        parts.append(output)
    add_model(f'{instance or row["instance"]} {code} {source["label"]}', offset, parts, zone, code, instance or row["instance"])
    if code == "P01":
        assert row["rotation_y"] == 0 and factor.x == factor.z == 1
        plot_origin = (offset.x-24, offset.z-24)
        for furniture in sheets["L-02"]["placements"]:
            placed(dict(furniture, y=furniture["y"]+.6), plot_origin, zone, f'{row["instance"]}/{furniture["instance"]}')


def land_around_water(width, depth, holes, color):
    # Scan polygon vertex bands, retaining the exact straight shoreline edges.
    bands = sorted({0, depth, *(z for hole in holes for _, z in hole)})
    result = []
    for z0, z1 in zip(bands, bands[1:]):
        if z1-z0 < .00001:
            continue
        mid = (z0+z1)/2
        intervals = []
        for hole in holes:
            edges = []
            for (xa, za), (xb, zb) in zip(hole, hole[1:]+hole[:1]):
                if min(za, zb) < mid < max(za, zb):
                    def at(z):
                        return xa+(xb-xa)*(z-za)/(zb-za)
                    edges.append((at(mid), at(z0), at(z1)))
            edges.sort()
            intervals.extend((edges[i], edges[i+1]) for i in range(0, len(edges), 2))
        intervals.sort()
        merged = []
        for left, right in intervals:
            if merged and left[0] <= merged[-1][1][0]:
                merged[-1] = (merged[-1][0], max(merged[-1][1], right))
            else:
                merged.append((left, right))
        previous = (0, 0, 0)
        for left, right in merged + [((width, width, width), (width, width, width))]:
            if left[0]-previous[0] > .001:
                result.extend(polygon([(previous[1], z0), (left[1], z0), (left[2], z1), (previous[2], z1)], 0, color))
            previous = right
    return result


ZONE_NAMES = {"L-01": "The Alley", "L-03": "City Park", "L-04": "Old Town", "L-05": "Fishermans Pier", "L-06": "Mansion Rooftops", "L-07": "Trading Plaza"}
for code, name in ZONE_NAMES.items():
    sheet = sheets[code]
    origin = (sheet["origin_x"], sheet["origin_z"]) if code != "L-07" else (0, -300)
    w, d = sheet["size_x"], sheet["size_z"]
    terrain = []
    features = sheet["surfaces"]
    water = [feature["points"] for feature in features if feature["kind"] == "water"]
    if code == "L-03":
        terrain.extend(land_around_water(w, d, water, COLORS["grass"]))
    elif code != "L-05":
        terrain.append(piece("block", (w/2, -.4, d/2), (w, .8, d), COLORS["grass" if code == "L-07" else "paving" if code in ("L-04", "L-06") else "ground"]))
    layer = .015
    for feature in features:
        kind, points = feature["kind"], feature["points"]
        if kind == "ground" or (kind == "grass" and code == "L-03"):
            continue
        if points == [[0, 0], [w, 0], [w, d], [0, d]] and kind != "water":
            continue
        y = -1 if kind == "water" else layer
        terrain.extend(polygon(points, y, COLORS[kind], collide=kind != "water"))
        layer += .015
    for path in sheet["circulation"]:
        # Elevated roof circulation is a marked route, not an extra floor across gaps.
        if code == "L-06":
            continue
        for (x0, z0), (x1, z1) in zip(path["points"], path["points"][1:]):
            dx, dz = x1-x0, z1-z0
            length = math.hypot(dx, dz)
            if length:
                terrain.append(piece("block", ((x0+x1)/2, .105, (z0+z1)/2), (path["width"], .10, length+.25), COLORS["walk"], Matrix.Rotation(math.atan2(dx, dz), 3, "Y")))
        for x, z in path["points"][1:-1]:
            terrain.append(piece("cylinder", (x, .11, z), (.1, path["width"], path["width"]), COLORS["walk"], Matrix.Rotation(math.pi/2, 3, "Z")))
    for entry in terrain:
        entry["position"][0] += origin[0]
        entry["position"][2] += origin[1]
    add_model(code+" Ground and paths", (origin[0], 0, origin[1]), terrain, name)
    for row in sheet["placements"]:
        visual_row = row
        if code == "L-06" and row["asset"] != "R01":
            visual_row = dict(row, y=row["y"]+(1 if row["asset"] == "D01" else 2))
        placed(visual_row, origin, name)
        if row["asset"] == "R01":
            placed(dict(row, asset="B01", instance=row["instance"]+"-facade", y=0,
                        size_x=row["size_x"]-4, size_z=row["size_z"]-4, size_y=row["y"]), origin, name)
            openings = [point for connection in sheet["vertical_connections"] for point in (connection["start"], connection["end"])]
            for bridge in sheet["placements"]:
                if bridge["asset"] in ("D01", "D03"):
                    openings.extend([[bridge["x"], bridge["y"], bridge["z"]-bridge["size_z"]/2],
                                     [bridge["x"], bridge["y"], bridge["z"]+bridge["size_z"]/2]])
            openings.append([40, 28, 206])
            rail_index = 0
            for edge in range(4):
                along_x = edge < 2
                length = row["size_x"] if along_x else row["size_z"]
                count = math.ceil(length/8)
                for index in range(count):
                    along = -length/2+(index+.5)*length/count
                    x = row["x"]+(along if along_x else (-1 if edge == 2 else 1)*(row["size_x"]/2-.6))
                    z = row["z"]+(along if not along_x else (-1 if edge == 0 else 1)*(row["size_z"] /2-.6))
                    if any(abs(point[1]-row["y"]) <= 4 and math.hypot(x-point[0], z-point[2]) < 13 for point in openings):
                        continue
                    rail_index += 1
                    placed(dict(row, asset="D02", instance=f'{row["instance"]}-rail-{rail_index}', x=x, z=z,
                                y=row["y"]+2, size_x=length/count, size_z=1, size_y=3,
                                rotation_y=0 if along_x else 90), origin, name)
    for anchor in sheet["interactions"]:
        marker = dict(anchor, x=anchor["x"]+origin[0], z=anchor["z"]+origin[1])
        add_model(f'{code} {anchor["id"]} {anchor["kind"]}', (marker["x"], marker["y"], marker["z"]), [], name, instance=anchor["label"])

for index, path in enumerate(sheets["L-00"]["circulation"], 1):
    parts = []
    for (x0, z0), (x1, z1) in zip(path["points"], path["points"][1:]):
        dx, dz = x1-x0, z1-z0
        parts.append(piece("block", ((x0+x1)/2, -.2, (z0+z1)/2), (path["width"], .4, math.hypot(dx, dz)), COLORS["walk"], Matrix.Rotation(math.atan2(dx, dz), 3, "Y")))
    add_model(f"District connection {index}", (0, 0, 0), parts, "Connections")


def xml_part(parent, name, entry):
    node = part(parent, name, entry["position"], entry["size"], entry["color"], shape=entry["shape"])
    props = node.find("Properties")
    props.find('bool[@name="CanCollide"]').text = str(entry["collide"]).lower()
    props.find('bool[@name="CanQuery"]').text = str(entry["collide"]).lower()
    rotation = props.find('CoordinateFrame[@name="CFrame"]')
    for r in range(3):
        for c in range(3):
            rotation.find(f"R{r}{c}").text = f'{entry["rotation"][r][c]:.8f}'
    property_of(props, "token", "TopSurface", 0)
    property_of(props, "token", "BottomSurface", 0)
    return node


def xml_model(parent, record):
    node, props = item(parent, "Model", record["name"])
    pivot = xml_part(node, "Pivot", piece("block", record["pivot"], (.1, .1, .1), "ffffff", collide=False))
    property_of(pivot.find("Properties"), "float", "Transparency", 1)
    property_of(props, "Ref", "PrimaryPart", pivot.get("referent"))
    for key in ("asset", "instance"):
        if record.get(key):
            _, meta = item(node, "StringValue", key)
            property_of(meta, "string", "Value", record[key])
    for index, entry in enumerate(record["parts"]):
        xml_part(node, f'Part {index+1}', entry)
    return node


def write_xml(path, tree):
    indent(tree)
    ElementTree(tree).write(path, encoding="utf-8", xml_declaration=True)


root = Element("roblox", version="4")
review, _ = item(root, "Folder", "Map Design P01")
for zone in [*ZONE_NAMES.values(), "Connections"]:
    folder, _ = item(review, "Folder", zone)
    for record in models:
        if record["zone"] == zone:
            xml_model(folder, record)
write_xml(ROOT / "assets/MapDesignReview.rbxmx", root)
kit_root = Element("roblox", version="4")
kit, _ = item(kit_root, "Folder", "Shared Map Components")
for code, parts in templates.items():
    xml_model(kit, dict(name=code+" "+catalogue[code]["label"], pivot=[0, 0, 0], parts=parts, asset=code))
write_xml(ROOT / "assets/MapComponentsNative.rbxmx", kit_root)
place = Element("roblox", version="4")
workspace, _ = item(place, "Workspace", "Workspace")
workspace.append(copy.deepcopy(review))
camera, camera_props = item(workspace, "Camera", "Camera")
position, target = Vector((800, 900, 1200)), Vector((630, 0, 170))
back = (position-target).normalized()
right = Vector((0, 1, 0)).cross(back).normalized()
up = back.cross(right)
rotation = Matrix((right, up, back)).transposed()
for key, point in (("CFrame", position), ("Focus", target)):
    frame = SubElement(camera_props, "CoordinateFrame", name=key)
    for axis, value in zip("XYZ", point):
        SubElement(frame, axis).text = str(value)
    for r in range(3):
        for c in range(3):
            SubElement(frame, f"R{r}{c}").text = str(rotation[r][c] if key == "CFrame" else int(r == c))
property_of(workspace.find("Properties"), "Ref", "CurrentCamera", camera.get("referent"))
spawn, props = item(workspace, "SpawnLocation", "Review Spawn")
vector(props, "size", (5, .3, 5))
frame = SubElement(props, "CoordinateFrame", name="CFrame")
for tag, value in zip(list("XYZ")+[f"R{r}{c}" for r in range(3) for c in range(3)], (200, .4, 390, 1, 0, 0, 0, 1, 0, 0, 0, 1)):
    SubElement(frame, tag).text = str(value)
for key, value in (("Anchored", "true"), ("Neutral", "true")):
    property_of(props, "bool", key, value)
property_of(props, "float", "Transparency", 1)
storage, _ = item(place, "ServerStorage", "ServerStorage")
storage.append(copy.deepcopy(kit))
lighting, props = item(place, "Lighting", "Lighting")
property_of(props, "float", "ClockTime", 13.5)
property_of(props, "float", "Brightness", 2)
write_xml(ROOT / "AlleyCatMapReview.rbxlx", place)
payload = dict(revision="P01", templates=templates, models=models)
(OUT / "map-review.json").write_text(json.dumps(payload, separators=(",", ":")), encoding="utf8")
summary = dict(revision="P01", templates=len(templates), zones=len(ZONE_NAMES),
               plots=sum(record["asset"] == "P01" for record in models),
               placed_components=sum(bool(record["asset"]) for record in models),
               parts=sum(len(record["parts"]) for record in models),
               orthogonal_approximations=sorted(set(SHEARS)),
               zones_by_parts={zone:sum(len(record["parts"]) for record in models if record["zone"] == zone) for zone in ZONE_NAMES.values()})
assert summary["plots"] == 12 and summary["templates"] == 36
assert summary["parts"] < 10000
assert len({record["name"] for record in models if record["asset"]}) == summary["placed_components"]
assert len({(record["zone"], record["name"]) for record in models}) == len(models)
for record in models:
    for entry in record["parts"]:
        assert all(math.isfinite(x) for x in entry["position"]+entry["size"])
        rot = Matrix(entry["rotation"])
        assert abs(rot.determinant()-1) < .001, record["name"]
(OUT / "validation.json").write_text(json.dumps(summary, indent=2)+"\n", encoding="utf8")
print(json.dumps(summary))
