local function isEnemy(model)
    if not model or not model:IsA("Model") then return false end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    if model:HasTag("Zombie") then return true end
    return isBoss(model)
end
local function collectTargets()
    local list = {}
    local zs = workspace:FindFirstChild("Zombie Storage")
    if zs then
        for _, z in pairs(zs:GetChildren()) do
            if isEnemy(z) then table.insert(list, z) end
        end
    end
    for _, child in pairs(workspace:GetChildren()) do
        if isEnemy(child) and (not zs or not child:IsDescendantOf(zs)) then
            table.insert(list, child)
        end
    end
    return list
end
local function getClosest()
    local char = LP.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end
    local root = char.HumanoidRootPart.Position
    local best, bestD = nil, getgenv().Aura.Range
    for _, model in pairs(collectTargets()) do
        local hum = model:FindFirstChildOfClass("Humanoid")
        local part = getgenv().Aura.Headshot and model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
        if not part or not hum then continue end
        local d = (root - part.Position).Magnitude
        if d < bestD then
            bestD = d
            best = {hum = hum, part = part, pos = part.Position, model = model}
        end
    end
    return best
end
local function fireGun(tool, t)
    pcall(function()
        WeaponEvent:FireServer({
            RealTool = tool,
            Tool = tool,
            HumanoidTables = {{
                THumanoid = t.hum,
                HeadHits = getgenv().Aura.Headshot and 1 or 0,
                BodyHits = getgenv().Aura.Headshot and 0 or 1
            }},
            LaserProperties = {{
                tool.Handle and tool.Handle.Material or Enum.Material.Plastic,
                tool:GetAttribute("BulletColor") or BrickColor.new("White"),
                (t.pos - (tool.Handle and tool.Handle.Position or t.pos)).Unit,
                CFrame.new(tool.Handle and tool.Handle.Position or t.pos, t.pos),
                t.pos,
                tool:GetAttribute("Range") or 300,
                true,
                Vector3.new(0, 1, 0)
            }}
        })
    end)
end
local function fireMelee(tool, t)
    local remotes = {}
    local controller = tool:FindFirstChild("MeleeController") or tool:FindFirstChild("phantomController ") or tool:FindFirstChild("phantomController")
    if controller then
        for _, v in pairs(controller:GetDescendants()) do
            if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") then table.insert(remotes, v) end
        end
    end
    for _, v in pairs(tool:GetDescendants()) do
        if (v:IsA("RemoteEvent") or v:IsA("RemoteFunction")) and not table.find(remotes, v) then
            table.insert(remotes, v)
        end
    end
    for _, rem in pairs(remotes) do
        pcall(function()
            if rem:IsA("RemoteEvent") then
                rem:FireServer(t.hum)
                rem:FireServer(t.part)
                rem:FireServer(t.model)
                rem:FireServer({Hit = t.part, Humanoid = t.hum, Position = t.pos})
            else
                rem:InvokeServer(t.hum)
                rem:InvokeServer(t.part)
            end
        end)
    end
    pcall(function()
        WeaponEvent:FireServer({
            RealTool = tool,
            Tool = tool,
            HumanoidTables = {{THumanoid = t.hum, HeadHits = 0, BodyHits = 1}},
            LaserProperties = {}
        })
    end)
end
local function bringAll()
    local char = LP.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end
    local root = char.HumanoidRootPart
    local look = root.CFrame.LookVector
    local targets = collectTargets()
    local spot = root.Position + look * 12
    for _, model in pairs(targets) do
        local part = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso") or model.PrimaryPart
        if part then
            local flatDist = (Vector3.new(part.Position.X, root.Position.Y, part.Position.Z) - root.Position).Magnitude
            if flatDist <= 100 then
                local ray = Ray.new(root.Position, (part.Position - root.Position).Unit * (part.Position - root.Position).Magnitude)
                local hit = workspace:FindPartOnRayWithIgnoreList(ray, {char, model})
                if not hit then
                    part.CFrame = CFrame.new(spot, root.Position)
                end
            end
        end
    end
end
task.spawn(function()
    while true do
        if getgenv().BringAll then bringAll() end
        task.wait(0.1)
    end
end)
local highlights = {}
local tracers = {}
local nametags = {}
local function clearVisuals()
    for _, h in pairs(highlights) do
        if h and h.Parent then h:Destroy() end
    end
    highlights = {}
    for _, t in pairs(tracers) do
        if t then pcall(function() t:Remove() end) end
    end
    tracers = {}
    for _, n in pairs(nametags) do
        if n and n.Parent then n:Destroy() end
    end
    nametags = {}
end
local function getESPColors(model)
    local n = model.Name or ""
    if n == "Zombie King" then return Color3.fromRGB(40, 180, 60), Color3.fromRGB(120, 70, 30)
    elseif n == "Slime Zombie" then return Color3.fromRGB(140, 40, 200), Color3.fromRGB(180, 80, 255)
    elseif n == "Super Phantom" then return Color3.fromRGB(20, 20, 20), Color3.fromRGB(180, 30, 30)
    else return Color3.fromRGB(255, 50, 50), Color3.fromRGB(255, 255, 255) end
end
local speedLingerUntil = 0
task.spawn(function()
    while true do
        local now = tick()
        local inRange = false
        if getgenv().Speed and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") then
            local root = LP.Character.HumanoidRootPart.Position
            for _, model in pairs(collectTargets()) do
                local part = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")
                if part and (root - part.Position).Magnitude <= getgenv().SpeedRange then
                    inRange = true
                    break
                end
            end
            if inRange then speedLingerUntil = now + 0.25 end
        end
        local shouldSpeed = getgenv().Speed and (inRange or now < speedLingerUntil)
        if LP.Character and LP.Character:FindFirstChildOfClass("Humanoid") then
            LP.Character.Humanoid.WalkSpeed = shouldSpeed and getgenv().SpeedValue or 16
        end
        task.wait(0.05)
    end
end)
task.spawn(function()
    while true do
        if getgenv().NoClip and LP.Character then
            for _, part in pairs(LP.Character:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = false end
            end
        end
        task.wait()
    end
end)
RunService.RenderStepped:Connect(function()
