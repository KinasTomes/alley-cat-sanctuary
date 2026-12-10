"""Build the shared map component library from existing Roblox parts and missing modules.
Run with Blender --background --python tools/build_map_components.py.
"""
import csv
import json
import math
import struct
import zlib
from pathlib import Path
import xml.etree.ElementTree as ET

import bpy
import bmesh
from mathutils import Matrix, Vector

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"art/maps/components-v1"
(OUT/"Models").mkdir(parents=True,exist_ok=True)
SOURCE_PATHS=("assets/AlleyDistrict.rbxmx","assets/DistrictScenery.rbxmx")
NODES=[]
for filename in SOURCE_PATHS:
    for item in ET.parse(ROOT/filename).iter("Item"):
        if item.get("class") in ("Part","WedgePart"):
            props=item.find("Properties")
            frame=props.find('CoordinateFrame[@name="CFrame"]')
            size=props.find('Vector3[@name="size"]')
            if frame is not None and size is not None:
                NODES.append(dict(name=props.findtext('string[@name="Name"]'),file=filename,
                    pos=tuple(float(frame.findtext(k)) for k in "XYZ"),
                    size=tuple(float(size.findtext(k)) for k in "XYZ"),
                    rotation=Matrix([[float(frame.findtext(f"R{r}{c}")) for c in range(3)] for r in range(3)]),
                    color=f'{int(props.findtext("Color3uint8",default="4286611584"))&0xffffff:06x}',
                    shape=props.findtext('token[@name="shape"]',default="1"),
                    wedge=item.get("class")=="WedgePart"))
def find(name):
    return next(n for n in NODES if n["name"]==name)

PALETTE=set()
class Geometry:
    def __init__(self):
        self.v=[]; self.f=[]; self.colors=[]
        self.native=[]
    def mesh(self,vertices,faces,color,primitive=None):
        start=len(self.v)
        self.v.extend(Vector(p) for p in vertices)
        self.f.extend(tuple(start+i for i in f) for f in faces)
        self.colors.extend([color]*len(faces))
        PALETTE.add(color)
        self.native.append(primitive or dict(shape="mesh",vertices=[list(v) for v in vertices],faces=faces,color=color))
    def primitive(self,shape,pos,size,color,rotation):
        transform=Matrix.Translation(Vector(pos))@(rotation.to_4x4() if rotation else Matrix.Identity(4))
        return dict(shape=shape,matrix=[list(r) for r in transform@Matrix.Diagonal((*size,1))],color=color)
    def box(self,pos,size,color,rotation=None):
        verts=[Vector((x*size[0]/2,y*size[1]/2,z*size[2]/2)) for x,y,z in
               ((-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1))]
        verts=[(rotation@v if rotation else v)+Vector(pos) for v in verts]
        self.mesh(verts,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],color,self.primitive("block",pos,size,color,rotation))
    def sphere(self,pos,size,color,rotation=None):
        vs=[]
        sides,rings=16,9
        for j in range(1,rings):
            phi=-math.pi/2+math.pi*j/rings
            for i in range(sides):
                t=2*math.pi*i/sides
                vs.append(Vector((size[0]*math.cos(phi)*math.cos(t)/2,size[1]*math.sin(phi)/2,size[2]*math.cos(phi)*math.sin(t)/2)))
        fs=[]
        for j in range(rings-2):
            for i in range(sides):
                k=(i+1)%sides
                fs.append((j*sides+i,j*sides+k,(j+1)*sides+k,(j+1)*sides+i))
        low,high=len(vs),len(vs)+1
        vs.extend((Vector((0,-size[1]/2,0)),Vector((0,size[1]/2,0))))
        for i in range(sides):
            k=(i+1)%sides
            fs.extend(((low,k,i),(high,(rings-2)*sides+i,(rings-2)*sides+k)))
        self.mesh([(rotation@v if rotation else v)+Vector(pos) for v in vs],fs,color,self.primitive("ball",pos,size,color,rotation))
    def cylinder(self,pos,size,color,rotation=None):
        vs=[]
        for x in (-size[0]/2,size[0]/2):
            for i in range(20):
                t=i*2*math.pi/20
                vs.append(Vector((x,math.cos(t)*size[1]/2,math.sin(t)*size[2]/2)))
        fs=[tuple(reversed(range(20))),tuple(range(20,40))]
        fs.extend((i,(i+1)%20,(i+1)%20+20,i+20) for i in range(20))
        self.mesh([(rotation@v if rotation else v)+Vector(pos) for v in vs],fs,color,self.primitive("cylinder",pos,size,color,rotation))
    def source(self,n):
        if n["wedge"]:
            # Roblox wedge rises toward +Z.
            x,y,z=(v/2 for v in n["size"])
            vs=[(-x,-y,-z),(x,-y,-z),(x,-y,z),(-x,-y,z),(-x,y,z),(x,y,z)]
            self.mesh([n["rotation"]@Vector(v)+Vector(n["pos"]) for v in vs],
                      [(0,3,2,1),(3,4,5,2),(0,1,5,4),(0,4,3),(1,2,5)],n["color"],self.primitive("wedge",n["pos"],n["size"],n["color"],n["rotation"]))
        else:
            op={"0":self.sphere,"2":self.cylinder}.get(n["shape"],self.box)
            op(n["pos"],n["size"],n["color"],n["rotation"])
    def normalize(self):
        low=Vector(tuple(min(v[k] for v in self.v) for k in range(3)))
        high=Vector(tuple(max(v[k] for v in self.v) for k in range(3)))
        size=high-low
        assert min(size)>0
        center=(low+high)/2
        self.native_normalizer=Matrix.Diagonal((1/size.x,1/size.y,1/size.z,1))@Matrix.Translation(Vector((-center.x,-low.y,-center.z)))
        self.v=[Vector(((v.x-center.x)/size.x,(v.y-low.y)/size.y,(v.z-center.z)/size.z)) for v in self.v]
        return self

