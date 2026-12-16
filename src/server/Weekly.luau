--!strict
local Players=game:GetService("Players")
local Cup=require(game.ReplicatedStorage.Shared.PawCup)
local Weekly={}

function Weekly.start(remote,mock,prefix,profileFor,refresh,park)
    local store=if mock then nil else game:GetService("DataStoreService"):GetDataStore(prefix.."_PawCup_v1")
    local week=Cup.week(os.time())
    local boards,dirty,runs,busy,finals={},{},{},{},{}
    local hall=require(script.Parent.CupHall).start()
    local function record(data)
        if not data.meta.cup then data.meta.cup={best=0,rank=0,weeks={}} end
        return data.meta.cup
    end
    local function row(player,data,score)
        local cat=data.cats[data.activeSquad[1] or data.sanctuaryCrew[1] or ""]
        return {id=player.UserId,name=player.Name,score=score,breed=if cat then cat.breedId else "Tabby"}
    end
    local function submit(w,entry)
        boards[w]=Cup.merge(boards[w] or {},{entry})
        if store then
            dirty[w]=dirty[w] or {}
            local old=dirty[w][entry.id]
            if not old or entry.score>old.score then dirty[w][entry.id]=entry end
        end
    end
    -- One batched merge per active server. Freeze a single cross-server result after the grace period.
    local function sync(w)
        if busy[w] or finals[w] then return end
        local freeze=os.time()>=Cup.deadline(w)+90
        if not store then
            if freeze then finals[w]=boards[w] or {} end
            return
        end
        busy[w]=true
        local batch=dirty[w] or {}
        dirty[w]=nil
        local entries={}
        for _,v in batch do table.insert(entries,v) end
        local ok,result=pcall(function()
            if not freeze and #entries==0 then return store:GetAsync(tostring(w)) end
            return store:UpdateAsync(tostring(w),function(old)
                if old and old.final then return old end
                return {rows=Cup.merge(if old then old.rows else {},entries),final=freeze}
            end)
        end)
        if ok then
            if result and result.final then
                finals[w]=result.rows
                boards[w]=result.rows
                dirty[w]=nil
            elseif result then
                boards[w]=Cup.merge(result.rows,boards[w] or {})
            end
        else
            warn("Weekly Paw Cup sync failed",result)
            for _,v in entries do submit(w,v) end
        end
        busy[w]=nil
    end
    local function serverRows()
        local list={}
        for _,p in Players:GetPlayers() do
            local profile=profileFor(p)
            if profile then
                local score=record(profile.Data).weeks[tostring(week)]
                if score then table.insert(list,row(p,profile.Data,score)) end
            end
        end
        return Cup.merge({},list)
    end
    local function top(rows)
        local list={}
        for i=1,math.min(10,#rows) do table.insert(list,rows[i]) end
        return list
    end
    local function display()
        hall.update(top(boards[week] or {}),top(serverRows()),Cup.deadline(week),finals[week-1])
    end
    local function send(p,data,kind,last)
        local rec=record(data)
        local score=rec.weeks[tostring(week)] or 0
        local rows=boards[week] or {}
        local rank=Cup.rank(rows,score)
        remote:FireClient(p,kind,{
            best=score,last=last,ends=Cup.deadline(week),world=top(rows),server=top(serverRows()),
            rank=rank,above=rows[rank-1],personal=rec.best,award=if rec.rank>0 then Cup.reward(rec.rank) else "",
        })
    end
    local function reconcile(p,data)
        local rec=record(data)
        for key in rec.weeks do
            local w=tonumber(key)
            if w and w<week then
                if finals[w] then
                    local award=Cup.finish(rec,w,finals[w],p.UserId)
                    if award~="" then
                        remote:FireClient(p,"Feedback","Weekly Paw Cup • "..award.." unlocked!")
                        refresh(p)
                    end
                elseif not busy[w] then task.spawn(sync,w) end
            end
        end
    end
    local function rotate()
        local current=Cup.week(os.time())
        if week~=current then
            week=current
            task.spawn(sync,week)
            display()
        end
    end
    local function start(p,data)
        rotate()
        if runs[p] or (park and park.busy(p)) then return end
        if Cup.deadline(week)-os.time()<9 then
            remote:FireClient(p,"Feedback","New cup starts in a few seconds!")
            return
        end
        local run=Cup.new(week,workspace:GetServerTimeNow()+1.5)
        local id=game:GetService("HttpService"):GenerateGUID(false)
        runs[p]={state=run,id=id}
        p:SetAttribute("InPawCup",true)
        remote:FireClient(p,"CupStart",{starts=run.starts,ends=run.starts+6,id=id,width=.32,week=week})
    end
    task.spawn(function()
        while true do
            task.wait(.05)
            local now=workspace:GetServerTimeNow()
            for p,entry in runs do
                local run=entry.state
                local score=Cup.advance(run,now)
                if run.step==120 then
                    runs[p]=nil
                    p:SetAttribute("InPawCup",nil)
                    local profile=profileFor(p)
                    if not profile then
                        remote:FireClient(p,"ActivityEnd","Cup interrupted. Try again.")
                        continue
                    end
                    local data=profile.Data
                    local rec=record(data)
                    local key=tostring(run.week)
                    if score>0 and score>(rec.weeks[key] or 0) then
                        rec.best=math.max(rec.best,score)
                        rec.weeks[key]=score
                        submit(run.week,row(p,data,score))
                        refresh(p)
                        display()
                    end
                    send(p,data,"CupResult",score)
                else
                    remote:FireClient(p,"CupProgress",{zone=run.center,target=run.target,score=score})
                end
            end
        end
    end)
    task.spawn(function()
        while true do
            rotate()
            sync(week)
            sync(week-1)
            for w in dirty do if w<week-1 then task.spawn(sync,w) end end
            for _,p in Players:GetPlayers() do
                local profile=profileFor(p)
                if profile then reconcile(p,profile.Data) end
            end
            display()
            task.wait(30)
        end
    end)
    if store then
        game:BindToClose(function()
            local deadline=os.clock()+22
            repeat
                for w in dirty do if not busy[w] then task.spawn(sync,w) end end
                task.wait(.5)
            until (not next(dirty) and not next(busy)) or os.clock()>deadline
        end)
    end
    hall.prompt.Triggered:Connect(function(p)
        local profile=profileFor(p)
        if profile and not runs[p] then send(p,profile.Data,"CupOpen") end
    end)
    return {
        join=function(p,data)
            rotate()
            local score=record(data).weeks[tostring(week)]
            if score then submit(week,row(p,data,score)) end
            local prior=record(data).weeks[tostring(week-1)]
            if prior and os.time()<Cup.deadline(week-1)+90 then submit(week-1,row(p,data,prior)) end
            reconcile(p,data)
            display()
        end,
        remove=function(p)
            runs[p]=nil
            task.defer(display)
        end,
        action=function(p,data,action,id,value)
            if action=="CupHold" then
                local entry=runs[p]
                if entry and entry.id==id and type(value)=="boolean" and entry.state.held~=value then
                    Cup.advance(entry.state,workspace:GetServerTimeNow())
                    entry.state.held=value
                end
            elseif action=="CupStart" then start(p,data)
            elseif action=="CupView" then rotate() send(p,data,"CupView")
            else return false end
            return true
        end,
    }
end
return Weekly
