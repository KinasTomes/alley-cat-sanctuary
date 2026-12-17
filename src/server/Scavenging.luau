--!strict
local Scavenging = {}

-- Ground centres in the approved map. The three original cartons and the chest stay in place.
local locations = {
    {{95,.055,371},{174,.055,371},{221,0,346},{276,.055,372},{363,0,350}},
    {{480,.04,327},{564,.155,327},{636,.04,366},{578,.04,448},{506,.04,449},{461,.04,399}},
    {{705,.155,347},{753,0,338},{827,0,345},{907,0,396},{836,.055,430},{790,.155,463},{707,.155,458}},
    {{1002,.155,353},{1026,.085,451},{1088,.085,449},{1105,.07,398},{1120,.07,333},{1151,.877,315},{1215,.877,390}},
    {{1030,30,205},{1120,30,231},{1123,34,141},{1144,38,103},{1207,42,115},{1181,42,211}},
}

local names = {{"Cartons","Refuse bag"},{"Park bin","Lost parcel"},{"Old trunk","Delivery crate"},
    {"Fish crate","Net bundle"},{"Toolbox","Spare parts"}}
local colors = {0xC68A53,0x348772,0x995843,0x388598,0xC04F39}

local function makeSite(folder: Folder, zone: number, index: number, point: {number}): ProximityPrompt
    local variant = if zone==1 then (if index==2 then 2 else 1) else (index-1)%2+1
    local title = names[zone][variant]
    local site = Instance.new("Model")
    site.Name = title
    local base = CFrame.new(point[1],point[2],point[3]) * CFrame.Angles(0,math.rad(index%3*11-11),0)
    local function piece(label: string, size: Vector3, x: number, y: number, z: number, color: number)
        local p = Instance.new("Part")
        p.Name, p.Size, p.CFrame = label, size, base*CFrame.new(x,y,z)
        p.Color, p.Material = Color3.fromHex(string.format("%06x",color)), Enum.Material.SmoothPlastic
        p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true,false,false,false
        p.Parent = site
        return p
    end
    local v = Vector3.new
    local tint = colors[zone]
    local body
    if title=="Refuse bag" or title=="Net bundle" then
        body=piece("Bundle",v(2.5,2.5,2.5),0,1.15,0,if zone==1 then 0x374B59 else tint)
        body.Shape=Enum.PartType.Ball
        piece("Tie",v(.75,.38,.75),0,2.32,0,0xFFBD54)
        piece("Knot",v(1,.55,.85),0,2.68,0,0x476372)
    elseif title=="Park bin" then
        body=piece("Bin",v(2.6,2,2),0,1.3,0,tint)
        body.Shape=Enum.PartType.Cylinder
        body.CFrame*=CFrame.Angles(0,0,math.pi/2)
        local rim=piece("Rim",v(.32,2.25,2.25),0,2.55,0,0xFFCA61)
        rim.Shape=Enum.PartType.Cylinder
        rim.CFrame*=CFrame.Angles(0,0,math.pi/2)
        piece("Opening",v(1.2,.44,.16),0,2, .97,0x22383D)
    else
        local h=if zone==5 then 1.45 else 1.9
        body=piece("Case",v(2.8,h,2),0,h/2,0,tint)
        piece("Lid",v(3,.22,2.14),0,h,0,if zone>=4 then 0x314A57 else 0xE1AC70)
        for _,side in {-1,1} do
            piece("Strap",v(.23,h+.16,2.18),side*.86,h/2+.06,0,if zone==1 then 0xFFE59F else 0x704D3E)
        end
        if zone==5 or title=="Old trunk" then
            piece("Handle",v(1,.32,.35),0,h+.24,0,0x344550)
            piece("Latch",v(.44,.5,.15),0,h-.18,1.07,0xFFCF5C)
        else
            piece("Label",v(.92,.65,.1),0,h*.56,1.03,0xFFF1CA)
        end
    end
    local prompt = Instance.new("ProximityPrompt")
    if title=="Refuse bag" then prompt:SetAttribute("SmallCache",true) end
    prompt.ObjectText, prompt.ActionText = title,"Search for Scrap"
    prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 1,8,false
    prompt.Parent = body
    site.Parent = folder
    return prompt
end

function Scavenging.install(root: Instance, crates: {ProximityPrompt}, chest: ProximityPrompt)
    local folder=Instance.new("Folder")
    folder.Name="Scavenging"
    folder.Parent=root
    local sites: {[ProximityPrompt]: number} = {}
    local function register(prompt: ProximityPrompt, zone: number, id: string)
        sites[prompt]=zone
        prompt:SetAttribute("SearchZone",zone)
        prompt:SetAttribute("RestockKey","Scrap_"..id)
        prompt:AddTag("ScrapSearch")
    end
    for i,prompt in crates do register(prompt,1,"Crate"..i) end
    register(chest,3,"Chest")
    for zone,points in locations do
        for i,point in points do
            register(makeSite(folder,zone,i,point),zone,zone.."_"..i)
        end
    end
    return sites
end

return Scavenging