FAMILIES={}
def family(key,geometry,status,source):
    FAMILIES[key]=dict(geo=geometry.normalize(),status=status,source=source)
def extract(key,names,anchor,radius):
    g=Geometry()
    picked=[n for n in NODES if n["name"] in names and sum((a-b)**2 for a,b in zip(n["pos"],anchor))<radius**2]
    assert picked,key
    for n in picked:g.source(n)
    family(key,g,"reuse",sorted({n["file"]+" :: "+n["name"] for n in picked}))

extract("TREE",{"Tree Trunk","Tree Canopy"},(38,5,-167),9)
extract("PLANTER",{"Terracotta Planter","Plant Canopy"},(61,1,-132),4)
extract("BENCH",{"Bench Seat","Bench Back","Bench Foot"},(51,1,-126),5)
extract("LAMP",{"Lantern Post","Lantern Cap","Lantern Glass"},(10,4,-38),7)
extract("MARKET",{"Bait Stall","Market Post","Striped Canopy","Bait Stall Sign"},(106,4,-28),9)
extract("SIGN",{"Park Welcome Sign"},(72,4.5,-121),1)
sign=FAMILIES["SIGN"]["geo"]
g=Geometry()
g.mesh([(v.x*6,v.y*2.2+4.8,v.z*.4) for v in sign.v],sign.f,"456a58")
for x in (-2.2,2.2):g.box((x,2.7,0),(.4,5.4,.5),"9b7e5e")
family("SIGN",g,"adapt",["assets/DistrictScenery.rbxmx :: Park Welcome Sign"])
extract("WINDOW",{"Window Frame","Window Pane","Window Mullion"},(-13,7.7,-39.64),2.5)
extract("CAT_TREE",{"Base","Post","Lower Perch","Upper Perch"},(0,2,12),25)
# Pick Cat Tree explicitly from Plot 1, avoiding similarly named parts from neighboring plots.
root=ET.parse(ROOT/"assets/AlleyDistrict.rbxmx").getroot()
def named(parent,name):
    return next(e for e in parent.findall("Item") if e.findtext('Properties/string[@name="Name"]')==name)
plot=named(named(root.find("Item"),"Plots"),"Plot 1")
tree=named(plot,"Cat Tree")
tree_names={e.findtext('Properties/string[@name="Name"]') for e in tree.findall("Item")}
g=Geometry()
for n in NODES:
    if n["name"] in tree_names and abs(n["pos"][0])<18 and -18<n["pos"][2]<18 and n["file"]==SOURCE_PATHS[0]:
        g.source(n)
