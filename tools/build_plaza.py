"""Export the Trading Plaza sub-place with the same source and data layout."""
import json
from pathlib import Path
from subprocess import run
from tempfile import NamedTemporaryFile

ROOT = Path(__file__).resolve().parents[1]

if __name__ == "__main__":
    project = json.loads((ROOT / "default.project.json").read_text())
    project["name"] = "Alley Cat Sanctuary - Trading Plaza"
    project["tree"]["Workspace"]["$attributes"] = {"DedicatedTradingPlaza": True}
    with NamedTemporaryFile(mode="w", prefix=".plaza-", suffix=".project.json", dir=ROOT) as config:
        json.dump(project, config)
        config.flush()
        run(["rojo", "build", config.name, "-o", "AlleyCatTradingPlaza.rbxlx"], cwd=ROOT, check=True)
