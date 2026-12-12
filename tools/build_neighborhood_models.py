"""Build reusable botanical trees and a tiled roof in an isolated Blender process."""
import json
import math
import random
import struct
import zlib
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT / 'art/maps/neighborhood-v1'
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.unit_settings.system='METRIC'
colors=json.loads((OUT/'palette.json').read_text())


def png_chunk(tag,data):
    return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))


pixels=bytearray()
for y in range(255,-1,-1):
    pixels.append(0)
    for x in range(256):
        i=y//32*8+x//32
        c=colors[i] if i<len(colors) else colors[43]
        pixels.extend(int(c[k:k+2],16) for k in (0,2,4))
atlas_path=OUT/'Botanical-Palette.png'
atlas_path.write_bytes(b'\x89PNG\r\n\x1a\n'+png_chunk(b'IHDR',struct.pack('>IIBBBBB',256,256,8,2,0,0,0))+
                      png_chunk(b'IDAT',zlib.compress(pixels,9))+png_chunk(b'IEND',b''))
texture=bpy.data.images.load(str(OUT/'Botanical-Cutouts.png'));texture.pack();texture.filepath='//Botanical-Cutouts.png'
mat=bpy.data.materials.new('Botanical matte atlas');mat.use_nodes=True
shader=mat.node_tree.nodes['Principled BSDF'];shader.inputs['Roughness'].default_value=.94
shader.inputs['Specular IOR Level'].default_value=.12
image=mat.node_tree.nodes.new('ShaderNodeTexImage');image.image=texture;image.interpolation='Linear'
mat.node_tree.links.new(image.outputs['Color'],shader.inputs['Base Color'])
mat.node_tree.links.new(image.outputs['Alpha'],shader.inputs['Alpha'])
mat.surface_render_method='DITHERED'


class Mesh:
    def __init__(self):self.vertices=[];self.faces=[];self.colors=[];self.custom_uv={}
    def add(self,vertices,faces,color):
        start=len(self.vertices)
        self.vertices.extend(tuple(v) for v in vertices)
        self.faces.extend(tuple(start+i for i in f) for f in faces)
        self.colors.extend(color if isinstance(color,list) else [color]*len(faces))
    def tube(self,points,radii,sides=7):
        points=[Vector(p) for p in points];v=[]
        for i,(p,r) in enumerate(zip(points,radii)):
            axis=(points[min(i+1,len(points)-1)]-points[max(0,i-1)]).normalized()
            right=axis.cross(Vector((0,1,0)))
            if right.length<.01:right=axis.cross(Vector((1,0,0)))
            right.normalize();up=axis.cross(right).normalized()
            for k in range(sides):
                a=2*math.pi*k/sides
                v.append(p+r*(right*math.cos(a)+up*math.sin(a)))
        faces=[tuple(reversed(range(sides))),tuple(range((len(points)-1)*sides,len(points)*sides))]
        for i in range(len(points)-1):
            faces.extend((i*sides+j,i*sides+(j+1)%sides,(i+1)*sides+(j+1)%sides,(i+1)*sides+j) for j in range(sides))
        self.add(v,faces,[2,1]+[1+(i%3) for i in range(len(faces)-2)])
    def leaf(self,center,direction,length,width,color,snow=False,maple=False):
        p=Vector(center);axis=Vector(direction).normalized()
        right=axis.cross(Vector((0,0,1)))
        if right.length<.01:right=Vector((1,0,0))
        right.normalize();up=right.cross(axis).normalized()
        if up.z<0:up=-up
        if maple:
            rim=[(-.34,0),(-.24,-.42),(.02,-.28),(.2,-.62),(.34,-.26),(.72,0),(.34,.26),(.2,.62),(.02,.28),(-.24,.42)]
            v=[p+axis*(u*length)+right*(w*width) for u,w in rim]
            v += [p+up*.026,p-up*.018]
            faces=[(10,i,(i+1)%10) for i in range(10)]+[(11,(i+1)%10,i) for i in range(10)]
            self.add(v,faces,[color]*10+[max(color-1,5)]*10)
        else:
            v=[p-axis*length*.28,p+axis*length*.72,p+right*width+up*.018,p-right*width+up*.018]
            self.add(v,[(0,2,1),(0,1,3),(0,3,2),(1,2,3)],
                     [max(5,color-2),color,24 if snow else color,25 if snow else color])
    def sprig(self,center,direction,length,width,snow,roll):
        p=Vector(center);axis=Vector(direction).normalized()
        right=axis.cross(Vector((0,0,1))).normalized()
        up=right.cross(axis).normalized()
        right=right*math.cos(roll)+up*math.sin(roll)
        normal=axis.cross(right).normalized()
        corners=[p-right*width/2,p+right*width/2,p+axis*length+right*width/2,p+axis*length-right*width/2]
        v=corners+[v+normal*.008 for v in corners]
        start=len(self.vertices)
        self.add(v,[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],-1)
        uvs=[(.251,.501 if snow else .001),(.749,.501 if snow else .001),
             (.749,.999 if snow else .499),(.251,.999 if snow else .499)]
        for i in range(8):self.custom_uv[start+i]=uvs[i%4]
    def box(self,center,size,color):
        p=Vector(center);x,y,z=(s/2 for s in size)
        self.add([p+Vector(v) for v in ((-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z))],
                 [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],color)