family("CAT_TREE",g,"reuse",["assets/AlleyDistrict.rbxmx :: Plots/Plot 1/Cat Tree"])
g=Geometry()
for x in (-6.4,6.4):g.box((x,4.7,0),(1.2,9.4,12.8),"bba17b")
g.box((0,4.7,-6),(12,9.4,1.2),"ac926e")
for x in (-4.4,4.4):g.box((x,4.7,6),(4,9.4,1.2),"c3a77c")
g.box((0,8,6),(5,2.8,1.2),"c3a77c")
g.box((0,9.9,0),(14,1.0,14),"ad7967")
g.box((0,.35,0),(13.8,.7,13.8),"8c9d8b")
g.box((0,1,3.2),(5.5,.6,4.8),"d2b58e")
family("PET_HOME",g,"adapt",["assets/AlleyDistrict.rbxmx :: Cardboard Shelter / Villa Roof / Villa Porch"])
extract("BOX",{"Cardboard Pile","Small Box"},(-13,2,2),4)
extract("CHEST",{"Hidden Chest"},(228,1,-138.5),2)
g=Geometry()
g.box((0,1.3,0),(4,2.6,3),"88634c")
g.box((0,2.75,0),(4.15,.5,3.12),"ac8968")
for x in (-1.35,1.35):
    g.box((x,1.37,1.53),(.22,2.74,.1),"c9b17c")
    g.box((x,3.03,0),(.22,.08,3.12),"c9b17c")
g.box((0,2,1.59),(.48,.62,.15),"d1ba7e")
family("CHEST",g,"adapt",["assets/AlleyDistrict.rbxmx :: Hidden Chest"])
extract("BOAT",{"Fishing Skiff Hull","Fishing Skiff Gunwale","Oar"},(368,.6,-143),6)

g=Geometry()
g.box((0,.5,0),(12,1,8),"8a6b53")
for i in range(8):
    g.box((-5.2+i*1.48,1.06,0),(1.39,.16,8),"b9936d" if i%2 else "c9a67c")
family("DECK",g,"adapt",["assets/AlleyDistrict.rbxmx :: Pier Deck","assets/DistrictScenery.rbxmx :: Dock Seam"])

g=Geometry()
for x in (-4,0,4):
    g.box((x,1.5,0),(.40,3,.45),"69574c")
    g.sphere((x,3.06,0),(.62,.62,.62),"a59176")
g.box((0,2.7,0),(8,.4,.5),"c5ae92")
g.box((0,.9,0),(8,.23,.35),"a58a6a")
family("RAIL",g,"adapt",["assets/DistrictScenery.rbxmx :: Roof parapet / Parapet finial"])

g=Geometry()
g.box((0,8,0),(32,16,24),"c69a7f")
for x in (-15.6,15.6):g.box((x,8,0),(.8,16,24),"a97963")
g.box((0,.45,0),(33,.9,25),"7b8175")
g.box((0,15.5,0),(33,1,25),"e8d9bb")
g.mesh([(-17,16,-13),(17,16,-13),(-17,16,13),(17,16,13),(-17,24,0),(17,24,0)],
       [(0,1,5,4),(4,5,3,2),(0,4,2),(1,3,5),(0,2,3,1)],"8d6761")
g.box((0,3,12.70),(5.7,6,.35),"66574f")
g.box((0,.55,14),(7,1.1,3),"b5ae9c")
g.box((9,23,-3),(3,6,3),"a87e69")
family("HOUSE",g,"new shell / reused facade pattern",["tools/build_art.py :: Street Facade / Window Frame / Window Pane / Cornice"])

g=Geometry()
for x in (-8,8):
    for z in (-7,7):g.box((x,5,z),(.7,10,.7),"6e6555")
g.box((0,9,0),(18,.5,16),"e4d4af")
g.mesh([(-9,9,-8),(9,9,-8),(-9,9,8),(9,9,8),(0,12,0)],
       [(0,1,4),(1,3,4),(3,2,4),(2,0,4),(0,2,3,1)],"668d83")
g.box((0,.2,0),(18,.4,16),"d1c2a0")
family("PAVILION",g,"new",[])

g=Geometry()
for x in (-6,6):
    g.box((x,5.3,0),(2,10.6,3),"b69073")
    g.box((x,10.9,0),(2.6,.6,3.6),"d9c5a3")
g.box((0,11.6,0),(14,1.2,3.2),"6b8379")
g.box((0,9.3,.75),(8.9,2,.35),"405f59")
family("GATE",g,"new / shared post vocabulary",[])

g=Geometry()
g.box((0,.1,0),(1,.2,1),"9ca78a")
family("SURFACE",g,"native primitive",[])

g=Geometry()
rings=[(.0,.35),(.06,.46),(.24,.50),(.85,.50),(1,.44),(.84,.37),(.25,.32)]
vs=[]
for y,r in rings:
    vs.extend((r*math.cos(i*math.pi/16),y,r*math.sin(i*math.pi/16)) for i in range(32))
fs=[]
for j in range(len(rings)-1):
    for i in range(32):
        k=(i+1)%32
        fs.append((j*32+i,j*32+k,(j+1)*32+k,(j+1)*32+i))
