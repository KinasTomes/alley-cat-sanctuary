"""Check that builds use every approved breed and preserve the imported skin contract."""
import json
import math
import re
import unittest
from pathlib import Path
from xml.etree.ElementTree import parse

ROOT=Path(__file__).resolve().parents[1]


class ApprovedCats(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source=json.loads((ROOT / "art/models/cat-variants/roblox-export-validation.json").read_text())
        cls.root=parse(ROOT / "assets/ApprovedCats.rbxmx").getroot()
        cls.models=cls.root.find("Item").findall("Item")

    def test_all_game_breeds_have_approved_templates(self):
        logic=(ROOT / "src/server/Sanctuary.luau").read_text()
        breed_section=logic[logic.index("local BREEDS:"):logic.index("local MUTATIONS:")]
        game_breeds=set(re.findall(r'"([A-Za-z0-9]+)"',breed_section))
        names={m.findtext('Properties/string[@name="Name"]') for m in self.models}
        self.assertEqual(names,game_breeds)
        self.assertEqual(len(names),21)

    def test_mesh_texture_and_shared_skeleton_survive_export(self):
        ids=set()
        for model in self.models:
            parts=[n for n in model.iter("Item") if n.get("class") in {"Part","MeshPart","WedgePart"}]
            self.assertEqual(len(parts),1)
            mesh=parts[0]
            self.assertEqual(mesh.get("class"),"MeshPart")
            self.assertEqual(mesh.findtext('Properties/bool[@name="HasSkinnedMesh"]'),"true")
            self.assertEqual(mesh.findtext('Properties/string[@name="Name"]'),"Body")
            for key in ("MeshId","TextureID"):
                url=mesh.findtext(f'Properties/Content[@name="{key}"]/url')
                self.assertRegex(url,r'^rbxassetid://[1-9][0-9]+$')
            ids.add(mesh.findtext('Properties/Content[@name="MeshId"]/url'))
            bones=[n for n in mesh.iter("Item") if n.get("class")=="Bone"]
            names={b.findtext('Properties/string[@name="Name"]') for b in bones}
            expected=set(self.source["shared_bones"])
            if model.findtext('Properties/string[@name="Name"]')=="Chimera":
                expected.update({"Wing_L_Base","Wing_L_Tip","Wing_R_Base","Wing_R_Tip"})
                self.assertEqual(mesh.findtext('Properties/Content[@name="MeshId"]/url'),"rbxassetid://108178905975376")
            self.assertEqual(names,expected)
            for bone in bones:
                values=[float(n.text) for n in bone.find('Properties/CoordinateFrame[@name="CFrame"]')]
                self.assertEqual(len(values),12)
                self.assertTrue(all(math.isfinite(v) for v in values))
            self.assertEqual(mesh.findtext('Properties/bool[@name="Anchored"]'),"true")
            self.assertEqual(mesh.findtext('Properties/bool[@name="CanCollide"]'),"false")
        self.assertEqual(len(ids),21)

    def test_templates_rest_on_their_ground_pivot_and_reopen_at_the_right_size(self):
        for model in self.models:
            mesh=next(n for n in model.findall("Item") if n.get("class")=="MeshPart")
            height=float(mesh.findtext('Properties/Vector3[@name="size"]/Y'))
            y=float(mesh.findtext('Properties/CoordinateFrame[@name="CFrame"]/Y'))
            self.assertAlmostEqual(y-height/2,0,places=5)
            for axis in "XYZ":
                self.assertGreater(float(mesh.findtext(f'Properties/Vector3[@name="InitialSize"]/{axis}')),0)

    def test_imported_bone_axes_keep_the_rest_pose(self):
        for model in self.models:
            bones={b.findtext('Properties/string[@name="Name"]'):b for b in model.iter("Item") if b.get("class")=="Bone"}
            root=bones["Root"].find('Properties/CoordinateFrame[@name="CFrame"]')
            for row in range(3):
                for col in range(3):
                    self.assertAlmostEqual(float(root.findtext(f"R{row}{col}")),int(row==col),places=5)
            # Studio bone Y follows its length; a mesh-axis conversion here folds the feet into the head.
            for name in ("Front_Lower_L","Front_Lower_R","Hind_Lower_L","Hind_Lower_R"):
                frame=bones[name].find('Properties/CoordinateFrame[@name="CFrame"]')
                self.assertGreater(float(frame.findtext("Y")),.1)
                self.assertAlmostEqual(float(frame.findtext("Z")),0,places=5)

    def test_both_builds_bind_the_approved_library(self):
        for file in ("default.project.json","p01-gameplay.project.json"):
            project=json.loads((ROOT / file).read_text())
            self.assertEqual(project["tree"]["ReplicatedStorage"]["CatTemplates"]["Coats"]["$path"],"assets/ApprovedCats.rbxmx")


if __name__=="__main__":
    unittest.main()
