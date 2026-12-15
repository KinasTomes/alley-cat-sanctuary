"""Export the existing approved winged model, preserving the source .blend."""
import json,struct
from pathlib import Path
import bpy
from mathutils import Matrix,Vector

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"art/models/winged-chimera"
bpy.ops.wm.open_mainfile(filepath=str(OUT/"WingedChimera.blend"))
scene=bpy.context.scene
scene.frame_set(1)
obj=bpy.data.objects["WingedChimera"]
rig=obj.parent
rig.animation_data_clear()
for b in rig.pose.bones:b.matrix_basis.identity()
rig.location=Vector((0,0,0))
bpy.context.view_layer.update()
dg=bpy.context.evaluated_depsgraph_get()
ev=obj.evaluated_get(dg)
mesh=ev.to_mesh()
mesh.calc_loop_triangles()
points=[obj.matrix_world@v.co for v in mesh.vertices]
lo=[min(p[i] for p in points) for i in range(3)]
hi=[max(p[i] for p in points) for i in range(3)]
triangles=len(mesh.loop_triangles)
assert triangles<20000,triangles
center=rig.matrix_world.inverted()@Vector([(a+b)/2 for a,b in zip(lo,hi)])
conversion=Matrix(((-1,0,0,0),(0,0,1,0),(0,1,0,0),(0,0,0,1)))
basis=Matrix(((-1,0,0,0),(0,1,0,0),(0,0,-1,0),(0,0,0,1)))
def bone_record(b):
    relative=b.parent.matrix_local.inverted()@b.matrix_local if b.parent else Matrix.Translation(-center)@b.matrix_local
    m=(basis if b.parent else conversion)@relative@basis.inverted()
    return dict(name=b.name,cf=list(m.translation)+[m[r][c] for r in range(3) for c in range(3)],
                children=[bone_record(c) for c in b.children])
bones=[bone_record(b) for b in rig.data.bones if not b.parent]
ev.to_mesh_clear()
for m in obj.data.materials:
    for node in m.node_tree.nodes:
        if node.type=="TEX_IMAGE":
            node.image=bpy.data.images.load(str(OUT/"WingedChimera-Coat.png"),check_existing=False)
            node.image.pack()
for o in bpy.context.selected_objects:o.select_set(False)
obj.data=obj.data.copy()
obj.name=obj.data.name="Chimera"
obj.select_set(True);rig.select_set(True)
bpy.context.view_layer.objects.active=obj
target=OUT/"Roblox-WingedChimera.glb"
bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB",use_selection=True,
                         export_animations=False,export_skins=True,export_yup=True)
blob=target.read_bytes()
length,kind=struct.unpack_from("<II",blob,12)
gltf=json.loads(blob[20:20+length])
assert len(gltf["meshes"])==len(gltf["skins"])==1
report=dict(breed="Chimera",source="WingedChimera.blend",triangles=triangles,bones=len(rig.data.bones),
            skeleton=bones,bounds_source=dict(min=lo,max=hi),expected_height_studs=hi[2]-lo[2])
(OUT/"roblox-export-validation.json").write_text(json.dumps(report,indent=2)+"\n")
print(json.dumps(dict(triangles=triangles,bones=len(rig.data.bones),height=hi[2]-lo[2],bytes=len(blob))))
