"""Run the production session/activity callbacks in Luau with fake players and remotes."""
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def between(source, start, end):
    return source.split(start, 1)[1].split(end, 1)[0]


class SessionLifecycleTests(unittest.TestCase):
    def run_luau(self, checks):
        main = (ROOT / "src/server/Main.server.luau").read_text(encoding="utf-8-sig")
        park = (ROOT / "src/server/Park.luau").read_text(encoding="utf-8-sig")
        callbacks = "local function active(" + between(main, "local function active(", "\nfor _, plot in Alley.allPlots()")
        callbacks += "\nlocal function getProfile(" + between(main, "local function getProfile(", "\nlocal function publish(")
        callbacks += "\nlocal function spawnAtPlot()" + between(main, "local function spawnAtPlot()", "\n    if plot then plot.spawn.Enabled")
        callbacks += "\nlocal function die()\n" + between(main, "humanoid.Died:Once(function()\n", "                end)") + "\nend\n"
        callbacks += "local function getData(player)\n" + between(main, "Park.start(remote, rollContext, function(player)\n", "\nend, isNear,") + "\nend\n"
        callbacks += "local function finish(" + between(park, "local function finish(", "\n    local function connect(")
        callbacks += "\nlocal function onAction(" + between(park, "local function onAction(", "\n    task.spawn(function()")
        callbacks += "\nlocal function step()\n            for player, activity in activities do" + between(
            park, "            for player, activity in activities do", "            local name = world"
        ) + "\nend\n"
        callbacks += "local function remove(player)\n" + between(park, "        remove = function(player: Player)\n", "        end,\n    }") + "\nend\n"
        callbacks += "local park = {onAction=onAction}\nlocal function dispatch(player, action, uid, destination)\n" + between(
            main, "remote.OnServerEvent:Connect(function(player: Player, action: unknown, uid: unknown, destination: unknown)\n",
            "    local receivedAt = os.clock()"
        ) + "\n    economyActions += 1\nend\n"
        fixture = '''--!strict
local Sanctuary = require("./Sanctuary")
local Activities = require("./Activities")
local Players = {RespawnTime=5}
local loads, kicks, economyActions, settled = 0, 0, 0, 0
local profileActive, near = true, true
local player = {Parent=Players, GetAttribute=function(self,k) return self[k] end, LoadCharacterAsync=function() loads += 1 end, Kick=function() kicks += 1 end}
local data = Sanctuary.newProfile()
data.unlockedZones.CityPark = true
local profile = {Data=data, IsActive=function() return profileActive end}
local session = {profile=profile, trading=false}
local sessions = {[player]=session}
local scheduled = {}
local task = {delay=function(_,callback) table.insert(scheduled,callback) end}
local function settle() settled += 1 end
local function warn() end
local now = 0
local function time() return now end
local activities, castAt, jobs, searchStarted = {}, {}, {}, {}
local events, announcements = {}, 0
local remote = {FireClient=function(_,_,kind,message) table.insert(events,{kind=kind,message=message}) end}
local function publish() end
local function isNear() return near end
local isSessionActive
local random = {NextInteger=function() return 1 end}
local HttpService = {GenerateGUID=function() return "caught-cat" end}
local function announceCatch() announcements += 1 end
'''
        helpers = '''
isSessionActive = function(p) return active(p) ~= nil end
local function fish(id)
    local entry={kind="Fishing",zone=2,id=id,prompt={},run=Activities.fishing(.5,1)}
    activities[player]=entry
    return entry
end
local function tame(id)
    local entry={kind="Taming",zone=2,id=id,prompt={},run=Activities.taming(0,0,1,2,1),
        cat={uid="wild",breedId="Tabby",weight=2,locked=false,caughtAt=0}}
    activities[player]=entry
    return entry
end
local function ended(count)
    local n=0
    for _,event in events do if event.kind=="ActivityEnd" then n += 1 end end
    assert(n==count, "wrong number of ActivityEnd events")
end
'''
        with tempfile.TemporaryDirectory(prefix="alley-session-tests-") as directory:
            directory = Path(directory)
            for module in ("Sanctuary", "Activities"):
                shutil.copy2(ROOT / "src/server" / f"{module}.luau", directory / f"{module}.luau")
            script = directory / "check.luau"
            script.write_text(fixture + callbacks + helpers + checks, encoding="utf-8")
            luau = shutil.which("luau") or str(ROOT / ".tools/luau.exe")
            result = subprocess.run([luau, str(script)], cwd=directory, capture_output=True, text=True, encoding="utf-8")
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_scavenging_is_personal_and_requires_an_unlocked_valid_hold(self):
        park = (ROOT / "src/server/Park.luau").read_text(encoding="utf-8")
        search = between(park, "    for prompt, zone in sites do",
                         "\n    end\n\n    local function connectFishing")
        self.run_luau('''
local function user()
    return {data=Sanctuary.newProfile(),GetAttribute=function(self,k) return self[k] end,
            SetAttribute=function(self,k,v) self[k]=v end}
end
local a,b=user(),user()
local city={chest={}}
local function getData(p) return if not p.lock then p.data else nil end
local function isNear(p) return not p.far end
local function connect(p,callback) p.trigger=callback end
local random={NextInteger=function(_,lo,hi) return hi end}
local function time() return now end
local function site(key,zone)
    local prompt={HoldDuration=1,GetAttribute=function(_,k) return k=="RestockKey" and key or false end}
    prompt.PromptButtonHoldBegan={Connect=function(_,callback) prompt.begin=callback end}
    ''' + search + '''
    return function(p,duration)
        prompt.begin(p)
        now+=duration
        if getData(p) and isNear(p) then prompt.trigger(p,p.data) end
    end
end
local first,other,roof=site("first",1),site("other",1),site("roof",5)
first(a,.2) first(a,5) roof(a,1)
a.lock=true first(a,1) a.lock=false
a.far=true first(a,1) a.far=false
assert(a.data.inventory.scrap==0)
first(a,1) first(a,1) first(b,1)
assert(a.data.inventory.scrap==2 and b.data.inventory.scrap==2)
other(a,1)
assert(a.data.inventory.scrap==4)
now=a.first
first(a,1)
assert(a.data.inventory.scrap==6 and b.data.inventory.scrap==2)
''')

    def test_squad_checks_target_and_session_before_awarding_once(self):
        park = (ROOT / "src/server/Park.luau").read_text(encoding="utf-8")
        search = between(park, "    local function canSearch(", "    for prompt, zone in sites do")
        self.run_luau('''
local Update={draining=function() return false end}
local function tell() end
local city={}
local delta={Magnitude=12,Y=1}
local root={IsA=function() return true end,Position=setmetatable({},{__sub=function() return delta end})}
local humanoid={Health=100}
player.Character={FindFirstChild=function() return root end,FindFirstChildOfClass=function() return humanoid end}
function player:SetAttribute(k,v) self[k]=v end
local prompt={Enabled=true,Parent={Position={},IsA=function() return true end},IsA=function() return true end,
    GetAttribute=function(_,key) if key=="RestockKey" then return "crate" end end}
local sites={[prompt]=1}
local function typeof(x) return if x==prompt then "Instance" else type(x) end
local function canSearch(''' + search + '''
local function send() sendSquad(player,data,prompt) end
send()
assert(#scheduled==0)
data.cats.helper={breedId="Tabby"}
data.activeSquad={"helper"}
sites[prompt]=5 send() sites[prompt]=1
delta.Magnitude=40 send() delta.Magnitude=12
assert(#scheduled==0)
send() send()
assert(#scheduled==1)
session.trading=true table.remove(scheduled,1)() session.trading=false
send() data.activeSquad={} table.remove(scheduled,1)() data.activeSquad={"helper"}
send() humanoid.Health=0 table.remove(scheduled,1)() humanoid.Health=100
send() delta.Magnitude=40 table.remove(scheduled,1)() delta.Magnitude=12
assert(data.inventory.scrap==0 and data.currencies.pawCoins==0 and not player.crate)
send() table.remove(scheduled,1)()
assert(data.currencies.pawCoins==5 and data.inventory.scrap==3 and player.crate and not player.DigTarget)
send()
assert(#scheduled==0)
now=player.crate
send() remove(player) table.remove(scheduled,1)()
assert(data.currencies.pawCoins==5)
''')

    def test_respawn_survives_lock_but_rejects_stale_or_ended_session(self):
        self.run_luau('''
die()
session.trading=true
assert(active(player)==session and writable(player)==nil)
assert(getProfile(player)==nil and settled==0)
table.remove(scheduled,1)()
assert(loads==1 and kicks==0)
session.trading=false
assert(writable(player)==session and getProfile(player)==profile)
die()
profileActive=false
table.remove(scheduled,1)()
assert(loads==1)
profileActive=true
die()
sessions[player]={profile=profile,trading=false}
table.remove(scheduled,1)()
assert(loads==1)
sessions[player]=session
die()
player.Parent=nil
table.remove(scheduled,1)()
assert(loads==1 and kicks==0)
''')

    def test_fishing_keeps_timing_and_awards_once_after_unlock(self):
        self.run_luau('''
local before=data.inventory.bait.FreshMackerel
local run=fish("hit")
session.trading=true
now=1.5
dispatch(player,"FishTap","wrong-id")
assert(run.hit==nil)
dispatch(player,"FishTap","hit")
assert(run.hit==true)
now=20
dispatch(player,"FishTap","hit")
step()
assert(activities[player]==run and data.inventory.bait.FreshMackerel==before)
ended(0)
session.trading=false
step()
assert(not activities[player] and data.inventory.bait.FreshMackerel==before+1)
step()
ended(1)
run=fish("miss")
now=.6
dispatch(player,"FishTap","miss")
now=1.5
dispatch(player,"FishTap","miss")
assert(run.hit==false)
step()
assert(data.inventory.bait.FreshMackerel==before+1)
ended(2)
run=fish("timeout")
session.trading=true
now=20
step()
assert(activities[player]==run)
session.trading=false
step()
assert(not activities[player] and data.inventory.bait.FreshMackerel==before+1)
ended(3)
''')

    def test_taming_accepts_input_but_defers_cat_and_scrap_writes(self):
        self.run_luau('''
data.inventory.bait.FreshMackerel=1
assert(Sanctuary.offerWildBait(data,{},101,2,"FreshMackerel"))
local run=tame("tame")
session.trading=true
now=.5
dispatch(player,"TameHold","tame",true)
assert(run.run.held)
now=1
dispatch(player,"TameHold","tame",false)
assert(not run.run.held)
now=7
step()
assert(activities[player]==run and Sanctuary.catCount(data)==0)
assert(data.inventory.bait.FreshMackerel==0 and announcements==0)
ended(0)
session.trading=false
step()
assert(not activities[player] and Sanctuary.catCount(data)==1 and announcements==1)
step()
ended(1)
run=tame("failed")
run.run.step,run.run.score=120,0
local scrap=data.inventory.scrap
session.trading=true
step()
assert(activities[player]==run and data.inventory.scrap==scrap)
session.trading=false
step()
assert(not activities[player] and data.inventory.scrap==scrap+1)
ended(2)
''')

    def test_real_cancellation_cleans_ui_and_economy_actions_stay_locked(self):
        self.run_luau('''
session.trading=true
dispatch(player,"BuyTraining","Storage",1)
dispatch(player,"TradeConfirm","id",1)
dispatch(player,"MarketBuy","listing",500)
assert(economyActions==0 and settled==0)
session.trading=false
dispatch(player,"BuyTraining","Storage",1)
assert(economyActions==1)
fish("session-ended")
profileActive=false
step()
assert(not activities[player])
ended(1)
profileActive=true
tame("left")
session.trading=true
near=false
step()
assert(not activities[player])
ended(2)
near=true
fish("removed")
remove(player)
remove(player)
assert(not activities[player])
ended(3)
fish("disconnected")
player.Parent=nil
remove(player)
assert(not activities[player])
ended(3)
''')


if __name__ == "__main__":
    unittest.main()
