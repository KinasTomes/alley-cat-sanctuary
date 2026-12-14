"""Shared botanical trees, properly attached windows, and lived-in street facades."""
import json
import math
from pathlib import Path
from xml.etree.ElementTree import SubElement

from build_art import item, part, property_of, vector
from district_style import name, prop, xyz, stud_surface, paint

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'art/maps/neighborhood-v1'


def size(node):
    return tuple(float(node.findtext(f'Properties/Vector3[@name="size"]/{a}')) for a in 'XYZ')


def detail(parent,label,position,dimensions,color,material='plastic',yaw=0,roll=0,shape='block',solid=False,alpha=0):
    node=part(parent,label,position,dimensions,color,material,shape,yaw,roll,alpha)
    prop(node,'bool','CanCollide',str(solid).lower())
    prop(node,'bool','CanQuery',str(solid).lower())
    return node


def apply(district, houses_only=None):
    imported=json.loads((OUT/'uploaded-assets.json').read_text())
    bounds={m['name']:m for m in json.loads((OUT/'mesh-validation.json').read_text())['meshes']}
    placements=[]

    def mesh(parent,master,origin,scale=(1,1,1),yaw=0):
        b=bounds[master];lo,hi=b['min_studs'],b['max_studs']
        center=[(a+c)/2 for a,c in zip(lo,hi)]
        offset=(center[0]*scale[0],center[2]*scale[1],-center[1]*scale[2])
        angle=math.radians(yaw);c,s=math.cos(angle),math.sin(angle)
        position=(origin[0]+c*offset[0]+s*offset[2],origin[1]+offset[1],origin[2]-s*offset[0]+c*offset[2])
        dimensions=((hi[0]-lo[0])*scale[0],(hi[2]-lo[2])*scale[1],(hi[1]-lo[1])*scale[2])
        node=detail(parent,master,position,dimensions,'ffffff',yaw=yaw)
        node.set('class','MeshPart');props=node.find('Properties')
        props.remove(props.find('token[@name="shape"]'))
        vector(props,'InitialSize',imported['meshes'][master]['meshSize'])
        property_of(props,'token','RenderFidelity',0)
        property_of(props,'token','CollisionFidelity',1)
        for key,url in (('MeshId',imported['meshes'][master]['mesh']),('TextureID',imported['texture'])):
            SubElement(SubElement(props,'Content',name=key),'url').text=url
        if master in ('Pine','SnowPine'):
            _,appearance=item(node,'SurfaceAppearance','Botanical Cutouts')
            property_of(appearance,'token','AlphaMode',1)
            SubElement(SubElement(appearance,'Content',name='ColorMap'),'url').text=imported['texture']
        _,marker=item(node,'StringValue','Neighborhood Master')
        property_of(marker,'string','Value',master)
        placements.append(dict(master=master,origin=origin,scale=scale,yaw=yaw))
        return node

    def tree(parent,master,origin,height,yaw):
        model,_=item(parent,'Model','Botanical '+master)
        factor=height/(bounds[master]['max_studs'][2]-bounds[master]['min_studs'][2])
        mesh(model,master,origin,(factor,)*3,yaw)
        detail(model,'Trunk collision',(origin[0],origin[1]+2*factor,origin[2]),(4*factor,.7*factor,.7*factor),
               '6d5941',roll=90,shape='cylinder',solid=True,alpha=1)
        return model

    def townhouse(model,index):
        body=next(n for n in model.findall('Item') if name(n)=='Part 1')
        x,y,z=xyz(body);w,h,d=size(body);base=y-h/2
        warehouse=' B03 ' in name(model)
        utility=' B06 ' in name(model)
        h=12 if utility else 17 if warehouse else max(h,22)
        door=next(n for n in model.findall('Item') if name(n)=='Part 8')
        dx,_,dz=xyz(door)
        yaw=0 if warehouse or utility else math.degrees(math.atan2(dx-x,dz-z))
        angle=math.radians(yaw)
        c,s=math.cos(angle),math.sin(angle)
        for n in list(model.findall('Item')):
            if n.get('class') in {'Part','WedgePart','MeshPart'} and name(n)!='Pivot':model.remove(n)
        wall,shutter=[('f5d294','48856b'),('efa881','587c91'),('b7d799','598060'),('9bcfca','995e48')][index%4]

        def p(label,position,dimensions,color,material='plastic',turn=0,roll=0,shape='block',solid=False):
            a,b,e=position
            return detail(model,label,(x+c*a+s*e,base+b,z-s*a+c*e),dimensions,color,material,yaw+turn,roll,shape,solid)

        p('Plaster walls',(0,h/2,0),(w,h,d),wall,'concrete',solid=True)
        base_course=p('Brick foundation',(0,.7,0),(w+.25,1.4,d+.25),'b87c55',solid=True)
        stud_surface(base_course,'Left','Right','Front','Back')
        p('Stone coping',(0,1.4,0),(w+.5,.22,d+.5),'c2bba5','concrete')
        for side in (-1,1):
            p('Corner stone',(side*(w/2-.18),h/2,d/2+.1),(.38,h,.28),'e5d8bd','concrete')
            for course in range(5):
                p('Corner quoin',(side*(w/2-.28),2+course*(h-2)/5,d/2+.2),(.7,.35,.38),'d3c7ad','concrete')
        if not (warehouse or utility):
            p('Floor cornice',(0,h*.52,d/2+.18),(w+.3,.23,.48),'d0c3a6','concrete')
        roof_height=d*.23
        roof_origin=(x,base+h-.04,z)
        mesh(model,'TownRoof',roof_origin,((w+2)/36,roof_height/6,(d+2)/26),yaw)
        for side in (-1,1):
            p('Timber eaves',(0,h-.09,side*(d/2+.8)),(w+2.1,.3,.48),'9b8a6b','wood')
            p('Rain gutter',(0,h-.22,side*(d/2+1.1)),(w+2.2,.18,.22),'6b766b','metal')
        p('Downpipe',(w/2-.6,h/2,d/2+.43),(h,.16,.16),'6b766b','metal',roll=90,shape='cylinder')

        def window(cx,cy,cz,ww,hh,turn=0,shutters=False):
            a=math.radians(turn);co,si=math.cos(a),math.sin(a)
            def q(label,pos,dimensions,color,material='plastic'):
                u,v,t=pos
                return p(label,(cx+co*u+si*t,cy+v,cz-si*u+co*t),dimensions,color,material,turn)
            q('Window recess',(0,0,0),(ww+.3,hh+.3,.15),'494e43')
            q('Window glass',(0,0,.1),(ww,hh,.12),'75908c')
            for hand in (-1,1):
                q('Window casing',(hand*(ww/2+.09),0,.21),(.2,hh+.5,.28),'e4d6b6','wood')
                q('Window casing',(0,hand*(hh/2+.09),.21),(ww+.55,.2,.28),'e4d6b6','wood')
                q('Inner curtain',(hand*ww*.36,0,.18),(ww*.2,hh*.93,.035),'c6baa0','fabric')
            q('Window mullion',(0,0,.25),(.13,hh,.22),'d8cfb5','wood')
            q('Window transom',(0,hh*.14,.25),(ww,.12,.22),'d8cfb5','wood')
            q('Stone sill',(0,-hh/2-.3,.28),(ww+.85,.3,.8),'c6bba3','concrete')
            q('Stone hood',(0,hh/2+.29,.23),(ww+.7,.24,.55),'d3c7ac','concrete')
            q('Glass reflection',(-ww*.21,hh*.25,.28),(.13,hh*.33,.02),'b2c1b7')
            if shutters:
                for hand in (-1,1):
                    q('Wood shutter',(hand*(ww/2+.68),0,.16),(.92,hh,.18),shutter,'planks')
                    for yy in (-hh*.34,hh*.34):q('Shutter brace',(hand*(ww/2+.68),yy,.28),(.95,.14,.12),'8a977f','wood')

        if warehouse or utility:
            # Reuse the tile roof and trim, with loading doors flush to the front.
            front=d/2
            for side in (-1,1):
                window(side*w*.32,6,front+.19,5 if warehouse else 3,4,shutters=warehouse)
                window(side*(w/2+.19),6,0,4,4,turn=side*90)
            for center in ((-8,8) if warehouse else (0,)):
                width=12 if warehouse else 5
                height=10 if warehouse else 8
                p('Loading door',(center,height/2+.35,front+.18),(width,height,.3),'407774','wood')
                for i in range(1,8):
                    p('Slat',(center,.35+i*height/8,front+.36),(width,.09,.1),'305352')
                for side in (-1,1):
                    p('Jamb',(center+side*(width/2+.2),height/2+.3,front+.25),(.4,height+.6,.55),'eed9ac')
                    p('Pull',(center+side*.42,4,front+.47),(.16,1,.18),'eab76b','metal')
                p('Lintel',(center,height+.5,front+.3),(width+1,.5,.8),'eed9ac')
                p('Threshold',(center,.2,front+.85),(width+1,.4,1.7),'b5ae99','concrete',solid=True)
                if warehouse:window(center,13.5,front+.19,9,2.6)
            return
        ww=min(4.8,w*.15);hh=min(4.8,h*.28)
        for row,cy in enumerate((h*.28,h*.76)):
            for column in (-1,0,1):
                if row==0 and column==0:continue
                window(column*w*.31,cy,d/2+.19,ww,hh,shutters=row==1 and column!=0)
        for side in (-1,1):
            window(side*(w/2+.19),h*.76,0,ww*.8,hh,turn=side*90)

        door_h=min(8,h*.44)
        p('Front door',(0,door_h/2+.35,d/2+.2),(4.5,door_h,.25),shutter,'wood')
        p('Door inset',(0,door_h*.7,d/2+.36),(3.5,door_h*.4,.1),'6d8b80')
        p('Door bottom panel',(0,door_h*.22+.35,d/2+.36),(3.5,door_h*.25,.1),'7c8971','wood')
        for side in (-1,1):p('Door jamb',(side*2.4,door_h/2+.35,d/2+.32),(.32,door_h+.35,.5),'dfd1b4','concrete')
        p('Door lintel',(0,door_h+.54,d/2+.32),(5.2,.4,.65),'dfd1b4','concrete')
        p('Brass handle',(1.65,door_h*.5,d/2+.5),(.15,.55,.15),'b3a071','metal')
        p('Doorstep',(0,.25,d/2+1),(5.7,.5,1.8),'b5ae99','concrete',solid=True)
        p('Doorstep',(0,.57,d/2+.6),(5.2,.3,1),'d1c6ad','concrete',solid=True)
        for side in (-1,1):
            p('Door canopy',(side*1.45,door_h+1,d/2+.8),(2.9,.85,2.3),'697d6b','wood',turn=side*90,shape='wedge')
        p('House number plaque',(3.4,door_h*.7,d/2+.35),(.85,.6,.15),'52675d')
        for side in (-1,1):
            p('Window flower box',(side*w*.31,h*.28-hh/2-.65,d/2+.6),(ww*.85,.55,.65),'9f7758','wood')
            for flower in range(4):
                xx=side*w*.31+(flower-1.5)*ww*.19
                p('Box foliage',(xx,h*.28-hh/2-.23,d/2+.65),(.65,.48,.48),'738b5b',shape='ball')
                p('Small flowers',(xx,h*.28-hh/2+.01,d/2+.71),(.2,.17,.2),'d8bd86' if index%2 else 'b78476',shape='ball')
        if index%2==0:
            by=h*.76-hh/2-.4
            p('Balcony slab',(0,by,d/2+1),(ww+1.3,.3,2.1),'bcb39b','concrete')
            for hand in (-1,1):p('Balcony return',(hand*(ww/2+.5),by+1,d/2+1),(.13,.13,2),'586b60','metal')
            p('Balcony handrail',(0,by+1.4,d/2+2),(ww+1.2,.17,.17),'586b60','metal')
            for i in range(9):p('Balcony baluster',((i-4)*(ww+.9)/8,by+.72,d/2+2),(.09,1.35,.09),'586b60','metal')
        chimney_x=w*.29;chimney_z=-d*.16
        chimney_y=h+roof_height*(1-abs(chimney_z)/(d/2))+1.1
        p('Brick chimney',(chimney_x,chimney_y,chimney_z),(1.8,3,1.7),'9b7c64','brick')
        p('Chimney cap',(chimney_x,chimney_y+1.52,chimney_z),(2.1,.3,2),'c2b49b','concrete')
        p('Chimney flue',(chimney_x,chimney_y+1.7,chimney_z),(.8,.15,.8),'454b42')

    if houses_only is not None:
        for index,model in enumerate(houses_only):townhouse(model,index)
        return
    scenery=next(n for n in district.findall('Item') if name(n)=='P01 Scenery')
    count=0
    for model in scenery.findall('Item'):
        asset=next((v.findtext('Properties/string[@name="Value"]') for v in model.findall('Item') if name(v)=='asset'),'')
        if name(model)=='L-01 Ground and paths':
            for patch in model.findall('Item'):
                if patch.findtext('Properties/Color3uint8[@name="Color3uint8"]') == str(0xffa7bc8b):
                    paint(patch,'98cc74')
                    # These lawn triangles lie on their local X axis.
                    stud_surface(patch,'Left','Right')
            field=next(n for n in model.findall('Item') if name(n)=='Part 1')
            paint(field,'e3cfa9')
            stud_surface(field,'Top')
        elif asset=='B01':townhouse(model,count);count+=1
        elif asset=='T01':
            trunk=next(n for n in model.findall('Item') if name(n)=='Part 1')
            x,y,z=xyz(trunk);ground=y-size(trunk)[1]/2
            for n in list(model.findall('Item')):
                if n.get('class') in {'Part','WedgePart','MeshPart'} and name(n)!='Pivot':model.remove(n)
            index=int(round(x+z))
            master='Pine' if index%4==0 else 'MapleGold' if index%5==0 else 'MapleGreen'
            tree(model,master,(x,ground,z),20+(index%4),index*37%360)

    park=next(n for n in next(n for n in district.findall('Item') if name(n)=='District Relief').findall('Item') if name(n)=='City Park')
    for n in list(park.findall('Item')):
        if name(n)=='Canopy cluster':park.remove(n)
    for i,trunk in enumerate([n for n in district.findall('Item') if name(n)=='Tree Trunk']):
        x,y,z=xyz(trunk);ground=y-size(trunk)[1]/2;district.remove(trunk)
        tree(park,'Pine' if i%2==0 else 'MapleGreen',(x,ground,z),14+i%3,(i*71)%360)

    # Cover the existing shelter roof volume with the same tile construction at a smaller scale.
    for model in district.iter('Item'):
        slopes=[n for n in model.findall('Item') if name(n)=='Main roof slope']
        if len(slopes)==2:
            w,hh,half_d=size(slopes[0]);x,y,_=xyz(slopes[0]);z=sum(xyz(n)[2] for n in slopes)/2
            for n in list(model.findall('Item')):
                if name(n)=='Raised roof tile course':model.remove(n)
            mesh(model,'TownRoof',(x,y-hh/2+.045,z),(w/36,hh/6,half_d*2/26))
    (OUT/'placements.json').write_text(json.dumps(dict(houses=count,placements=placements),indent=2)+'\n',encoding='utf8')
