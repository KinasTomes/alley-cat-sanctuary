--!strict
local Marketplace = game:GetService("MarketplaceService")
local Catalog = require(game.ReplicatedStorage.Shared.ShopCatalog)
local Interface = require(script.Parent.Interface)
local Icons = require(script.Parent.Icons)

return function(window, shop, shelf, banner, remote)
    local tabs = Instance.new("Frame",shop)
    tabs.Name,tabs.BackgroundTransparency,tabs.LayoutOrder = "Shop tabs",1,-3
    tabs.Size = UDim2.new(1,-6,0,40)
    local hint = Interface.label(shop,"",15)
    hint.Size,hint.LayoutOrder,hint.TextWrapped = UDim2.new(1,-6,0,28),-2,true
    hint.TextColor3 = Color3.fromHex("FFD963")
    local grid = Instance.new("Frame",shop)
    grid.Name,grid.BackgroundTransparency = "Robux shelf",1
    local layout = Instance.new("UIGridLayout",grid)
    layout.CellPadding,layout.SortOrder = UDim2.fromOffset(10,10),Enum.SortOrder.LayoutOrder
    local function fit()
        local columns = if shop.AbsoluteSize.X<440 then 1 else 2
        layout.CellSize = UDim2.new(1/columns,-6,0,116)
        grid.Size = UDim2.new(1,-6,0,layout.AbsoluteContentSize.Y+6)
    end
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
    shop:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    local cards,buttons,prices = {},{},{}
    local categories = {"Upgrades","Passes","Catnip","Styles","Decor"}
    local selected = "Upgrades"
    local status
    local training = require(script.Parent.TrainingShop)(shop,remote)
    local function render()
        local furniture = selected=="Decor"
        grid.Visible,shelf.Visible = not furniture and selected~="Upgrades",furniture
        training(selected=="Upgrades",status)
        banner.Visible = furniture and window.AbsoluteSize.Y>=400
        hint.Visible = not furniture
        hint.Text = if selected=="Upgrades" then string.format("Permanent upgrades   •   %d Paw Coins",if status then status.coins else 0) elseif status and status.shopMock then "STUDIO TEST   •   No Robux charged"
            elseif selected=="Catnip" then "Golden Catnip   •   Repeatable purchase"
            else "Permanent unlocks   •   Buy once"
        for key,b in buttons do
            b.BackgroundColor3 = Color3.fromHex(if key==selected then "20BF77" else "48486B")
        end
        for _,item in Catalog do
            local row = cards[item.key]
            local own = status and status.shopOwned[item.key]
            local id = status and status.shopIds[item.key]
            local mock = status and status.shopMock
            local price = if mock then item.price else prices[item.key]
            row.button.Visible = selected==row.group and (mock or id~=nil or own~=nil)
            row.button.Interactable = own~="Owned" and (own~=nil or type(price)=="number")
            row.cost.Text = if own=="Equipped" then "Unequip" elseif own then own
                elseif type(price)=="number" then (if mock then "Try  •  " else "").."R$ "..price
                elseif price==false then "Unavailable" else "Loading…"
            row.cost.BackgroundColor3 = Color3.fromHex(if own then "433D71" elseif row.button.Interactable then "52DD31" else "585876")
        end
        fit()
    end
    for i,key in categories do
        local button = Interface.button(tabs,key,function()
            selected = key
            shop.CanvasPosition = Vector2.zero
            render()
        end)
        button.Position,button.Size = UDim2.fromScale((i-1)/#categories,0),UDim2.new(1/#categories,-6,1,0)
        button.TextScaled=true
        Instance.new("UITextSizeConstraint",button).MaxTextSize=16
        buttons[key] = button
    end
    for i,item in Catalog do
        local b = Interface.button(grid,"",function() remote:FireServer("ShopPrompt",item.key) end)
        b.Name,b.LayoutOrder,b.BackgroundColor3 = item.key,i,Color3.fromHex(item.color)
        Interface.gradient(b,"FFFFFF","ADB0EC",75)
        Interface.studs(b,18,b.BackgroundColor3,.27,116)
        Interface.outline(b,2)
        local art = Icons.new(b,item.icon)
        art.Size,art.Position = UDim2.fromOffset(70,70),UDim2.fromOffset(3,18)
        art.Rotation = -9
        local title = Interface.label(b,item.title,19)
        title.Size,title.Position,title.TextScaled = UDim2.new(1,-82,0,24),UDim2.fromOffset(74,6),true
        Instance.new("UITextSizeConstraint",title).MaxTextSize=19
        local detail = Interface.label(b,item.detail,14)
        detail.TextWrapped,detail.Size,detail.Position = true,UDim2.new(1,-82,0,38),UDim2.fromOffset(74,30)
        local cost = Interface.label(b,"",18)
        cost.BackgroundTransparency,cost.Size,cost.Position = 0,UDim2.new(1,-84,0,36),UDim2.fromOffset(74,72)
        Instance.new("UICorner",cost).CornerRadius = UDim.new(0,6)
        Interface.outline(cost,2)
        cards[item.key] = {button=b,cost=cost,group=if item.amount then "Catnip" elseif item.wearable then "Styles" else "Passes"}
    end
    window:GetPropertyChangedSignal("AbsoluteSize"):Connect(render)
    render()
    return function(data)
        local initial = status==nil
        status = data
        if initial and not data.shopMock then
            local available = {Upgrades=true,Decor=true}
            for _,item in Catalog do
                local id = data.shopIds[item.key]
                if not id then continue end
                available[cards[item.key].group] = true
                task.spawn(function()
                    local kind = if item.amount then Enum.InfoType.Product else Enum.InfoType.GamePass
                    local ok,info = pcall(Marketplace.GetProductInfoAsync,Marketplace,id,kind)
                    prices[item.key] = if ok and info.IsForSale then info.PriceInRobux or false else false
                    render()
                end)
            end
            local count = 0
            for _,key in categories do
                buttons[key].Visible = available[key]==true
                if available[key] then count += 1 end
            end
            local index = 0
            for _,key in categories do
                if not available[key] then continue end
                if index==0 then selected=key end
                buttons[key].Position = UDim2.fromScale(index/count,0)
                buttons[key].Size = UDim2.new(1/count,-6,1,0)
                index += 1
            end
            tabs.Visible = count>1
        end
        render()
    end
end