fs.extend((tuple(reversed(range(32))),tuple((len(rings)-1)*32+i for i in range(32))))
g.mesh(vs,fs,"c99a79")
family("BOWL",g,"refined source shape",["assets/AlleyDistrict.rbxmx :: Lure Bowl / Food Bowl"])

g=Geometry()
g.box((0,.5,0),(6,1,5),"b97971")
g.box((0,.88,0),(5.4,.24,4.4),"ddc5ae")
family("CUSHION",g,"new",[])

g=Geometry()
for i in range(9):
    g.box((0,(i+1)*4/18,-9+(i+.5)*2),(10,(i+1)*4/9,2),"bdc0ad")
family("STAIRS",g,"new",[])

g=Geometry()
g.box((0,2.7,0),(5.4,5.4,5.4),"8e9b97")
g.box((0,.3,0),(6,.6,6),"627a77")
g.box((0,5.8,0),(6,.4,6),"c1c4af")
for y in (1.6,2.4,3.2,4,4.8):
    g.box((0,y,2.76),(4.3,.22,.2),"526568")
family("VENT",g,"new",[])

g=Geometry()
g.box((-3,4.6,0),(14,6.4,9.4),"799a8e")
for x in (-9,-5,-1,3):
    g.box((x,4.7,4.76),(.25,6,.22),"d1b891")
g.box((7.8,4.3,0),(6.4,6,9),"d6af80")
g.box((8.9,5.9,4.55),(3.4,2.1,.2),"678e91")
g.box((10.8,5.8,0),(.2,2.5,6.8),"678e91")
g.box((0,1.9,0),(22,1.4,8.5),"5b6966")
g.box((11.3,2.8,0),(.6,.6,10),"c5bd9e")
for x in (-6.7,7.0):
    for z in (-4.6,4.6):
        turn=Matrix.Rotation(math.pi/2,3,"Y")
        g.cylinder((x,1.7,z),(1.0,3.4,3.4),"394a4b",turn)
        g.cylinder((x,1.7,z+(.53 if z>0 else -.53)),(.12,1.6,1.6),"c4c1ad",turn)
for z in (-3,3):g.box((11.63,4,z),(.16,.8,1.3),"f1dba1")
family("TRUCK",g,"new",[])

g=Geometry()
n=64
vs=[]
for y in (0,.2):
    for r in (12.8,14):
        vs.extend((r*math.cos(i*2*math.pi/n),y,r*math.sin(i*2*math.pi/n)) for i in range(n))
fs=[]
for i in range(n):
    k=(i+1)%n
    fs.extend(((i,k,n+k,n+i),(2*n+i,3*n+i,3*n+k,2*n+k),(i,2*n+i,2*n+k,k),
               (n+i,n+k,3*n+k,3*n+i)))
g.mesh(vs,fs,"a49ab8")
family("EVENT_RING",g,"new",[])

ALIASES={
 "B01":"HOUSE","B02":"HOUSE","B03":"HOUSE","B04":"PET_HOME","B05":"PAVILION","B06":"HOUSE",
 "P01":"SURFACE","T01":"TREE","T02":"PLANTER","T03":"PLANTER","S01":"MARKET","S02":"MARKET",
 "S03":"SIGN","S04":"SIGN","S05":"GATE","F01":"BENCH","F02":"LAMP","F03":"TABLE",
 "F04":"BOX","F05":"BOWL","F06":"BOWL","F07":"CAT_TREE","F08":"CUSHION","F09":"THRONE",
 "D01":"DECK","D02":"RAIL","D03":"STAIRS","D04":"BRIDGE","R01":"DECK","R02":"VENT",
 "E01":"TRUCK","E02":"BOX","E03":"EVENT_RING","E04":"CHEST","E05":"BOAT","H01":"SURFACE",
}
# Assembly recipes use their masters, retaining mesh links in the .blend file.
RECIPES={
 "TOWNHOUSE":[("HOUSE",(0,0,0),(32,24,24))]+
             [("WINDOW",(x,y,12.4),(4.5,4.7,.6)) for x,y in ((-10,3.4),(10,3.4),(-10,9.1),(0,9.1),(10,9.1))],
 "CAFE":[("HOUSE",(0,0,0),(44,18,32))]+[("WINDOW",(x,2.4,16.4),(11,5.2,.6)) for x in (-12,12)],
 "WAREHOUSE":[("HOUSE",(0,0,0),(66,22,34)),("VENT",(0,0,17.4),(15,8,.6))]+
             [("WINDOW",(x,9.0,17.4),(14,3,.6)) for x in (-18,18)],
 "UTILITY":[("HOUSE",(0,0,0),(24,12,16)),("VENT",(6,2,8.4),(5,3,.6))],
 "TABLE":[("CUSHION",(-.0,3.7,0),(4.4,.3,4.4))]+
         [("BENCH",(x,0,z),(2.4,2.5,1.4)) for x,z in ((-3,0),(3,0),(0,-3),(0,3))]+[("SURFACE",(0,0,0),(1,3.6,1))],
 "THRONE":[("CUSHION",(0,.7,0),(6,1.5,4.5)),("BENCH",(0,0,-1.2),(7,5,2.8))],
 "BRIDGE":[("DECK",(0,0,0),(12,1,28)),("RAIL",(-5.6,1,0),(22,3,1)),("RAIL",(5.6,1,0),(22,3,1))],
 "LEADERBOARD":[("SIGN",(x,0,0),(9.7,14,4)) for x in (-10,0,10)],
}

