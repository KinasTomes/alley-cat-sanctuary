"""Round-trip component FBX files and check shared source meshes in Blender."""
import csv
import json
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/maps/components-v1"
manifest = json.loads((OUT / "components.json").read_text(encoding="utf8"))
with (ROOT / "art/maps/design-v1/asset-schedule.csv").open(encoding="utf-8-sig", newline="") as file:
    schedule = {row["Asset ID"]: row for row in csv.DictReader(file)}
assert {record["code"] for record in manifest["components"]} == set(schedule)
assert len(manifest["components"]) == len(list((OUT / "Models").glob("*.fbx"))) == 36
palette = (OUT / "Shared-Palette.png").read_bytes()
report = []
for record in manifest["components"]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(OUT / record["model"]))
    objects = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    assert objects, record["code"]
    bpy.context.view_layer.update()
    points = [obj.matrix_world @ Vector(corner) for obj in objects for corner in obj.bound_box]
    low = Vector(tuple(min(point[k] for point in points) for k in range(3)))
    high = Vector(tuple(max(point[k] for point in points) for k in range(3)))
    size = Vector((record["size_x"], record["size_z"], record["size_y"]))
    assert (high - low - size).length < 0.02, (record["code"], high - low, size)
    assert (low - Vector((-size.x / 2, -size.y / 2, 0))).length < 0.02, (record["code"], low)
    triangles = 0
    for obj in objects:
        mesh = obj.data
        assert len(mesh.uv_layers) == 1 and len(mesh.materials) == 1, obj.name
        assert mesh.materials[0], obj.name
        images = [node.image for node in mesh.materials[0].node_tree.nodes if node.type == "TEX_IMAGE"]
        assert len(images) == 1 and tuple(images[0].size) == (512, 512), obj.name
        assert images[0].packed_file and bytes(images[0].packed_file.data) == palette, obj.name
        assert all(0 < uv.uv.x < 1 and 0 < uv.uv.y < 1 for uv in mesh.uv_layers[0].data), obj.name
        mesh.calc_loop_triangles()
        assert 0 < len(mesh.loop_triangles) < 20000, obj.name
        triangles += len(mesh.loop_triangles)
    report.append(dict(code=record["code"], meshes=len(objects), triangles=triangles))

bpy.ops.wm.open_mainfile(filepath=str(OUT / "MapComponents.blend"))
source = bpy.data.scenes["Components 1-to-1"]
masters = {}
for obj in source.objects:
    if obj.type == "MESH":
        family = obj["master"]
        if family in masters:
            assert obj.data == masters[family], (family, "source mesh was duplicated")
        masters[family] = obj.data
assert set(masters) == set(manifest["masters"])
assert len(masters) == manifest["master_count"] == 24
assert len(bpy.data.scenes) == 5
for page in range(1, 5):
    assert (OUT / f"Components-{page}.png").stat().st_size > 1000
    assert bpy.data.scenes[f"Review {page}"]
assert len(source.objects) == sum(row["meshes"] for row in report)
summary = dict(component_count=len(report), master_count=len(masters),
               largest_component_triangles=max(row["triangles"] for row in report), components=report)
(OUT / "validation.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf8")
print("PASS", summary["component_count"], "FBX files,", summary["master_count"],
      "shared masters, bounds/pivots/UV/embedded palette valid")
