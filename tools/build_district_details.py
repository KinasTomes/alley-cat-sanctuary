"""Build the eight shared relief meshes in an isolated background Blender process.

Run after build_map_gameplay.py. All exports and previews stay in the repository.
"""
import json
import math
import struct
import zlib
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/maps/district-style-v1"
data = json.loads((OUT / "detail-kit.json").read_text(encoding="utf8"))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.name = "Eight shared detail masters"
scene.unit_settings.system = "METRIC"
scene.unit_settings.scale_length = 1
colors = sorted({p["color"] for parts in data["masters"].values() for p in parts})
assert len(colors) <= 64


def chunk(tag, content):
    return struct.pack(">I", len(content))+tag+content+struct.pack(">I", zlib.crc32(tag+content))


pixels = bytearray()
for y in range(255,-1,-1):
    pixels.append(0)
    for x in range(256):
        index = y//32*8+x//32
        color = colors[index] if index < len(colors) else "d8c9a9"
        pixels.extend(int(color[i:i+2],16) for i in (0,2,4))
palette_path = OUT / "Detail-Palette.png"
palette_path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",256,256,8,2,0,0,0))+
                         chunk(b"IDAT",zlib.compress(pixels,9))+chunk(b"IEND",b""))


def material(color):
    key = "Color "+color
    mat = bpy.data.materials.get(key)
    if mat is None:
        mat = bpy.data.materials.new(key)
        mat.diffuse_color = tuple((v/12.92 if v <= .04045 else ((v+.055)/1.055)**2.4)
                                 for v in (int(color[i:i+2],16)/255 for i in (0,2,4)))+(1,)
    return mat


def mesh_object(label, vertices, faces, color):
    mesh = bpy.data.meshes.new(label)
    mesh.from_pydata([(x,-z,y) for x,y,z in vertices],[],faces)
    mesh.update()
    obj = bpy.data.objects.new(label,mesh)
    scene.collection.objects.link(obj)
    obj.data.materials.append(material(color))
    return obj


def primitive(entry):
    shape = entry["shape"]
    if shape == "block":
        bpy.ops.mesh.primitive_cube_add(size=1)
    elif shape == "ball":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12 if entry["name"]=="Scallop" else 16,
                                           ring_count=6 if entry["name"]=="Scallop" else 8,radius=.5)
    elif shape == "cylinder":
        bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=.5,depth=1,rotation=(0,math.pi/2,0))
        bpy.ops.object.transform_apply(location=False,rotation=True,scale=False)
    else:
        obj = mesh_object(entry["name"],[(-.5,-.5,-.5),(.5,-.5,-.5),(.5,-.5,.5),(-.5,-.5,.5),(-.5,.5,.5),(.5,.5,.5)],
                          [(0,3,2,1),(3,4,5,2),(0,1,5,4),(0,4,3),(1,2,5)],entry["color"])
        bpy.context.view_layer.objects.active = obj
    obj = bpy.context.view_layer.objects.active
    obj.name = entry["name"]
    x,y,z = entry["position"]
    w,h,d = entry["size"]
    # Primitives above are Blender-space; the cylinder's axis is local X.
    obj.location = (x,-z,y)
    obj.scale = (w,d,h)
    conversion = Matrix(((1,0,0),(0,0,-1),(0,1,0)))
    rot = Matrix.Rotation(math.radians(entry["yaw"]),3,"Y") @ Matrix.Rotation(math.radians(entry["roll"]),3,"Z")
    obj.rotation_euler = (conversion @ rot @ conversion.inverted()).to_euler()
    if not obj.data.materials:
        obj.data.materials.append(material(entry["color"]))
    for selected in bpy.context.selected_objects:selected.select_set(False)
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if shape in {"block","wedge"}:
        bevel = obj.modifiers.new("Soft manufactured edges","BEVEL")
        bevel.width = min(.045,min(entry["size"])*.18)
        bevel.segments = 2
        bpy.ops.object.modifier_apply(modifier=bevel.name)
    else:
        for polygon in obj.data.polygons:polygon.use_smooth = True
    return obj


