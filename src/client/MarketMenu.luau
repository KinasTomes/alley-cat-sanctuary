--!strict
local UI = require(script.Parent.Interface)
local C = require(script.Parent.TradeControls)
local box, place, label, icon, button = C.box, C.place, C.label, C.icon, C.button
local hex = Color3.fromHex
local tiers = {"Common","Uncommon","Rare","Epic","Legendary","Secret"}
local colors = {"ADACCE","53DB99","35C7FF","BC6AFF","FFA733","FF5495"}
local lime, blue, purple, coral = "87F447","35D6FF","B172FF","FF6276"
local MarketMenu = {}
type Cat = {name:string, tier:number, weight:number, mutation:string?, trait:string?}
type Row = {cat:Cat, uid:string?, id:string, price:number, net:number, seller:number, owner:string, expires:number}

local function field(parent: Instance, placeholder: string)
    local f = Instance.new("TextBox")
    f.Name,f.PlaceholderText,f.Text = placeholder,placeholder,""
    f.ClearTextOnFocus,f.FontFace,f.TextSize = false,UI.display,16
    f.TextColor3,f.PlaceholderColor3 = hex("FFFFFF"),hex("CCCDEA")
    f.Parent = parent
    C.skin(f,"454869")
    return f
end

local function details(cat: Cat)
    local parts = {string.format("%.1f kg",cat.weight)}
    if cat.mutation then table.insert(parts,cat.mutation) end
    if cat.trait then table.insert(parts,cat.trait) end
    return table.concat(parts," • ")
end

local function timeLeft(row: Row)
    local minutes = math.max(0,math.ceil((row.expires-workspace:GetServerTimeNow())/60))
    return string.format("%dh %02dm",math.floor(minutes/60),minutes%60)
end

