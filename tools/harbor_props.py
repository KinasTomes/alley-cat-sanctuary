"""Reuse the approved harbor meshes on the current pier layout."""
import copy
import math
from build_art import part
from district_style import name, child, prop, xyz, stud_surface, paint

def apply(harbor, masters, stalls_only=False):
    def geometry(model):
        for p in list(model.findall("Item")):
            if p.get("class") in {"Part","WedgePart","MeshPart","Model"} and name(p)!="Pivot":
                model.remove(p)

    def mesh(model,key,x,y,z,scale=1,yaw=0,stretch=1):
        source=masters[key]
        node=copy.deepcopy(source)
        for p in list(node.findall("Item")):node.remove(p)
        props=node.find("Properties")
        dims=props.find('Vector3[@name="size"]')
        for axis,factor in zip("XYZ",(scale*stretch,scale,scale)):
            dims.find(axis).text=str(float(dims.findtext(axis))*factor)
        h=float(dims.findtext("Y"))
        if key=="Lantern":
            for axis in "XYZ":dims.find(axis).text=str(float(dims.findtext(axis))*12/h)
            h=12
        frame=part(model,"temporary",(x,y+h/2,z),(1,1,1),"ffffff",yaw=yaw)
        props.remove(props.find('CoordinateFrame[@name="CFrame"]'))
        props.append(copy.deepcopy(frame.find('Properties/CoordinateFrame[@name="CFrame"]')))
        model.remove(frame)
        prop(node,"bool","CanCollide","false")
        prop(node,"bool","CanQuery","false")
        prop(node,"bool","CanTouch","false")
        model.append(node)
        return node

    for model in harbor.findall("Item"):
        asset=next((v.findtext('Properties/string[@name="Value"]') for v in model.findall("Item") if name(v)=="asset"),"")
        if asset not in {"D02","E05","S01"}:continue
        if stalls_only and asset!="S01":continue
        x,y,z=xyz(child(model,"Pivot"))
        if asset=="D02":
            points=[xyz(p)[0] for p in model.findall("Item") if p.get("class")=="Part" and name(p)!="Pivot"]
            start,end=min(points),max(points)
            geometry(model)
            count=math.ceil((end-start)/6)
            width=(end-start)/count
            for i in range(count):
                mesh(model,"RopeRail",start+(i+.5)*width,1,z,stretch=width/6)
            # End posts and rope are one shared mesh. Keep collision below the rope.
            for i in range(count+1):
                p=part(model,"Rail collision",(start+i*width,2.2,z),(.32,2.4,.32),"9d8061",alpha=1)
                prop(p,"bool","CanCollide","true")
        elif asset=="E05":
            geometry(model)
            mesh(model,"Skiff",x,-.2,z,1.55,yaw=12 if x<1200 else -14)
        else:
            geometry(model)
            teal="e89839" if y>0 else "45afa7" if x>1070 else "ee735d"
            counter=part(model,"Market Counter",(x,1.8,z),(14,3.3,5.8),teal)
            stud_surface(counter,"Front","Back")
            prop(counter,"bool","CanCollide","true")
            part(model,"Timber countertop",(x,3.53,z),(14.6,.26,6.2),"bf925c","wood")
            for sx in (-1,1):
                for sz in (-1,1):
                    part(model,"Canopy post",(x+sx*6.7,4.1,z+sz*2.6),(.32,7.9,.32),"647f70","wood")
                    part(model,"Post foot",(x+sx*6.7,.45,z+sz*2.6),(.65,.7,.65),"465e5a")
            for sz in (-1,1):
                part(model,"Roof beam",(x,7.78,z+sz*2.75),(15.4,.3,.35),"956745","wood")
            for i in range(11):
                color="fff0c9" if i%2 else teal
                for side in (-1,1):
                    part(model,"Canvas stripe",(x+(i-5)*1.4,8.08,z+side*1.6),(1.4,.16,3.45),color,roll=0)
                part(model,"Canvas valance",(x+(i-5)*1.4,7.69,z-3.22),(1.4,.75,.17),color)
            for i in range(3):
                mesh(model,"FishCrate",x+(i-1)*4.2,3.68,z,1.2)
            mesh(model,"FishCrate",x-5.3,.2,z-5.1,1.1,yaw=-12)
            mesh(model,"FishCrate",x-5.1,1.66,z-5.0,1,yaw=6)
            mesh(model,"Lantern",x+8.8,.16,z-2,1.15)
            for p in model.findall("Item"):
                if name(p)=="Pivot":continue
                height=p.find('Properties/CoordinateFrame[@name="CFrame"]/Y')
                if height is not None:height.text=str(float(height.text)+y-.15)