# Canonical data is in Roblox XYZ; Blender uses X, -Z, Y.
new_scene=bpy.data.scenes.new("Components 1-to-1")
bpy.context.window.scene=new_scene
for other in list(bpy.data.scenes):
    if other!=new_scene:bpy.data.scenes.remove(other)
new_scene.unit_settings.system="NONE"
new_scene.render.engine="BLENDER_EEVEE"
new_scene.render.fps=24

COLORS=sorted(PALETTE)
assert len(COLORS)<=256
def chunk(tag,data):
    return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data))
pixels=bytearray()
for y in range(511,-1,-1):
    pixels.append(0)
    for x in range(512):
        i=y//32*16+x//32
        color=COLORS[i] if i<len(COLORS) else "bfb39c"
        factor=.94+.06*(y%32)/31
        pixels.extend(round(int(color[k:k+2],16)*factor) for k in (0,2,4))
atlas=OUT/"Shared-Palette.png"
atlas.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",512,512,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(pixels,9))+chunk(b"IEND",b""))
mat=bpy.data.materials.new("Shared district palette")
mat.use_nodes=True
image=bpy.data.images.load(str(atlas))
image.pack()
image.filepath="//Shared-Palette.png"
image.packed_files[0].filepath=image.filepath
node=mat.node_tree.nodes.new("ShaderNodeTexImage"); node.image=image
shader=mat.node_tree.nodes["Principled BSDF"]
shader.inputs["Roughness"].default_value=.69
mat.node_tree.links.new(node.outputs["Color"],shader.inputs["Base Color"])
MESHES={}
for name,info in FAMILIES.items():
    geo=info["geo"]
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([(v.x,-v.z,v.y) for v in geo.v],[],geo.f)
    assert not mesh.validate(),name
    mesh.materials.append(mat)
    uv=mesh.uv_layers.new(name="Palette")
    for polygon,color in zip(mesh.polygons,geo.colors):
        tile=COLORS.index(color); col,row=tile%16,tile//16
        for i,loop in enumerate(polygon.loop_indices):
            angle=2*math.pi*i/len(polygon.loop_indices)
            uv.data[loop].uv=((col*32+16+10*math.cos(angle))/512,(row*32+16+10*math.sin(angle))/512)
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free()
    mesh.update()
    MESHES[name]=mesh

schedule=list(csv.DictReader((ROOT/"art/maps/design-v1/asset-schedule.csv").open(encoding="utf-8-sig")))
assert set(ALIASES)=={r["Asset ID"] for r in schedule}
manifest={"units":"stud","model_front":"+Z Roblox; -Y Blender","pivot":"footprint center at ground",
          "master_count":len(FAMILIES),"masters":{name:{k:v for k,v in info.items() if k!="geo"} for name,info in FAMILIES.items()},
          "components":[]}
LABELS={
 "B01":"Townhouse","B02":"Cat Cafe","B03":"Harbor Warehouse","B04":"Sanctuary Home","B05":"Park Pavilion","B06":"Roof Utility",
 "P01":"Sanctuary Plot","T01":"Round Tree","T02":"Planter","T03":"Hedge","S01":"Bait Stall","S02":"Trade Kiosk","S03":"Wayfinding Sign",
 "S04":"Leaderboards","S05":"Zone Gate","F01":"Park Bench","F02":"Street Lantern","F03":"Cafe Table Set","F04":"Scrap Cartons",
 "F05":"Lure Bowl","F06":"Food Bowl","F07":"Cat Tree","F08":"Cat Bed","F09":"Royal Seat","D01":"Timber Deck","D02":"Railing",
 "D03":"Stairs","D04":"Footbridge","R01":"Roof Deck","R02":"Vent","E01":"Fish Truck","E02":"Fish Crate","E03":"Event Ring",
 "E04":"Hidden Chest","E05":"Fishing Skiff","H01":"Crew Lawn",
}

