"""Shared relief kit and source-driven polish for the four existing gameplay zones."""
import json
import math
from pathlib import Path
from xml.etree.ElementTree import Element, ElementTree, SubElement, indent, parse

from build_art import item, part, property_of, rgb, vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/maps/district-style-v1"


def name(node):
    # The legacy cafe names are mojibake in the original XML; retain their stored names.
    return node.findtext('Properties/string[@name="Name"]').replace("Caf\u00c3\u00a9", "Café")


def child(node, label):
    return next(n for n in node.findall("Item") if name(n) == label)


def prop(node, kind, key, value):
    properties = node.find("Properties")
    old = properties.find(f'*[@name="{key}"]')
    if old is not None:
        properties.remove(old)
    property_of(properties, kind, key, value)


def xyz(node):
    return tuple(float(node.findtext(f'Properties/CoordinateFrame[@name="CFrame"]/{k}')) for k in "XYZ")


def paint(node, color, material=272):
    prop(node, "Color3uint8", "Color3uint8", rgb(color))
    prop(node, "token", "Material", material)
    prop(node, "float", "Reflectance", 0)


def stud_surface(node, *faces):
    prop(node, "token", "Material", 256)  # Plastic
    for face in faces:
        prop(node, "token", face+"Surface", 3)  # Studs


def piece(label, pos, size, color, shape="block", yaw=0, roll=0):
    return dict(name=label, position=pos, size=size, color=color, shape=shape, yaw=yaw, roll=roll)


def detail(parent, label, pos, size, color, shape="block", yaw=0, roll=0, solid=False):
    node = part(parent, label, pos, size, color, shape=shape, yaw=yaw, roll=roll)
    prop(node, "float", "Reflectance", 0)
    prop(node, "bool", "CanCollide", str(solid).lower())
    prop(node, "bool", "CanQuery", str(solid).lower())
    return node


