--!strict
local Marketplace = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Catalog = require(game.ReplicatedStorage.Shared.ShopCatalog)
local Sanctuary = require(script.Parent.Sanctuary)
local SaveBarrier = require(script.Parent.SaveBarrier)

local Commerce = {}

function Commerce.start(getProfile: (Player) -> SaveBarrier.Profile?, toast: (Player,string) -> (), mock: boolean)
    local ids, offers, products, passes = {}, {}, {}, {}
    local simulated = mock and game:GetService("RunService"):IsStudio()
    for _,item in Catalog do
        local id = workspace:GetAttribute(item.key .. (if item.amount then "ProductId" else "PassId"))
        offers[item.key] = item
        if type(id)=="number" and id>0 and id%1==0 then
            local lookup = if item.amount then products else passes
            assert(not lookup[id],"Duplicate shop ID for "..item.key)
            lookup[id],ids[item.key] = item,id
        end
    end

    local pending: {[Player]: number} = {}
    local shop = {ids=ids, simulated=simulated}
    shop.changed = function(_player: Player) end

    function shop.load(player: Player, data: Sanctuary.PlayerData)
        local owned = {}
        if not simulated then
            for id,item in passes do
                local ok,has = pcall(Marketplace.UserOwnsGamePassAsync,Marketplace,player.UserId,id)
                if not ok and player.Parent==Players then
                    task.wait(1)
                    ok,has = pcall(Marketplace.UserOwnsGamePassAsync,Marketplace,player.UserId,id)
                end
                if not ok then
                    warn("Pass check failed",item.key)
                    return false
                end
                if has then owned[item.key]=true end
            end
        end
        Sanctuary.setPasses(data,owned)
        while #data.activeSquad > Sanctuary.tier(data).squad do table.remove(data.activeSquad) end
        return true
    end

    function shop.state(data: Sanctuary.PlayerData)
        local state = {}
        for _,item in Catalog do
            if Sanctuary.hasPass(data,item.key) then
                state[item.key] = if item.wearable then (if Sanctuary.wearing(data,item.key) then "Equipped" else "Equip") else "Owned"
            end
        end
        return state
    end

    local function activate(player, data, item)
        local owned = {[item.key]=true}
        for _,other in Catalog do
            if Sanctuary.hasPass(data,other.key) then owned[other.key]=true end
        end
        Sanctuary.setPasses(data,owned)
        shop.changed(player)
        toast(player,item.title.." unlocked!")
    end

    local function grant(player, item, id)
        local profile = getProfile(player)
        if not profile then return false end
        local granted = Sanctuary.grantCatnipReceipt(profile.Data,id,item.amount)
        if not simulated and not SaveBarrier.wait(profile,function(data)
            return data.meta.receipts ~= nil and data.meta.receipts[id]==true
        end) then return false end
        if granted and player.Parent==Players then
            shop.changed(player)
            toast(player,"Received "..item.amount.." Golden Catnip.")
        end
        return true
    end

    if not simulated then
        Marketplace.PromptGamePassPurchaseFinished:Connect(function(player,id,purchased)
            local item = passes[id]
            if not item or not purchased then return end
            -- A confirmed purchase can finish while trade settlement briefly locks the profile.
            while player.Parent==Players do
                local profile = getProfile(player)
                if profile then
                    activate(player,profile.Data,item)
                    break
                end
                task.wait(.5)
            end
        end)
        Marketplace.ProcessReceipt = function(receipt)
            local item = products[receipt.ProductId]
            local player = Players:GetPlayerByUserId(receipt.PlayerId)
            if player and item and grant(player,item,tostring(receipt.PurchaseId)) then
                return Enum.ProductPurchaseDecision.PurchaseGranted
            end
            return Enum.ProductPurchaseDecision.NotProcessedYet
        end
    end

    function shop.prompt(player: Player, key: unknown)
        if type(key)~="string" or not offers[key] then return end
        local profile = getProfile(player)
        if not profile then return end
        local item,data = offers[key],profile.Data
        if Sanctuary.hasPass(data,key) then
            if item.wearable then
                local hidden = data.meta.hiddenStyles or {}
                hidden[key] = not hidden[key]
                data.meta.hiddenStyles = hidden
                shop.changed(player)
            end
            return
        end
        if simulated then
            if item.amount then grant(player,item,"mock-"..Http:GenerateGUID(false))
            else activate(player,data,item) end
            return
        end
        local id = ids[key]
        if not id or os.clock() < (pending[player] or 0) then return end
        pending[player] = os.clock()+1
        local show = if item.amount then Marketplace.PromptProductPurchase else Marketplace.PromptGamePassPurchase
        if not pcall(show,Marketplace,player,id) then toast(player,"Roblox shop unavailable. Try again later.") end
    end
    function shop.remove(player: Player) pending[player]=nil end
    return shop
end

return Commerce
