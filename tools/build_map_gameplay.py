"""Build the first playable P01 slice using the existing gameplay object contract."""
import copy
import festival
import approved_world
import json
import math
import shutil
import subprocess
import time
from pathlib import Path
from xml.etree.ElementTree import Element, ElementTree, SubElement, indent, parse

from build_art import item, part, property_of
from district_style import apply as style_district, stud_surface
from neighborhood_style import apply as style_neighborhood
from market_style import apply as style_market
from sanctuary_props import apply as style_sanctuary_props

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/maps/gameplay-v1"
SHELTER_COLOR = "eab97e"


def write_text_atomic(path, text):
    temporary = path.with_name(path.name+".tmp")
    temporary.write_text(text, encoding="utf8")
    replace_with_retry(temporary, path)


def write_xml_atomic(tree, path):
    temporary = path.with_name(path.name+".tmp")
    tree.write(temporary, encoding="utf-8", xml_declaration=True)
    replace_with_retry(temporary, path)


def replace_with_retry(temporary, path):
    # Windows diff/index readers can briefly open the old asset without delete sharing.
    for attempt in range(120):
        try:
            temporary.replace(path)
            return
        except PermissionError:
            if attempt==119:raise
            time.sleep(.25)


def studio_node(node):
    keep = {"Name", "Value", "PrimaryPart", "Color3uint8", "Material", "Reflectance", "CastShadow", "shape", "size", "CFrame",
            "Anchored", "CanCollide", "CanQuery", "CanTouch", "Transparency", "Enabled", "Neutral", "Duration",
            "AllowTeamChangeOnTouch", "TopSurface", "BottomSurface", "ActionText", "ObjectText", "ClickablePrompt",
            "RequiresLineOfSight", "HoldDuration", "MaxActivationDistance", "KeyboardKeyCode", "GamepadKeyCode", "Exclusivity",
            "Face", "PixelsPerStud", "Text", "TextColor3", "BackgroundTransparency", "TextScaled", "Size", "Brightness", "Range",
            "MeshId", "TextureID", "ColorMap", "AlphaMode", "RenderFidelity", "CollisionFidelity", "Font", "LightInfluence", "SizingMode",
            "Disabled", "Scale", "Offset", "UsePartColor", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface"}
    props = {}
    for prop in node.find("Properties"):
        key = prop.get("name")
        if key not in keep:
            continue
        if prop.tag in ("Vector3", "CoordinateFrame", "Color3", "UDim2"):
            axes = (list("RGB") if prop.tag == "Color3" else ["XS","XO","YS","YO"] if prop.tag == "UDim2"
                    else list("XYZ")+([f"R{r}{c}" for r in range(3) for c in range(3)] if prop.tag == "CoordinateFrame" else []))
            value = [float(prop.findtext(axis)) for axis in axes]
        elif prop.tag == "Content":
            value = prop.findtext("url", "")
        elif prop.tag == "bool":
            value = prop.text == "true"
        elif prop.tag in ("float", "double", "int", "token", "Color3uint8"):
            value = float(prop.text)
        else:
            value = prop.text or ""
        props[key] = [prop.tag, value]
    return dict(id=node.get("referent"), kind=node.get("class"), props=props,
                children=[studio_node(child) for child in node.findall("Item")])


def name(node):
    return node.findtext('Properties/string[@name="Name"]')


def child(parent, wanted):
    return next(node for node in parent.findall("Item") if name(node) == wanted)


def rename(node, wanted):
    node.find('Properties/string[@name="Name"]').text = wanted
    return node


def move_part(node, position):
    frame = node.find('Properties/CoordinateFrame[@name="CFrame"]')
    for axis, value in zip("XYZ", position):
        frame.find(axis).text = str(value)


def set_property(node, kind, key, value):
    props = node.find("Properties")
    old = props.find(f'*[@name="{key}"]')
    if old is not None:
        props.remove(old)
    property_of(props, kind, key, value)


def rekey(root, prefix="P01"):
    nodes = list(root.iter("Item"))
    mapping = {node.get("referent"): f"{prefix}_{i}" for i, node in enumerate(nodes)}
    assert len(mapping) == len(nodes), "Duplicate source referents"
    for node in nodes:
        node.set("referent", mapping[node.get("referent")])
        # A rebuilt map must get fresh Studio identities when kept beside its backup.
        properties=node.find("Properties")
        for prop in list(properties):
            if prop.tag=="UniqueId":
                properties.remove(prop)
    for ref in root.iter("Ref"):
        if ref.text not in ("null", "nil", None):
            ref.text = mapping.get(ref.text, "null")


def position(node):
    frame = node.find('Properties/CoordinateFrame[@name="CFrame"]')
    return tuple(float(frame.findtext(axis)) for axis in "XYZ")


def size_of(node):
    size = node.find('Properties/Vector3[@name="size"]')
    return tuple(float(size.findtext(axis)) for axis in "XYZ")


def detail(parent, label, center, size, color, *, solid=False, shape="block", material="plastic", yaw=0, roll=0):
    node = part(parent, label, center, size, color, shape=shape, material=material, yaw=yaw, roll=roll)
    set_property(node, "float", "Reflectance", 0)
    set_property(node, "bool", "CanCollide", str(solid).lower())
    set_property(node, "bool", "CanQuery", str(solid).lower())
    return node


def style_scenery(parent):
    for model in parent.findall("Item"):
        asset = next((v.findtext('Properties/string[@name="Value"]') for v in model.findall("Item") if name(v) == "asset"), "")
        if asset == "T01":
            crown = next(p for p in model.findall("Item") if p.findtext('Properties/token[@name="shape"]') == "0")
            x, y, z = position(crown)
            w, h, d = size_of(crown)
            model.remove(crown)
            for i, (dx, dy, dz, scale, color) in enumerate((
                (0,.13,0,.76,"769568"),(-.25,-.04,.05,.62,"65855b"),
                (.25,.02,.06,.60,"87a774"),(.02,-.13,.25,.62,"6e925f"),(0,-.03,-.24,.64,"799b69"))):
                detail(model, f"Canopy cluster {i+1}", (x+dx*w,y+dy*h,z+dz*d), (w*scale,h*scale*.9,d*scale), color, shape="ball", material="concrete")
            detail(model, "Branch left", (x-w*.12,y-h*.29,z), (w*.42,w*.10,w*.10), "927557", shape="cylinder", roll=38)
            detail(model, "Branch right", (x+w*.11,y-h*.27,z+.1), (w*.36,w*.08,w*.08), "927557", shape="cylinder", roll=-35)
        elif asset == "B01":
            body = child(model, "Part 1")
            x, y, z = position(body)
            w, h, d = size_of(body)
            for side in (-1, 1):
                detail(model, "Corner pier", (x+side*(w/2-.25),h/2,z+d/2+.12), (.55,h,.4), "d9c5a4")
            detail(model, "Facade base course", (x,.9,z+d/2+.2), (w,.5,.35), "9f9c86")
            detail(model, "Facade string course", (x,h*.54,z+d/2+.22), (w,.24,.4), "d3bc99")
            detail(model, "Roof fascia front", (x,h+.02,z+d/2+.65), (w+1.7,.35,.4), "e3cba7")
            detail(model, "Roof fascia back", (x,h+.02,z-d/2-.65), (w+1.7,.35,.4), "e3cba7")
            for frame in list(model.findall("Item")):
                if frame.findtext('Properties/Color3uint8[@name="Color3uint8"]') != str(0xff514a57):
                    continue
                wx, wy, wz = position(frame)
                ww, wh, _ = size_of(frame)
                detail(model, "Window sill", (wx,wy-wh/2-.16,wz+.2), (ww+.65,.28,.95), "e2c9a6")
                detail(model, "Window hood", (wx,wy+wh/2+.12,wz+.12), (ww+.35,.18,.65), "d5b798")


def style_shelter(visual):
    # Thin exterior courses leave the collision walls and the doorway intact.
    for wall in [n for n in visual.findall("Item") if name(n) == "Wall"]:
        x,y,z = position(wall)
        w,h,d = size_of(wall)
        set_property(wall, "Color3uint8", "Color3uint8", int("ff"+SHELTER_COLOR,16))
        band = min(2.8, h)
        center_y = y - (h-band)/2
        if w < d:
            side = -1 if x < 57 else 1
            center = (x+side*(w/2+.04), center_y, z)
            size = (.08,band,d)
            face = "Left" if side < 0 else "Right"
        else:
            side = -1 if z < 423 else 1
            center = (x, center_y, z+side*(d/2+.04))
            size = (w,band,.08)
            face = "Front" if side < 0 else "Back"
        panel = detail(visual, "Studded trim", center, size, "c28150")
        for surface in ("TopSurface", "BottomSurface"):
            set_property(panel, "token", surface, 0)
        stud_surface(panel, face)
    roof = child(visual, "Part 7")
    # Replace the flat roof once; higher tiers add trim to this roof.
    x, y, z = position(roof)
    w, h, d = size_of(roof)
    visual.remove(roof)
    for side in (-1, 1):
        detail(visual, "Main roof slope", (x,y,z+side*d/4), (w,h,d/2), "a66e58", shape="wedge", material="concrete", yaw=180 if side > 0 else 0)
        detail(visual, "Roof fascia", (x,y-h/2,z+side*d/2), (w+.3,.34,.32), "dfc9a5")
    slope = math.degrees(math.atan2(h,d/2))
    for side in (-1, 1):
        for row in range(4):
            offset = (row+.5)*d/8
            tile = detail(visual, "Raised roof tile course", (x,y+h/2-offset*h/(d/2)+.035,z+side*offset), (w-.28,.075,d/8-.09), "b27d64" if row%2 else "ad755e", material="concrete")
            frame = tile.find('Properties/CoordinateFrame[@name="CFrame"]')
            angle = math.radians(side*slope)
            for key, value in (("R11",math.cos(angle)),("R12",-math.sin(angle)),("R21",math.sin(angle)),("R22",math.cos(angle))):
                frame.find(key).text = str(value)
    # The source mat was a thick block above the indoor floor.
    mat = child(visual, "Part 9")
    move_part(mat, (57,1.46,426.2))
    mat.find('Properties/Vector3[@name="size"]/Y').text = ".08"
    set_property(mat, "Color3uint8", "Color3uint8", int("ff648578",16))
    for side in (-1, 1):
        detail(visual, "Door jamb", (57+side*2.55,4.75,430.15), (.38,6.65,.55), "ddc8a5")
        detail(visual, "Foundation side", (57+side*6.75,1.12,423), (.32,.45,12.8), "71877a")
    detail(visual, "Door lintel", (57,8.18,430.16), (5.48,.38,.55), "ddc8a5")
    detail(visual, "Foundation rear", (57,1.12,416.7), (13.6,.45,.32), "71877a")
    detail(visual, "Side window surround", (63.98,6.35,421.8), (.24,3.5,3.7), "ddc8a5")
    detail(visual, "Side window recess", (64.13,6.35,421.8), (.12,2.9,3.1), "4f6d66")
    detail(visual, "Side window mullion", (64.22,6.35,421.8), (.14,2.95,.16), "d7c29e")
    detail(visual, "Side window sill", (64.16,4.52,421.8), (.8,.25,4.1), "ddc8a5")
    detail(visual, "Paw emblem pad", (57,9.45,430.38), (.86,.64,.19), "6c887b", shape="ball")
    for dx, dy in ((-.55,.48),(-.18,.67),(.18,.67),(.55,.48)):
        detail(visual, "Paw emblem toe", (57+dx,9.45+dy,430.38), (.28,.36,.17), "6c887b", shape="ball")
    detail(visual, "Door step low", (57,.84,432.1), (4.5,.48,1.5), "c3b597", solid=True)
    detail(visual, "Door step high", (57,1.16,430.8), (4.5,.5,1.2), "d2c2a0", solid=True)


def upgrade_trims(plot):
    villa, _ = item(plot, "Model", "Villa Trim")
    for side in (-1,1):
        detail(villa, "Villa cornice", (57,11.08,423+side*6.75), (13.6,.35,.48), "ead9b6")
        detail(villa, "Villa corner corbel", (57+side*5.9,10.5,430), (.6,.9,.7), "dfc9a5")
    mansion, _ = item(plot, "Model", "Mansion Trim")
    detail(mansion, "Royal Crown", (57,10.5,430.7), (2.5,.3,.3), "c5a366")
    for dx, height in ((-.85,.6),(0,.95),(.85,.6)):
        detail(mansion, "Crown point", (57+dx,10.65+height/2,430.7), (.65,height,.3), "d6b87f", shape="wedge", yaw=180)
    detail(mansion, "Crown jewel", (57,10.65,430.91), (.26,.3,.14), "648579", shape="ball")
    detail(mansion, "Royal Carpet", (43,.81,447), (22,.035,5.6), "658879")
    for side in (-1,1):
        detail(mansion, "Carpet stitched edge", (43+side*10.75,.835,447), (.12,.025,5.3), "d4c39d")
        detail(mansion, "Carpet stitched edge", (43,.835,447+side*2.57), (21.5,.025,.12), "d4c39d")
        detail(mansion, "Carpet woven motif", (43+side*8.7,.837,447), (.65,.025,.65), "d4c39d", yaw=45)


def plot_paving(plot):
    paving, _ = item(plot, "Model", "Paved Entrance")
    detail(paving, "Entrance ramp", (44,.3,407), (5,.6,10), "b8af98", shape="wedge", solid=True)
    for i in range(4):
        detail(paving, "Approach paver", (44,.08+i*.15,403.25+i*2.5), (4.8,.1,2.34), "d9ccb0" if i%2 else "cfbfa1", solid=True)
    for z in range(414,437,2):
        detail(paving, "Central aisle paver", (44,.65,z), (4.7,.10,1.88), "d8c9a9" if z%4 else "cebe9f", solid=True)
    for x in range(27,64,2):
        detail(paving, "Cross aisle paver", (x,.65,436), (1.88,.10,3.7), "d4c5a7", solid=True)
    for z in (432,434):
        detail(paving, "Shelter approach paver", (57,.65,z), (3.7,.10,1.88), "d4c5a7", solid=True)
    for x in (20.25,67.75):
        detail(paving, "Plot kerb", (x,.68,436), (.5,.25,47.5), "899b84")
    detail(paving, "Plot rear kerb", (44,.68,459.75), (47.5,.25,.5), "899b84")
    for x in (30.75,57.25):
        detail(paving, "Plot front kerb", (x,.68,412.25), (21,.25,.5), "899b84")


def build():
    source = parse(ROOT / "assets/AlleyDistrict.rbxmx")
    district = source.getroot().find("Item")
    original_plot = copy.deepcopy(child(child(district, "Plots"), "Plot 1"))
    district.remove(child(district, "Plots"))
    district.remove(child(district, "The Alley"))
    review = parse(ROOT / "assets/MapDesignReview.rbxmx").getroot().find("Item")
    alley = child(review, "The Alley")
    rekey(alley, "Review")
    visuals, _ = item(district, "Folder", "P01 Scenery")
    plot_models = []
    first_plot_id = None
    for model in alley.findall("Item"):
        code = next((value.findtext('Properties/string[@name="Value"]') for value in model.findall("Item") if name(value) == "asset"), "")
        instance = next((value.findtext('Properties/string[@name="Value"]') for value in model.findall("Item") if name(value) == "instance"), "")
        if code in ("P01", "H01"):
            lawn = child(model, "Part 1")
            set_property(lawn, "Color3uint8", "Color3uint8", 0xff93c86e if code == "P01" else 0xff86bc66)
            stud_surface(lawn, "Top")
        if code == "P01":
            if first_plot_id is None:
                first_plot_id = instance
                plot_models.append(copy.deepcopy(model))
        elif instance.startswith(str(first_plot_id)+"/"):
            plot_models.append(copy.deepcopy(model))
        elif "/" not in instance and (code or "Ground and paths" in name(model)):
            visuals.append(copy.deepcopy(model))
    assert first_plot_id
    style_scenery(visuals)
    plots, _ = item(district, "Folder", "Plots")
    plot, props = item(plots, "Model", "Plot 1")
    pivot = part(plot, "Pivot", (44, .6, 436), (.1, .1, .1), "ffffff", alpha=1)
    property_of(props, "Ref", "PrimaryPart", pivot.get("referent"))
    part(plot, "Crew Origin", (43, .8, 447), (.1, .1, .1), "ffffff", alpha=1)
    furniture, _ = item(plot, "Folder", "Furniture")
    bowls = 0
    furniture_index = 0
    for model in plot_models:
        code = next((value.findtext('Properties/string[@name="Value"]') for value in model.findall("Item") if name(value) == "asset"), "")
        if code == "P01":
            plot.append(rename(model, "Plot Ground"))
            continue
        position_node = child(model, "Pivot").find('Properties/CoordinateFrame[@name="CFrame"]')
        position = [float(position_node.findtext(axis)) for axis in "XYZ"]
        if code in ("B04", "F04", "F05", "F06"):
            if code == "F05":
                bowls += 1
                target = "Lure Bowl" + (f" {bowls}" if bowls > 1 else "")
            else:
                target = {"B04": "Cardboard Shelter", "F04": "Cardboard Pile", "F06": "Food Bowl"}[code]
            control_position = position[:]
            control_position[1] += 2.4 if code == "B04" else .7 if code in ("F05", "F06") else 1.5
            if code == "B04":
                control_position[2] += 8
            hub = part(plot, target, control_position, (.2, .2, .2), SHELTER_COLOR if code=="B04" else "c3a77c", alpha=1)
            prompt = copy.deepcopy(next(n for n in child(original_plot, target).findall("Item") if n.get("class") == "ProximityPrompt"))
            hub.append(prompt)
            hub.append(rename(model, "Visual"))
            if code == "B04":
                for wall in model.findall("Item"):
                    color = wall.findtext('Properties/Color3uint8[@name="Color3uint8"]')
                    if color and (int(color)&0xffffff) in {int(c,16) for c in ("bba17b", "ac926e", "c3a77c")}:
                        rename(wall, "Wall")
                style_shelter(model)
                _, finish = item(hub, "BoolValue", "Matte Finish")
                property_of(finish, "bool", "Value", "true")
        elif code == "F07":
            plot.append(rename(model, "Cat Tree"))
        elif code in ("F08", "F09"):
            furniture_index += 1
            furniture.append(rename(model, "5" if code == "F09" else str(furniture_index)))
        else:
            plot.append(model)
    assert bowls == 5 and furniture_index == 3
    # shortcut: the hammock uses a bed shell until its own visual is approved.
    for index, target in ((3, (63, .6, 435)), (4, (25, .6, 452))):
        model = copy.deepcopy(child(plot, "Cat Tree") if index == 3 else child(furniture, "1"))
        rekey(model, f"Furniture{index}")
        rename(model, str(index))
        old = child(model, "Pivot").find('Properties/CoordinateFrame[@name="CFrame"]')
        delta = [target[i]-float(old.findtext(axis)) for i, axis in enumerate("XYZ")]
        for node in model.iter("Item"):
            frame = node.find('Properties/CoordinateFrame[@name="CFrame"]')
            if frame is not None:
                move_part(node, [float(frame.findtext(axis))+delta[i] for i, axis in enumerate("XYZ")])
        furniture.append(model)
    spawn = copy.deepcopy(child(original_plot, "Sanctuary Spawn"))
    move_part(spawn, (44, .8, 414))
    set_property(spawn, "float", "Transparency", 1)
    set_property(spawn, "bool", "CanCollide", "false")
    plot.append(spawn)
    upgrade_trims(plot)
    plot_paving(plot)
    anchors = {
        "Bait Stall": (252, 2, 350), "Mackerel Counter": (277, 2, 350),
        "City Park Gate": (386, 3, 390),
    }
    scraps = iter(((54, 2, 348), (134, 2, 348), (307, 2, 348)))
    for node in district.findall("Item"):
        target = next(scraps) if name(node) == "Scrap Crate" else anchors.get(name(node))
        if target:
            move_part(node, target)
            set_property(node, "float", "Transparency", 1)
            set_property(node, "bool", "CanCollide", "false")
            set_property(node, "bool", "CanQuery", "false")
    move_part(child(child(district, "Markers"), "AlleyEntry"), (378, 4, 390))
    scenery = style_district(district)
    style_neighborhood(district)
    style_market(district)
    style_sanctuary_props(district, source.getroot())
    festival.build(district, scenery, harbor_stalls=False)
    approved_world.apply(district, scenery, review)
    scenery_root = Element("roblox",version="4")
    scenery_root.append(scenery)
    rekey(scenery_root,"ApprovedScenery")
    write_xml_atomic(ElementTree(scenery_root), ROOT / "assets/DistrictSceneryP01.rbxmx")
    # Previous festival decorations belong to the obsolete zone footprints.
    festival_path = ROOT / "assets/Festival.rbxmx"
    festival_root = parse(festival_path)
    for group in festival_root.getroot().find("Item").findall("Item"):
        label = name(group)
        if label == "Harbor Lights":
            approved_world.move(group, (730, -.43, 540))
            for node in group.findall("Item"):
                if name(node) in {"Skiff", "Mast", "Spinnaker"}:
                    approved_world.move(node, (70, 0, 0))
        elif label == "Lotus Terrace":
            approved_world.move(group, (692, 1.5, 478))
    rekey(festival_root.getroot(), "ApprovedFestival")
    festival_root.write(festival_path, encoding="utf8", xml_declaration=True)
    rekey(source.getroot())
    indent(source)
    output = ROOT / "assets/AlleyDistrictP01.rbxmx"
    write_xml_atomic(source, output)
    market_nodes = [studio_node(n) for n in visuals.findall("Item")
                    if any(name(c) == "Market Counter" for c in n.findall("Item"))]
    (ROOT / "art/maps/market-v1/studio-install.json").write_text(
        json.dumps(market_nodes, separators=(",", ":")), encoding="utf8")
    project = json.loads((ROOT / "default.project.json").read_text())
    project["name"] = "Alley Cat Sanctuary - P01 Gameplay"
    project["tree"]["Workspace"]["Festival"] = {"$path":"assets/Festival.rbxmx"}
    project["tree"]["Workspace"]["Alley District"]["$path"] = "assets/AlleyDistrictP01.rbxmx"
    project["tree"]["Workspace"]["Alley District"]["Scenery"]["$path"] = "assets/DistrictSceneryP01.rbxmx"
    project["tree"].setdefault("ServerStorage", {})["Sanctuary Prop Masters"] = {"$path":"assets/SanctuaryPropMasters.rbxmx"}
    lighting = {"Technology":"Voxel","EnvironmentSpecularScale":0,"EnvironmentDiffuseScale":0,"ShadowSoftness":.35,"GlobalShadows":True}
    project["tree"]["Lighting"]["$properties"] = lighting
    project_path = ROOT / "p01-gameplay.project.json"
    project_path.write_text(json.dumps(project, indent=2)+"\n", encoding="utf8")
    OUT.mkdir(parents=True, exist_ok=True)
    write_text_atomic(OUT / "studio-install.json", json.dumps(dict(roots=[studio_node(visuals), studio_node(plots)],
        anchors=anchors, scraps=[[54,2,348],[134,2,348],[307,2,348]], alley_entry=[378,4,390],lighting=lighting), separators=(",", ":")))
    installed = copy.deepcopy(district)
    installed.append(copy.deepcopy(scenery))
    rekey(installed, "DistrictStyle")
    write_text_atomic(ROOT / "art/maps/district-style-v1/studio-install.json", json.dumps(
        dict(district=studio_node(installed),lighting=lighting), separators=(",", ":")))
    report = dict(plots=len(plots.findall("Item")), bowls=bowls, furniture=5, profile_schema_changed=False,
                  district="assets/AlleyDistrictP01.rbxmx", project=project_path.name,
                  place="AlleyCatSanctuary-P01.rbxlx", crew_origin=[43,.8,447],style_revision="sanctuary-store-props-1")
    (OUT / "build-validation.json").write_text(json.dumps(report, indent=2)+"\n", encoding="utf8")
    rojo = shutil.which("rojo") or str(ROOT / ".tools/rojo.exe")
    subprocess.run([rojo, "build", str(project_path), "-o", str(ROOT / report["place"])], cwd=ROOT, check=True)
    print(json.dumps(report))


if __name__ == "__main__":
    build()