def make_kit():
    kit = {}
    bench = []
    for z in (-.51, 0, .51):
        bench.append(piece("Seat slat", (0, .92, z), (5.4, .19, .43), "b28d67"))
    for y in (1.48, 1.94):
        bench.append(piece("Back slat", (0, y, -.72), (5.4, .36, .18), "c3a07a"))
    for x in (-1.85, 1.85):
        bench += [piece("Foot", (x, .4, 0), (.22, .8, 1.22), "536b62"),
                  piece("Back support", (x, 1.13, -.71), (.18, 2.06, .18), "536b62"),
                  piece("Arm", (x, 1.44, -.05), (.22, .18, 1.12), "536b62")]
    kit["Bench"] = bench
    lamp = [piece("Base", (0,.12,0), (.76,.24,.76), "718578"),
            piece("Post", (0,2.5,0), (.24,4.8,.24), "536b62"),
            piece("Collar", (0,4.73,0), (.5,.2,.5), "b6a47e"),
            piece("Warm lens", (0,5.2,0), (.65,.72,.65), "efd4a1"),
            piece("Housing base", (0,4.84,0), (.87,.15,.87), "536b62")]
    for x in (-.35,.35):
        for z in (-.35,.35):
            lamp.append(piece("Lens frame", (x,5.2,z), (.09,.79,.09), "536b62"))
    for side in (-1,1):
        lamp.append(piece("Hipped cap", (0,5.76,side*.26), (1.05,.35,.52), "536b62", "wedge", 180 if side > 0 else 0))
    kit["Lantern"] = lamp
    planter = [piece("Clay base", (0,.4,0), (2.5,.8,1.5), "ac7b64"),
               piece("Clay rim", (0,.83,0), (2.7,.16,1.7), "c39576"),
               piece("Soil", (0,.93,0), (2.35,.07,1.35), "685e4b")]
    for x,z,s,c in ((-.72,0,.82,"718c67"),(0,.15,1,"88a277"),(.75,-.1,.78,"678560")):
        planter.append(piece("Leaves", (x,1.28,z), (s,1.0,s), c, "ball"))
    kit["Planter"] = planter
    rail = []
    for x in (-3,0,3):
        rail += [piece("Post", (x,1.35,0), (.38,2.7,.4), "8a745a"),
                 piece("Post cap", (x,2.74,0), (.51,.14,.53), "c6ae86")]
    for y in (1.13,2.22):
        for segment in range(8):
            x = -2.625+segment*.75
            sag = .13*math.sin((x+3)*math.pi/3)**2
            rail.append(piece("Rope", (x,y-sag,0), (.78,.1,.1), "d0b990", roll=-7*math.sin((x+3)*2*math.pi/3)))
    kit["RopeRail"] = rail
    crate = [piece("Crate bottom", (0,.1,0), (2.8,.2,2), "9f7b57")]
    for side in (-1,1):
        for y in (.43,.92,1.41):
            crate += [piece("Side slat", (0,y,side*.95), (2.8,.36,.15), "bb966b"),
                      piece("End slat", (side*1.32,y,0), (.16,.36,1.8), "ae875f")]
        for z in (-.83,.83):
            crate.append(piece("Corner", (side*1.16,.85,z), (.19,1.6,.19), "88694f"))
    for x in (-.68,0,.68):
        crate.append(piece("Fish", (x,.45,0), (.42,.27,1.45), "91aeb0", "ball", yaw=12))
    kit["FishCrate"] = crate
    awning = []
    # The shallow curve is shared by both cafe windows and the fish stall.
    for stripe in range(10):
        color = "dfcba6" if stripe%2 else "a96f5c"
        for row in range(3):
            awning.append(piece("Canvas", (-2.7+stripe*.6,-.10*row*row,.45+row*.68), (.6,.12,.74), color))
        awning.append(piece("Scallop", (-2.7+stripe*.6,-.62,2.05), (.58,.5,.12), color, "ball"))
    kit["CafeAwning"] = awning
    vent = [piece("Plinth", (0,.12,0), (3.4,.24,2.6), "9a9b87"),
            piece("Housing", (0,.9,0), (2.8,1.5,2), "83938a"),
            piece("Top cap", (0,1.74,0), (3.15,.22,2.3), "b3b5a0")]
    for y in (.5,.8,1.1,1.4):
        vent.append(piece("Louvre", (0,y,1.06), (2.35,.12,.16), "526b63"))
    kit["RoofVent"] = vent
    skiff = [piece("Hull preview", (0,.55,0), (3.8,1.1,7.8), "749394", "ball"),
             piece("Interior preview", (0,1,0), (3.15,.28,6.5), "ba9a74", "ball")]
    for z in (-1.8,1.4):
        skiff.append(piece("Seat", (0,1.05,z), (3.05,.17,.65), "d1b58c"))
    skiff.append(piece("Oar", (.2,1.25,0), (5.0,.12,.2), "997654", yaw=28))
    kit["Skiff"] = skiff
    return kit


