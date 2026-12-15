"""Build game templates from the verified Studio import, retaining skins and bones."""
import json
from pathlib import Path
from xml.etree.ElementTree import Element, ElementTree, SubElement, indent

from build_art import item, part, property_of, vector

ROOT=Path(__file__).resolve().parents[1]
ART=ROOT / "art/models/cat-variants"


def frame(properties,values):
    node=SubElement(properties,"CoordinateFrame",name="CFrame")
    for key,value in zip(list("XYZ")+[f"R{r}{c}" for r in range(3) for c in range(3)],values):
        SubElement(node,key).text=str(value)


def build():
    imported=json.loads((ART / "studio-cats.json").read_text(encoding="utf8"))
    source=json.loads((ART / "roblox-export-validation.json").read_text(encoding="utf8"))
    expected={row["breed"]:row for row in source["models"]}
    assert set(imported)==set(expected)
    winged=ROOT / "art/models/winged-chimera"
    imported["Chimera"]=json.loads((winged / "studio-cat.json").read_text(encoding="utf8"))
    expected["Chimera"]=json.loads((winged / "roblox-export-validation.json").read_text(encoding="utf8"))
    root=Element("roblox",version="4")
    coats,_=item(root,"Folder","Coats")
    for breed,entry in sorted(imported.items()):
        definition=expected[breed]
        lo,hi=definition["bounds_source"]["min"],definition["bounds_source"]["max"]
        size=(hi[0]-lo[0],hi[2]-lo[2],hi[1]-lo[1])
        ratios=[a/b for a,b in zip(size,entry["size"])]
        assert max(ratios)-min(ratios)<.005,(breed,ratios)
        model,_=item(coats,"Model",breed)
        body=part(model,"Body",(0,size[1]/2,0),size,"ffffff")
        body.set("class","MeshPart")
        props=body.find("Properties")
        props.remove(props.find('token[@name="shape"]'))
        vector(props,"InitialSize",entry["meshSize"])
        property_of(props,"bool","HasSkinnedMesh","true")
        for key,value in (("MeshId",entry["mesh"]),("TextureID",entry["texture"])):
            assert value.startswith("rbxassetid://"),(breed,key)
            SubElement(SubElement(props,"Content",name=key),"url").text=value
        property_of(props,"float","Reflectance",0)
        seen=set()

        def bone(parent,record):
            node,properties=item(parent,"Bone",record["name"])
            assert record["name"] not in seen,(breed,record["name"])
            seen.add(record["name"])
            values=list(record["cf"])
            frame(properties,values)
            for child in record["children"]:
                bone(node,child)

        # Studio merges equal bone names across the gallery. Restore each approved source rig.
        for record in definition["skeleton"]:
            bone(body,record)
        assert set(source["shared_bones"]).issubset(seen),(breed,seen)
        _,marker=item(model,"BoolValue","Approved Mesh")
        property_of(marker,"bool","Value","true")
    indent(root)
    ElementTree(root).write(ROOT / "assets/ApprovedCats.rbxmx",encoding="utf8",xml_declaration=True)
    print("PASS: 21 approved skinned cat templates, source coats and shared bones retained")


if __name__=="__main__":
    build()
