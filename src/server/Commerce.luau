--!strict

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Sanctuary = require(script.Parent.Sanctuary)
local SaveBarrier = require(script.Parent.SaveBarrier)

local Commerce = {}

local function configuredId(name: string): number?
    local value = workspace:GetAttribute(name)
    return if type(value) == "number" and value > 0 and value % 1 == 0 then value else nil
end

function Commerce.start(getProfile: (Player) -> SaveBarrier.Profile?, toast: (Player, string) -> ())
    local passId = configuredId("AutoCollectPassId")
    local productId = configuredId("CatnipProductId")
    local owners: { [Player]: boolean } = {}

    local function checkPass(player: Player)
        if not passId then return end
        local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
        if ok and player.Parent == Players then owners[player] = owns end
    end

    if passId then
        MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, purchased)
            if id == passId and purchased then
                owners[player] = true
                toast(player, "Auto-collect enabled for your ready lure bowls.")
            end
        end)
    end

    if productId then
        MarketplaceService.ProcessReceipt = function(receipt)
            if receipt.ProductId ~= productId then return Enum.ProductPurchaseDecision.NotProcessedYet end
            local player = Players:GetPlayerByUserId(receipt.PlayerId)
            local profile = player and getProfile(player)
            if not profile or not player then return Enum.ProductPurchaseDecision.NotProcessedYet end
            local id = tostring(receipt.PurchaseId)
            local granted = Sanctuary.grantCatnipReceipt(profile.Data, id)
            local saved = SaveBarrier.wait(profile, function(data) return data.meta.receipts ~= nil and data.meta.receipts[id] == true end)
            if not saved then return Enum.ProductPurchaseDecision.NotProcessedYet end
            if granted and player.Parent == Players then toast(player, "Received " .. Sanctuary.catnipProductAmount .. " Golden Catnip.") end
            return Enum.ProductPurchaseDecision.PurchaseGranted
        end
    end

    return {
        passEnabled = passId ~= nil,
        productEnabled = productId ~= nil,
        ownsPass = function(player: Player): boolean return owners[player] == true end,
        join = function(player: Player) task.spawn(checkPass, player) end,
        remove = function(player: Player) owners[player] = nil end,
        prompt = function(player: Player, item: unknown)
            local ok
            if item == "AutoCollect" and passId and not owners[player] then
                ok = pcall(MarketplaceService.PromptGamePassPurchase, MarketplaceService, player, passId)
            elseif item == "Catnip" and productId then
                ok = pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, productId)
            end
            if ok == false then toast(player, "The Roblox shop is unavailable right now.") end
        end,
    }
end

return Commerce