def apply(district):
    kit = make_kit()
    uploaded = json.loads((OUT / "uploaded-assets.json").read_text())
    bounds = {m["name"]:m for m in json.loads((OUT / "mesh-validation.json").read_text())["meshes"]}
    placements = []
    scenery = parse(ROOT / "assets/DistrictScenery.rbxmx").getroot().find("Item")
    # The old alley props remain behind at its retired coordinates in the source.
    for group in list(scenery):
        if group.tag == "Item" and name(group) == "The Alley":
            scenery.remove(group)
    relief, _ = item(district, "Folder", "District Relief")

    def portal(parent, hub, width=8, ground=.5):
        x,_,z=xyz(hub)
        prop(hub,"float","Transparency",1)
        prop(hub,"bool","CanCollide","false")
        prop(hub,"bool","CanQuery","false")
        for side in (-1,1):
            detail(parent,"Gate pier",(x+side*width/2,ground+3,z),(.65,6,.75),"8a9d89",solid=True)
            detail(parent,"Gate capital",(x+side*width/2,ground+6,z),(.95,.28,1),"dcc8a4")
        detail(parent,"Gate lintel",(x,ground+6.28,z),(width+1.1,.42,1.1),"dcc8a4")
        detail(parent,"Gate inlay",(x,ground+6.3,z+.57),(width-.7,.17,.08),"6c8978")

    def place(parent, master, origin, yaw=0):
        model, _ = item(parent, "Model", master)
        _, p = item(model, "StringValue", "Detail Master")
        property_of(p, "string", "Value", master)
        placements.append(dict(master=master, position=origin, yaw=yaw))
        angle = math.radians(yaw)
        b=bounds[master]
        lo,hi=b["min_metres"],b["max_metres"]
        x,y,z=(lo[0]+hi[0])/.56,(lo[2]+hi[2])/.56,-(lo[1]+hi[1])/.56
        center=(origin[0]+x*math.cos(angle)+z*math.sin(angle),origin[1]+y,
                origin[2]-x*math.sin(angle)+z*math.cos(angle))
        s=b["size_metres"]
        node=detail(model,master,center,(s[0]/.28,s[2]/.28,s[1]/.28),"ffffff",yaw=yaw)
        node.set("class","MeshPart")
        properties=node.find("Properties")
        properties.remove(properties.find('token[@name="shape"]'))
        vector(properties,"InitialSize",(s[0],s[2],s[1]))
        for key,url in (("MeshId","rbxassetid://"+uploaded["meshes"][master]),("TextureID",uploaded["texture"])):
            content=SubElement(properties,"Content",name=key)
            SubElement(content,"url").text=url
        if master == "Lantern":
            _, light = item(node,"PointLight","Lantern Glow")
            property_of(light,"float","Brightness",.35)
            property_of(light,"float","Range",10)
        return model

    # Replace repeated old props rather than decorating over them.
    for group in scenery.findall("Item"):
        old = list(group.findall("Item"))
        for n in old:
            label = name(n)
            if label in {"Terracotta Planter", "Lantern Post", "Bench Seat", "Fishing Skiff Hull"}:
                x,y,z = xyz(n)
                master, ground = {"Terracotta Planter":("Planter",y-.4),"Lantern Post":("Lantern",y-2.8),
                                  "Bench Seat":("Bench",.5),"Fishing Skiff Hull":("Skiff",-.1)}[label]
                place(group, master, (x,ground,z))
            if label in {"Terracotta Planter","Plant Canopy","Lantern Post","Lantern Cap","Lantern Glass",
                         "Bench Seat","Bench Back","Bench Foot","Cafe Canvas Stripe","Dock Seam","Mooring Bollard",
                         "Fishing Skiff Hull","Fishing Skiff Gunwale","Oar","Roof parapet","Parapet finial","Ceramic Tile Inset"}:
                group.remove(n)
            elif n.get("class") in {"Part","WedgePart"}:
                prop(n,"float","Reflectance",0)
                if label not in {"Lily Pad", "Water Lily"}:
                    prop(n,"token","Material",272)

    park, _ = item(relief,"Folder","City Park")
    lawn = child(district,"City Park")
    paint(lawn,"89c96b")
    stud_surface(lawn,"Top")
    paint(child(district,"Garden Path"),"d2c4a6")
    paint(child(district,"Pond"),"53bdc8")
    prop(child(district,"Pond"),"float","Transparency",0)
    for n in list(district.findall("Item")):
        if name(n) == "Tree Canopy":
            x,y,z=xyz(n)
            if x==38 and z==-167:x,z=52,-169
            district.remove(n)
            for dx,dy,dz,s,c in ((0,.6,0,5.1,"789568"),(-1.6,-.4,.2,4.4,"66885e"),(1.7,0,.3,4.3,"8ca776"),(0,-.5,1.8,4.2,"72935f"),(0,-.2,-1.8,4.2,"819e70")):
                node=detail(park,"Canopy cluster",(x+dx,y+dy,z+dz),(s,s*.92,s),c,"ball")
                prop(node,"token","Material",816)
        elif name(n)=="Tree Trunk":
            paint(n,"9e815f")
            if xyz(n)[0]==38 and xyz(n)[2]==-167:
                n.find('Properties/CoordinateFrame[@name="CFrame"]/X').text="52"
                n.find('Properties/CoordinateFrame[@name="CFrame"]/Z').text="-169"
    for z in range(-172,-116,4):
        detail(park,"Path joint",(72,.582,z),(11.7,.025,.075),"b6aa90")
    for x in (65.8,78.2):
        detail(park,"Path edge",(x,.61,-145),(.3,.22,57),"e1d0ac")
    # Pond coping stays low so every fishing approach remains open.
    for z in (-161.7,-136.3):
        for i in range(10):
            detail(park,"Pond coping",(82.7+i*2.95,.73,z),(2.82,.35,.8),"c8bba0")
    for x in (81.2,110.8):
        for z in range(-160,-136,3):
            if x==81.2 and -154<=z<=-145:continue
            detail(park,"Pond coping",(x,.73,z),(.8,.35,2.8),"c8bba0")
    pier=child(district,"Fishing Pier")
    paint(pier,"ab8965")
    for i in range(7):
        detail(park,"Fishing deck board",(84,1.515,-152+i),(6.9,.075,.9),"c3a078" if i%2 else "b9956e")
    for x in (81,87):
        for z in (-152,-146):
            detail(park,"Fishing deck post",(x,1.7,z),(.27,1.3,.27),"827459")
    for x in (51,88):
        detail(park,"Bench apron",(x,.53,-126),(8,.08,5),"cabc9c")
    for x,z in ((38,-157),(46,-143),(55,-172),(104,-130)):
        detail(park,"Planting island",(x,.54,z),(7,.09,4.5),"819566","ball")
        for dx in (-1.9,0,1.9):
            detail(park,"Low shrub",(x+dx,1,z),(2.2,1.2,2.2),"78925f","ball")

    town=child(district,"Old Town")
    cafe=child(town,"Café")
    paint(cafe,"e7a473")
    square = child(town,"Cobblestone Square")
    paint(square,"dec69e")
    stud_surface(square,"Top")
    paint(child(town,"Café Patio"),"d1c2a2")
    oldroof=child(town,"Café Roof")
    x,y,z=xyz(oldroof)
    size=tuple(float(oldroof.findtext(f'Properties/Vector3[@name="size"]/{k}')) for k in "XYZ")
    town.remove(oldroof)
    town_details,_=item(relief,"Folder","Old Town")
    for side in (-1,1):
        detail(town_details,"Cafe pitched roof",(x,y+.7,z+side*size[2]/4),(size[0]+.5,2.3,size[2]/2),"a87059","wedge",180 if side>0 else 0)
        detail(town_details,"Cafe fascia",(x,y-.45,z+side*size[2]/2),(size[0]+1,.36,.42),"e1cba4")
        for row in range(4):
            offset=(row+.5)*size[2]/8
            detail(town_details,"Roof course",(x,y+1.87-offset*2.3/(size[2]/2),z+side*offset),(size[0]-.2,.07,.13),"c18a69")
    for n in list(town.findall("Item")):
        label=name(n)
        if label=="Café Awning":town.remove(n)
        elif label=="Café Window":
            x,y,z=xyz(n);paint(n,"6f9690")
            for dx in (-3,3): detail(town_details,"Window jamb",(x+dx,y,z-.2),(.25,3.8,.35),"e6cfaa")
            detail(town_details,"Window sill",(x,y-1.9,z-.35),(6.6,.24,.8),"e6cfaa")
            detail(town_details,"Window mullion",(x,y,z-.2),(.15,3.6,.3),"e6cfaa")
            place(town_details,"CafeAwning",(x,7.2,-137.9),180)
        elif label=="Lamp Post":
            x,_,z=xyz(n)
            place(town_details,"Lantern",(x,.5,z))
            town.remove(n)
        elif label=="Lamp":town.remove(n)
        elif label=="Table Base":paint(n,"536b62")
        elif label=="Brick Terrace":
            paint(n,"c98658")
            stud_surface(n,"Left","Right")
            x,y,z=xyz(n)
            detail(town_details,"Terrace coping",(x,3.98,z),(2.5,.3,38.5),"decaab")
        elif label in {"Café Sign","Patio Table","Smoked Salmon Counter","Hidden Chest"}:paint(n,"a4805e")
    for x in (189,223):
        detail(town_details,"Cafe corner pier",(x,6,-137.7),(.6,10.8,.45),"e0c8a1")
    stud_surface(detail(town_details,"Cafe plinth",(206,1,-137.72),(34.5,.55,.45),"bb774d"),"Front")
    detail(town_details,"Cafe door",(206,3.75,-137.85),(3.4,5.4,.25),"57766a")
    detail(town_details,"Door inset",(206,4.3,-138),(2.6,3.6,.12),"8aa69a")
    detail(town_details,"Door lintel",(206,6.6,-138),(4,.3,.5),"e0c8a1")
    for dx in (-1.9,1.9):detail(town_details,"Door jamb",(206+dx,3.7,-138),(.28,5.6,.5),"e0c8a1")
    for x in (179,233):
        for z in (-157,-149):
            detail(town_details,"Courtyard paver",(x,.54,z),(7.5,.07,7.5),"c8bba0")
    for x in (197,215):
        for dx in (-3.2,3.2):place(town_details,"Bench",(x+dx,.5,-147),90 if dx<0 else -90)
    chest=child(town,"Hidden Chest")
    x,y,z=xyz(chest)
    detail(town_details,"Chest lid",(x,y+.88,z),(2.84,.2,2.02),"b29269")
    for dx in (-.82,.82):
        detail(town_details,"Chest binding",(x+dx,y,z-1),(.15,1.6,.12),"ceb581")
        detail(town_details,"Chest binding",(x+dx,y+1,z),(.15,.06,2),"ceb581")
    detail(town_details,"Chest latch",(x,y+.24,z-1.08),(.32,.48,.12),"d8c18d")

    harbor=child(district,"Fisherman's Pier")
    dock,_=item(relief,"Folder","Fisherman's Pier")
    paint(child(harbor,"Pier Deck"),"947958")
    paint(child(harbor,"Harbor Water"),"45b8c6")
    prop(child(harbor,"Harbor Water"),"float","Transparency",0)
    for i in range(28):
        board = detail(dock,"Deck board course",(330,.54,-181+i*2),(75.8,.08,1.9),"ce9964" if i%3 else "dbad77")
        if i in (0,1,26,27):
            stud_surface(board,"Top")
    for z in (-182,-126):
        detail(dock,"Dock fascia",(330,.05,z),(76.5,1.0,.38),"776a53")
    for z in (-180,-127):
        for x in (302,314,326,338,350,362):place(dock,"RopeRail",(x,.6,z))
    for z in (-170,-146,-134):place(dock,"RopeRail",(367.7,.6,z),90)
    paint(child(harbor,"Bluefin Tuna Counter"),"93a49c")
    paint(child(harbor,"Pier Fishing Spot"),"ba9c76")
    for x,z,yaw in ((305,-168,10),(309,-169,0),(316,-171,80)):
        place(dock,"FishCrate",(x,.6,z),yaw)
    for x in (310,318):
        detail(dock,"Fish market post",(x,3.2,-166),(.28,5.2,.28),"74877b")
    for dx in (-2,2):place(dock,"CafeAwning",(314+dx,5.9,-168),0)
    for x,z in ((299,-158),(357,-173),(360,-131)):
        detail(dock,"Dock pile",(x,-.1,z),(.8,3.4,.8),"807359","cylinder",roll=90)
        detail(dock,"Pile collar",(x,1.1,z),(.35,1.02,1.02),"c1ab85","cylinder",roll=90)

    rooftops=child(district,"Mansion Rooftops")
    roof,_=item(relief,"Folder","Mansion Rooftops")
    paint(child(rooftops,"Mansion Roof Deck"),"bdb69f")
    paint(child(rooftops,"Gold Trim North"),"ddc7a1")
    paint(child(rooftops,"Golden Koi Counter"),"a5b6a2")
    # A wall below the deck gives the elevated space a readable building silhouette.
    detail(roof,"Mansion drum",(330,13.5,-260),(70,28,54),"c6b19a",solid=True)
    for x in (294.4,365.6):
        stud_surface(detail(roof,"Roof parapet",(x,29.3,-260),(.65,1.6,55.2),"d79762",solid=True),"Left","Right")
        detail(roof,"Parapet coping",(x,30.15,-260),(.95,.22,55.7),"e3d0ad")
    stud_surface(detail(roof,"North parapet",(330,29.3,-287.4),(71.2,1.6,.65),"d79762",solid=True),"Back")
    for x in (309,351):
        stud_surface(detail(roof,"South parapet",(x,29.3,-232.5),(29,1.6,.65),"d79762",solid=True),"Front")
    for x in range(299,364,8):
        for z in (-277,-269,-261,-253,-245,-237):
            edge = x in (299,363) or z in (-277,-237)
            tile = detail(roof,"Terrace paver",(x,28.54,z),(7.8,.06,7.8),"e5b880" if edge else "f2dbaf")
            if edge:
                stud_surface(tile,"Top")
    for x in (304,320):
        for z in (-276,-261):
            detail(roof,"Pergola post",(x,32.3,z),(.42,7.6,.42),"8c9c88")
        detail(roof,"Pergola beam",(x,36.2,-268.5),(.55,.55,17),"b8bea0")
    for z in range(-276,-260,3):
        detail(roof,"Pergola rafter",(312,36.58,z),(17.4,.3,.6),"b8bea0")
    for x,z in ((355,-279),(355,-273),(342,-280)):place(roof,"RoofVent",(x,28.58,z))
    for x in (306,354):place(roof,"Bench",(x,28.6,-246),180)
    for x in (304,316,328,340,352):
        detail(roof,"Mansion window inset",(x,17,-232.85),(4,5,.18),"6e8e87")
        detail(roof,"Mansion sill",(x,14.4,-232.65),(4.5,.24,.55),"dfcaaa")

    for parent,hub,width in ((park,child(district,"Alley Gate"),11),
                             (park,child(district,"Old Town Gate"),8),
                             (town_details,child(town,"City Park Return"),8),
                             (town_details,child(town,"Fisherman's Pier Gate"),8),
                             (dock,child(harbor,"Old Town Return"),8),
                             (dock,child(harbor,"Mansion Rooftops Gate"),8),
                             (roof,child(rooftops,"Pier Return"),8)):
        portal(parent,hub,width,28.5 if parent is roof else .5)

    for parent,hub,color in ((town_details,child(town,"Smoked Salmon Counter"),"85ba90"),
                             (dock,child(harbor,"Bluefin Tuna Counter"),"49b3aa"),
                             (roof,child(rooftops,"Golden Koi Counter"),"98c985")):
        x,y,z=xyz(hub)
        w,h,d=(float(hub.findtext(f'Properties/Vector3[@name="size"]/{k}')) for k in "XYZ")
        paint(hub,color)
        stud_surface(hub,"Front","Back","Left","Right")
        detail(parent,"Counter top",(x,y+h/2+.1,z),(w+.3,.2,d+.3),"dfceb0")
        detail(parent,"Counter plinth",(x,y-h/2+.12,z),(w+.12,.24,d+.12),"6e8778")
        for dx in (-w*.3,0,w*.3):
            detail(parent,"Fish display",(x+dx,y+h/2+.31,z),(.34,.24,min(d*.7,1.4)),"9caeaa","ball")

    for n in district.iter("Item"):
        if n.get("class") in {"Part","WedgePart"}:
            prop(n,"float","Reflectance",0)
    # Keep the modelling recipe and placement schedule next to the Blender exports.
    OUT.mkdir(parents=True,exist_ok=True)
    (OUT/"detail-kit.json").write_text(json.dumps(dict(units="stud",front="+Z",masters=kit,placements=placements),indent=2)+"\n",encoding="utf8")
    root=Element("roblox",version="4")
    root.append(scenery)
    # Independent source files need their own unique referents.
    refs={n.get("referent"):f"StyledScenery{i}" for i,n in enumerate(root.iter("Item"))}
    for n in root.iter("Item"):n.set("referent",refs[n.get("referent")])
    for n in root.iter("Ref"):n.text=refs.get(n.text,"null")
    indent(root)
    ElementTree(root).write(ROOT/"assets/DistrictSceneryP01.rbxmx",encoding="utf8",xml_declaration=True)
    return scenery