def pine(snow=False):
    rng=random.Random(61);mesh=Mesh()
    mesh.tube([(0,0,0),(.08,-.12,3),(-.08,.06,8),(.15,.1,13),(0,0,19.6)],[.45,.31,.23,.14,.025],10)
    for k in range(7):
        a=k*math.tau/7
        mesh.tube([(0,0,.5),(math.cos(a)*.7,math.sin(a)*.7,.13),(math.cos(a)*1.15,math.sin(a)*1.15,.03)],[.18,.11,.01])
    for layer in range(12):
        height=2.1+layer*1.38
        radius=4.6*(1-layer/13)**.95
        for branch in range(5):
            a=branch*math.tau/5+layer*1.19+rng.uniform(-.15,.15)
            direction=Vector((math.cos(a),math.sin(a),0))
            side=Vector((-math.sin(a),math.cos(a),0))
            start=Vector((.03,0,height+rng.uniform(-.28,.28)));tip=start+direction*radius+Vector((0,0,-.4+layer*.035))
            mesh.tube([start,start+direction*radius*.42+Vector((0,0,-.24)),tip],[.12*(1-layer*.065),.06,.012],6)
            for twig in range(5):
                t=.19+twig*.165
                center=start.lerp(tip,t)
                sign=1 if twig%2 else -1
                reach=(1-t)*radius*.52+.15
                end=center+side*reach*sign+direction*.36+Vector((0,0,.12))
                mesh.tube([center,end],[.038,.009],5)
                axis=(end-center).normalized()+Vector((0,0,-.3))
                for roll in (-.65,.65):
                    mesh.sprig(center,axis,max(1.15,reach*1.55),max(.75,reach*1.3),snow,roll)
            for k in range(5):
                mesh.leaf(tip+direction*k*.08,direction+Vector((0,0,.15)),.42,.08,9,snow)
    for level in range(4):
        for k in range(5):
            a=k*math.tau/5+level*.9
            mesh.leaf((0,0,18+level*.42),(math.cos(a),math.sin(a),.4),.75-level*.14,.16,9,snow)
    return mesh


def maple(palette):
    rng=random.Random(217);mesh=Mesh()
    mesh.tube([(0,0,0),(-.18,.1,2.8),(.18,.05,5.7),(.35,.17,9.6)],[.52,.37,.25,.08],9)
    for k in range(6):
        a=k*math.tau/6
        mesh.tube([(0,0,.65),(math.cos(a)*.85,math.sin(a)*.85,.14),(math.cos(a)*1.3,math.sin(a)*1.3,.02)],[.2,.12,.02],7)
    for branch in range(10):
        a=branch*2.399
        start=Vector((.1,0,3.3+branch*.45))
        direction=Vector((math.cos(a),math.sin(a),0));side=Vector((-math.sin(a),math.cos(a),0))
        reach=3.9*(1-.033*branch)
        tip=start+direction*reach+Vector((0,0,3.6))
        mesh.tube([start,start+direction*reach*.47+Vector((0,0,1.6)),tip],[.19,.115,.025],7)
        for fork in range(3):
            at=start.lerp(tip,.5+fork*.2)
            end=at+side*(fork-1)*1.1+direction*.6+Vector((0,0,1.1+rng.random()*.7))
            mesh.tube([at,end],[.065,.012],6)
            for twig in range(2):
                twig_end=end+side*(1 if twig else -1)*.75+Vector((0,0,.4))
                mesh.tube([end,twig_end],[.025,.005],5)
                for leaf in range(10):
                    angle=leaf*2.399+rng.random()*.5
                    radius=.25+.6*(leaf%3)/2
                    center=twig_end+Vector((math.cos(angle)*radius,math.sin(angle)*radius,rng.uniform(-.45,.65)))
                    heading=Vector((math.cos(angle),math.sin(angle),rng.uniform(-.4,.7)))
                    mesh.leaf(center,heading,rng.uniform(.58,.9),rng.uniform(.4,.58),rng.choice(palette),maple=True)
    return mesh


def roof():
    mesh=Mesh();rng=random.Random(13)
    # Closed tile strips follow the pitch; their curved cross-section breaks the light at each tile.
    for side in (-1,1):
        for row in range(8):
            near=row*13/8;far=(row+1)*13/8+.14
            for column in range(24):
                x=-18+column*1.5
                vertices=[]
                for t in (near,far):
                    for k in range(5):
                        u=k/4
                        vertices.append((x+u*1.5,side*t,6-t*6/13+.12*math.sin(u*math.pi)+.035))
                vertices += [(x,side*near,6-near*6/13-.07),(x+1.5,side*near,6-near*6/13-.07),
                             (x,side*far,6-far*6/13-.07),(x+1.5,side*far,6-far*6/13-.07)]
                faces=[(k,k+1,k+6,k+5) for k in range(4)]
                faces += [(10,11,4,3,2,1,0),(12,5,6,7,8,9,13),(10,0,5,12),(11,13,9,4),(10,12,13,11)]
                mesh.add(vertices,faces,rng.choice([32,33,34,34,35,36]))
    for i in range(24):
        # Ridge caps, oriented along X.
        mesh.tube([(-18+i*1.5,0,6.1),(-16.44+i*1.5,0,6.1)],[.26,.24],8)
        mesh.colors[-10:]=[35]*10
    return mesh