def boat_hull():
    # Closed double shell with a pointed bow, a flatter stern and visible interior.
    vertices = []
    for width,length,y in ((.68,2.7,.22),(1.9,3.9,1.04),(1.66,3.6,1.04),(.57,2.65,.4)):
        for i in range(20):
            angle = 2*math.pi*i/20
            z = math.cos(angle)*length
            x = math.sin(angle)*width*(.68+.32*(1-math.cos(angle))/2)
            vertices.append((x,y,z))
    faces = []
    for ring in range(3):
        for i in range(20):
            j=(i+1)%20
            faces.append((ring*20+i,ring*20+j,(ring+1)*20+j,(ring+1)*20+i))
    faces += [tuple(reversed(range(20))),tuple(range(60,80))]
    return mesh_object("Skiff shell",vertices,faces,"749394")


def canvas_strip(stripe):
    vertices=[]
    for i in range(7):
        t=i/6
        y=-.5*t**1.7
        z=.08+2.1*t
        x=-2.7+stripe*.6
        vertices.extend(((x-.3,y+.06,z),(x+.3,y+.06,z),(x+.3,y-.06,z),(x-.3,y-.06,z)))
    faces=[(3,2,1,0),(24,25,26,27)]
    faces.extend((i*4+j,i*4+(j+1)%4,(i+1)*4+(j+1)%4,(i+1)*4+j) for i in range(6) for j in range(4))
    return mesh_object("Curved canvas",vertices,faces,"dfcba6" if stripe%2 else "a96f5c")


def rope(y):
    vertices=[]
    for i in range(17):
        x=-3+6*i/16
        center=y-.13*math.sin((x+3)*math.pi/3)**2
        for j in range(6):
            a=j*2*math.pi/6
            vertices.append((x,center+.05*math.cos(a),.05*math.sin(a)))
    faces=[tuple(reversed(range(6))),tuple(range(96,102))]
    faces.extend((i*6+j,i*6+(j+1)%6,(i+1)*6+(j+1)%6,(i+1)*6+j) for i in range(16) for j in range(6))
    return mesh_object("Continuous rope",vertices,faces,"d0b990")


