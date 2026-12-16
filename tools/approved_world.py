"""Promote approved zone geometry into the playable district."""
import copy
import math
from xml.etree import ElementTree as E
from build_art import item, part
from district_style import name, child, prop, xyz, stud_surface, paint
from neighborhood_style import apply as neighborhood
from harbor_props import apply as harbor_props

def move(node, delta):
    for p in node.iter("Item"):
        f=p.find('Properties/CoordinateFrame[@name="CFrame"]')
        if f is not None:
            for axis,d in zip("XYZ",delta): f.find(axis).text=str(float(f.findtext(axis))+d)

def target(node,position):
    old=xyz(node)
    move(node,tuple(b-a for a,b in zip(old,position)))

def face_courtyard(model, desired):
    wall=child(model,"Plaster walls")
    door=child(model,"Front door")
    x,_,z=xyz(wall)
    dx,_,dz=xyz(door)
    angle=math.atan2(desired[0],desired[1])-math.atan2(dx-x,dz-z)
    c,s=math.cos(angle),math.sin(angle)
    for p in model.iter("Item"):
        f=p.find('Properties/CoordinateFrame[@name="CFrame"]')
        if f is None:continue
        px,pz=float(f.findtext("X"))-x,float(f.findtext("Z"))-z
        f.find("X").text=str(x+c*px+s*pz)
        f.find("Z").text=str(z-s*px+c*pz)
        for col in range(3):
            a,b=float(f.findtext(f"R0{col}")),float(f.findtext(f"R2{col}"))
            f.find(f"R0{col}").text=str(c*a+s*b)
            f.find(f"R2{col}").text=str(-s*a+c*b)

def lamps(root,master):
    for model in list(root.iter("Item")):
        if not any(name(v)=="asset" and v.findtext('Properties/string[@name="Value"]')=="F02" for v in model.findall("Item")):continue
        origin=xyz(child(model,"Pivot"))
        for p in list(model.findall("Item")):
            if p.get("class") in {"Part","MeshPart","WedgePart"} and name(p)!="Pivot":model.remove(p)
        mesh=copy.deepcopy(master)
        dims=mesh.find('Properties/Vector3[@name="size"]')
        factor=12/float(dims.findtext("Y"))
        for axis in "XYZ":dims.find(axis).text=str(float(dims.findtext(axis))*factor)
        target(mesh,(origin[0],origin[1]+6,origin[2]))
        model.append(mesh)
    for mesh in list(root.iter("Item")):
        if mesh.get("class")!="MeshPart" or name(mesh)!="Lantern":continue
        dims=mesh.find('Properties/Vector3[@name="size"]')
        old=float(dims.findtext("Y"))
        if abs(old-12)<.01:continue
        x,y,z=xyz(mesh)
        for axis in "XYZ":dims.find(axis).text=str(float(dims.findtext(axis))*12/old)
        target(mesh,(x,y-old/2+6,z))

def roof_route(roof,lantern):
    # Ascend through the existing openings in the parapets, from deck 2 to 5.
    stairs=child(roof,"L-06-008 D03 Stairs")
    for p in list(stairs.findall("Item")):
        if p.get("class")=="Part" and name(p)!="Pivot":stairs.remove(p)
    for parent,x,y,z,dx,dz,count in (
        (stairs,1109,30,194,0,-18,9),
        (item(roof,"Model","North stairs")[0],1109,34,130,0,-8,8),
        (item(roof,"Model","East stairs")[0],1146,38,95,8,0,8),
    ):
        for i in range(count):
            t=(i+.5)/count
            height=4*(i+1)/count
            width,depth=(dx/count,12) if dx else (12,-dz/count)
            tread=part(parent,"Timber step",(x+t*dx,y+height/2,z+t*dz),
                       (width,height,depth),"cf9151" if i%2 else "e0aa69","wood")
            for key in ("CanCollide","CanQuery"):prop(tread,"bool",key,"true")
            for side in (-1,1):
                part(parent,"Step border",(x+t*dx+(5.8*side if dz else 0),y+height+.04,
                     z+t*dz+(5.8*side if dx else 0)),(.4 if dz else width,.08,.4 if dx else depth),"815635")
    for x,y,z in [(1099,30,199),(1118,34,135),(1141,38,87),(1182,42,128),(1200,42,183)]:
        post=copy.deepcopy(lantern)
        h=float(post.findtext('Properties/Vector3[@name="size"]/Y'))
        target(post,(x,y+h/2,z))
        roof.append(post)

