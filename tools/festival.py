"""Build festival scenery and the static trading plaza from existing district meshes and two Store plants."""
import copy
import math
from xml.etree import ElementTree as ET

from build_art import ASSETS, item, part, property_of, vector
from district_style import name, prop, stud_surface

# Store listing, mesh, texture, original mesh dimensions, authored display dimensions.
PLANTS = {
    "Lotus": (117478740660567,80636535828802,72229883171075,(1.923,.6705,2),(1.923,.6705,2)),
    "Palm pot": (107474963669491,94326697214167,139489461416362,(1.188,2.431,1.186),(4.17,8.53,4.164)),
}
CREAM, CORAL, TEAL, GOLD, PINK = "fff0c9","ef5948","12afa7","ffbf34","fa729a"
COLORS = (CORAL,GOLD,TEAL,PINK,CREAM)


def build(district, scenery, harbor_stalls=True):
    library = {}
    for source in (district, scenery):
        for mesh in source.iter("Item"):
            if mesh.get("class") == "MeshPart":
                library.setdefault(name(mesh), mesh)

    def block(label,x,y,z,w,h,d,color,shape="block",yaw=0,roll=0,material="plastic"):
        return part(group,label,(x,y,z),(w,h,d),color,material,shape,yaw,roll)

    def disc(x,y,z,r,h,color,material="plastic"):
        block("Round trim",x,y,z,h,r*2,r*2,color,"cylinder",roll=90,material=material)

    def asset(key,x,y,z,scale=1,yaw=0):
        if key in PLANTS:
            _,mid,tex,initial,size=PLANTS[key]
        else:
            source=library[key].find("Properties")
            initial,size=[tuple(float(source.findtext(f'Vector3[@name="{k}"]/{a}')) for a in "XYZ") for k in ("InitialSize","size")]
        w,h,d=[v*scale for v in size]
        if key=="Lantern":
            factor=12/h
            w,h,d=w*factor,12,d*factor
        obj=block(key,x,y+h/2,z,w,h,d,"ffffff",yaw=yaw)
        obj.set("class","MeshPart")
        props=obj.find("Properties")
        props.remove(props.find('token[@name="shape"]'))
        vector(props,"InitialSize",initial)
        if key in PLANTS:
            for field,value in (("MeshId",mid),("TextureID",tex)):
                ET.SubElement(ET.SubElement(props,"Content",name=field),"url").text=f"rbxassetid://{value}"
            prop(obj,"bool","DoubleSided","true")
        else:
            for field in ("MeshId","TextureID"):
                props.append(copy.deepcopy(source.find(f'Content[@name="{field}"]')))

    def festoon(x,z,length,base,posts=True,lift=0):
        if posts:
            for end in (-1,1):
                block("Festival pole",x+length/2*end,base+5+lift/2,z,.24,10+lift,.24,"624454")
                disc(x+length/2*end,base+10+lift,z,.26,.35,GOLD)
        base+=lift
        for sign in (-1,1):
            block("Cord",x+sign*length/4,base+9.2,z,math.hypot(length/2,1.4),.09,.09,"453849",roll=sign*math.degrees(math.atan2(1.4,length/2)))
        for i in range(11):
            t=(i-5)/11
            block("Paper lantern",x+length*t,base+7.98+abs(t)*2.8,z,.95,1.14,.95,COLORS[i%5],"ball",material="neon")

    def garden(x,y,z,tree,scale=.65):
        disc(x,y+.33,z,3.65,.65,"d97754")
        disc(x,y+.71,z,3.82,.22,CREAM)
        disc(x,y+.87,z,3.55,.16,"6abb58")
        asset(tree,x,y+.9,z,scale,30)
        for i in range(5):
            angle=i*math.tau/5
            asset("Lotus",x+2.4*math.sin(angle),y+.92,z+2.4*math.cos(angle),.9,i*46)

    def export(root,filename):
        ET.indent(root)
        ET.ElementTree(root).write(ASSETS/filename,encoding="utf-8",xml_declaration=True)

    root=ET.Element("roblox",version="4")
    scene,_=item(root,"Folder","Festival")
    group,_=item(scene,"Folder","Harbor Lights")
    # Keep the fishing platform (350,-158) and both wild spawn lanes clear.
    festoon(327,-151,38,.58)
    festoon(331,-131,46,.58)
    for x,z in [(298,-162),(358,-135),(305,-151),(370,-185)]:
        asset("Lantern",x,.58,z)
        asset("Palm pot",x+2,.58,z,.78,40)
    for x,z in ([(315,-134),(346,-169)] if harbor_stalls else []):
        block("Canopy ridge",x,5.69,z,12,.28,.42,"78454a")
        for i in range(9):
            tint=CREAM if i%2 else (CORAL if x==315 else TEAL)
            block("Canvas",x+(i-4)*1.4,5.97,z,1.4,.32,5.6,tint)
            block("Valance",x+(i-4)*1.4,5.5,z+2.67,1.4,.9,.32,tint)
        for side in (-1,1):
            block("Booth post",x+side*5.7,3,z,.36,5.1,.36,TEAL)
            asset("FishCrate",x+side*3.5,.58,z+1,1.25,side*10)
        asset("Planter",x,.58,z,1.45)
        for i in range(3):
            asset("Lotus",x+(i-1)*1.16,2.63,z,.76,i*20)
    for x,z,rot in [(379,-130,18),(373,-179,12)]:
        asset("Skiff",x,-.12,z,1.25,rot)
        block("Mast",x,4.75,z,.19,9,.19,"925335")
        for i in range(3):
            block("Spinnaker",x+1.5-i*.4,4+i*1.6,z,3-i*.8,1.6,.14,CREAM if i==1 else CORAL)
    x,z=384,-158
    for i in range(5):
        disc(x,2.08+i*3,z,3.3-i*.23,3,CORAL if i%2==0 else CREAM)
    for y,r,h,c in [(1,4,.9,TEAL),(15.9,3.2,.65,"344664"),(17.65,1.84,3,GOLD),(19.3,2.6,.5,CORAL),(19.9,1.85,.8,CORAL),(20.6,.86,.6,GOLD)]:
        disc(x,y,z,r,h,c,"neon" if y==17.65 else "plastic")
    for dx in (-1.4,1.4):
        for dz in (-1.4,1.4):
            block("Beacon frame",x+dx,17.7,z+dz,.23,3,.23,"344664")
    for y in (5,11):
        block("Porthole",x,y,z+3.35-y*.078,.36,1.62,1.62,"284968","cylinder",yaw=90)
    group,_=item(scene,"Folder","Lotus Terrace")
    for x,z in [(300,-281),(358,-241),(300,-241),(336,-281)]:
        garden(x,28.57,z,"MapleGold" if x==300 else "MapleGreen")
    for x,z in [(303,-258),(321,-258),(330,-270),(293,-268),(360,-262),(338,-250)]:
        asset("Palm pot",x,28.57,z,.83,x)
    for z in (-263,-249):
        festoon(312,z,24,28.5)
    for x,z in [(288,-282),(355,-253),(350,-278),(322,-251)]:
        asset("Lantern",x,28.57,z)
    for x,z in [(347,-256),(339,-266)]:
        disc(x,28.88,z,5,.65,"de8561")
        disc(x,29.24,z,5.1,.2,CREAM)
        disc(x,29.38,z,4.64,.15,"2ec3cd")
        for i,(dx,dz) in enumerate([(-2,-1),(1.5,2),(1,-2)]):
            disc(x+dx,29.49,z+dz,1.28,.08,"40996f")
            asset("Lotus",x+dx,29.51,z+dz,1.18,i*60)
    for x in (311,319,341,349):
        asset("Planter",x,28.57,-236,1.5)
    export(root,"Festival.rbxmx")

    root=ET.Element("roblox",version="4")
    plaza,_=item(root,"Model","Trading Plaza")

    def solid(node,*faces):
        stud_surface(node,*faces)
        for key in ("CanCollide","CanTouch","CanQuery"):
            prop(node,"bool",key,"true")

    floor=part(plaza,"Market Courtyard",(-95,.5,-116),(58,1,55),"e8c38b")
    solid(floor,"Top")
    entrance=part(plaza,"Plaza Entrance",(-95,1.05,-116),(5,.1,5),"ffffff",alpha=1)
    entrance.set("class","SpawnLocation")
    prop(entrance,"bool","Enabled","false")
    prop(entrance,"bool","Neutral","true")
    prop(entrance,"int","Duration",0)

    group,_=item(plaza,"Model","Gardens")
    for x in (-117,-73):
        for z in (-136,-96):
            if z==-136:
                garden(x,1.0,z,"MapleGold")
            else:
                garden(x+(-2.5 if x<-95 else 2.5),1.0,z,"MapleGreen",.43)
        asset("Bench",x,1,-110,1.25,90 if x==-117 else -90)
        for z in (-103,-117):
            asset("Lantern",x,1,z,1.15)
    group,_=item(plaza,"Model","String Lights")
    for z in (-133,-102):
        festoon(-95,z,34,1,lift=8 if z==-102 else 0)
    for x,label in ((-110,"Coral Stall"),(-80,"Teal Stall")):
        group,_=item(plaza,"Model",label)
        counter=block("Trade Counter",x,2.3,-124,10,2.6,3.5,"43a694")
        solid(counter,"Front","Back")
        block("Canopy",x,6,-124,11,.3,5,"e26d51",material="fabric")
        for offset in (-4.2,4.2):
            block("Canopy Post",x+offset,3.3,-125.3,.22,5.3,.22,"6c5046",material="wood")
        for side in (-1,1):
            asset("Palm pot",x+side*6.8,1,-124,.85,30)
            asset("Planter",x+side*4,1,-127)
        for i in range(7):
            shade=CREAM if i%2 else (CORAL if x==-110 else TEAL)
            block("Striped canopy",x+(i-3)*1.56,6.21,-124,1.56,.14,5.02,shade)
            block("Striped valance",x+(i-3)*1.56,5.86,-121.49,1.56,.8,.24,shade)
        for i in range(3):
            asset("Lotus",x+(i-1)*2.8,3.6,-124,.98,50*i)
    # Entrance is at (-95,-116). Place the fountain behind the arrival point.
    group,_=item(plaza,"Model","Paw Fountain")
    x,z=-95,-130
    for y,r,h,color in [(1.32,6,.62,TEAL),(1.87,5.6,.55,CREAM),(2.19,5.1,.18,"31cdeb"),(3,1.7,1.7,TEAL),(4,2.45,.38,GOLD),(4.25,2.2,.18,"30d2dd")]:
        disc(x,y,z,r,h,color)
    for side in (-1,1):
        asset("Lotus",x+side*3.7,2.28,z+1.3,1.2)
        block("Waterfall",x+side*2.05,3.17,z,.36,2.2,1.1,"60efef")
    block("Paw medallion",x,7,z,1.2,6.2,6.2,"f4962e","cylinder",yaw=90)
    block("Paw gold",x,7,z+.14,1.2,5.6,5.6,GOLD,"cylinder",yaw=90)
    for dx,dy,r in [(0,-.62,1.16),(-1.72,.54,.49),(-.67,1.48,.55),(.67,1.48,.55),(1.72,.54,.49)]:
        block("Paw pad",x+dx,7+dy,z+.87,.38,r*2,r*2,"783927","cylinder",yaw=90)
    group,_=item(plaza,"Model","Walkway")
    for i in range(6):
        block("Market tile",x,1.015,-120+i*4,7,.03,3.75,"fff0c0" if i%2 else "ffdd96")
    group,_=item(plaza,"Model","Weekly Paw Cup")
    for dx,label,color in [(-16,"Server","22caa4"),(16,"Global","9862ef")]:
        x=-95+dx
        for offset in (-4.6,4.6):
            block("Post",x+offset,7,-92,.55,12,.55,"483450")
            disc(x+offset,13.2,-92,.48,.5,GOLD)
        block("Frame",x,7.8,-92,10.5,10.6,.7,color)
        block(label,x,7.8,-92.4,10,10,.2,"221e40")
        block("Footing",x,2,-92,11,.6,2,color)
    for rank,dx,h,color in [(1,0,3,GOLD),(2,6,2.2,"b4d9ee"),(3,-6,1.6,"ea8756")]:
        x=-95+dx
        block("Podium "+str(rank),x,1+h/2,-95,5.6,h,5,color)
        block("Top "+str(rank),x,1+h,-95,5.9,.24,5.3,CREAM)
        block("Ribbon",x,1.27,-95,5.85,.35,5.2,"453659")
    block("Marquee",-95,12,-92,19,3,.65,"4b288c")
    block("Marquee trim",-95,13.6,-92,19.4,.28,.9,GOLD)
    block("Enter cup",-95,1.08,-100,7,.16,3,"8346e4")
    export(root,"TradingPlaza.rbxmx")