function MarketMenu.mount(panel: Frame, remote: RemoteEvent, reveal: () -> ())
    local user = game.Players.LocalPlayer.UserId
    local shell = box(panel,"Market")
    shell.Size = UDim2.new(1,-6,0,450)
    local browse = box(shell,"Catalog")
    browse.Size = UDim2.fromScale(1,1)
    local banner = label(browse,"Loading listings…",16)
    banner.TextColor3,banner.TextWrapped = hex("FFDF69"),true
    place(banner,0,4,99,1,-8,32)
    local grid = box(browse,"Cats")
    place(grid,0,0,135,1,0,250)
    local query = field(browse,"Breed, trait, mutation")
    local weight = field(browse,"Min kg")
    local price = field(browse,"Max price")
    place(query,0,3,57,.4,-9,38)
    place(weight,.4,3,57,.15,-9,38)
    place(price,.55,3,57,.21,-9,38)
    local mode,page,tier = "Browse",1,0
    local rows: {Row} = {}
    local reserve: {Row} = {}
    local listed: {Row} = {}
    local more = false
    local message = ""
    local columns = 3
    local render: () -> ()
    local function reset()
        page,message = 1,""
        render()
    end
    local rarity,rareText = button(browse,"All tiers",purple,function()
        tier = if tier==0 then 3 elseif tier==6 then 0 else tier+1
        reset()
    end)
    place(rarity,.76,3,54,.24,-6,44)
    local function request(kind)
        banner.Text = "Checking the market…"
        remote:FireServer(kind)
    end
    local buyTab = button(browse,"Browse",blue,function() request("MarketBrowse") end)
    local sellTab = button(browse,"My listings",lime,function() request("MarketMine") end)
    local listTab = button(browse,"+ List cat",purple,function()
        if mode=="Browse" then
            request("MarketReserve")
        else
            mode="Reserve"
            reset()
        end
    end)
    for i,b in {buyTab,sellTab,listTab} do place(b,(i-1)/3,3,3,1/3,-8,44) end
    local prev = button(browse,"< Back",blue,function() page-=1 render() end)
    local count = label(browse,"",16)
    local nextPage,nextText = button(browse,"Next >",blue,function() page+=1 render() end)
    place(prev,0,3,397,.23,-7,44)
    place(count,.23,0,397,.54,0,44)
    place(nextPage,.77,3,397,.23,-6,44)

    local dialog = box(shell,"Confirm")
    dialog.Size,dialog.Visible = UDim2.fromScale(1,1),false
    local function close()
        dialog.Visible,browse.Visible = false,true
        dialog:ClearAllChildren()
    end
    local function confirm(row: Row)
        local post,cancel = mode=="Reserve",mode=="Mine"
        local cat = row.cat
        dialog.Visible,browse.Visible = true,false
        local panelColor = colors[cat.tier]
        local art = box(dialog,"Cat preview",panelColor)
        place(art,0,4,4,1,-8,226)
        UI.studs(art,20,hex(panelColor),.32,226)
        place(label(art,tiers[cat.tier].."  •  "..cat.name,26),0,5,5,1,-10,34)
        place(UI.portrait(art,cat.name,false),0,0,38,1,0,155)
        place(label(art,details(cat),18),0,6,192,1,-12,28)
        local description = label(dialog,"",20)
        description.TextWrapped = true
        place(description,0,6,237,1,-12,47)
        local info = label(dialog,"",17)
        info.TextColor3,info.TextWrapped = hex("FFDE5D"),true
        place(info,0,4,336,1,-8,49)
        local priceBox = field(dialog,"Enter Paw Coins")
        place(priceBox,.15,0,287,.7,0,44)
        priceBox.Visible = post
        local action = if post then "MarketPost" elseif cancel then "MarketCancel" else "MarketBuy"
        local send = button(dialog,if post then "List for 48h" elseif cancel then "Cancel listing" else "Buy now",
            if cancel then coral else lime,function()
                remote:FireServer(action,row.uid or row.id,if post then tonumber(priceBox.Text) else row.price)
                close()
                banner.Text = "Checking listing…"
            end)
        place(send,.47,3,393,.53,-6,44)
        place(button(dialog,"Back",purple,close),0,3,393,.47,-7,44)
        if post then
            description.Text = "Set your price in Paw Coins"
            local function preview()
                local n = tonumber(priceBox.Text)
                send.Interactable = n~=nil and n>=1 and n<=1e12 and n%1==0
                info.Text = if n and send.Interactable then "You receive "..C.amount(n-math.ceil(n*5/100)).." after 5% tax"
                    else "Whole coins only • Your cat stays in escrow until sold or returned."
            end
            priceBox:GetPropertyChangedSignal("Text"):Connect(preview)
            preview()
        else
            description.Text = if cancel then "Return this cat to your reserve?" else "Buy from @"..row.owner.."?"
            place(label(dialog,C.amount(row.price).." Paw Coins",26),0,0,288,1,0,42)
            info.Text = if cancel then "Cancelling is free." else "Check the price and cat. Purchases are final."
        end
    end

    local function tile(row: Row,index: number)
        local cat = row.cat
        local color = colors[cat.tier]
        local card = box(grid,cat.name,color)
        place(card,(index-1)/columns,5,0,1/columns,-10,248)
        UI.studs(card,18,hex(color),.34,248)
        place(label(card,cat.name,22),0,4,4,1,-8,28)
        place(label(card,tiers[cat.tier],15),0,5,31,1,-10,19)
        place(UI.portrait(card,cat.name,false),0,2,49,1,-4,92)
        place(label(card,details(cat),15),0,4,141,1,-8,21)
        local mine = mode=="Mine"
        local own = mode=="Browse" and row.seller==user
        local meta = if mode=="Reserve" then "Unlocked reserve"
            elseif mine then "Net "..C.amount(row.net).." • "..timeLeft(row)
            else "@"..row.owner.." • "..timeLeft(row)
        place(label(card,meta,14),0,4,164,1,-8,22)
        local caption = if mine then "Cancel" elseif own then "Your listing" elseif mode=="Reserve" then "Set price" else C.amount(row.price)
        local b,text = button(card,caption,if mine then coral else lime,function() confirm(row) end)
        b.Interactable = not own
        place(b,0,7,196,1,-14,44)
        if mode=="Browse" and not own then
            icon(b,"Coin",0,4,4,36)
            place(text,0,40,0,1,-44,44)
        end
    end

    local filtered: {Row} = {}
    render = function()
        grid:ClearAllChildren()
        rareText.Text = if tier==0 then "All tiers" else tiers[tier]
        local source = if mode=="Browse" then rows elseif mode=="Reserve" then reserve else listed
        local search = string.lower(query.Text)
        local minKg,maxPrice = tonumber(weight.Text) or 0,tonumber(price.Text) or math.huge
        table.clear(filtered)
        for _,row in source do
            local cat = row.cat
            if (tier==0 or tier==cat.tier) and cat.weight>=minKg and (row.price or 0)<=maxPrice
                and string.find(string.lower(cat.name.." "..details(cat)),search,1,true) then
                table.insert(filtered,row)
            end
        end
        local pages = math.max(1,math.ceil(#filtered/columns))
        if page>pages and mode=="Browse" and more then
            page=pages
            request("MarketMore")
        end
        page=math.clamp(page,1,pages)
        for i=1,columns do
            local row = filtered[(page-1)*columns+i]
            if row then tile(row,i) end
        end
        local extra = mode=="Browse" and more
        prev.Interactable,nextPage.Interactable = page>1,page<pages or extra
        nextText.Text = if page==pages and extra then "Load more" else "Next >"
        count.Text = string.format("%s  •  %d / %d",mode,page,pages)
        banner.Text = if message~="" then message elseif mode=="Mine" then #listed.."/3 slots used  •  48h  •  5% tax"
            elseif mode=="Reserve" then "Choose an unlocked Rare+ cat  •  "..#listed.."/3 slots used"
            else "Global listings  •  Select a price to review before buying"
        if #filtered==0 then
            local empty = if #source>0 then "No matches. Try different filters."
                elseif mode=="Reserve" then "No unlocked Rare+ cats in reserve."
                elseif mode=="Mine" then "No active listings. Choose + List cat to start."
                else "No cats for sale yet. List the first one!"
            icon(grid,"Cats",.5,-48,42,96)
            place(label(grid,empty,21),0,5,145,1,-10,52)
        end
    end
    for _,f in {query,weight,price} do f.FocusLost:Connect(reset) end
    grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        local n = if grid.AbsoluteSize.X<520 then 2 else 3
        if columns~=n then columns=n reset() end
    end)
    remote.OnClientEvent:Connect(function(kind: string,data: any,notice: string?)
        if kind=="MarketNotice" then
            message = data
        elseif kind=="MarketPage" then
            local oldCount = #filtered
            if not data.append then rows={} page=1 end
            for _,row in data.rows do table.insert(rows,row) end
            more,mode,message = data.more,"Browse",""
            if data.append then page=math.floor(oldCount/columns)+1 end
        elseif kind=="MarketMine" then
            listed,reserve,message = data.listings,data.cats,data.message or ""
            mode,page = if data.reserve then "Reserve" else "Mine",1
            query.Text,weight.Text,price.Text,tier = "","","",0
        elseif kind=="MarketClosed" then
            for i,row in rows do if row.id==data then table.remove(rows,i) break end end
            message = notice or ""
        else
            return
        end
        close()
        render()
        reveal()
    end)
    render()
end

return MarketMenu
