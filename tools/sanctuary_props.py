"""Place script-free Creator Store props without changing gameplay controls."""
import copy
import json
import math
from pathlib import Path
from xml.etree import ElementTree as E

from build_art import item, property_of
from district_style import child, name, prop, xyz
from neighborhood_style import detail

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'art/maps/sanctuary-props-v1'
PARTS = {'Part', 'WedgePart', 'MeshPart', 'UnionOperation', 'Seat'}


def apply(district, document):
    from build_map_gameplay import rekey, studio_node
    source = E.parse(ROOT/'assets/SanctuaryPropMasters.rbxmx').getroot()
    library = source.find('Item')
    placements, updates = [], []

    def place(parent, key, origin, width, yaw=0):
        clone = copy.deepcopy(child(library, key))
        rekey(clone, f'Prop{len(placements)}')
        parts = [p for p in clone.iter('Item') if p.get('class') in PARTS]
        # Masters are authored at identity with a ground pivot; use their saved bounds.
        bounds = json.loads((OUT/'sources.json').read_text())['masters'][key]['size']
        scale = width/bounds[0]
        a = math.radians(yaw);c,s = math.cos(a),math.sin(a)
        for node in clone.iter('Item'):
            if node.get('class') in PARTS:
                frame = node.find('Properties/CoordinateFrame[@name="CFrame"]')
                x,y,z = (float(frame.findtext(k))*scale for k in 'XYZ')
                for k,v in zip('XYZ',(origin[0]+c*x+s*z,origin[1]+y,origin[2]-s*x+c*z)):
                    frame.find(k).text = str(v)
                for col in range(3):
                    x,y,z = (float(frame.findtext(f'R{row}{col}')) for row in range(3))
                    for row,v in enumerate((c*x+s*z,y,-s*x+c*z)):
                        frame.find(f'R{row}{col}').text = str(v)
                for v in node.findall('Properties/Vector3[@name="size"]/*'):v.text=str(float(v.text)*scale)
                prop(node,'bool','Anchored','true');prop(node,'bool','CanCollide','false')
                prop(node,'bool','CanTouch','false');prop(node,'bool','CanQuery','false')
                if node.get('class')=='Seat':prop(node,'bool','Disabled','true')
                if node.get('class')=='UnionOperation':
                    _,marker=item(node,'StringValue','Prop Master')
                    property_of(marker,'string','Value',key)
            elif node.get('class') in {'SpecialMesh','BlockMesh'}:
                for v in node.findall('Properties/Vector3[@name="Offset"]/*'):v.text=str(float(v.text)*scale)
        parent.append(clone)
        placements.append(dict(master=key,origin=origin,width=width,yaw=yaw,parts=len(parts)))
        return clone

    def clear(model):
        for node in list(model.findall('Item')):
            if node.get('class') not in {'StringValue'} and name(node)!='Pivot':model.remove(node)

    def cartons(model):
        origin=xyz(child(model,'Pivot'));x,y,z=origin
        clear(model)
        place(model,'ClosedCarton',(x+1.1,y,z),2.7,-5)
        place(model,'ClosedCarton',(x+.95,y+2.46,z-.1),1.7,8)
        place(model,'OpenCarton',(x-1.65,y,z+.15),2.6,12)

    scenery=child(district,'P01 Scenery')
    for model in scenery.findall('Item'):
        asset=next((v.findtext('Properties/string[@name="Value"]') for v in model.findall('Item') if name(v)=='asset'),'')
        if asset=='F04':
            cartons(model);updates.append(dict(path=['P01 Scenery',name(model)],record=studio_node(model)))
    plot=child(child(district,'Plots'),'Plot 1')
    cardboard=child(child(plot,'Cardboard Pile'),'Visual');cartons(cardboard)
    updates.append(dict(path=['Plots','Plot 1','Cardboard Pile','Visual'],record=studio_node(cardboard)))
    for key in ['Food Bowl']+['Lure Bowl'+(f' {i}' if i>1 else '') for i in range(1,6)]:
        visual=child(child(plot,key),'Visual');origin=xyz(child(visual,'Pivot'));clear(visual)
        place(visual,'PetBowl',origin,3.5 if key=='Food Bowl' else 2.6)
        updates.append(dict(path=['Plots','Plot 1',key,'Visual'],record=studio_node(visual)))
    tree=child(plot,'Cat Tree');origin=xyz(child(tree,'Pivot'));clear(tree)
    place(tree,'CatTower',origin,4.5,90)
    updates.append(dict(path=['Plots','Plot 1','Cat Tree'],record=studio_node(tree)))
    for model in child(plot,'Furniture').findall('Item'):
        slot=name(model);origin=xyz(child(model,'Pivot'));clear(model)
        if slot=='1':
            place(model,'OpenCarton',origin,5.4)
            place(model,'PetBed',(origin[0],origin[1]+.12,origin[2]),3.7)
        else:
            master,width={'2':('PetBed',5.6),'3':('CatTower',4.6),'4':('Hammock',4.6),'5':('Throne',3.0)}[slot]
            if slot=='4':
                # The master pivot is skewed relative to the mesh's local X (rope axis).
                body = child(library, master).find('.//Item[@class="MeshPart"]')
                frame = body.find('Properties/CoordinateFrame[@name="CFrame"]')
                yaw = math.degrees(math.atan2(-float(frame.findtext('R20')), -float(frame.findtext('R00'))))
                origin=(origin[0]+.5,origin[1],origin[2])
                x,y,z=origin
                place(model,master,(x,y+.15,z),width,yaw)
                for end in (-1,1):
                    for side in (-1,1):
                        dz,dy=-side*1.2,3.55
                        length=math.hypot(dz,dy)
                        post=detail(model,'Hammock stand leg',(x+end*4.5,y+1.975,z+side*.6),(.24,length,.24),'8e7558','wood')
                        frame=post.find('Properties/CoordinateFrame[@name="CFrame"]')
                        for axis,value in (('R11',dy/length),('R12',-dz/length),('R21',dz/length),('R22',dy/length)):
                            frame.find(axis).text=str(value)
                    detail(model,'Hammock foot brace',(x+end*4.5,y+.16,z),(.4,.25,2.8),'9e8664','wood')
                for side in (-1,1):
                    detail(model,'Hammock base rail',(x,y+.12,z+side*1.2),(9.4,.24,.3),'78694f','wood')
            else:
                place(model,master,origin,width,90 if slot=='3' else 0)
        updates.append(dict(path=['Plots','Plot 1','Furniture',slot],record=studio_node(model)))
    # Native CSG geometry uses shared binary blobs; retain the required source table.
    existing=document.find('SharedStrings')
    if existing is None:existing=E.SubElement(document,'SharedStrings')
    saved={n.get('md5') for n in existing}
    for node in source.findall('SharedStrings/SharedString'):
        if node.get('md5') not in saved:existing.append(copy.deepcopy(node))
    OUT.mkdir(parents=True,exist_ok=True)
    (OUT/'placements.json').write_text(json.dumps(placements,indent=2)+'\n',encoding='utf8')
    (OUT/'studio-install.json').write_text(json.dumps(updates,separators=(',',':')),encoding='utf8')