texture = bpy.data.images.load(str(palette_path))
texture.pack()
texture.filepath = "//Detail-Palette.png"
atlas = bpy.data.materials.new("Shared matte detail atlas")
atlas.use_nodes = True
shader = atlas.node_tree.nodes["Principled BSDF"]
shader.inputs["Roughness"].default_value = .88
shader.inputs["Metallic"].default_value = 0
shader.inputs["Specular IOR Level"].default_value = .15
node = atlas.node_tree.nodes.new("ShaderNodeTexImage")
node.image = texture
node.interpolation = "Closest"
atlas.node_tree.links.new(node.outputs["Color"],shader.inputs["Base Color"])
masters = []
report = []
for index,(master,entries) in enumerate(data["masters"].items()):
    objects = []
    for entry in entries:
        if master == "Skiff" and entry["name"] in {"Hull preview","Interior preview"}:continue
        if master == "CafeAwning" and entry["name"] == "Canvas":continue
        if master == "RopeRail" and entry["name"] == "Rope":continue
        objects.append(primitive(entry))
    if master == "Skiff":objects.append(boat_hull())
    if master == "CafeAwning":objects.extend(canvas_strip(i) for i in range(10))
    if master == "RopeRail":objects.extend(rope(y) for y in (1.13,2.22))
    for selected in bpy.context.selected_objects:selected.select_set(False)
    for obj in objects:obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = master
    bpy.context.scene.cursor.location = (0,0,0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    mesh = obj.data
    mesh.name = master
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert not any(edge.is_boundary for edge in bm.edges),master
    bm.to_mesh(mesh);bm.free()
    uv = mesh.uv_layers.get("DetailPalette") or mesh.uv_layers.new(name="DetailPalette")
    face_colors = [mesh.materials[p.material_index].name.removeprefix("Color ") for p in mesh.polygons]
    mesh.uv_layers.active = uv
    for polygon,color in zip(mesh.polygons,face_colors):
        tile=colors.index(color)
        for loop in polygon.loop_indices:
            uv.data[loop].uv = ((tile%8+.5)/8,(tile//8+.5)/8)
        polygon.material_index=0
    for layer in list(mesh.uv_layers):
        if layer != uv:mesh.uv_layers.remove(layer)
    mesh.materials.clear();mesh.materials.append(atlas)
    # Export actual metres; one source stud is 0.28 m.
    for vertex in mesh.vertices:vertex.co *= .28
    obj.location = ((index%4)*9*.28,(index//4)*11*.28,0)
    obj["detail_master"] = master
    obj["front"] = "Blender -Y / Roblox +Z"
    mesh.calc_loop_triangles()
    assert 0 < len(mesh.loop_triangles) < 20000,master
    low = Vector(tuple(min(v.co[k] for v in mesh.vertices) for k in range(3)))
    high = Vector(tuple(max(v.co[k] for v in mesh.vertices) for k in range(3)))
    report.append(dict(name=master,triangles=len(mesh.loop_triangles),size_metres=list(high-low),
                       min_metres=list(low),max_metres=list(high),origin_metres=list(obj.location),
                       material="Shared matte detail atlas",texture="Detail-Palette.png"))
    masters.append(obj)

for selected in bpy.context.selected_objects:selected.select_set(False)
for obj in masters:obj.select_set(True)
bpy.context.view_layer.objects.active = masters[0]
export = OUT / "District-Details.glb"
bpy.ops.export_scene.gltf(filepath=str(export),export_format="GLB",use_selection=True,
                          export_apply=True,export_animations=False,export_yup=True)
assert export.stat().st_size > 1000
(OUT / "mesh-validation.json").write_text(json.dumps(dict(meshes=report,mesh_count=8,materials=1,textures=1,
    placement_count=len(data["placements"]),asymmetry="Bench back is Blender +Y / Roblox -Z; boat bow is Blender -Y / Roblox +Z",
    export="District-Details.glb"),indent=2)+"\n",encoding="utf8")

# A separate review scene uses linked meshes and does not add helpers to the export.
review=bpy.data.scenes.new("Detail kit review")
bpy.context.window.scene=review
for obj in masters:review.collection.objects.link(obj)
review.render.engine="BLENDER_EEVEE"
review.world=bpy.data.worlds.new("Warm review sky");review.world.use_nodes=True
review.world.node_tree.nodes["Background"].inputs["Color"].default_value=(.72,.78,.76,1)
review.world.node_tree.nodes["Background"].inputs["Strength"].default_value=.65
paper=material("e2d8bf");paper.use_nodes=True
paper.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=paper.diffuse_color
paper.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value=1
for index,obj in enumerate(masters):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(obj.location.x,obj.location.y,-.08))
    tile=bpy.context.object;tile.name="Review plinth";tile.scale=(2.35,2.7,.12);tile.data.materials.append(paper)
    curve=bpy.data.curves.new("Label","FONT");curve.body=obj.name;curve.size=.15;curve.align_x="CENTER"
    label=bpy.data.objects.new("Label "+obj.name,curve);review.collection.objects.link(label)
    label.location=(obj.location.x,obj.location.y-1.18,.01)
    ink=material("536b62");ink.use_nodes=True
    ink.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=ink.diffuse_color
    curve.materials.append(ink)
sun_data=bpy.data.lights.new("Soft afternoon","SUN");sun_data.energy=2;sun_data.angle=.45
sun=bpy.data.objects.new("Soft afternoon",sun_data);review.collection.objects.link(sun);sun.rotation_euler=(.5,-.3,-.5)
camera_data=bpy.data.cameras.new("Review camera");camera=bpy.data.objects.new("Review camera",camera_data)
review.collection.objects.link(camera);review.camera=camera
target=Vector((3.78,1.54,.35));camera.location=target+Vector((1,-8,11))
camera.rotation_euler=(target-camera.location).to_track_quat("-Z","Y").to_euler()
camera_data.type="ORTHO";camera_data.ortho_scale=11.5
review.render.resolution_x=1600;review.render.resolution_y=1050;review.render.resolution_percentage=100
review.view_settings.view_transform="AgX"
review.render.filepath=str(OUT/"Detail-Kit.png")
bpy.ops.render.render(write_still=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"District-Details.blend"),compress=True,check_existing=False)
print("PASS: 8 watertight shared meshes, one atlas, GLB ready; no upload performed")
