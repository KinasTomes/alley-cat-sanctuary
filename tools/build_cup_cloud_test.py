"""Build isolated headless test task scripts. Does not connect to Roblox."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]


def build(prefix):
    assert re.fullmatch(r"CupQA_[a-f0-9]{8}", prefix)
    src = f'''assert(game.GameId==10783782861 and game.PlaceId==105140881061800 and game.PlaceVersion==5)
assert(not game:GetService("RunService"):IsStudio() and game.JobId~="")
local prefix="{prefix}"
local root=Instance.new("Folder",game.ServerStorage)
local shared=game.ReplicatedStorage:FindFirstChild("Shared") or Instance.new("Folder",game.ReplicatedStorage)
shared.Name="Shared"
local function module(parent,name,source)
    assert(not parent:FindFirstChild(name))
    local m=Instance.new("ModuleScript")
    m.Name,m.Source,m.Parent=name,source,parent
end
module(root,"CupHall",[====[
local hall={{}}
function hall.start()
    return {{prompt=Instance.new("ProximityPrompt"),update=function(_,_,_,previous)
        if previous then hall.final=previous end
    end}}
end
return hall
]====])
'''
    for parent, name, file in [
        ("shared", "PawCup", "src/shared/PawCup.luau"),
        ("root", "Weekly", "src/server/Weekly.luau"),
        ("root", "ProfileStore", "vendor/ProfileStore/init.luau"),
    ]:
        code = (ROOT / file).read_text(encoding="utf-8")
        assert "]====]" not in code
        src += f'module({parent},"{name}",[====[{code}]====])\n'
    out = ROOT / ".tools" / "cup-cloud.luau"
    out.parent.mkdir(exist_ok=True)
    out.write_text(src + (ROOT / "tests/cloud-cup/run.luau").read_text(encoding="utf-8"),encoding="utf-8")


if __name__ == "__main__":
    build(sys.argv[1])
