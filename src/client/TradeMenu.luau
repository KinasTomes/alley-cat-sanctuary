--!strict
-- The cards always show server offers. Local edits only change the draft row.
local UI = require(script.Parent.Interface)
local Icons = require(script.Parent.Icons)
local TradeMenu = {}
local hex = Color3.fromHex
local cyan, violet, green, red = "27D9FF", "BF75FF", "81EC36", "FF596A"

local function place(obj: GuiObject, x, dx, y, w, dw, h)
    obj.Position, obj.Size = UDim2.new(x,dx,0,y), UDim2.new(w,dw,0,h)
end

local function skin(obj: GuiObject, color: string)
    obj.BackgroundColor3, obj.BorderSizePixel = hex(color), 0
    local corner = Instance.new("UICorner")
    corner.CornerRadius, corner.Parent = UDim.new(0,9), obj
    UI.outline(obj,2)
    UI.gradient(obj,"FFFFFF","ACA3DD",85)
end

local function box(parent: Instance, name: string, color: string?)
    local f = Instance.new("Frame")
    f.Name, f.Parent = name, parent
    if color then skin(f,color) else f.BackgroundTransparency = 1 end
    return f
end

local function label(parent: Instance, value: string, size: number)
    local l = UI.label(parent,value,size)
    l.TextScaled = true
    local limit = Instance.new("UITextSizeConstraint")
    limit.MaxTextSize, limit.Parent = size,l
    return l
end

local function button(parent: Instance, value: string, color: string, action: () -> ())
    local b = Instance.new("TextButton")
    b.Text, b.Name, b.Parent = "",value,parent
    skin(b,color)
    UI.studs(b,16,hex(color),.28)
    local caption = label(b,value,21)
    caption.Name = "Caption"
    place(caption,0,6,0,1,-12,44)
    b:GetPropertyChangedSignal("Interactable"):Connect(function()
        b.BackgroundColor3 = hex(if b.Interactable then color else "575D7E")
    end)
    b.Activated:Connect(action)
    return b,caption
end

local function icon(parent: Instance, key: string, x, dx, y, size)
    local i = Icons.new(parent,key)
    place(i,x,dx,y,0,size,size)
    return i
end

local function amount(n: number)
    local s = string.reverse(tostring(n)):gsub("(%d%d%d)","%1,")
    return (string.reverse(s):gsub("^,",""))
end

type Offer = {name:string?, weight:number?, trait:string?, mutation:string?, coins:number, net:number, uid:string?}
local function card(parent: Frame, x: number, dx: number, color: string)
    local f = box(parent,"Offer",color)
    place(f,x,dx,3,.5,-18,243)
    UI.studs(f,18,hex(color),.38,245)
    local title = label(f,"",22)
    place(title,0,7,4,1,-14,26)
    local status = label(f,"",15)
    place(status,0,6,31,1,-12,18)
    local breed = label(f,"",22)
    place(breed,0,5,142,1,-10,26)
    local details = label(f,"",15)
    place(details,0,5,169,1,-10,18)
    local strip = box(f,"Paw Coins","343452")
    place(strip,0,6,192,1,-12,45)
    icon(strip,"Coin",0,3,4,37)
    local coins = label(strip,"",21)
    coins.TextColor3 = hex("FFDB4E")
    place(coins,0,40,0,1,-44,24)
    local net = label(strip,"",14)
    place(net,0,39,24,1,-42,18)
    local portrait: GuiObject? = nil
    local lastName: string? = nil
    return function(owner: string, asset: Offer, reviewed: boolean?, confirmed: boolean?)
        title.Text = owner
        status.Text = if confirmed then "CONFIRMED" elseif reviewed then "REVIEWED" else "OFFERING"
        status.TextColor3 = hex(if confirmed or reviewed then "A2FF54" else "FFFFFF")
        if not portrait or asset.name ~= lastName then
            if portrait then portrait:Destroy() end
            lastName = asset.name
            if asset.name then
                local view = UI.portrait(f,asset.name,false)
                place(view,0,0,48,1,0,96)
                portrait = view
            else
                local paw = icon(f,"Cats",.5,-36,62,72)
                paw.ImageTransparency = .22
                portrait = paw
            end
        end
        breed.Text = asset.name or "No cat"
        local info: {string} = {}
        if asset.weight then table.insert(info,string.format("%.1f kg",asset.weight)) end
        if asset.mutation then table.insert(info,asset.mutation) end
        if asset.trait then table.insert(info,asset.trait) end
        details.Text = table.concat(info,"  •  ")
        coins.Text = amount(asset.coins)
        net.Text = amount(asset.net).." after tax"
    end