def roof_lookouts(roof,masters):
    # Keep the centre of each hunting/event pad clear; frame it with the approved kit.
    for number,(x,y,z) in enumerate(((1191,42,101),(1197,42,201)),1):
        group,_=item(roof,"Model",f"Roof garden lookout {number}")
        for key,dx,dz in (("Bench",0,10),("Planter",-9,8),("Planter",9,8),("FishCrate",-10,-5)):
            mesh=copy.deepcopy(masters[key])
            dims=mesh.find('Properties/Vector3[@name="size"]')
            for axis in "XYZ":dims.find(axis).text=str(float(dims.findtext(axis))*1.3)
            height=float(dims.findtext("Y"))
            target(mesh,(x+dx,y+height/2,z+dz))
            prop(mesh,"bool","CanCollide","false")
            group.append(mesh)

def apply(district,scenery,review):
    old_mansion=copy.deepcopy(child(child(district,"District Relief"),"Mansion Rooftops"))
    trees={}
    masters={}
    for p in list(district.iter("Item"))+list(scenery.iter("Item")):
        if p.get("class")=="MeshPart":masters.setdefault(name(p),copy.deepcopy(p))
        if p.get("class")=="MeshPart" and name(p) in ("MapleGreen","MapleGold","Pine"):
            trees.setdefault(name(p),copy.deepcopy(p))
    visuals,_=item(district,"Folder","Approved Zones")
    for zone in ("City Park","Old Town","Fishermans Pier","Mansion Rooftops"):
        source=copy.deepcopy(child(review,zone))
        for model in list(source):
            if model.tag!="Item":continue
            title=name(model)
            if " interaction" in title or " wild" in title or " event" in title:
                source.remove(model)
                continue
            asset=next((n.findtext('Properties/string[@name="Value"]') for n in model.findall("Item") if name(n)=="asset"),"")
            if asset=="T01" and trees:
                pivot=xyz(child(model,"Pivot"))
                tree=copy.deepcopy(trees["MapleGreen"])
                y,size=xyz(tree),tree.find('Properties/Vector3[@name="size"]')
                for axis in "XYZ":size.find(axis).text=str(float(size.findtext(axis))*2.1)
                h=float(size.findtext("Y"))
                target(tree,(pivot[0],pivot[1]+h/2,pivot[2]))
                for p in list(model.findall("Item")):
                    if name(p)!="Pivot":model.remove(p)
                model.append(tree)
            master={"F01":"Bench","F02":"Lantern","T02":"Planter","E02":"FishCrate","E04":"HiddenChest"}.get(asset)
            if master in masters:
                origin=xyz(child(model,"Pivot"))
                mesh=copy.deepcopy(masters[master])
                dimensions=mesh.find('Properties/Vector3[@name="size"]')
                # Keep the authored placement, using the detailed source mesh.
                for axis in "XYZ":
                    dimensions.find(axis).text=str(float(dimensions.findtext(axis))*1.3)
                height=float(dimensions.findtext("Y"))
                target(mesh,(origin[0],origin[1]+height/2,origin[2]))
                for p in list(model.findall("Item")):
                    if p.get("class") in {"Part","WedgePart","MeshPart"} and name(p)!="Pivot":model.remove(p)
                model.append(mesh)
        visuals.append(source)
    houses=[m for z in visuals.findall("Item") if name(z)!="Mansion Rooftops" for m in z.iter("Item") if any(name(v)=="asset" and v.findtext('Properties/string[@name="Value"]') in {"B01","B02"} for v in m.findall("Item"))]
    service=[m for m in visuals.iter("Item") if " B03 " in name(m) or " B06 " in name(m)]
    neighborhood(district,houses_only=houses+service)
    roof=child(visuals,"Mansion Rooftops")
    roof_route(roof,masters["Lantern"])
    roof_lookouts(roof,masters)
    harbor_props(roof,masters,stalls_only=True)
    for deck in roof.findall("Item"):
        if not any(name(v)=="asset" and v.findtext('Properties/string[@name="Value"]')=="R01" for v in deck.findall("Item")):continue
        facade=child(roof,name(deck).split(" R01")[0]+"-facade B01 Townhouse")
        for p in list(facade.findall("Item")):
            if p.get("class") not in {"StringValue"} and name(p)!="Pivot":facade.remove(p)
        slab=child(deck,"Part 1")
        x,y,z=xyz(slab)
        dim=slab.find('Properties/Vector3[@name="size"]')
        w,h,d=[float(dim.findtext(a)) for a in "XYZ"]
        ceiling=y-h/2
        scale=((w-1)/70,(ceiling+.5)/28,(d-1)/54)
        for original in old_mansion.findall("Item"):
            if name(original) not in {"Mansion drum","Mansion window inset","Mansion sill"}:continue
            p=copy.deepcopy(original)
            ox,oy,oz=xyz(p)
            f=p.find('Properties/CoordinateFrame[@name="CFrame"]')
            for a,v in zip("XYZ",(x+(ox-330)*scale[0],-.5+(oy+.5)*scale[1],z+(oz+260)*scale[2])):f.find(a).text=str(v)
            dims=p.find('Properties/Vector3[@name="size"]')
            for a,s in zip("XYZ",scale):dims.find(a).text=str(float(dims.findtext(a))*s)
            if name(p)=="Mansion drum":
                stud_surface(p,"Front","Back","Left","Right")
            facade.append(p)
        coping=part(facade,"Flat roof cornice",(x,ceiling-.2,z),(w,.4,d),"e3d0ad","concrete")
        prop(coping,"bool","CanCollide","true")
    for m in child(visuals,"Old Town").findall("Item"):
        if any(name(v)=="asset" and v.findtext('Properties/string[@name="Value"]')=="S01" for v in m.findall("Item")):
            move(m,(24,0,0))
        if m not in houses:continue
        wall=child(m,"Plaster walls")
        x,y,z=xyz(wall)
        cafe=any(name(v)=="asset" and v.findtext('Properties/string[@name="Value"]')=="B02" for v in m.findall("Item"))
        if cafe:
            direction=(0,-1) # Face the cafe patio.
        elif z<350:
            direction=(0,1)
        elif z>450:
            direction=(0,-1)
        else:
            direction=(-1,0) if x>810 else (1,0)
        face_courtyard(m,direction)
    for m in child(visuals,"Fishermans Pier").findall("Item"):
        if m in houses:face_courtyard(m,(0,-1))
    pier=child(visuals,"Fishermans Pier")
    harbor_props(pier,masters)
    # Reuse the earlier palette and exposed stud faces across the new layout.
    palette={0xffa7bc8b:"93c86e",0xffd4c7af:"edcc91",0xffc8c6b5:"c7c5ad",
             0xffe3d6bb:"f5dfac",0xff82b7bf:"51c8df",0xffbc926e:"c99a61"}
    for model in visuals.findall("Item"):
        for node in model.iter("Item"):
            if node.get("class") not in {"Part","WedgePart"} or name(node)=="Pivot":continue
            color=int(node.findtext('Properties/Color3uint8[@name="Color3uint8"]',"0"))
            prop(node,"float","Reflectance",0)
            if color in palette:paint(node,palette[color])
            size=node.find('Properties/Vector3[@name="size"]')
            if size is None:continue
            dims=[float(size.findtext(a)) for a in "XYZ"]
            if color==0xff82b7bf:continue
            if node.get("class")=="WedgePart" and color in palette:
                stud_surface(node,"Top","Left","Right","Front","Back")
            elif dims[0]>=3 and dims[2]>=3 and dims[1]<2:
                stud_surface(node,"Top")
            elif name(node) in {"Plaster walls","Brick foundation"}:
                stud_surface(node,"Front","Back","Left","Right")
    # Warm narrow planks and exposed studded borders, matching the earlier dock.
    for model in child(visuals,"Fishermans Pier").findall("Item"):
        asset=next((v.findtext('Properties/string[@name="Value"]') for v in model.findall("Item") if name(v)=="asset"),"")
        if asset!="D01":continue
        base=child(model,"Part 1")
        x,y,z=xyz(base)
        dims=base.find('Properties/Vector3[@name="size"]')
        w,h,d=[float(dims.findtext(a)) for a in "XYZ"]
        for p in list(model.findall("Item")):
            if p.get("class") in {"Part","WedgePart"} and name(p) not in {"Pivot","Part 1"}:model.remove(p)
        paint(base,"80583c",528)
        for face in ("Top","Bottom","Left","Right","Front","Back"):prop(base,"token",face+"Surface",0)
        count=math.ceil((d-2.4)/1.8)
        pitch=(d-2.4)/count
        for i in range(count):
            shade=("d49a58","dca668","cb8d4d","d8a061")[i%4]
            p=part(model,"Dock plank",(x,y+h/2+.07,z-d/2+1.2+(i+.5)*pitch),(w-.16,.14,pitch-.055),shade)
            prop(p,"float","Reflectance",0)
        for side in (-1,1):
            edge=part(model,"Studded dock border",(x,y+h/2+.08,z+side*(d/2-.55)),(w,.16,1.1),"c58d50")
            stud_surface(edge,"Top")
        for side in (-1,1):
            trim=part(model,"Dock end beam",(x+side*(w/2-.3),y+h/2+.085,z),(.6,.17,d),"ad7541")
            prop(trim,"float","Reflectance",0)
        for obj in pier.findall("Item"):
            if " E02 " not in name(obj) and " F02 " not in name(obj):continue
            px,py,pz=xyz(child(obj,"Pivot"))
            if abs(px-x)<w/2 and abs(pz-z)<d/2:
                move(obj,(0,y+h/2+.14-py,0))
    connections=copy.deepcopy(child(review,"Connections"))
    visuals.append(connections)
    # Only retain the Alley decorations. The other old zones were at negative Z.
    for source in (scenery,child(district,"District Relief")):
        for node in list(source.findall("Item")):
            pts=[xyz(p) for p in node.iter("Item") if p.find('Properties/CoordinateFrame[@name="CFrame"]') is not None]
            if pts and max(p[2] for p in pts)<0:source.remove(node)
    def anchor(parent,label,pos):
        node=child(parent,label)
        target(node,pos)
        prop(node,"float","Transparency",1)
        prop(node,"bool","CanCollide","false")
        for p in list(node.findall("Item")):
            if p.get("class")!="ProximityPrompt":node.remove(p)
    # Interaction proxies retain names consumed by Alley/Park.
    rootmap={
        "City Park":(540,-2,390),"Garden Path":(540,-2,390),"Pond":(540,-2,390),
        "Fishing Pier":(615,2,389),"Alley Gate":(422,2,390),"Old Town Gate":(650,2,352),
    }
    for label,pos in rootmap.items():anchor(district,label,pos)
    for node in list(district.findall("Item")):
        if name(node)=="Old Town Gate Sign":district.remove(node)
    markers=child(district,"Markers")
    for label,pos in {"ParkEntry":(430,4,390),"Wild Spot 1":(474,1,431),"Wild Spot 2":(604,1,458),"Old Town Return":(642,4,352)}.items():
        target(child(markers,label),pos)
    zones={
        "Old Town":({"City Park Return":(683,2,350),"Smoked Salmon Counter":(776,2,403),"Hidden Chest":(744,2,467),"Fisherman's Pier Gate":(930,2,450)},
                    {"Entry":(691,4,350),"Wild Spot 1":(874,1,443),"Wild Spot 2":(716,1,394)}),
        "Fisherman's Pier":({"Old Town Return":(963,2,450),"Bluefin Tuna Counter":(1070,2,368),"Pier Fishing Spot":(1236,2,388),"Mansion Rooftops Gate":(1000,2,288)},
                    {"Entry":(971,4,450),"Wild Spot 1":(1168,2,320),"Wild Spot 2":(1110,1,487)}),
        "Mansion Rooftops":({"Pier Return":(1000,32,251),"Golden Koi Counter":(1119,32,214)},
                    {"Entry":(1000,34,243),"Wild Spot 1":(1191,42.5,101),"Wild Spot 2":(1197,42.5,201)}),
    }
    for label,(anchors,spots) in zones.items():
        if not anchors:continue
        group=child(district,label)
        for node in list(group.findall("Item")):
            if name(node) not in {*anchors,"Markers"}:group.remove(node)
        for k,v in anchors.items():anchor(group,k,v)
        for k,v in spots.items():target(child(child(group,"Markers"),k),v)
    # Add solid scenery underneath the connected districts, without a floating void.
    foundation,_=item(district,"Folder","District Foundation")
    for x,z,w,d in [(200,414,400,268),(540,390,240,220),(810,395,260,230),(1110,400,300,240),(1100,150,280,220)]:
        p=part(foundation,"City foundation",(x,-8,z),(w,14,d),"a18d70","concrete")
        prop(p,"bool","CanCollide","true")
    # Carton and shrub reveal stations beside each lure bowl.
    for plot in child(district,"Plots").findall("Item"):
        for i in range(1,6):
            bowl=child(plot,"Lure Bowl"+(f" {i}" if i>1 else ""))
            x,y,z=xyz(bowl)
            station,_=item(bowl,"Model","Lure Hideout")
            px,pz=x,z-2.1
            if i%2:
                for dx,dz,r in [(-.8,0,1.2),(.7,-.2,1.35),(0,-.7,1.5)]:
                    p=part(station,"Foliage",(px+dx,1+r*.5,pz+dz),(r*1.6,r*1.4,r*1.4),"55ab49","grass","ball")
            else:
                for dx,dz,w,h,d in [(0,-1,3,1.8,.15),(-1.4,0,.15,1.8,2),(1.4,0,.15,1.8,2),(0,0,2.8,.15,2)]:
                    part(station,"Carton",(px+dx,1+h/2,pz+dz),(w,h,d),"bd8c50","wood")
                for side in (-1,1):
                    part(station,"Flap",(px+side*1.5,2.9,pz),(.9,.12,2),"d4a76c","wood",roll=side*22)
            pivot=part(station,"Reveal Origin",(px,1,pz),(.1,.1,.1),"ffffff",alpha=1)
    # One authored sanctuary kit, reused at all twelve approved plot centres.
    plots=child(district,"Plots")
    first=child(plots,"Plot 1")
    # Face into the plot so the first highlighted bowl is in the initial camera view.
    spawn=child(first,"Sanctuary Spawn")
    sx,_,sz=xyz(spawn)
    bx,_,bz=xyz(child(first,"Lure Bowl"))
    length=math.hypot(bx-sx,bz-sz)
    look_x,look_z=(bx-sx)/length,(bz-sz)/length
    cf=spawn.find('Properties/CoordinateFrame[@name="CFrame"]')
    for key,value in {"R00":-look_z,"R01":0,"R02":-look_x,"R10":0,"R11":1,"R12":0,"R20":look_x,"R21":0,"R22":-look_z}.items():cf.find(key).text=str(value)
    # A carton ten studs away can steal the bowl's E prompt from a new player.
    carton=child(first,"Cardboard Pile")
    control=next(n for n in carton.findall("Item") if n.get("class")=="ProximityPrompt")
    prop(control,"float","MaxActivationDistance",5)
    centres=[]
    for model in child(review,"The Alley").findall("Item"):
        if " P01 " in name(model):centres.append(xyz(child(model,"Pivot")))
    assert len(centres)==12
    for index,(px,py,pz) in enumerate(centres[1:],2):
        clone=copy.deepcopy(first)
        prop(clone,"string","Name",f"Plot {index}")
        move(clone,(px-44,py,pz-436))
        plots.append(clone)
    # Pool light at the bowls, the shopfronts, and the outer piers.
    lights,_=item(district,"Model","Path lighting")
    for x,y,z in [(23,.6,428),(49,.8,440),(264,0,351),(386,.155,381),
                  (610,1,391),(766,0,399),(1006,.155,294),(1182,1.02,326),
                  (1177,1.02,394),(1182,1.02,470),(1234,1.02,458)]:
        lamp=copy.deepcopy(masters["Lantern"])
        h=float(lamp.findtext('Properties/Vector3[@name="size"]/Y'))
        target(lamp,(x,y+h/2,z))
        lights.append(lamp)
    for px,py,pz in centres[1:]:
        for lx,ly,lz in [(23,.6,428),(49,.8,440)]:
            lamp=copy.deepcopy(masters["Lantern"])
            h=float(lamp.findtext('Properties/Vector3[@name="size"]/Y'))
            target(lamp,(px-44+lx,ly+h/2,pz-436+lz))
            lights.append(lamp)
    lamps(district,masters["Lantern"])
    hunting_cover(district, masters)
    nodes=list(district.iter("Item"))
    ids={id(n):f"World_{i}" for i,n in enumerate(nodes)}
    for node in nodes:
        for ref in node.find("Properties").iter("Ref"):
            match=next((p for p in node.iter("Item") if p.get("referent")==ref.text),None)
            if match is not None:ref.text=ids[id(match)]
    for node in nodes:node.set("referent",ids[id(node)])