def make_piece(name,master,position,size,collection):
    obj=bpy.data.objects.new(name,MESHES[master])
    collection.objects.link(obj)
    x,y,z=position; w,h,d=size
    obj.location=(x,-z,y);obj.scale=(w,d,h)
    obj["master"]=master
    return obj

def bounds(objects):
    coords=[ob.matrix_world@Vector(p) for ob in objects for p in ob.bound_box]
    return Vector(tuple(min(p[k] for p in coords) for k in range(3))),Vector(tuple(max(p[k] for p in coords) for k in range(3)))

COMPONENTS=[]
native_components={}
for index,row in enumerate(schedule):
    code=row["Asset ID"]; master=ALIASES[code]
    w,d,h=(float(row[k]) for k in ("W X (stud)","D Z (stud)","H Y (stud)"))
    coll=bpy.data.collections.new(code+" "+LABELS[code]);new_scene.collection.children.link(coll)
    recipe={"S04":"LEADERBOARD","B01":"TOWNHOUSE","B02":"CAFE","B03":"WAREHOUSE","B06":"UTILITY"}.get(code,master)
    if recipe in RECIPES:
        objects=[make_piece(code+f"_{i}",family,pos,size,coll) for i,(family,pos,size) in enumerate(RECIPES[recipe])]
        if recipe=="BRIDGE":
            for obj in objects[1:]:
                obj.rotation_euler.z=math.pi/2
        bpy.context.view_layer.update()
        lo,hi=bounds(objects);size=hi-lo; center=(lo+hi)/2; center.z=lo.z
        factor=Vector((w/size.x,d/size.y,h/size.z))
        for obj in objects:
            obj.location=(obj.location-center)*factor
            obj.scale=Vector(obj.scale)*factor
    else:
        objects=[make_piece(code,master,(0,0,0),(w,h,d),coll)]
    bpy.context.view_layer.update()
    lo,hi=bounds(objects)
    assert (lo-Vector((-w/2,-d/2,0))).length<.01,(code,lo)
    assert (hi-Vector((w/2,d/2,h))).length<.01,(code,hi)
    for selected in bpy.context.selected_objects:selected.select_set(False)
    for obj in objects:obj.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    target=OUT/"Models"/f"{code}-{LABELS[code].replace(' ','-')}.fbx"
    # FBX 5.3 duplicates need single-user mesh data to preserve material slots.
    shared={obj:obj.data for obj in objects}
    for obj in objects:obj.data=obj.data.copy()
    result=bpy.ops.export_scene.fbx(filepath=str(target),check_existing=False,use_selection=True,object_types={'MESH'},
        axis_forward="Z",axis_up="Y",apply_scale_options="FBX_SCALE_UNITS",bake_anim=False,path_mode="COPY",embed_textures=True)
    for obj,mesh in shared.items():
        temporary=obj.data;obj.data=mesh;bpy.data.meshes.remove(temporary)
    assert "FINISHED" in result and target.stat().st_size>1000
    masters=sorted({o["master"] for o in objects})
    record=dict(code=code,name=row["Tên model"],label=LABELS[code],masters=masters,
                size_x=w,size_y=h,size_z=d,model=str(target.relative_to(OUT)),maps=row["Số lượng theo sheet"],
                notes=row["Ghi chú dựng"],reuse_of=master if master in FAMILIES else recipe)
    manifest["components"].append(record)
    COMPONENTS.append((record,objects))
    conversion=Matrix(((1,0,0,0),(0,0,1,0),(0,-1,0,0),(0,0,0,1)))
    native_components[code]=[]
    for obj in objects:
        family_name=obj["master"]
        geo=FAMILIES[family_name]["geo"]
        transform=conversion@obj.matrix_world@conversion.inverted()@geo.native_normalizer
        for primitive in geo.native:
            piece=dict(primitive,master=family_name)
            if piece["shape"]=="mesh":
                piece["vertices"]=[list(transform@Vector(v)) for v in piece["vertices"]]
            else:
                piece["matrix"]=[list(r) for r in transform@Matrix(piece["matrix"])]
            native_components[code].append(piece)
    for obj in objects:
        obj.select_set(False)
        obj.location.x+=(index%6)*100
        obj.location.y-=(index//6)*100
    print(code,masters,flush=True)

bpy.context.view_layer.update()
# The review scenes use linked copies, uniformly scaled for readability.
def rgb(h):
    return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def simple_mat(name,color):
    material=bpy.data.materials.new(name);material.diffuse_color=(*rgb(color),1)
    material.use_nodes=True
    material.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(*rgb(color),1)
    material.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value=.86
    return material
ink=simple_mat("Labels","29423e")
label_nodes=ink.node_tree.nodes
emission=label_nodes.new("ShaderNodeEmission")
emission.inputs["Color"].default_value=(.035,.075,.065,1)
ink.node_tree.links.new(emission.outputs["Emission"],label_nodes["Material Output"].inputs["Surface"])
paper=simple_mat("Backdrop","dadbc9")
for page in range(4):
    preview=bpy.data.scenes.new(f"Review {page+1}")
    preview.render.engine="BLENDER_EEVEE"
    preview.world=bpy.data.worlds.new(f"Review world {page+1}")
    preview.world.use_nodes=True
    preview.world.node_tree.nodes["Background"].inputs["Color"].default_value=(.56,.67,.62,1)
    preview.world.node_tree.nodes["Background"].inputs["Strength"].default_value=.60
    bpy.context.window.scene=preview
    camera_data=bpy.data.cameras.new("Review Camera")
    camera=bpy.data.objects.new("Review Camera",camera_data);preview.collection.objects.link(camera)
    target=Vector((0,0,0))
    camera.location=(10,-17,15);camera.rotation_euler=(target-camera.location).to_track_quat("-Z","Y").to_euler()
    camera_data.type="ORTHO";camera_data.ortho_scale=16.8;preview.camera=camera
    rotation=camera.rotation_euler.to_quaternion()
    right=rotation@Vector((1,0,0));up=rotation@Vector((0,1,0));toward=rotation@Vector((0,0,1))
    for slot,(rec,objects) in enumerate(COMPONENTS[page*9:page*9+9]):
        offset=right*((slot%3-1)*5.15)+up*((1-slot//3)*3.8)
        lo,hi=bounds(objects);center=(lo+hi)/2
        projected=[obj.matrix_world@Vector(v)-center for obj in objects for v in obj.bound_box]
        projected_w=max(v.dot(right) for v in projected)-min(v.dot(right) for v in projected)
        projected_h=max(v.dot(up) for v in projected)-min(v.dot(up) for v in projected)
        factor=min(4.1/projected_w,2.65/projected_h)
        for obj in objects:
            clone=obj.copy();preview.collection.objects.link(clone)
            clone.location=(obj.location-center)*factor+offset+up*.48
            clone.scale=Vector(obj.scale)*factor
        for line,y in ((rec["code"]+"  "+rec["label"],-1.25),(f'{rec["size_x"]:g} x {rec["size_z"]:g} x {rec["size_y"]:g} stud',-1.58)):
            font=bpy.data.curves.new(line,"FONT")
            font.body=line;font.size=.20 if y>-1.5 else .155;font.align_x="CENTER"
            label=bpy.data.objects.new(line,font);preview.collection.objects.link(label)
            label.visible_shadow=False
            font.materials.append(ink)
            label.rotation_euler=camera.rotation_euler
            label.location=offset+up*y+toward*1.7
    ground_mesh=bpy.data.meshes.new("Review Backdrop")
    ground_mesh.from_pydata([(-30,-30,0),(30,-30,0),(30,30,0),(-30,30,0)],[],[(0,1,2,3)])
    ob=bpy.data.objects.new("Review Backdrop",ground_mesh);preview.collection.objects.link(ob)
    ob.location=-toward*4;ob.rotation_euler=camera.rotation_euler;ground_mesh.materials.append(paper)
    for name,position,energy in (("Key",(-8,-8,16),1900),("Fill",(9,3,12),1300)):
        data=bpy.data.lights.new(name,"AREA");data.energy=energy;data.size=14
        light=bpy.data.objects.new(name,data);preview.collection.objects.link(light)
        light.location=position;light.rotation_euler=(-light.location).to_track_quat("-Z","Y").to_euler()
    preview.render.resolution_x=1800;preview.render.resolution_y=1440;preview.render.resolution_percentage=100
    preview.view_settings.view_transform="AgX"
    preview.render.image_settings.file_format="PNG"
    preview.render.filepath=str(OUT/f"Components-{page+1}.png")
    bpy.ops.render.render(write_still=True)

bpy.context.window.scene=new_scene
new_scene["units"]="1 Blender unit = 1 Roblox stud; mesh front in Blender -Y"
manifest["notes"]=[
 "Review scenes are uniformly scaled display copies. Components 1-to-1 and FBX use the listed stud dimensions.",
 "B01/B02/B03/B06 share HOUSE mesh with different WINDOW/VENT assemblies. Cafe signage and zone paint are pending review.",
 "S01/S02 share MARKET. F05/F06 share BOWL. P01/H01 share SURFACE. D01/R01 share DECK.",
 "T02/T03 share PLANTER. D04 combines DECK and RAIL; S04 combines three SIGN objects.",
 "F09 uses one royal seat composition. Hammock and further tier shells remain optional variants for later review.",
 "These are source components. Collision hulls, LOD and instance placement in the Roblox place are not yet applied."
]
(OUT/"components.json").write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding="utf8")
(OUT/"native-components.json").write_text(json.dumps(native_components,separators=(",",":")),encoding="utf8")
with (OUT/"reuse-map.csv").open("w",encoding="utf-8-sig",newline="") as file:
    writer=csv.writer(file);writer.writerow(["ID","Tên component","Mesh master","X","Z","Y","Dùng ở sheet","File FBX"])
    for rec in manifest["components"]:
        writer.writerow([rec["code"],rec["name"]," + ".join(rec["masters"]),rec["size_x"],rec["size_z"],rec["size_y"],rec["maps"],rec["model"]])
bpy.context.preferences.filepaths.save_version=0
if bpy.context.screen:
    for area in bpy.context.screen.areas:
        if area.type=="VIEW_3D":
            area.spaces.active.region_3d.view_distance=730
            area.spaces.active.region_3d.view_location=(250,-250,10)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"MapComponents.blend"),compress=True,check_existing=False)
