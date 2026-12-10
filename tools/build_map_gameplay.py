"""Build the first playable P01 slice using the existing gameplay object contract."""
import copy
import json
import shutil
import subprocess
from pathlib import Path
from xml.etree.ElementTree import Element, ElementTree, SubElement, indent, parse

from build_art import item, part, property_of

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/maps/gameplay-v1"


def studio_node(node):
    keep = {"Name", "Value", "PrimaryPart", "Color3uint8", "Material", "shape", "size", "CFrame",
            "Anchored", "CanCollide", "CanQuery", "CanTouch", "Transparency", "Enabled", "Neutral", "Duration",
            "AllowTeamChangeOnTouch", "TopSurface", "BottomSurface", "ActionText", "ObjectText", "ClickablePrompt",
            "RequiresLineOfSight", "HoldDuration", "MaxActivationDistance", "KeyboardKeyCode", "GamepadKeyCode", "Exclusivity"}
    props = {}
    for prop in node.find("Properties"):
        key = prop.get("name")
        if key not in keep:
            continue
        if prop.tag in ("Vector3", "CoordinateFrame"):
            axes = list("XYZ")+([f"R{r}{c}" for r in range(3) for c in range(3)] if prop.tag == "CoordinateFrame" else [])
            value = [float(prop.findtext(axis)) for axis in axes]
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
    for ref in root.iter("Ref"):
        if ref.text not in ("null", "nil", None):
            ref.text = mapping.get(ref.text, "null")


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
        if code == "P01":
            if first_plot_id is None:
                first_plot_id = instance
                plot_models.append(copy.deepcopy(model))
        elif instance.startswith(str(first_plot_id)+"/"):
            plot_models.append(copy.deepcopy(model))
        elif "/" not in instance and (code or "Ground and paths" in name(model)):
            visuals.append(copy.deepcopy(model))
    assert first_plot_id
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
            hub = part(plot, target, control_position, (.2, .2, .2), "c3a77c", alpha=1)
            prompt = copy.deepcopy(next(n for n in child(original_plot, target).findall("Item") if n.get("class") == "ProximityPrompt"))
            hub.append(prompt)
            hub.append(rename(model, "Visual"))
            if code == "B04":
                for wall in model.findall("Item"):
                    color = wall.findtext('Properties/Color3uint8[@name="Color3uint8"]')
                    if color and (int(color)&0xffffff) in {int(c,16) for c in ("bba17b", "ac926e", "c3a77c")}:
                        rename(wall, "Wall")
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
    for trim_name in ("Villa Trim", "Mansion Trim"):
        trim = copy.deepcopy(child(original_plot, trim_name))
        for node in trim.iter("Item"):
            frame = node.find('Properties/CoordinateFrame[@name="CFrame"]')
            if frame is None:
                continue
            current = [float(frame.findtext(axis)) for axis in "XYZ"]
            if name(node) == "Royal Carpet":
                move_part(node, (43, .86, 447))
            else:
                move_part(node, (57+(current[0]-12)*2, .6+current[1]*3, 423+(current[2]-13)*2))
                size = node.find('Properties/Vector3[@name="size"]')
                for axis, factor in zip("XYZ", (2, 1, 2)):
                    size.find(axis).text = str(float(size.findtext(axis))*factor)
        plot.append(trim)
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
    rekey(source.getroot())
    indent(source)
    output = ROOT / "assets/AlleyDistrictP01.rbxmx"
    source.write(output, encoding="utf-8", xml_declaration=True)
    project = json.loads((ROOT / "default.project.json").read_text())
    project["name"] = "Alley Cat Sanctuary - P01 Gameplay"
    project["tree"]["Workspace"]["Alley District"]["$path"] = "assets/AlleyDistrictP01.rbxmx"
    project_path = ROOT / "p01-gameplay.project.json"
    project_path.write_text(json.dumps(project, indent=2)+"\n", encoding="utf8")
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "studio-install.json").write_text(json.dumps(dict(roots=[studio_node(visuals), studio_node(plots)],
        anchors=anchors, scraps=[[54,2,348],[134,2,348],[307,2,348]], alley_entry=[378,4,390]), separators=(",", ":")), encoding="utf8")
    report = dict(plots=1, bowls=bowls, furniture=5, profile_schema_changed=False,
                  district="assets/AlleyDistrictP01.rbxmx", project=project_path.name,
                  place="AlleyCatSanctuary-P01.rbxlx", crew_origin=[43,.8,447])
    (OUT / "build-validation.json").write_text(json.dumps(report, indent=2)+"\n", encoding="utf8")
    rojo = shutil.which("rojo") or str(ROOT / ".tools/rojo.exe")
    subprocess.run([rojo, "build", str(project_path), "-o", str(ROOT / report["place"])], cwd=ROOT, check=True)
    print(json.dumps(report))


if __name__ == "__main__":
    build()
