--!strict
local Config = game:GetService("ConfigService")
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Teleport = game:GetService("TeleportService")
local Release = require(script.Parent.ReleasePlan)
local SaveBarrier = require(script.Parent.SaveBarrier)
local state = game.ReplicatedStorage:WaitForChild("WorldState")
local plan: Release.Plan? = nil
local Update = {}
local key = "SanctuaryRelease"
local paused=false

local function phase()
    return Release.phase(plan,os.time(),game.PlaceVersion)
end

function Update.live()
    return phase()=="live"
end

function Update.draining()
    return not paused and phase()=="restart"
end

function Update.event(now: number): (string?, number)
    local p=plan
    if p and p.event and Update.live() then
        local ends=p.at+(p.duration or 0)
        if now<ends then return p.event,ends end
    end
    return nil,0
end

local function schedule(value: any)
    if type(value)=="string" and value~="" then
        local ok,decoded=pcall(Http.JSONDecode,Http,value)
        value=if ok then decoded else false
    end
    local nextPlan=Release.validate(value)
    if not nextPlan and value~=nil and value~="" and value~="off" then
        warn("Invalid SanctuaryRelease schedule; update disabled")
    end
    local old=plan
    if old and nextPlan and old.at==nextPlan.at and old.version==nextPlan.version and old.event==nextPlan.event
        and old.duration==nextPlan.duration and old.minPlaceVersion==nextPlan.minPlaceVersion then return end
    paused=false
    plan=nextPlan
    state:SetAttribute("ReleaseAt",if plan then plan.at else nil)
    state:SetAttribute("ReleaseVersion",if plan then plan.version else nil)
    state:SetAttribute("ReleasePhase",phase())
end

local function listen()
    if Run:IsStudio() and game.GameId==0 then
        local function preview()
            schedule(workspace:GetAttribute(key))
        end
        workspace:GetAttributeChangedSignal(key):Connect(preview)
        preview()
        return
    end
    while true do
        local ok,snapshot=pcall(function() return Config:GetConfigAsync() end)
        if ok then
            local function refresh()
                snapshot:Refresh()
                schedule(snapshot:GetValue(key))
            end
            local conn=snapshot.UpdateAvailable:Connect(function()
                local success,err=pcall(refresh)
                if not success then warn("Release refresh failed",err) end
            end)
            local loaded,value=pcall(function() return snapshot:GetValue(key) end)
            if loaded then schedule(value) end
            while true do
                task.wait(60)
                if not pcall(refresh) then break end
            end
            conn:Disconnect()
        else
            warn("Release config unavailable; retrying",snapshot)
        end
        task.wait(30)
    end
end

-- A fresh reserved server runs the latest published place. Never send profile data.
local function migrate(group: {Player}, target: Release.Plan)
    if Run:IsStudio() then
        state:SetAttribute("RestartPreview",#group)
        return
    end
    local options=Instance.new("TeleportOptions")
    options.ShouldReserveServer=true
    options:SetTeleportData({releaseHop=target.at})
    Teleport:TeleportAsync(game.PlaceId,group,options)
end

function Update.start(readyProfile, settle, cancelOffers)
    state:SetAttribute("BuildVersion",Release.version)
    state:SetAttribute("UpdateCoins",Release.coins)
    state:SetAttribute("UpdateScrap",Release.scrap)
    task.spawn(listen)
    task.spawn(function()
        local attempted: Release.Plan?=nil
        local sent: {[Player]: boolean}={}
        local started=0
        local function unlock()
            for p in sent do p:SetAttribute("UpdateMoving",nil) end
            table.clear(sent)
        end
        while task.wait(.25) do
            local current=phase()
            local p=plan
            if current~="restart" or p~=attempted then
                unlock()
                attempted=p
                started=time()
                paused=false
                state:SetAttribute("RestartPreview",nil)
            end
            state:SetAttribute("ReleasePhase",if paused then "paused" else current)
            if current~="restart" or not p or paused then continue end
            local group={}
            local waiting=false
            for _,player in Players:GetPlayers() do
                if sent[player] then continue end
                local joined=player:GetJoinData().TeleportData
                if type(joined)=="table" and joined.releaseHop==p.at then
                    paused=true
                    break
                end
                cancelOffers(player)
                if not readyProfile(player) then waiting=true break end
                table.insert(group,player)
            end
            if waiting and time()-started>90 then
                paused=true
                warn("Restart paused: remaining activities or profiles are not ready")
            end
            if paused or waiting or #group==0 then continue end
            local saved=0
            for _,player in group do
                local profile=readyProfile(player)
                if not profile then break end
                sent[player]=true
                player:SetAttribute("UpdateMoving",true)
                settle(player)
                local token=Http:GenerateGUID(false)
                profile.Data.meta.updateCheckpoint=token
                task.spawn(function()
                    if SaveBarrier.wait(profile,function(data) return data.meta.updateCheckpoint==token end) then
                        saved+=1
                    end
                end)
            end
            local deadline=time()+22
            while saved<#group and time()<deadline and p==plan do task.wait(.2) end
            if p~=plan then unlock() continue end
            if saved==#group then
                local success,err=pcall(migrate,group,p)
                if not success then warn("Update teleport failed",err) end
                if success and not Run:IsStudio() then
                    local untilTime=time()+25
                    while time()<untilTime and p==plan do
                        local remaining=false
                        for _,member in group do if member.Parent==Players then remaining=true break end end
                        if not remaining then break end
                        task.wait(.5)
                    end
                    if p==plan then
                        for _,member in group do if member.Parent==Players then paused=true end end
                    end
                else
                    paused=true
                end
            else
                warn("Restart paused: save not confirmed")
                paused=true
            end
            unlock()
        end
    end)
end

return Update
