--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Feedback = require(script.Parent.GameFeedback)
local Scavenging = require(script.Parent.Scavenging)
local Onboarding = {}

function Onboarding.start(ui, remote: RemoteEvent)
    local player = Players.LocalPlayer
    local data = nil
    local highlight = Instance.new("Highlight")
    highlight.Name,highlight.FillTransparency,highlight.OutlineTransparency="Next sanctuary step",1,0
    highlight.OutlineColor,highlight.Enabled=Color3.fromRGB(255,228,109),false
    highlight.Parent=workspace
    local arrow=Instance.new("BillboardGui")
    arrow.Name,arrow.Size,arrow.StudsOffsetWorldSpace="Next step",UDim2.fromOffset(190,56),Vector3.new(0,4,0)
    arrow.AlwaysOnTop,arrow.MaxDistance,arrow.Parent=true,120,player.PlayerGui
    local text=Instance.new("TextLabel")
    text.Size,text.BackgroundTransparency,text.Font,text.TextSize=UDim2.fromScale(1,1),1,Enum.Font.FredokaOne,18
    text.TextColor3,text.TextWrapped,text.Parent=Color3.fromRGB(255,235,131),true,arrow
    local stroke=Instance.new("UIStroke",text) stroke.Thickness=2
    local lastStep = ""
    local function ownPlot(): Model?
        local district=workspace:FindFirstChild("Alley District")
        local plots=district and district:FindFirstChild("Plots")
        local origin=player:GetAttribute("SanctuaryOrigin")
        if plots and typeof(origin)=="Vector3" then
            for _,p in plots:GetChildren() do
                if p:IsA("Model") and (p:GetPivot().Position-origin).Magnitude<1 then return p end
            end
        end
        return nil
    end
    local function render()
        if not data then return end
        local step=data.journey
        if step=="done" then
            ui.card.ObjectiveLabel:SetAttribute("ShortGoal",nil)
            highlight.Enabled=false arrow.Enabled=false return
        end
        local plot=ownPlot()
        local target: Instance? = nil
        local description=""
        local pointer=""
        if step=="firstCat" or step=="crew" then
            target=plot and plot:FindFirstChild("Lure Bowl")
            local deadline=target and target:GetAttribute("LureDeadline")
            if type(deadline)=="number" then
                local remaining=math.ceil(deadline-workspace:GetServerTimeNow())
                description=if remaining>0 then "Your cat is coming! Wait "..remaining.."s beside the bowl."
                    else "Your first friend is ready. Collect the cat at your bowl!"
                pointer=if remaining>0 then "↓  Rustle… "..remaining.."s" else "↓  Collect your cat"
            elseif step=="crew" then
                description="Grow your Crew  "..tostring(data.crewCount or 0).."/4. Use your starter bait at the bowl."
                pointer="↓  Welcome another cat"
            else
                description="Welcome your first cat! Put your free bait in the glowing bowl."
                pointer="↓  Start here · Place bait"
            end
        elseif step=="cushion" then
            description="Make a comfy home. Open Shop and buy a Cardboard Cushion."
            pointer="Shop · Cardboard Cushion"
        elseif step=="hideout" then
            local need=math.max(0,(data.upgradeScrap or 25)-data.scrap)
            description=if need>0 then "Collect "..need.." more Scrap from street crates, then upgrade your shelter."
                else "Upgrade at your shelter door. Your Cozy Hideout is ready!"
            target=if need>0 then Scavenging.nearest() else plot and plot:FindFirstChild("Cardboard Shelter")
            pointer=if need>0 then "↓  Search for Scrap" else "↓  Upgrade your shelter"
        elseif step=="park" then
            description="Next stop · City Park. Save "..tostring(data.parkCoins or 650).." Paw Coins and use the park gate."
            target=workspace["Alley District"]:FindFirstChild("City Park Gate")
            pointer="↓  Explore City Park"
        end
        if description~="" then ui.card.ObjectiveLabel.Text=description end
        ui.card.ObjectiveLabel:SetAttribute("ShortGoal",if pointer~="" then pointer else nil)
        if step~=lastStep then
            lastStep=step
            if step~="firstCat" then Feedback.play("reward") end
        end
        if target and target:IsA("BasePart") then
            highlight.Adornee=target:FindFirstChild("Visual") or target
            highlight.Enabled=true
            arrow.Adornee,arrow.Enabled=target,true
            text.Text=pointer
        else highlight.Enabled=false arrow.Enabled=false end
    end
    local elapsed=0
    RunService.Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed>=.25 then elapsed=0 render() end
    end)
    return function(status) data=status render() end
end
return Onboarding
