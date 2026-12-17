--!strict
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local Sanctuary = require(script.Parent.Sanctuary)
local SaveBarrier = require(script.Parent.SaveBarrier)
local MarketStore = require(script.Parent.MarketStore)
local Market = {}
local Update = require(script.Parent.LiveUpdate)

local function display(cat: Sanctuary.Cat)
    return {
        name = Sanctuary.breedName(cat.breedId), tier = Sanctuary.breedRarity(cat.breedId),
        weight = cat.weight, mutation = cat.mutation, trait = Sanctuary.traitName(cat.trait),
    }
end

local function summary(row: Sanctuary.Listing)
    return {
        id = row.id, cat = display(row.cat), owner = row.owner, seller = row.seller,
        price = row.price, net = row.price - Sanctuary.tradeTax(row.price), expires = row.expires,
    }
end

function Market.start(remote: RemoteEvent, mock: boolean, prefix: string,
    getProfile: (Player) -> SaveBarrier.Profile?, setBusy: (Player,boolean) -> (),
    publish: (Player,string) -> (), trading: (Player) -> boolean)
    local store = MarketStore.new(mock,prefix)
    local requests: {[Player]: boolean} = {}
    local cooldown: {[Player]: number} = {}
    local nextSync: {[Player]: number} = {}
    local pages: {[Player]: DataStorePages} = {}
    local offers: {[Player]: {[string]: Sanctuary.Listing}} = {}

    local function recover(profile: SaveBarrier.Profile)
        local order = profile.Data.meta.purchase
        if not order then return true end
        local ok,row = pcall(store.purchase,order)
        if not ok or not profile:IsActive() then return false end
        Sanctuary.settleMarket(profile.Data,row)
        return true
    end

    local function mine(player: Player, data: Sanctuary.PlayerData, message: string?, reserve: boolean?)
        local listings, cats = {}, {}
        for _,row in data.meta.listings do table.insert(listings,summary(row)) end
        for uid,cat in data.cats do
            if Sanctuary.breedRarity(cat.breedId) >= 3 and Sanctuary.tradeOffer(data,0,uid) then
                table.insert(cats,{uid=uid,cat=display(cat)})
            end
        end
        remote:FireClient(player,"MarketMine",{listings=listings,cats=cats,message=message,reserve=reserve})
    end

    local function reconcile(player: Player, profile: SaveBarrier.Profile, cancel: string?): string?
        local messages = {}
        for id,row in table.clone(profile.Data.meta.listings) do
            -- Never advertise a cat until its removal is durable.
            if not SaveBarrier.wait(profile,function(saved)
                return saved.meta.listings ~= nil and saved.meta.listings[id] ~= nil
            end) then error("Listing save pending") end
            local result = store.sync(row,id==cancel)
            if not profile:IsActive() or getProfile(player) ~= profile then break end
            local message = Sanctuary.settleMarket(profile.Data,result)
            if message then table.insert(messages,message) end
        end
        if #messages == 0 then return nil end
        local message = table.concat(messages,"  •  ")
        publish(player,message)
        return message
    end

    local function run(player: Player, profile: SaveBarrier.Profile, action: string, id: any, price: any)
        local data = profile.Data
        if action=="MarketBrowse" or action=="MarketMore" then
            local more = action=="MarketMore"
            if more and not pages[player] then return end
            local rows,cursor = store.page(if more then pages[player] else nil)
            if not profile:IsActive() then return end
            local visible = if more then offers[player] or {} else {}
            local list = {}
            for _,row in rows do
                visible[row.id] = row
                table.insert(list,summary(row))
            end
            pages[player],offers[player] = cursor,visible
            remote:FireClient(player,"MarketPage",{rows=list,append=more,more=cursor~=nil})
        elseif action=="MarketReserve" then
            mine(player,data,nil,true)
        elseif action=="MarketMine" or action=="MarketCancel" or action=="MarketSync" then
            local cancel = if action=="MarketCancel" and type(id)=="string" then id else nil
            if action=="MarketCancel" and (not cancel or not data.meta.listings[cancel]) then
                mine(player,data,"This listing is no longer yours.")
                return
            end
            local message = reconcile(player,profile,cancel)
            if action~="MarketSync" and profile:IsActive() then mine(player,data,message) end
        elseif action=="MarketPost" and type(id)=="string" then
            local row = Sanctuary.listCat(data,Http:GenerateGUID(false),player.UserId,player.Name,id,price,os.time())
            if not row then
                mine(player,data,"Check your price, free slots and unlocked Rare+ reserve cats.")
                return
            end
            publish(player,"Cat held for listing.")
            local message = reconcile(player,profile,nil)
            if profile:IsActive() then mine(player,data,message or "Listed for 48 hours!") end
        elseif action=="MarketBuy" and type(id)=="string" then
            local row = offers[player] and offers[player][id]
            local order = row and row.price == price and Sanctuary.reservePurchase(data,row,player.UserId,Http:GenerateGUID(false),os.time())
            if not order then
                remote:FireClient(player,"MarketNotice","Check your balance, roster space and listing availability.")
                return
            end
            setBusy(player,true)
            -- A retry after disconnection uses the same receipt, never a second debit.
            if not SaveBarrier.wait(profile,function(saved)
                local pending = saved.meta.purchase
                return pending ~= nil and pending.receipt == order.receipt
            end) then error("Purchase save pending") end
            local result = store.purchase(order)
            if not profile:IsActive() then return end
            local message = assert(Sanctuary.settleMarket(data,result))
            setBusy(player,false)
            offers[player][id] = nil
            publish(player,message)
            remote:FireClient(player,"MarketClosed",id,message)
        end
    end

    local function handle(player: Player, action: string, id: any, price: any): boolean
        if action:sub(1,6)~="Market" then return false end
        if Update.draining() then return true end
        local profile = getProfile(player)
        local auto = action=="MarketSync"
        local paging = action=="MarketBrowse" or action=="MarketMore"
        if trading(player) then
            if not auto then remote:FireClient(player,"Feedback","Finish your trade before opening the market.") end
            return true
        end
        if not profile or requests[player] or (paging and os.clock() < (cooldown[player] or 0)) then
            if not auto then remote:FireClient(player,"MarketNotice","Wait a moment, then retry.") end
            return true
        end
        if action=="MarketMine" and os.clock() < (nextSync[player] or 0) then
            mine(player,profile.Data,nil)
            return true
        end
        requests[player] = true
        if action=="MarketMine" or auto then nextSync[player] = os.clock()+5 end
        if paging then cooldown[player] = os.clock() + 2 end
        local ok,err = pcall(run,player,profile,action,id,price)
        requests[player] = nil
        if not ok then
            warn("Cat Marketplace",err)
            if profile:IsActive() and profile.Data.meta.purchase then
                player:Kick("Market purchase pending. Rejoin to reconcile your Paw Coins and cat.")
            elseif player.Parent==Players and not auto then
                remote:FireClient(player,"MarketNotice","Market unavailable. Refresh My listings to check escrow.")
            end
        end
        return true
    end

    local plaza = workspace:WaitForChild("Trading Plaza")
    for stall,action in {["Coral Stall"]="MarketBrowse",["Teal Stall"]="MarketMine"} do
        local counter = plaza:WaitForChild(stall):WaitForChild("Trade Counter")
        local sign = Instance.new("BillboardGui")
        sign.Name,sign.MaxDistance,sign.Size = "Market sign",65,UDim2.fromOffset(164,38)
        sign.StudsOffsetWorldSpace,sign.Parent = Vector3.new(0,5.6,0),counter
        local title = Instance.new("TextLabel")
        title.Size,title.BackgroundTransparency = UDim2.fromScale(1,1),1
        title.Text,title.Font,title.TextSize = if action=="MarketBrowse" then "BUY CATS" else "SELL CATS",Enum.Font.FredokaOne,25
        title.TextColor3 = Color3.fromHex(if action=="MarketBrowse" then "FFB755" else "74FFCD")
        title.Parent = sign
        local stroke = Instance.new("UIStroke")
        stroke.Thickness,stroke.Color,stroke.Parent = 3,Color3.fromHex("211830"),title
        local prompt = Instance.new("ProximityPrompt")
        prompt.Name, prompt.ObjectText = action,"Cat Marketplace"
        prompt.ActionText = if action=="MarketBrowse" then "Browse cats" else "Sell & manage"
        prompt.RequiresLineOfSight,prompt.MaxActivationDistance,prompt.Parent = false,10,counter
        prompt.Triggered:Connect(function(player) handle(player,action,nil,nil) end)
    end

    return {
        recover = recover,
        busy = function(player: Player) return requests[player]==true end,
        onAction = function(player: Player,action: string,id: any,price: any)
            if action=="MarketSync" then return true end
            return handle(player,action,id,price)
        end,
        join = function(player: Player,profile: SaveBarrier.Profile)
            task.spawn(function()
                while profile:IsActive() and player.Parent==Players do
                    if next(profile.Data.meta.listings) then handle(player,"MarketSync",nil,nil) end
                    task.wait(60)
                end
            end)
        end,
        remove = function(player: Player)
            cooldown[player],pages[player],offers[player],requests[player],nextSync[player] = nil,nil,nil,nil,nil
        end,
    }
end

return Market