def hunting_cover(district, masters):
    # Surface heights sampled on the playable decks, paths and roof tiles in Studio.
    folder,_=item(district,"Folder","Wild Hideouts")
    layout=[
        (district,[(474,.04,431),(609,.04,464),(460,.04,333),(590,.04,306)]),
        (child(district,"Old Town"),[(865,0,452),(716,0,394),(772,0,478),(895,0,357)]),
        (child(district,"Fisherman's Pier"),[(1168,.8772,320),(1110,.155,487),(986,.07,387),(1052,.09,455)]),
        (child(district,"Mansion Rooftops"),[(1191,41.7544,101),(1197,41.7544,201),(1058,30,204),(1100,34,150)]),
    ]
    for zone,(root,spots) in enumerate(layout,2):
        markers=child(root,"Markers")
        for i,(x,y,z) in enumerate(spots,1):
            cover,_=item(folder,"Model",f"Den {zone}-{i}")
            if i<=2:
                marker=child(markers,f"Wild Spot {i}")
            else:
                marker=copy.deepcopy(child(markers,"Wild Spot 1"))
                folder.append(marker)
                prop(marker,"string","Name",f"Spot {zone}-{i}")
            target(marker,(x,y+1,z))

            def piece(label,dx,dy,dz,dims,color,material="wood",shape="block",roll=0,yaw=0):
                return part(cover,label,(x+dx,y+dy,z+dz),dims,color,material,shape,yaw=yaw,roll=roll)

            def mesh(key,dx,dz,scale):
                obj=copy.deepcopy(masters[key])
                dims=obj.find('Properties/Vector3[@name="size"]')
                for axis in "XYZ":
                    dims.find(axis).text=str(float(dims.findtext(axis))*scale)
                target(obj,(x+dx,y+float(dims.findtext("Y"))/2,z+dz))
                for key in ("CanCollide","CanTouch","CanQuery"):prop(obj,"bool",key,"false")
                cover.append(obj)

            if zone==3:
                piece("Box",0,1.2,-3,(4.4,2.4,2.6),"c88646")
                piece("Tape",0,1.2,-1.68,(.55,2.4,.05),"f6ce83")
                piece("Label",1.2,1.5,-1.66,(1.1,.66,.06),"fff3c8",roll=8)
                for side in (-1,1):
                    piece("Flap",side*2.65,2.12,-3,(1.14,.12,2.6),"e7aa61",roll=-side*30)
                    piece("Handle",side*1.1,.71,-1.65,(.65,.17,.06),"794328")
            elif zone==4:
                mesh("FishCrate",0,-3,1.65)
                mesh("FishCrate",-3,-2,1)
            elif zone==5:
                mesh("Planter",0,-3,1.65)
            else:
                for j in range(-2,3):
                    piece("Shrub",j*1.15,1.05,-2.6+.26*abs(j),(2.6,3.2-.52*abs(j),2.8),
                          ("27865a","39ae54","57bd48")[abs(j)],"grass","ball")
            for side in (-1,1):
                for j in range(5):
                    piece("Leaf",side*(2.25+.24*j),.79-.08*j,-1.4+.32*j,(.46,2.3-.28*j,.35),
                          ("239453","7ace41","b0e547")[(j+i)%3],"plastic","wedge",side*(25-18*j),j*25)
                if zone in (2,5):
                    piece("Flower",side*2.43,1.58,-1.05,(.48,.45,.48),"ffb84a" if i%2 else "ff83a1","plastic","ball")
