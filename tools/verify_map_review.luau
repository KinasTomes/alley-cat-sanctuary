-- Prepend local plans with the sheet array from design-v1/placements.json.
local root = workspace["Map Design P01"]
local offset = root:GetAttribute("ReviewOffset") or Vector3.zero
local params = OverlapParams.new()
params.IncludeInstances = {root}
params.RespectCanCollide = true
local rayParams = RaycastParams.new()
rayParams.IncludeInstances = {root}
rayParams.RespectCanCollide = true
local probe = Instance.new("Part")
probe.Name = "Map review clearance probe"
probe.Anchored, probe.CanCollide, probe.CanQuery, probe.CanTouch = true, false, false, false
probe.Transparency = 1
probe.Size = Vector3.new(2, 4.5, 2)
probe.Parent = workspace
local report = {samples=0, blocked={}, missingFloor={}}
for _, sheet in plans do
    if sheet.sheet == "L-00" or sheet.sheet == "L-02" then continue end
    local origin = Vector3.new(sheet.origin_x, 0, sheet.origin_z) + offset
    if sheet.sheet == "L-07" then origin = Vector3.new(0, 0, -300) + offset end
    for pathIndex, path in sheet.circulation do
        for segment = 1, #path.points-1 do
            local a, b = path.points[segment], path.points[segment+1]
            local start = Vector3.new(a[1],path.y,a[2]) + origin
            local finish = Vector3.new(b[1],path.y,b[2]) + origin
            local steps = math.max(1,math.ceil((finish-start).Magnitude/5))
            for sample = 0, steps do
                local point = start:Lerp(finish,sample/steps)
                report.samples += 1
                local hit = workspace:Raycast(point+Vector3.new(0,3,0),Vector3.new(0,-5,0),rayParams)
                if not hit then
                    table.insert(report.missingFloor,{sheet=sheet.sheet,path=pathIndex,x=point.X-offset.X,z=point.Z-offset.Z})
                else
                    -- Allow 0.7 stud steps at deck entrances while checking body clearance.
                    probe.Position = Vector3.new(point.X,math.max(point.Y,hit.Position.Y)+2.95,point.Z)
                    for _, part in workspace:GetPartsInPart(probe,params) do
                        if part.Parent:GetAttribute("AssetID") == "D03" then continue end
                        if part.Position.Y+part.Size.Magnitude/2 > probe.Position.Y-2 then
                            table.insert(report.blocked,{sheet=sheet.sheet,path=pathIndex,part=part.Parent.Name,x=point.X-offset.X,z=point.Z-offset.Z})
                            break
                        end
                    end
                end
            end
        end
    end
    task.wait()
end
probe:Destroy()
game:GetService("ChangeHistoryService"):SetWaypoint("Checked map review floor and clearance")
return report
