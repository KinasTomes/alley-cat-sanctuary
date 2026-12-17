--!strict
local Release = {version="v0.1.0-alpha", coins=100, scrap=5}

export type Plan = {version: string, at: number, event: string?, duration: number?, minPlaceVersion: number?}

local function integer(n: any, low: number, high: number): boolean
    return type(n)=="number" and n>=low and n<=high and n%1==0
end

function Release.validate(value: any): Plan?
    if type(value)~="table" or type(value.version)~="string" or #value.version>32
        or not value.version:match("^v%d+%.%d+%.%d+[%w%.%-]*$")
        or not integer(value.at, 1700000000, 4102444800) then return nil end
    if value.event~=nil and value.event~="BloodMoon" and value.event~="FishTruckSpill" then return nil end
    if value.event and not integer(value.duration, 1, 86400) then return nil end
    if value.minPlaceVersion~=nil and not integer(value.minPlaceVersion,1,1e9) then return nil end
    return value
end

function Release.phase(plan: Plan?, now: number, revision: number): string
    if not plan then return "idle" end
    if now < plan.at then return "scheduled" end
    if revision < (plan.minPlaceVersion or 0) then return "restart" end
    return if plan.version==Release.version then "live" else "idle"
end

function Release.claim(data, version: string): boolean
    if version~=Release.version then return false end
    local claimed=data.meta.updateRewards or {}
    if claimed[version] then return false end
    claimed[version]=true
    data.meta.updateRewards=claimed
    data.currencies.pawCoins+=Release.coins
    data.inventory.scrap+=Release.scrap
    return true
end

return Release
