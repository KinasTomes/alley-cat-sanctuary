-- Headless-only test. The bundler supplies stage, prefix, root and exact production modules.
local ds=game:GetService("DataStoreService"):GetDataStore(prefix.."_PawCup_v1")
local PS=require(root.ProfileStore)
assert(PS.DataStoreState=="Access","ProfileStore unavailable")
local profiles=PS.New(prefix.."_Profiles",{})
local Cup=require(game.ReplicatedStorage.Shared.PawCup)
local Weekly=require(root.Weekly)
local week=Cup.week(os.time())
local key=tostring(week)
local writer=stage=="A" or stage=="B"
local final=stage=="D" or stage=="E" or stage=="F"
local result={stage=stage,job=game.JobId,prefix=prefix,week=week,profileState=PS.DataStoreState}
local function check(condition,why)
    if not condition then error(stage..": "..why) end
end
local function points(i)
    if i==1 then return 970 end
    if i<=3 then return 920 end
    if i==4 then return 850 end
    if i==101 then return 700 end
    return 800-i
end
local function player(i)
    return {UserId=9000000000+i,Name="CupQA"..i}
end
local function data(i,score)
    return {cats={},activeSquad={},sanctuaryCrew={},meta={cup={best=score,rank=0,weeks={[key]=score}}}}
end
local keys={1,2,3,4,10,11,100,101,102,103}
local function selected(i)
    if stage=="A" or stage=="D" then return i%2==1 end
    if stage=="B" or stage=="E" then return i%2==0 end
    return true
end
local function session(i,fn)
    local profile=assert(profiles:StartSessionAsync("qa_"..i))
    local saved=false
    profile.OnAfterSave:Connect(function() saved=true end)
    local ok,msg=pcall(fn,profile.Data,profile.SessionLoadCount)
    profile:EndSession()
    local start=os.clock()
    repeat task.wait(.1) until saved or os.clock()-start>18
    check(saved,"save timeout "..i)
    assert(ok,tostring(msg))
end
-- Move only the calendar for the finalizers. DataStoreService, score merge, freeze,
-- result reconciliation and receipt of cosmetics are exercised in Weekly.start.
if final then
    local deadline=Cup.deadline
    Cup.week=function() return week+1 end
    Cup.deadline=function(w)
        if w==week then return os.time()-100 end
        return deadline(w)
    end
end
local notifications,refreshes={},{}
local view
local remote={}
function remote:FireClient(p,kind,payload)
    if kind=="Feedback" then table.insert(notifications,payload)
    elseif kind=="CupView" then view=payload end
end
local service=Weekly.start(remote,false,prefix,function() return nil end,function(p)
    table.insert(refreshes,p.UserId)
end,nil)
local function snapshot()
    local opts=Instance.new("DataStoreGetOptions")
    opts.UseCache=false
    return ds:GetAsync(key,opts)
end
local function validate(board,frozen)
    check(board~=nil and board.final==frozen,"final flag")
    check(#board.rows==100,"expected 100 rows")
    for i,v in board.rows do
        check(v.id==player(i).UserId and v.score==points(i),"wrong row "..i.." got "..v.id.." / "..v.score)
    end
    result.rows=#board.rows
    result.first=board.rows[1].score
    result.cutoff=board.rows[100].score
    result.frozen=board.final
end
if writer then
    for i=1,102 do
        if selected(i) then service.join(player(i),data(i,points(i))) end
    end
    -- Both servers report the same player, including a stale lower score.
    service.join(player(1),data(1,500))
    result.submitted=os.time()
    local count=0
    for _,i in keys do
        if selected(i) then
            session(i,function(d,n)
                check(n==1,"dirty profile")
                local seed=data(i,if i==103 then 999 else points(i))
                for k,v in seed do d[k]=v end
            end)
            count+=1
        end
    end
    result.seeded=count
    local start=os.clock()
    repeat
        task.wait(3)
        local board=snapshot()
        if board and #board.rows==100 then validate(board,false) break end
    until os.clock()-start>85
    check(result.rows==100,"writers did not converge")
    -- Wait for this server's own next refresh to observe the other server.
    repeat
        service.action(player(4),data(4,850),"CupView")
        if view and #view.world==10 and view.world[2].score==920 and view.world[4].score==850
            and view.world[1].score==970 and view.world[10].score==790 then break end
        task.wait(1)
    until os.clock()-start>100
    for i=1,10 do check(view.world[i].id==player(i).UserId,"unexpected global top ten") end
    result.worldCount=#view.world
    result.rank4=view.rank
    check(view.rank==4,"wrong displayed rank")
elseif stage=="C" then
    validate(snapshot(),false)
    local start=os.clock()
    repeat
        task.wait(.25)
        service.action(player(3),data(3,920),"CupView")
    until #view.world==10 or os.clock()-start>10
    check(#view.world==10 and view.rank==2,"cold server did not see tied second")
    result.tiedRank=view.rank
else
    local start=os.clock()
    repeat task.wait(.25) until require(root.CupHall).final or os.clock()-start>18
    validate(snapshot(),true)
    local expected={[1]=1,[2]=2,[3]=2,[4]=4,[10]=10,[11]=11,[100]=100,[101]=100,[102]=0,[103]=0}
    local awards={}
    for _,i in keys do
        if selected(i) then
            session(i,function(d,n)
                local rec=d.meta.cup
                local replay=stage=="F"
                check(n==(if replay then 3 else 2),"load count "..n)
                check((rec.weeks[key]==nil)==replay,"pending state "..i)
                local before=#notifications
                service.join(player(i),d)
                service.join(player(i),d)
                check(rec.rank==expected[i] and not rec.weeks[key],"bad award "..i)
                local granted=not replay and expected[i]>0
                check(#notifications==before+(if granted then 1 else 0),"notification count "..i)
                check(#refreshes==#notifications,"refresh count")
                local prize=if rec.rank>0 then Cup.reward(rec.rank) else "none"
                if granted then check(string.find(notifications[#notifications],prize,1,true),"reward text") end
                if replay then
                    service.action(player(i),d,"CupView")
                    check(view.best==0 and #view.world==0 and view.personal==rec.best,"week did not reset")
                    check(view.award==(if rec.rank>0 then prize else ""),"missing persisted title")
                    result.reset=true
                end
                table.insert(awards,{fixture=i,rank=rec.rank,prize=prize,loads=n})
            end)
        end
    end
    result.awards=awards
    result.grants=#notifications
    validate(snapshot(),true)
end
return result
