--!strict
local UI = require(script.Parent.Interface)
local Icons = require(script.Parent.Icons)
return function(shop,remote)
    local root = Instance.new("Frame",shop)
    root.Name,root.Size,root.BackgroundTransparency = "Training",UDim2.new(1,-8,0,308),1
    local rows = {}
    for i,spec in {
        {"Storage","Cat storage","Sanctuary","139AE3"},
        {"Speed","Run speed","Cats","A44BED"},
        {"Squad","Active Squad","Index","F36B32"},
    } do
        local key = spec[1]
        local row = Instance.new("Frame",root)
        row.Name,row.Size,row.Position = key,UDim2.new(1,0,0,96),UDim2.fromOffset(2,(i-1)*106)
        row.BackgroundColor3 = Color3.fromHex(spec[4])
        Instance.new("UICorner",row)
        UI.gradient(row,"FFFFFF","676298",25)
        UI.studs(row,18,row.BackgroundColor3,.25,96)
        UI.outline(row,2)
        local icon=Icons.new(row,spec[3])
        icon.Size,icon.Position=UDim2.fromOffset(58,58),UDim2.fromOffset(6,17)
        local function line(y,size)
            local l=UI.label(row,"",size)
            l.Position,l.Size=UDim2.fromOffset(70,y),UDim2.new(.68,-80,0,30)
            l.TextScaled,l.TextXAlignment=true,Enum.TextXAlignment.Left
            Instance.new("UITextSizeConstraint",l).MaxTextSize=size
            return l
        end
        local title,stats=line(9,21),line(42,18)
        title.Text=spec[2]
        stats.TextColor3=Color3.fromHex("FFEA67")
        local buy = UI.button(row,"Buy",function()
            remote:FireServer("BuyTraining",key,rows[key].level)
        end)
        buy.Position,buy.Size=UDim2.new(.68,0,.5,-26),UDim2.new(.32,-9,0,52)
        buy.TextScaled=true
        Instance.new("UITextSizeConstraint",buy).MaxTextSize=17
        local bars={}
        for j=1,(if key=="Squad" then 2 else 4) do
            local bar=Instance.new("Frame",row)
            bar.Size,bar.Position=UDim2.new(.085,0,0,8),UDim2.new((j-1)*.095,70,0,76)
            UI.outline(bar,1)
            table.insert(bars,bar)
        end
        rows[key]={level=0,stats=stats,buy=buy,bars=bars}
    end
    return function(open,status)
        root.Visible=open
        if not open or not status then return end
        for key,o in status.upgrades do
            local row=rows[key]
            row.level=o.level
            row.stats.Text=tostring(o.value)..(if o.cost then "  →  "..(o.value+o.step) else "   MAX")
            for i,bar in row.bars do bar.BackgroundColor3=Color3.fromHex(if i<=o.level then "9BFF32" else "35284E") end
            local buy=row.buy
            buy.Interactable=o.cost~=nil and status.tier>=o.gate and status.coins>=o.cost
            buy.Text=if not o.cost then "MAX" elseif status.tier<o.gate then "House Lv."..o.gate
                elseif status.coins<o.cost then "Need "..(o.cost-status.coins).." more" else o.cost.." Coins"
            buy.BackgroundColor3=Color3.fromHex(if buy.Interactable then "51DF34" else "494263")
        end
    end
end