cards="".join(f'<section><h2>Bảng {i}</h2><a href="Components-{i}.png"><img src="Components-{i}.png" alt="Bảng component 3D {i}"></a></section>' for i in range(1,5))
rows="".join(f'<tr><td>{r["code"]}</td><td>{r["name"]}</td><td>{" + ".join(r["masters"])}</td><td>{r["size_x"]:g} × {r["size_z"]:g} × {r["size_y"]:g}</td><td><a href="{r["model"]}">FBX</a></td></tr>' for r in manifest["components"])
html='''<!doctype html><html lang="vi"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Map component library</title><style>body{margin:0;background:#e9eadd;color:#29423e;font:16px/1.6 system-ui,sans-serif}main{max-width:1350px;margin:auto;padding:36px 24px}h1{font-size:34px;margin:0}h2{font-size:20px}img{width:100%;height:auto}nav{display:flex;gap:22px;flex-wrap:wrap;margin:20px 0}a{color:#89553d;text-underline-offset:4px}table{border-collapse:collapse;width:100%}td,th{padding:10px;text-align:left;border-bottom:1px solid #b8c4b2}.gallery{display:grid;grid-template-columns:1fr 1fr;gap:24px}.table{overflow-x:auto}@media(max-width:750px){.gallery{grid-template-columns:1fr}}</style>
<main><h1>Map component library</h1>'''+f'<p>{len(FAMILIES)} mesh gốc phục vụ 36 mã component của bộ bản vẽ P01. Những mẫu tương tự dùng chung mesh, thay kích thước hoặc lắp từ các module đã có.</p>'+'''
<nav><a href="MapComponents.blend">Mở thư viện Blender</a><a href="reuse-map.csv">Bảng tái sử dụng CSV</a><a href="components.json">Kích thước và nguồn asset</a></nav>
<p>Ảnh dưới được thu phóng để xem hình dáng. Scene Components 1-to-1 và FBX dùng kích thước stud ghi trên bảng, pivot ở giữa chân model. Mặt trước trong Blender hướng -Y, tương ứng +Z trong Roblox.</p>
<div class="gallery">'''+cards+'</div><h2>Đối chiếu mã bản vẽ</h2><div class="table"><table><thead><tr><th>ID</th><th>Component</th><th>Mesh dùng chung</th><th>X × Z × Y (stud)</th><th>File</th></tr></thead><tbody>'+rows+'''</tbody></table></div>
<p>Đây là bộ component cơ sở để ráp map. Chữ trên biển và bảng xếp hạng sẽ gắn trong Studio. Vỏ nâng cấp Sanctuary, kiểm tra va chạm và LOD cần hoàn thiện khi ráp place.</p></main></html>'''
(OUT/"index.html").write_text(html,encoding="utf8")
print("COMPLETE",len(FAMILIES),"mesh masters",len(COMPONENTS),"component IDs")
