"""Export the Trading Plaza sub-place with the same source and data layout."""
import json
import os
from pathlib import Path
from subprocess import run
from tempfile import mkstemp

ROOT = Path(__file__).resolve().parents[1]

if __name__ == "__main__":
    project = json.loads((ROOT / "default.project.json").read_text())
    project["name"] = "Alley Cat Sanctuary - Trading Plaza"
    project["tree"]["Workspace"]["Plaza Festival"] = {"$path":"assets/PlazaFestival.rbxmx"}
    project["tree"]["Workspace"]["$attributes"] = {"DedicatedTradingPlaza": True}
    descriptor, filename = mkstemp(prefix=".plaza-", suffix=".project.json", dir=ROOT)
    try:
        with os.fdopen(descriptor, "w", encoding="utf-8") as config:
            json.dump(project, config)
        run(["rojo", "build", filename, "-o", "AlleyCatTradingPlaza.rbxlx"], cwd=ROOT, check=True)
    finally:
        Path(filename).unlink(missing_ok=True)