end

function TradeMenu.mount(panel: Frame, remote: RemoteEvent, reveal: () -> ())
    local lobby = box(panel,"Plaza lobby")
    lobby.Size, lobby.AutomaticSize = UDim2.new(1,-6,0,0), Enum.AutomaticSize.Y
    local hero = box(lobby,"Find traders","754BDA")
    place(hero,0,3,3,1,-6,125)
    UI.studs(hero,18,hex("CFB9FF"),.35)
    icon(hero,"Cats",.5,-31,3,62)
    for i,breed in {"Orange Cat","Chimera"} do
        local cat = UI.portrait(hero,breed,false)
        place(cat,if i==1 then 0 else .8,0,6,.2,0,112)
        local function fit() cat.Visible = hero.AbsoluteSize.X > 550 end
        hero:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
        fit()
    end
    place(label(hero,"Trade cats & Paw Coins",27),0,8,62,1,-16,32)
    place(label(hero,"Meet another player in the plaza to trade.",16),0,8,95,1,-16,22)
    place(button(lobby,"Enter Plaza",green,function() remote:FireServer("TradeEnter") end),0,3,140,.34,-9,44)
    place(button(lobby,"Find players",cyan,function() remote:FireServer("TradeList") end),.34,3,140,.36,-9,44)
    place(button(lobby,"Leave",red,function() remote:FireServer("TradeExit") end),.70,3,140,.30,-6,44)
    local message = label(lobby,"Only unlocked reserve cats can be traded.  •  5% coin tax",17)
    message.TextWrapped, message.TextColor3 = true,hex("FFE276")
    place(message,0,4,192,1,-8,44)
    local peers = box(lobby,"Nearby players")
    place(peers,0,3,238,1,-6,0)
    peers.AutomaticSize = Enum.AutomaticSize.Y
    local layout = Instance.new("UIListLayout")
    layout.Padding,layout.Parent = UDim.new(0,9),peers

    local id: string? = nil
    local invite = box(panel,"Invitation","6345A6")
    invite.Size,invite.Visible = UDim2.new(1,-6,0,224),false
    UI.studs(invite,19,hex("E6BDFF"),.3,224)
    icon(invite,"Social",.5,-42,8,84)
    local prompt = label(invite,"",24)
    place(prompt,0,8,94,1,-16,48)
    local function cancel() remote:FireServer("TradeCancel",id) end
    local join = button(invite,"Accept",green,function() remote:FireServer("TradeJoin",id) end)
    place(join,.5,4,160,.5,-18,44)
    local reject = button(invite,"Cancel",red,cancel)

    local editor = box(panel,"Exchange")
    editor.Size,editor.Visible = UDim2.new(1,-6,0,439),false
    local mine = card(editor,0,3,cyan)
    local theirs = card(editor,.5,15,violet)
    local swap = box(editor,"Exchange symbol","FFBD36")
    place(swap,.5,-22,100,0,44,44)
    swap.Rotation = -6
    label(swap,"⇄",28)
    local hint = label(editor,"",16)
    hint.TextWrapped, hint.TextColor3 = true,hex("FFDF64")
    place(hint,0,5,310,1,-10,43)
    local coins = Instance.new("TextBox")
    coins.Name, coins.Text, coins.ClearTextOnFocus = "Coin offer","0",false
    coins.FontFace, coins.TextSize, coins.TextColor3 = UI.display,19,hex("25263C")
    coins.Parent = editor
    skin(coins,"FFF3CC")
    place(coins,.45,4,260,.25,-10,44)
    icon(coins,"Coin",0,2,6,32)
    local inset = Instance.new("UIPadding")
    inset.PaddingLeft, inset.Parent = UDim.new(0,32),coins
    coins.Icon.Position = UDim2.fromOffset(-32,6)
    type Cat = {uid:string, name:string, weight:number, trait:string?, mutation:string?}
    local reserve: {Cat} = {}
    local chosen: string? = nil
    local state: any = nil
    local function selection(): Cat?
        for _,cat in reserve do
            if cat.uid == chosen then return cat end
        end
        return nil
    end
    local notice = ""
    local refresh: () -> ()
    local picker = box(panel,"Reserve picker")
    picker.Size,picker.Visible = UDim2.new(1,-6,0,0),false
    picker.AutomaticSize = Enum.AutomaticSize.Y
    local stack = Instance.new("UIListLayout")
    stack.Padding,stack.SortOrder,stack.Parent = UDim.new(0,9),Enum.SortOrder.LayoutOrder,picker
    local function closePicker()
        picker.Visible,editor.Visible = false,true
        for _,row in picker:GetChildren() do if row ~= stack then row:Destroy() end end
        notice = ""
        refresh()
        reveal()
    end
    local function openPicker()
        editor.Visible,picker.Visible = false,true
        local bar = box(picker,"Selection")
        bar.Size = UDim2.new(1,0,0,46)
        place(button(bar,"Back",violet,closePicker),0,3,1,.5,-8,44)
        place(button(bar,"No cat",red,function()
            chosen,notice = nil,""
            closePicker()
        end),.5,4,1,.5,-7,44)
        for index,cat in reserve do
            local row = box(picker,cat.name,if chosen==cat.uid then "497FC2" else "454C79")
            row.Size,row.LayoutOrder = UDim2.new(1,0,0,76),index
            local portrait = UI.portrait(row,cat.name,false)
            place(portrait,0,3,3,.2,0,70)
            local title = (if cat.mutation then cat.mutation.." " else "")..cat.name
            place(label(row,title,20),.2,4,7,.5,-8,30)
            local detail = string.format("%.1f kg",cat.weight)..(if cat.trait then "  •  "..cat.trait else "")
            place(label(row,detail,16),.2,4,38,.5,-8,28)
            place(button(row,"Select",green,function()
                chosen,notice = cat.uid,""
                closePicker()
            end),.7,0,16,.3,-8,44)
        end
        reveal()
    end
    local pick,catText = button(editor,"Choose cat",violet,openPicker)
    place(pick,0,3,260,.45,-9,44)
    icon(pick,"Cats",0,2,5,34)
    place(catText,0,36,0,1,-40,44)
    local update = button(editor,"Update",cyan,function()
        remote:FireServer("TradeOffer",id,{coins=tonumber(coins.Text),cat=chosen})
    end)
    place(update,.7,4,260,.3,-7,44)
    local stop = button(editor,"Cancel",red,cancel)
    place(stop,0,3,359,.35,-9,44)
    local accept,caption = button(editor,"Review offer",green,function()
        if state then
            remote:FireServer(if state.bothReviewed then "TradeConfirm" else "TradeReview",id,state.revision)
        end
    end)
    place(accept,.35,4,359,.65,-7,44)
    place(label(editor,"5% coin tax  •  Changes reset both approvals",15),0,2,409,1,-4,26)

    refresh = function()
        if not state then return end
        local cat = selection()
        catText.Text = if cat then string.format("%s  %.1f kg",cat.name,cat.weight)
            elseif #reserve == 0 then "No reserve cats" else "Choose cat  +"
        local value = tonumber(coins.Text)
        local valid = value ~= nil and value >= 0 and value <= 1e12 and value % 1 == 0
        local dirty = chosen ~= state.mine.uid or value ~= state.mine.coins
        local remaining = math.max(0,math.ceil(state.readyAt-workspace:GetServerTimeNow()))
        local held = if state.bothReviewed then state.confirmed else state.reviewed
        local empty = not state.mine.name and not state.theirs.name and state.mine.coins + state.theirs.coins == 0
        pick.Interactable = not state.working and #reserve > 0
        coins.TextEditable,stop.Interactable = not state.working,not state.working
        update.Interactable = valid == true and dirty and not state.working
        accept.Interactable = not (empty or dirty or held or state.working or remaining > 0)
        caption.Text = if state.working then "Saving…" elseif dirty then "Update first"
            elseif remaining > 0 then "Locked  "..remaining.."s" elseif held then "Waiting for partner"
            elseif state.bothReviewed then "Confirm trade" else "Review offer"
        hint.Text = if notice ~= "" then notice elseif not valid then "Enter a whole number of Paw Coins."
            elseif dirty then "Press Update to send your changes."
            elseif state.bothReviewed then "Final check! Confirm to complete the exchange."
            elseif empty then "Choose a reserve cat or enter Paw Coins, then press Update."
            else "Check both offers before you review."
    end
    coins:GetPropertyChangedSignal("Text"):Connect(function() notice = "" refresh() end)
    task.spawn(function()
        while panel.Parent do
            if state then refresh() end
            task.wait(.2)
        end
    end)

    local function show(view: Frame)
        if picker.Visible then closePicker() end
        lobby.Visible,invite.Visible,editor.Visible = view==lobby,view==invite,view==editor
        reveal()
    end
    remote.OnClientEvent:Connect(function(kind: string,payload: any)
        if kind=="Roster" then
            table.clear(reserve)
            for _,cat in payload.cats do
                if cat.team=="Reserve" and not cat.locked then table.insert(reserve,cat) end
            end
            table.sort(reserve,function(a,b) return a.uid < b.uid end)
            if not selection() then chosen=nil end
            if picker.Visible then
                closePicker()
                openPicker()
            end
        elseif kind=="TradeList" or kind=="TradeEnd" then
            id,state = nil,nil
            for _,row in peers:GetChildren() do if row~=layout then row:Destroy() end end
            if kind=="TradeList" then
                message.Text = if #payload==0 then "No other players nearby. Try again in a moment." else "Choose a player to invite"
                for _,other in payload do
                    local row = box(peers,"Trader","454C79")
                    row.Size = UDim2.new(1,0,0,58)
                    icon(row,"Cats",0,5,6,46)
                    place(label(row,"@"..other.name,20),0,53,4,.68,-57,50)
                    place(button(row,"Invite",green,function() remote:FireServer("TradeInvite",other.id) end),.68,0,7,.32,-8,44)
                end
            else
                message.Text = payload
            end
            show(lobby)
        elseif kind=="TradeInvite" or kind=="TradeWaiting" then
            local incoming = kind=="TradeInvite"
            id = if incoming then payload.id else payload
            prompt.Text = if incoming then "@"..payload.name.." wants to trade!" else "Waiting for your partner…"
            join.Visible = incoming
            place(reject,if incoming then 0 else .25,14,160,.5,-18,44)
            show(invite)
        elseif kind=="TradeState" then
            local first = not state or id ~= payload.id
            if first or payload.mine.uid ~= state.mine.uid or payload.mine.coins ~= state.mine.coins then
                chosen,coins.Text = payload.mine.uid,tostring(payload.mine.coins)
            end
            id,state,notice = payload.id,payload,""
            mine("Your offer",payload.mine,payload.reviewed,payload.confirmed)
            theirs("@"..payload.other,payload.theirs,payload.otherReviewed,payload.otherConfirmed)
            refresh()
            if first then show(editor) end
        elseif kind=="TradeNotice" then
            notice = payload
            refresh()
        end
    end)
end

return TradeMenu
