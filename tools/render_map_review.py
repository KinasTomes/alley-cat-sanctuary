"""Render the same native geometry assembled in Roblox Studio."""
import json
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/maps/review-v1"
data = json.loads((OUT / "map-review.json").read_text(encoding="utf8"))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.name = "Map Design P01"
scene.render.engine = "BLENDER_EEVEE"
scene.world = bpy.data.worlds.new("Review sky")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (.64, .75, .79, 1)
scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = .7
materials = {}
meshes = {}
for shape in ("block", "ball", "cylinder", "wedge"):
    if shape == "block":
        bpy.ops.mesh.primitive_cube_add(size=1)
    elif shape == "ball":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, radius=.5)
    elif shape == "cylinder":
        bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=.5, depth=1, rotation=(0, math.pi/2, 0))
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    else:
        mesh = bpy.data.meshes.new("Wedge")
        mesh.from_pydata([(-.5,-.5,-.5),(.5,-.5,-.5),(.5,-.5,.5),(-.5,-.5,.5),(-.5,.5,.5),(.5,.5,.5)], [],
                         [(0,3,2,1),(3,4,5,2),(0,1,5,4),(0,4,3),(1,2,5)])
        ob = bpy.data.objects.new("Wedge", mesh)
        scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
    ob = bpy.context.view_layer.objects.active
    meshes[shape] = ob.data
    bpy.data.objects.remove(ob, do_unlink=True)
conversion = Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
for record in data["models"]:
    zone = bpy.data.collections.get(record["zone"])
    if zone is None:
        zone = bpy.data.collections.new(record["zone"])
        scene.collection.children.link(zone)
    for index, entry in enumerate(record["parts"]):
        color, shape = entry["color"], entry["shape"]
        key = (shape, color)
        if color not in materials:
            mat = bpy.data.materials.new(color)
            mat.diffuse_color = tuple((v/12.92 if v <= .04045 else ((v+.055)/1.055)**2.4) for v in (int(color[i:i+2],16)/255 for i in (0,2,4))) + (1,)
            mat.use_nodes = True
            mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = mat.diffuse_color
            mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .8
            materials[color] = mat
        if key not in meshes:
            mesh = meshes[shape].copy()
            mesh.materials.append(materials[color])
            meshes[key] = mesh
        ob = bpy.data.objects.new(record["name"]+f"/{index+1}", meshes[key])
        zone.objects.link(ob)
        transform = Matrix.Translation(Vector(entry["position"])) @ Matrix(entry["rotation"]).to_4x4() @ Matrix.Diagonal((*entry["size"],1))
        ob.matrix_world = conversion @ transform
sun_data = bpy.data.lights.new("Afternoon sun", "SUN")
sun_data.energy = 2
sun_data.angle = .35
sun = bpy.data.objects.new("Afternoon sun", sun_data)
scene.collection.objects.link(sun)
sun.rotation_euler = (.4,-.4,-.5)
camera_data = bpy.data.cameras.new("Review camera")
camera = bpy.data.objects.new("Review camera", camera_data)
scene.collection.objects.link(camera)
scene.camera = camera
camera_data.type = "ORTHO"
camera_data.clip_end = 10000
scene.render.resolution_x = 1600
scene.render.resolution_y = 1200
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = "AgX"
scene.render.image_settings.file_format = "PNG"
views = [
    ("01-the-alley", "The Alley", (200,0,420), (400,280)),
    ("03-city-park", "City Park", (540,0,390), (240,220)),
    ("04-old-town", "Old Town", (810,0,400), (260,240)),
    ("05-fishermans-pier", "Fishermans Pier", (1110,0,400), (300,240)),
    ("06-mansion-rooftops", "Mansion Rooftops", (1100,20,150), (280,220)),
    ("07-trading-plaza", "Trading Plaza", (120,0,-180), (240,240)),
]
for slug, zone, center, size in views:
    for collection in scene.collection.children:
        collection.hide_render = collection.name != zone
    target = conversion @ Vector(center)
    camera.location = target + Vector((.38*size[0], -.65*size[1], .85*max(size)))
    camera.rotation_euler = (target-camera.location).to_track_quat("-Z","Y").to_euler()
    camera_data.ortho_scale = max(size)*1.32
    scene.render.filepath = str(OUT / (slug+".png"))
    bpy.ops.render.render(write_still=True)
for collection in scene.collection.children:
    collection.hide_render = False
camera.location = (800,-1300,1100)
target = Vector((630,-170,0))
camera.rotation_euler = (target-camera.location).to_track_quat("-Z","Y").to_euler()
camera_data.ortho_scale = 1510
scene.render.filepath = str(OUT / "00-district.png")
bpy.ops.render.render(write_still=True)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "MapDesignReview.blend"), compress=True, check_existing=False)
cards = "".join(f'<section><h2>{zone}</h2><a href="{slug}.png"><img src="{slug}.png" alt="{zone}"></a></section>' for slug, zone, _, _ in views)
(OUT / "index.html").write_text('''<!doctype html><html lang="vi"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Map P01 · 3D review</title>
<style>body{background:#eae8dc;color:#30423d;font:16px/1.6 system-ui;margin:0}main{max-width:1500px;padding:32px;margin:auto}img{width:100%;height:auto}section{margin:24px 0}a{color:#8b503b}.grid{display:grid;grid-template-columns:1fr 1fr;gap:24px}@media(max-width:800px){.grid{grid-template-columns:1fr}}</style>
<main><h1>Map P01 · 3D review</h1><p>6 khu, 12 plot Sanctuary, bộ component dùng chung. Hình dưới render từ cùng dữ liệu Part/WedgePart đã ráp trong Studio.</p>
<p><a href="../../../AlleyCatMapReview.rbxlx">Place review</a> · <a href="MapDesignReview.blend">Nguồn Blender</a> · <a href="validation.json">Kiểm tra build</a></p>
<img src="00-district.png" alt="Toàn bộ district"><div class="grid">'''+cards+'''</div>
<p>Trong place gameplay, bản review nằm ở Workspace → Map Design P01, lệch +1800 stud theo X. Trading Plaza ở bản review nằm phía bắc để so sánh, khi triển khai vẫn là sub-place riêng. Gameplay, teleport, High Jumper và nội dung biển chưa chuyển sang layout này.</p></main></html>''',encoding="utf8")
print("Rendered six zones and district overview")
