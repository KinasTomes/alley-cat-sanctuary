--!strict
local UI=require(script.Parent.Interface)
local Cup=require(game.ReplicatedStorage.Shared.PawCup)
local Feedback=require(script.Parent.GameFeedback)
local Icons=require(script.Parent.Icons)

return function(root,remote,open)
    local body=Instance.new("Frame",root)
    body.Name,body.BackgroundTransparency,body.Size="Weekly Paw Cup",1,UDim2.new(1,-6,0,385)
    local function panel(x,w,color)
        local f=Instance.new("Frame",body)
        f.Position,f.Size=UDim2.new(x,3,0,2),UDim2.new(w,-8,1,-6)
        f.BackgroundColor3=Color3.fromHex(color)
        Instance.new("UICorner",f)
        UI.outline(f,2)
        return f
    end
    local left,right=panel(0,.51,"442977"),panel(.51,.49,"211E3A")
    UI.gradient(left,"FFFFFF","635494",80)
    UI.studs(left,18,left.BackgroundColor3,.2,380)
    local function line(parent,text,y,h,size,color)
        local l=UI.label(parent,text,size)
        l.TextScaled,l.TextWrapped=true,true
        Instance.new("UITextSizeConstraint",l).MaxTextSize=size
        l.Position,l.Size=UDim2.fromOffset(5,y),UDim2.new(1,-10,0,h)
        l.TextColor3=Color3.fromHex(color or "FFFFFF")
        return l
    end
    local title=line(left,"Weekly Paw Cup",5,35,25,"FFDE55")
    title.Size=UDim2.new(1,-52,0,35)
    title.Position=UDim2.fromOffset(45,5)
    local trophy=Icons.new(left,"Social")
    trophy.Position,trophy.Size=UDim2.fromOffset(4,3),UDim2.fromOffset(42,42)
    local clock=line(left,"",42,23,16)
    local score=line(left,"",66,31,22,"58F9FF")
    local bar=Instance.new("Frame",left)
    bar.BackgroundColor3=Color3.fromHex("241736")
    bar.Position,bar.Size=UDim2.fromOffset(12,103),UDim2.new(1,-24,0,12)
    UI.outline(bar,2)
    local fill=Instance.new("Frame",bar)
    fill.BackgroundColor3,fill.BorderSizePixel=Color3.fromHex("77FF49"),0
    local prizes={}
    for i,text in {"400   Paw flag","700   Catch Pro badge","850   Gold trophy"} do
        prizes[i]=line(left,text,122+(i-1)*24,23,17)
    end
    local target=line(left,"",198,38,16,"FFE875")
    line(left,"6 seconds • Free retries • No boosts",239,25,15)
    local play=UI.button(left,"Play now",function() remote:FireServer("CupStart") end)
    play.Name,play.Size,play.Position="Play",UDim2.new(1,-20,0,47),UDim2.fromOffset(10,269)
    play.BackgroundColor3=Color3.fromHex("52D32E")
    local medals=line(left,"#1 Rainbow Crown  •  #2–3 Gold Crown\n#4–10 Star Aura  •  Top 100 Elite Tamer",321,51,15,"FFD773")
    local rows={}
    for i=1,10 do
        local l=line(right,"",47+(i-1)*28,26,17)
        l.BackgroundColor3=Color3.fromHex("514473")
        rows[i]=l
    end
    local rank=line(right,"",329,45,16,"FFE16A")
    local state,globalTab,serverTab
    local mode="world"
    local function render()
        if not state then return end
        local t=state
        local list=t[mode]
        globalTab.BackgroundColor3=Color3.fromHex(if mode=="world" then "13AD83" else "47446D")
        serverTab.BackgroundColor3=Color3.fromHex(if mode=="server" then "13AD83" else "47446D")
        score.Text=(if t.last then "Last "..t.last.."  •  " else "").."Best "..t.best.." / 1000"
        fill.Size=UDim2.fromScale(t.best/1000,1)
        local goal
        for i,n in {400,700,850} do
            local got=t.personal>=n
            prizes[i].TextColor3=Color3.fromHex(if got then "98FF60" else "FFFFFF")
            if not got and not goal then goal=n end
        end
        target.Text=if goal then (goal-t.best).." more points for your next prize" else "All personal prizes unlocked!"
        if t.award~="" then medals.Text="Best award • "..t.award end
        for i,l in rows do
            local row=list[i]
            local me=row and row.id==game.Players.LocalPlayer.UserId
            l.BackgroundTransparency=if me then 0 elseif i%2==1 then .65 else 1
            l.TextColor3=Color3.fromHex(if me then "51FFFF" elseif i<=3 then "FFE35C" else "FFFFFF")
            l.Text=if row then string.format("#%d   %s   •   %d",Cup.rank(list,row.score),row.name,row.score)
                elseif i==1 then "Be the first to score!" else ""
        end
        local pos=if mode=="world" then t.rank else Cup.rank(list,t.best)
        local above=if mode=="world" then t.above else list[pos-1]
        rank.Text=if t.best==0 then "Set your first score" else
            (if mode=="world" and pos>100 then "Outside top 100" elseif mode=="server" and pos>10 then "Outside top 10" else "Your rank #"..pos)..
            (if above and above.score==1000 then "  •  "..(1000-t.best).." to tie #1"
             elseif above then "  •  +"..(above.score-t.best+1).." to pass "..above.name else "")
        play.Text=if t.best>0 then "Play again" else "Play now"
    end
    globalTab=UI.button(right,"Global",function() mode="world" render() end)
    serverTab=UI.button(right,"Server",function() mode="server" render() end)
    for i,b in {globalTab,serverTab} do
        b.Size,b.Position=UDim2.new(.5,-10,0,36),UDim2.new((i-1)*.5,5,0,5)
    end
    local function fit()
        local narrow=body.AbsoluteSize.X<510
        body.Size=UDim2.new(1,-6,0,if narrow then 778 else 385)
        left.Size=UDim2.new(if narrow then 1 else .51,-8,0,379)
        right.Size=UDim2.new(if narrow then 1 else .49,-8,0,379)
        right.Position=if narrow then UDim2.fromOffset(3,391) else UDim2.new(.51,3,0,2)
    end
    body:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    fit()
    remote.OnClientEvent:Connect(function(kind,data)
        if kind=="CupView" or kind=="CupResult" or kind=="CupOpen" then
            state=data
            if kind~="CupView" then open() end
            if kind=="CupResult" then Feedback.play("reward") end
            render()
        end
    end)
    task.spawn(function()
        local last=0
        while body.Parent do
            if state and root.Visible and root.Parent.Parent.Visible then
                local n=math.max(0,math.ceil(state.ends-workspace:GetServerTimeNow()))
                clock.Text=string.format("Ends in %dd %02d:%02d:%02d",n//86400,n//3600%24,n//60%60,n%60)
                if os.clock()-last>30 or n==0 and os.clock()-last>2 then
                    last=os.clock()
                    remote:FireServer("CupView")
                end
            end
            task.wait(1)
        end
    end)
end
