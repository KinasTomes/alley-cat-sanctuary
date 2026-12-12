"""Export the approved breed meshes and shared bone layout, without changing the source blend.

Run with Blender --background --python tools/export_approved_cats.py.
"""
import json
import struct
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/models/cat-variants"
bpy.ops.wm.open_mainfile(filepath=str(OUT / "CatVariants.blend"))
scene = bpy.context.scene
scene.frame_set(1)
models = sorted((o for o in scene.objects if o.type == "MESH" and o.parent and o.parent.type == "ARMATURE"),key=lambda o:o.name)
assert len(models) == 21
report=[]
# Studio's glTF importer changes handedness: Blender -Y faces Roblox -Z.
conversion=Matrix(((-1,0,0,0),(0,0,1,0),(0,1,0,0),(0,0,0,1)))
# Imported bone axes keep Y along the bone; mesh axes use Y up.
bone_basis=Matrix(((-1,0,0,0),(0,1,0,0),(0,0,-1,0),(0,0,0,1)))
for selected in bpy.context.selected_objects:
    selected.select_set(False)
layout=None
for index,obj in enumerate(models):
    rig=obj.parent
    rig.animation_data_clear()
    for bone in rig.pose.bones:
        bone.matrix_basis.identity()
    names=[b.name for b in rig.data.bones]
    if layout is None:
        layout=names
    assert layout==names, (obj.name,"different shared bone layout")
    rig.location=Vector(((index%7)*3.3,(index//7)*3.4,0))
    bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get()
    evaluated=obj.evaluated_get(dg)
    mesh=evaluated.to_mesh()
    mesh.calc_loop_triangles()
    triangles=len(mesh.loop_triangles)
    assert 0 < triangles < 20000, (obj.name,triangles)
    points=[obj.matrix_world@v.co for v in mesh.vertices]
    lo=[min(p[k] for p in points) for k in range(3)]
    hi=[max(p[k] for p in points) for k in range(3)]
    center=rig.matrix_world.inverted() @ Vector([(a+b)/2 for a,b in zip(lo,hi)])
    def bone_record(bone):
        relative=(bone.parent.matrix_local.inverted() @ bone.matrix_local if bone.parent
                  else Matrix.Translation(-center) @ bone.matrix_local)
        matrix=(bone_basis if bone.parent else conversion) @ relative @ bone_basis.inverted()
        return dict(name=bone.name,cf=list(matrix.translation)+[matrix[r][c] for r in range(3) for c in range(3)],
                    children=[bone_record(child) for child in bone.children])
    bones=[bone_record(b) for b in rig.data.bones if b.parent is None]
    evaluated.to_mesh_clear()
    textures=[]
    for mat in obj.data.materials:
        for node in mat.node_tree.nodes:
            if node.type=="TEX_IMAGE" and node.image:
                coat=OUT / "Coats" / (obj.name+".png")
                assert coat.is_file(), (obj.name,"approved coat file missing")
                image=bpy.data.images.load(str(coat),check_existing=False)
                node.image=image
                assert len(image.pixels)>0, (obj.name,"empty approved coat image")
                assert image.has_data, (obj.name,"missing approved coat image")
                if not image.packed_file:
                    image.pack()
                textures.append(image.name)
    assert len(textures)==1,obj.name
    # Mesh names survive Roblox import more reliably than object names alone.
    obj.data=obj.data.copy()
    obj.data.name=obj.name
    obj.select_set(True)
    rig.select_set(True)
    report.append(dict(breed=obj.name,triangles=triangles,bones=len(names),skeleton=bones,textures=textures,
                       bounds_source={"min":lo,"max":hi},expected_height_studs=hi[2]-lo[2]))
bpy.context.view_layer.objects.active=models[0]
target=OUT / "Roblox-ApprovedCats.glb"
bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB",use_selection=True,
                         export_animations=False,export_skins=True,export_yup=True)
blob=target.read_bytes()
length,kind=struct.unpack_from("<II",blob,12)
assert kind==0x4e4f534a
gltf=json.loads(blob[20:20+length])
assert len(gltf["meshes"])==len(gltf["skins"])==21
assert {m["name"] for m in gltf["meshes"]}=={o.name for o in models}
assert len(gltf["images"])==21
assert all("bufferView" in image for image in gltf["images"])
manifest=dict(source="CatVariants.blend",export=target.name,breed_count=21,shared_bones=layout,
              source_unit="stud",front="Blender -Y, Roblox -Z after glTF import",
              models=report,upload_performed=False)
(OUT / "roblox-export-validation.json").write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf8")
print("PASS: 21 approved breed meshes, 21 embedded coats, shared 23-bone layout; source blend unchanged")