definitions=[('Pine',pine()),('SnowPine',pine(True)),('MapleGreen',maple([6,7,8,9,10,11])),
             ('MapleGold',maple([16,17,18,19,20,21])),('MaplePlum',maple([27,28,29,30,31])),('TownRoof',roof())]
masters=[];report=[]
for index,(name,builder) in enumerate(definitions):
    data=bpy.data.meshes.new(name)
    data.from_pydata(builder.vertices,[],builder.faces);data.update()
    bm=bmesh.new();bm.from_mesh(data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert not any(e.is_boundary for e in bm.edges),name
    bm.to_mesh(data);bm.free()
    uv=data.uv_layers.new(name='BotanicalPalette')
    for face,color in zip(data.polygons,builder.colors):
        for loop in face.loop_indices:
            uv.data[loop].uv=(builder.custom_uv[data.loops[loop].vertex_index] if color<0
                              else ((color%8+.5)/32,(color//8+.5)/32))
    data.materials.append(mat)
    lo=[min(v.co[k] for v in data.vertices) for k in range(3)]
    hi=[max(v.co[k] for v in data.vertices) for k in range(3)]
    for vertex in data.vertices:vertex.co*=.28
    data.calc_loop_triangles();triangles=len(data.loop_triangles)
    assert 0<triangles<20000,(name,triangles)
    obj=bpy.data.objects.new(name,data);scene.collection.objects.link(obj)
    obj.location=((index%3)*13*.28,(index//3)*25*.28,0)
    report.append(dict(name=name,triangles=triangles,min_studs=lo,max_studs=hi,
                       size_metres=[(b-a)*.28 for a,b in zip(lo,hi)],origin_metres=list(obj.location)))
    masters.append(obj)
for obj in masters:obj.select_set(True)
bpy.context.view_layer.objects.active=masters[0]
bpy.ops.export_scene.gltf(filepath=str(OUT/'Neighborhood.glb'),export_format='GLB',use_selection=True,
                         export_apply=True,export_animations=False,export_yup=True)
(OUT/'mesh-validation.json').write_text(json.dumps(dict(meshes=report,mesh_count=len(masters),materials=1,textures=1,
    source_unit_metres=.28,front='Blender -Y maps to Roblox +Z; roof ridge along X',
    foliage='Closed thin pine sprig cards with original RGBA cutouts; solid maple leaves; SurfaceAppearance Transparency required'),indent=2)+'\n',encoding='utf8')

# Review presentation only; never exported into Roblox.
for obj in masters:obj.select_set(False)
for index,name in enumerate(('Pine','SnowPine','MapleGold','MaplePlum')):
    bpy.data.objects[name].location=(index*3.6,0,0)
for name in ('MapleGreen','TownRoof'):bpy.data.objects[name].hide_render=True
bpy.ops.mesh.primitive_plane_add(size=70,location=(3,3,-.025))
floor=bpy.context.object
ground=bpy.data.materials.new('Review sand');ground.diffuse_color=(.34,.30,.24,1);ground.use_nodes=True
ground.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.34,.30,.24,1)
ground.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=1
floor.data.materials.append(ground)
scene.world=bpy.data.worlds.new('Review sky');scene.world.use_nodes=True
scene.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.56,.68,.67,1)
scene.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.6
sun_data=bpy.data.lights.new('Afternoon sun','SUN');sun_data.energy=2.4;sun_data.angle=.09
sun=bpy.data.objects.new('Afternoon sun',sun_data);scene.collection.objects.link(sun);sun.rotation_euler=(.5,-.5,-.6)
camera_data=bpy.data.cameras.new('Review camera');camera=bpy.data.objects.new('Review camera',camera_data)
scene.collection.objects.link(camera);scene.camera=camera
target=Vector((5.4,0,2.8));camera.location=target+Vector((3,-20,5.5))
camera.rotation_euler=(target-camera.location).to_track_quat('-Z','Y').to_euler()
camera_data.type='ORTHO';camera_data.ortho_scale=15.8
scene.render.engine='BLENDER_EEVEE';scene.render.resolution_x=1600;scene.render.resolution_y=1100
scene.render.resolution_percentage=100;scene.render.filepath=str(OUT/'Botanical-Review.png')
scene.view_settings.view_transform='AgX'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Neighborhood.blend'),compress=True)
bpy.ops.render.render(write_still=True)
print('PASS:',[(m['name'],m['triangles']) for m in report])
