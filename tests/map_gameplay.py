"""Check the generated P01 slice against the existing gameplay object contract."""
import json
import math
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

    def test_plot_supports_existing_interactions(self):
        self.assertEqual(len(child(self.city, "Plots").findall("Item")), 1)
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
        self.assertEqual(default["tree"]["Workspace"]["Alley District"]["$path"], "assets/AlleyDistrict.rbxmx")
        self.assertEqual(prototype["tree"]["Workspace"]["Alley District"]["$path"], "assets/AlleyDistrictP01.rbxmx")
        self.assertEqual(position(child(child(self.city, "Markers"), "AlleyEntry")), (378, 4, 390))
        for zone in ("Old Town", "Fisherman's Pier", "Mansion Rooftops"):
            self.assertIsNotNone(child(self.city, zone))


if __name__ == "__main__":
    unittest.main()
