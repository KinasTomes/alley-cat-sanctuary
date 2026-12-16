--!strict
-- Monday 00:00 UTC, independent of server locale.
local Cup = {}
local WEEK = 604800
function Cup.week(now: number): number
    return math.floor((now-345600)/WEEK)
end
function Cup.deadline(week: number): number
    return 345600 + (week+1)*WEEK
end

function Cup.new(week: number, starts: number)
    return {week=week,starts=starts,step=0,held=false,center=.5,target=.5,points=0}
end

function Cup.advance(run,now: number)
    local targetStep=math.clamp(math.floor((now-run.starts)*20),0,120)
    local frequency=.32 + (run.week%4)*.01
    local direction=if run.week%8<4 then 1 else -1
    while run.step<targetStep do
        run.step+=1
        run.center=math.clamp(run.center+(if run.held then .0275 else -.0275),.16,.84)
        run.target=.5+direction*.28*math.sin(run.step/20*frequency*2*math.pi)
        run.points+=math.max(0,1-math.abs(run.target-run.center)/.16)
    end
    return math.round(run.points*1000/120)
end

export type Row = {id:number,name:string,score:number,breed:string}
function Cup.merge(old:{Row}, entries:{Row}): {Row}
    local byId = {}
    for _,list in {old,entries} do
        for _,row in list do
            if not byId[row.id] or row.score>byId[row.id].score then byId[row.id]=row end
        end
    end
    local rows = {}
    for _,row in byId do table.insert(rows,row) end
    table.sort(rows,function(a,b)
        return if a.score==b.score then a.id<b.id else a.score>b.score
    end)
    while #rows>100 do table.remove(rows) end
    return rows
end

function Cup.rank(rows:{Row},score:number):number
    local rank=1
    for _,row in rows do
        if row.score<=score then break end
        rank+=1
    end
    return rank
end

function Cup.reward(rank:number):string
    if rank==1 then return "Rainbow Crown" end
    if rank<=3 then return "Gold Crown" end
    if rank<=10 then return "Star Aura" end
    if rank<=100 then return "Elite Tamer" end
    return ""
end

function Cup.finish(record,week:number,rows:{Row},userId:number)
    local key=tostring(week)
    local points=record.weeks[key]
    if not points then return "" end
    record.weeks[key]=nil
    -- A profile can outlive an interrupted submission. Only award a published
    -- score (or a tie at the 100-row boundary).
    local published=0
    for _,row in rows do
        if row.id==userId then published=row.score break end
    end
    if published==0 and #rows==100 and points==rows[100].score then published=points end
    if published==0 then return "" end
    local rank=Cup.rank(rows,published)
    if rank>100 or (record.rank>0 and rank>=record.rank) then return "" end
    record.rank=rank
    return Cup.reward(rank)
end
return Cup
