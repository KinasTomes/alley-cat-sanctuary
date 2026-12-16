"""Check the generated P01 slice against the existing gameplay object contract."""
import json
import copy
import math
import struct
import unittest
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]


def name(node):
    return node.findtext('Properties/string[@name="Name"]')


def child(node, wanted):
    return next(item for item in node.findall("Item") if name(item) == wanted)


def position(node):
    frame = node.find('Properties/CoordinateFrame[@name="CFrame"]')
    return tuple(float(frame.findtext(axis)) for axis in "XYZ")


def size(node):
    return tuple(float(node.findtext(f'Properties/Vector3[@name="size"]/{axis}')) for axis in "XYZ")


class MapGameplay(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.root = ET.parse(ROOT / "assets/AlleyDistrictP01.rbxmx").getroot()
        cls.city = cls.root.find("Item")
        cls.plot = child(child(cls.city, "Plots"), "Plot 1")

    def test_references_resolve_and_scripts_stay_in_source(self):
        nodes = list(self.root.iter("Item"))
        refs = {node.get("referent") for node in nodes}
        self.assertEqual(len(refs), len(nodes))
        self.assertTrue(all(ref.text in refs | {"null", "nil"} for ref in self.root.iter("Ref")))
        self.assertFalse(any(node.get("class") in {"Script", "LocalScript", "ModuleScript"} for node in nodes))
        self.assertFalse(list(self.root.iter("UniqueId")), "Portable map assets must not reuse Studio instance identities")

    def test_static_trading_plaza(self):
        for project in ("default.project.json", "p01-gameplay.project.json"):
            workspace = json.loads((ROOT / project).read_text())["tree"]["Workspace"]
            self.assertEqual(workspace["Trading Plaza"]["$path"], "assets/TradingPlaza.rbxmx")
            self.assertNotIn("Plaza Festival", workspace)
        plaza = child(ET.parse(ROOT / "assets/TradingPlaza.rbxmx").getroot(), "Trading Plaza")
        self.assertEqual(plaza.get("class"), "Model")
        entrance = child(plaza, "Plaza Entrance")
        self.assertEqual(entrance.get("class"), "SpawnLocation")
        self.assertEqual(entrance.findtext('Properties/bool[@name="Enabled"]'), "false")
        floor = child(plaza, "Market Courtyard")
        self.assertAlmostEqual(position(entrance)[1] - size(entrance)[1]/2,
                               position(floor)[1] + size(floor)[1]/2)
        solids = {floor}
        for label in ("Coral Stall", "Teal Stall"):
            stall = child(plaza, label)
            solids.add(child(stall, "Trade Counter"))
            self.assertEqual(sum(name(p) == "Canopy Post" for p in stall.findall("Item")), 2)
        for node in plaza.iter("Item"):
            if node.get("class") in {"Part", "WedgePart", "MeshPart", "UnionOperation"}:
                self.assertEqual(node.findtext('Properties/bool[@name="Anchored"]'),
                                 "false" if name(node) == "Lantern Lens" else "true")
                self.assertEqual(node.findtext('Properties/bool[@name="CanCollide"]') == "true", node in solids)

    def test_lantern_sources_have_lights_and_nonblocking_welded_lenses(self):
        for filename in ("AlleyDistrictP01", "Festival", "TradingPlaza"):
            root = ET.parse(ROOT / "assets" / (filename + ".rbxmx")).getroot()
            nodes = list(root.iter("Item"))
            refs = {node.get("referent") for node in nodes}
            self.assertEqual(len(refs), len(nodes))
            self.assertTrue(all(ref.text in refs | {"null", "nil"} for ref in root.iter("Ref")))
            self.assertFalse(list(root.iter("UniqueId")))
            lamps = [node for node in nodes if node.get("class") == "MeshPart" and name(node) == "Lantern"]
            self.assertTrue(lamps)
            for lamp in lamps:
                with self.subTest(asset=filename, lamp=position(lamp)):
                    socket = child(lamp, "Lamp socket")
                    self.assertEqual(socket.get("class"), "Attachment")
                    lights = [node for node in lamp.iter("Item") if node.get("class") == "PointLight"]
                    self.assertEqual(len(lights), 1)
                    light = child(socket, "Lantern Glow")
                    self.assertIs(light, lights[0])
                    self.assertEqual(float(light.findtext('Properties/float[@name="Range"]')), 26)
                    self.assertAlmostEqual(float(light.findtext('Properties/float[@name="Brightness"]')), .68)
                    self.assertEqual(light.findtext('Properties/bool[@name="Enabled"]'), "true")
                    lens = child(lamp, "Lantern Lens")
                    self.assertEqual(lens.findtext('Properties/token[@name="Material"]'), "288")
                    self.assertEqual(lens.findtext('Properties/bool[@name="Massless"]'), "true")
                    for key in ("Anchored", "CanCollide", "CanTouch", "CanQuery", "CastShadow"):
                        self.assertEqual(lens.findtext(f'Properties/bool[@name="{key}"]'), "false")
                    weld = child(lens, "WeldConstraint")
                    self.assertEqual(weld.findtext('Properties/Ref[@name="Part0Internal"]'), lamp.get("referent"))
                    self.assertEqual(weld.findtext('Properties/Ref[@name="Part1Internal"]'), lens.get("referent"))
                    self.assertEqual(weld.findtext('Properties/int[@name="State"]'), "3")

    def test_plot_supports_existing_interactions(self):
        self.assertEqual(len(child(self.city, "Plots").findall("Item")), 12)
        for key in ("Cardboard Shelter", "Cardboard Pile", "Food Bowl", "Lure Bowl", "Lure Bowl 2", "Lure Bowl 3", "Lure Bowl 4", "Lure Bowl 5"):
            hub = child(self.plot, key)
            self.assertEqual(hub.get("class"), "Part")
            self.assertEqual(hub.findtext('Properties/float[@name="Transparency"]'), "1")
            self.assertEqual(len([node for node in hub.findall("Item") if node.get("class") == "ProximityPrompt"]), 1)
            self.assertEqual(child(hub, "Visual").get("class"), "Model")
        for key in ("Cat Tree", "Villa Trim", "Mansion Trim"):
            self.assertEqual(child(self.plot, key).get("class"), "Model")
        self.assertEqual(child(self.plot, "Sanctuary Spawn").get("class"), "SpawnLocation")
        self.assertEqual({name(node) for node in child(self.plot, "Furniture").findall("Item")}, {"1", "2", "3", "4", "5"})
        for slot, asset in (("3", "F07"), ("5", "F09")):
            self.assertEqual(child(child(child(self.plot, "Furniture"), slot), "asset").findtext('Properties/string[@name="Value"]'), asset)

    def test_twelve_plots_have_independent_spawns_prompts_and_primary_parts(self):
        plots=child(self.city,"Plots").findall("Item")
        spawns=[]
        for plot in plots:
            own={n.get("referent") for n in plot.iter("Item")}
            self.assertTrue(all(ref.text in own | {"null","nil"} for ref in plot.iter("Ref")))
            spawn=position(child(plot,"Sanctuary Spawn"))
            spawns.append(spawn)
            self.assertAlmostEqual(spawn[0],position(child(plot,"Pivot"))[0])
            frame=child(plot,"Sanctuary Spawn").find('Properties/CoordinateFrame[@name="CFrame"]')
            bowl=position(child(plot,"Lure Bowl"))
            dx,dz=bowl[0]-spawn[0],bowl[2]-spawn[2]
            facing=(-float(frame.findtext("R02"))*dx-float(frame.findtext("R22"))*dz)/math.hypot(dx,dz)
            self.assertGreater(facing,.99)
            for slot in range(1,6):
                bowl=child(plot,"Lure Bowl"+(f" {slot}" if slot>1 else ""))
                self.assertIsNotNone(child(bowl,"Lure Hideout"))
            carton=child(plot,"Cardboard Pile")
            prompt=next(n for n in carton.findall("Item") if n.get("class")=="ProximityPrompt")
            radius=float(prompt.findtext('Properties/float[@name="MaxActivationDistance"]'))
            self.assertLess(radius,math.dist(position(carton),position(child(plot,"Lure Bowl"))))
        self.assertEqual(len(set(spawns)),12)
        self.assertTrue(all(math.dist(a,b)>50 for i,a in enumerate(spawns) for b in spawns[i+1:]))

    def test_roof_lookouts_reuse_meshes_and_leave_hunting_centres_clear(self):
        roof=child(child(self.city,"Approved Zones"),"Mansion Rooftops")
        for i,centre in enumerate(((1191,42,101),(1197,42,201)),1):
            group=child(roof,f"Roof garden lookout {i}")
            meshes=group.findall("Item")
            self.assertEqual(len(meshes),4)
            self.assertTrue(all(m.get("class")=="MeshPart" for m in meshes))
            for mesh in meshes:
                self.assertGreater(math.hypot(position(mesh)[0]-centre[0],position(mesh)[2]-centre[2]),8)
                self.assertEqual(mesh.findtext('Properties/bool[@name="CanCollide"]'),"false")

    def test_prompt_keys_are_preserved(self):
        original = ET.parse(ROOT / "assets/AlleyDistrict.rbxmx").getroot().find("Item")
        old = child(child(original, "Plots"), "Plot 1")
        for number in range(1, 6):
            key = "Lure Bowl"+(f" {number}" if number > 1 else "")
            before = next(node for node in child(old, key).findall("Item") if node.get("class") == "ProximityPrompt")
            after = next(node for node in child(self.plot, key).findall("Item") if node.get("class") == "ProximityPrompt")
            self.assertEqual(before.findtext('Properties/token[@name="KeyboardKeyCode"]'), after.findtext('Properties/token[@name="KeyboardKeyCode"]'))
            self.assertEqual(before.findtext('Properties/float[@name="MaxActivationDistance"]'), after.findtext('Properties/float[@name="MaxActivationDistance"]'))

    def test_spawn_and_crew_fit_the_new_plot(self):
        self.assertEqual(position(child(self.plot, "Pivot")), (44, .6, 436))
        self.assertEqual(position(child(self.plot, "Sanctuary Spawn")), (44, .8, 414))
        origin = position(child(self.plot, "Crew Origin"))
        self.assertEqual(origin, (43, .8, 447))
        for slot in range(1, 19):
            for sample in range(32):
                angle = sample*math.pi/16
                x = origin[0]+((slot-1)%7-3)*3.4+math.cos(angle)
                z = origin[2]+3.5-(slot-1)//7*3.5+math.sin(angle)*1.45
                self.assertTrue(28 <= x <= 58 and 439 <= z <= 455)

    def test_test_build_keeps_default_world_and_return_trip(self):
        default = json.loads((ROOT / "default.project.json").read_text())
        prototype = json.loads((ROOT / "p01-gameplay.project.json").read_text())
        self.assertEqual(default["tree"]["Workspace"]["Alley District"]["$path"], "assets/AlleyDistrictP01.rbxmx")
        self.assertEqual(prototype["tree"]["Workspace"]["Alley District"]["$path"], "assets/AlleyDistrictP01.rbxmx")
        self.assertEqual(position(child(child(self.city, "Markers"), "AlleyEntry")), (378, 4, 390))
        for zone in ("Old Town", "Fisherman's Pier", "Mansion Rooftops"):
            self.assertIsNotNone(child(self.city, zone))

    def test_upgrade_trims_do_not_stack_legacy_roofs_or_materials(self):
        shelter = child(self.plot, "Cardboard Shelter")
        self.assertEqual(child(shelter, "Matte Finish").findtext('Properties/bool[@name="Value"]'), "true")
        visual = child(shelter, "Visual")
        roofs = [n for n in visual.findall("Item") if name(n) == "Main roof slope"]
        self.assertEqual(len(roofs), 2)
        self.assertTrue(all(n.get("class") == "WedgePart" for n in roofs))
        for trim in (child(self.plot, "Villa Trim"), child(self.plot, "Mansion Trim")):
            for node in trim.findall("Item"):
                self.assertNotIn("Roof", name(node))
                self.assertEqual(node.findtext('Properties/token[@name="Material"]'), "272")
                self.assertEqual(node.findtext('Properties/float[@name="Reflectance"]'), "0")
                self.assertEqual(node.findtext('Properties/bool[@name="CanCollide"]'), "false")
        carpet = child(child(self.plot, "Mansion Trim"), "Royal Carpet")
        self.assertLess(size(carpet)[1], .1)

    def test_entrance_and_door_remain_walkable(self):
        paving = child(self.plot, "Paved Entrance")
        ramp = child(paving, "Entrance ramp")
        self.assertEqual((position(ramp)[2]-size(ramp)[2]/2, position(ramp)[2]+size(ramp)[2]/2), (402,412))
        self.assertGreaterEqual(size(ramp)[0], 4.5)
        self.assertEqual(ramp.findtext('Properties/bool[@name="CanCollide"]'), "true")
        visual = child(child(self.plot, "Cardboard Shelter"), "Visual")
        jambs = sorted((n for n in visual.findall("Item") if name(n) == "Door jamb"), key=lambda n: position(n)[0])
        gap = position(jambs[1])[0]-size(jambs[1])[0]/2-position(jambs[0])[0]-size(jambs[0])[0]/2
        self.assertGreaterEqual(gap, 4.5)
        tops = [.6]+[position(child(visual, key))[1]+size(child(visual, key))[1]/2 for key in ("Door step low", "Door step high")]
        self.assertTrue(all(0 < b-a <= .6 for a,b in zip(tops,tops[1:])))

    def test_reused_trees_have_shared_botanical_meshes_and_separate_trunk_collision(self):
        trees = [m for m in child(self.city, "P01 Scenery").findall("Item")
                 if any(name(n) == "asset" and n.findtext('Properties/string[@name="Value"]') == "T01" for n in m.findall("Item"))]
        self.assertTrue(trees)
        for tree in trees:
            canopy = [n for n in tree.iter("Item") if n.get("class")=="MeshPart"]
            self.assertEqual(len(canopy), 1)
            self.assertEqual(canopy[0].findtext('Properties/bool[@name="CanCollide"]'),"false")
            self.assertIsNotNone(child(canopy[0],"Neighborhood Master"))
            trunk=next(n for n in tree.iter("Item") if name(n)=="Trunk collision")
            self.assertEqual(trunk.findtext('Properties/bool[@name="CanCollide"]'),"true")
            self.assertEqual(trunk.findtext('Properties/float[@name="Transparency"]'),"1")

    def test_other_zone_interactions_and_markers_survive_styling(self):
        original = ET.parse(ROOT / "assets/AlleyDistrict.rbxmx").getroot().find("Item")
        def interactions(node, path=()):
            found = {}
            for n in node.findall("Item"):
                if name(n) == "Plots":
                    continue
                current = path + (name(n),)
                if n.get("class") == "ProximityPrompt":
                    properties=copy.deepcopy(n.find("Properties"))
                    for prop in list(properties):
                        if prop.tag=="UniqueId":properties.remove(prop)
                    for prop in properties.iter():
                        prop.tail=None
                        if prop.text and prop.text.isspace():prop.text=None
                    found[current] = ET.tostring(properties)
                found.update(interactions(n, current))
            return found
        # Referents are remapped, but all interaction properties and parent names stay intact.
        actual = interactions(self.city)
        dens = child(self.city, "Wild Hideouts")
        for zone,area in enumerate((self.city,child(self.city,"Old Town"),child(self.city,"Fisherman's Pier"),child(self.city,"Mansion Rooftops")),2):
            markers = child(area,"Markers")
            template = interactions(child(markers,"Wild Spot 1"))
            self.assertEqual(len(template),1)
            positions = set()
            for index in range(1,5):
                if index <= 2:
                    marker = child(markers,f"Wild Spot {index}")
                else:
                    marker = child(dens,f"Spot {zone}-{index}")
                    for path,props in template.items():
                        self.assertEqual(actual.pop(("Wild Hideouts",name(marker))+path),props)
                x,y,z = position(marker)
                positions.add((x,z))
                pieces = child(dens,f"Den {zone}-{index}").findall("Item")
                self.assertTrue(pieces)
                for piece in pieces:
                    self.assertLess(math.dist(position(piece),(x,y,z)),6)
                    self.assertEqual(piece.findtext('Properties/bool[@name="CanCollide"]'),"false")
            self.assertEqual(len(positions),4)
        self.assertEqual(interactions(original), actual)
        for zone,expected in (("Old Town",(691,4,350)),("Fisherman's Pier",(971,4,450)),("Mansion Rooftops",(1000,34,243))):
            self.assertEqual(position(child(child(child(self.city,zone),"Markers"),"Entry")),expected)
        approved=child(self.city,"Approved Zones")
        for zone in ("City Park","Old Town","Fishermans Pier","Mansion Rooftops","Connections"):
            self.assertGreater(len(list(child(approved,zone).iter("Item"))),10)
        for i in range(1,6):
            bowl=child(self.plot,"Lure Bowl"+(f" {i}" if i>1 else ""))
            self.assertEqual(child(bowl,"Lure Hideout").get("class"),"Model")

    def test_new_house_windows_attach_to_walls_and_roof_mesh_is_reused(self):
        houses=[m for m in child(self.city,"P01 Scenery").findall("Item")
                if any(name(n)=="Plaster walls" for n in m.findall("Item"))]
        self.assertEqual(len(houses),8)
        roofs=set()
        for house in houses:
            body=child(house,"Plaster walls");x,_,z=position(body);w,_,d=size(body)
            windows=[p for p in house.findall("Item") if name(p)=="Window recess"]
            self.assertEqual(len(windows),7)
            for window in windows:
                wx,_,wz=position(window)
                gap=min(abs(abs(wx-x)-w/2),abs(abs(wz-z)-d/2))
                self.assertLessEqual(gap,.201)
            roof=child(house,"TownRoof")
            self.assertEqual(roof.get("class"),"MeshPart")
            roofs.add(roof.findtext('Properties/Content[@name="MeshId"]/url'))
        self.assertEqual(len(roofs),1)

    def test_botanical_export_budget_and_alpha_contract(self):
        directory=ROOT/"art/maps/neighborhood-v1"
        report=json.loads((directory/"mesh-validation.json").read_text())
        self.assertEqual(report["mesh_count"],6)
        for mesh in report["meshes"]:
            self.assertLess(mesh["triangles"],20000)
            self.assertTrue(all(v>0 for v in mesh["size_metres"]))
        for mesh in self.city.iter("Item"):
            if mesh.get("class")=="MeshPart" and name(mesh) in {"Pine","SnowPine"}:
                appearance=child(mesh,"Botanical Cutouts")
                self.assertEqual(appearance.findtext('Properties/token[@name="AlphaMode"]'),"1")
                self.assertTrue(appearance.findtext('Properties/Content[@name="ColorMap"]/url').startswith('rbxassetid://'))

    def test_zone_gates_are_open_and_detail_previews_do_not_block_players(self):
        for parent, label in ((self.city,"Alley Gate"),(self.city,"Old Town Gate"),
                              (child(self.city,"Old Town"),"City Park Return"),
                              (child(self.city,"Fisherman's Pier"),"Old Town Return"),
                              (child(self.city,"Mansion Rooftops"),"Pier Return")):
            gate=child(parent,label)
            self.assertEqual(gate.findtext('Properties/bool[@name="CanCollide"]'),"false")
        scenery=ET.parse(ROOT / "assets/DistrictSceneryP01.rbxmx").getroot().find("Item")
        models=[n for root in (self.city,scenery) for n in root.iter("Item")
                if any(name(c)=="Detail Master" for c in n.findall("Item"))]
        kit=json.loads((ROOT / "art/maps/district-style-v1/detail-kit.json").read_text())
        self.assertEqual(len(models),0, "Obsolete zone dressing must be removed")
        for model in models:
            self.assertTrue(all(n.findtext('Properties/bool[@name="CanCollide"]')=="false"
                                for n in model.iter("Item") if n.get("class") in {"Part","MeshPart"}))
            self.assertEqual(len([n for n in model.iter("Item") if n.get("class")=="MeshPart"]),1)
            mesh=next(n for n in model.iter("Item") if n.get("class")=="MeshPart")
            self.assertTrue(all(float(mesh.findtext(f'Properties/Vector3[@name="InitialSize"]/{axis}'))>0 for axis in "XYZ"))
            self.assertTrue(mesh.findtext('Properties/Content[@name="MeshId"]/url').startswith("rbxassetid://"))

    def test_street_markets_keep_prompts_and_use_simple_collision(self):
        stalls = [n for n in child(self.city, "P01 Scenery").findall("Item")
                  if any(name(c) == "Market Counter" for c in n.findall("Item"))]
        self.assertEqual(len(stalls), 2)
        for stall in stalls:
            key = child(stall, "Market Counter").findtext('Properties/string[@name="Value"]')
            hub = child(self.city, key)
            self.assertEqual(len([p for p in hub.findall("Item") if p.get("class") == "ProximityPrompt"]), 1)
            self.assertEqual(hub.findtext('Properties/float[@name="Transparency"]'), "1")
            collider = child(stall, "Counter collision")
            self.assertEqual(collider.findtext('Properties/bool[@name="CanCollide"]'), "true")
            self.assertEqual(collider.findtext('Properties/float[@name="Transparency"]'), "1")
            self.assertLess(position(collider)[2]+size(collider)[2]/2, position(hub)[2])
            parts = [p for p in stall.iter("Item") if p.get("class") in {"Part", "WedgePart", "MeshPart"}]
            self.assertLess(len(parts), 175)
            self.assertEqual([name(p) for p in parts if p.findtext('Properties/bool[@name="CanCollide"]') == "true"],
                             ["Counter collision"])
            guis = [p for p in stall.iter("Item") if p.get("class") == "SurfaceGui"]
            self.assertEqual(len(guis), 3)
            for gui in guis:
                self.assertEqual(gui.findtext('Properties/token[@name="Face"]'), "2")
                self.assertEqual(gui.findtext('Properties/token[@name="SizingMode"]'), "1")
                caption = child(gui, "Caption")
                self.assertEqual(caption.get("class"), "TextLabel")
                self.assertTrue(caption.findtext('Properties/string[@name="Text"]'))

    def test_creator_store_props_are_script_free_and_binary_geometry_resolves(self):
        masters=ET.parse(ROOT/"assets/SanctuaryPropMasters.rbxmx").getroot()
        self.assertEqual(len(masters.find("Item").findall("Item")),7)
        self.assertFalse(any(n.get("class") in {"Script","LocalScript","ModuleScript","PackageLink"}
                             for n in masters.iter("Item")))
        for root in (masters,self.root):
            available={n.get("md5") for n in root.findall("SharedStrings/SharedString")}
            required={p.text for n in root.iter("Item") for p in n.findall("Properties/SharedString")}
            self.assertTrue(required<=available,"Native union geometry is missing a shared binary blob")
        updates=json.loads((ROOT/"art/maps/sanctuary-props-v1/studio-install.json").read_text())
        self.assertEqual(len(updates),16)
        for key in ["Food Bowl"]+["Lure Bowl"+(f" {i}" if i>1 else "") for i in range(1,6)]:
            visual=child(child(self.plot,key),"Visual")
            self.assertEqual(len([n for n in visual.iter("Item") if n.get("class")=="UnionOperation"]),1)
            self.assertTrue(all(n.findtext('Properties/bool[@name="CanCollide"]')=="false"
                                for n in visual.iter("Item") if n.get("class") in {"Part","UnionOperation"}))

    def test_hammock_rope_ends_meet_both_timber_apices(self):
        model = child(child(self.plot, "Furniture"), "4")
        mesh = model.find('.//Item[@class="MeshPart"]')
        frame = mesh.find('Properties/CoordinateFrame[@name="CFrame"]')
        span, _, height = size(mesh)
        for sign in (-1, 1):
            tip = tuple(center + (sign * span * float(frame.findtext(f"R{i}0"))
                                  - height * float(frame.findtext(f"R{i}2"))) / 2
                        for i, center in enumerate(position(mesh)))
            matches = 0
            for leg in model.findall("Item"):
                if name(leg) != "Hammock stand leg":
                    continue
                cf = leg.find('Properties/CoordinateFrame[@name="CFrame"]')
                top = tuple(c + size(leg)[1] * float(cf.findtext(f"R{i}1")) / 2
                            for i, c in enumerate(position(leg)))
                if math.dist(tip, top) < size(leg)[0] / 2:
                    matches += 1
            self.assertEqual(matches, 2)

    def test_blender_export_has_eight_meshes_and_one_embedded_palette(self):
        directory=ROOT / "art/maps/district-style-v1"
        blob=(directory / "District-Details.glb").read_bytes()
        magic,version,length=struct.unpack_from("<III",blob)
        self.assertEqual((magic,version,length),(0x46546C67,2,len(blob)))
        chunk_length,chunk_type=struct.unpack_from("<II",blob,12)
        self.assertEqual(chunk_type,0x4E4F534A)
        gltf=json.loads(blob[20:20+chunk_length])
        self.assertEqual(len(gltf["meshes"]),8)
        self.assertEqual(len(gltf["materials"]),1)
        self.assertEqual(len(gltf["images"]),1)
        self.assertIn("bufferView",gltf["images"][0])
        validation=json.loads((directory / "mesh-validation.json").read_text())
        self.assertEqual({n["name"] for n in gltf["meshes"]},{n["name"] for n in validation["meshes"]})
        for mesh in gltf["meshes"]:
            self.assertEqual(len(mesh["primitives"]),1)
            primitive=mesh["primitives"][0]
            self.assertIn("TEXCOORD_0",primitive["attributes"])
            count=gltf["accessors"][primitive["indices"]]["count"]//3
            expected=next(n["triangles"] for n in validation["meshes"] if n["name"]==mesh["name"])
            self.assertEqual(count,expected)
            self.assertLess(count,20000)


if __name__ == "__main__":
    unittest.main()
