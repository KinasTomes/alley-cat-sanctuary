"""Bundle the exact marketplace modules into isolated Open Cloud test tasks.

Execution uses Roblox Studio MCP open_cloud_invoke, with a private test universe.
This script only prepares task source. It does not upload, publish or authenticate.
"""
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parents[1]

def bundle(stage):
    source = 'local root=Instance.new("Folder",game.ServerStorage)\n'
    for name in ("Sanctuary", "MarketStore"):
        module = (ROOT / f"src/server/{name}.luau").read_text(encoding="utf8")
        source += f'local m=Instance.new("ModuleScript",root) m.Name="{name}" m.Source=[====[{module}]====]\n'
    return source + stage

if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument("stage", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--buyer", type=int, choices=(2, 3))
    args = parser.parse_args()
    common = (ROOT / "tests/cloud-market/common.luau").read_text(encoding="utf8")
    stage = args.stage.read_text(encoding="utf8")
    if args.buyer:
        stage = stage.replace('local who=assert(({...})[1],"Set who to 2 or 3 in the task script")', f"local who={args.buyer}")
    args.output.write_text(json.dumps(dict(script=bundle(common + stage),timeout="90s")),encoding="utf8")
