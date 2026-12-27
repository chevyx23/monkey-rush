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
    local best, bestScore = nil, math.huge
    for _, model in pairs(collectTargets()) do
        local hum = model:FindFirstChildOfClass("Humanoid")
        local part = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
        if part and hum then
            local d = (root - part.Position).Magnitude
            if d <= getgenv().Aura.Range then
                local score = d + (hum.Health * 0.04)
                if score < bestScore then
                    bestScore = score
                    best = {hum = hum, part = part, pos = part.Position, model = model}
                end
            end
        end
    end
    return best
end
local function fireGun(tool, t)
    pcall(function()
        if WeaponEvent then
            WeaponEvent:FireServer({
                RealTool = tool,
                Tool = tool,
                HumanoidTables = {{THumanoid = t.hum, HeadHits = 1, BodyHits = 0}},
                LaserProperties = {{tool.Handle and tool.Handle.Material or Enum.Material.Plastic, tool:GetAttribute("BulletColor") or BrickColor.new("White"), (t.pos - (tool.Handle and tool.Handle.Position or t.pos)).Unit, CFrame.new(tool.Handle and tool.Handle.Position or t.pos, t.pos), t.pos, tool:GetAttribute("Range") or 300, true, Vector3.new(0, 1, 0)}}
            })
        end
    end)
    pcall(function()
        local gc = tool:FindFirstChild("GunController")
        if gc and gc:FindFirstChild("RemoteFunction") then
            gc.RemoteFunction:InvokeServer({
                Name = tool.Name,
                RealTool = tool,
                Tool = tool,
                HumanoidTables = {{THumanoid = t.hum, HeadHits = 1, BodyHits = 0}}
            })
        end
    end)
end
local function fireMelee(tool, t)
    local meleeController = tool:FindFirstChild("MeleeController") or tool:FindFirstChild("phantomController")
    if not meleeController then return end
    local remoteFunction = meleeController:FindFirstChild("RemoteFunction")
    local remoteEvent = meleeController:FindFirstChild("RemoteEvent")
    local char = LP.Character
    local direction = (t.pos - (char and char:FindFirstChild("HumanoidRootPart") and char.HumanoidRootPart.Position or t.pos)).Unit
    if remoteFunction then
        pcall(function()
            remoteFunction:InvokeServer({Name = tool.Name, HumanoidsFound = {t.hum}, Direction = direction})
        end)
    end
    if remoteEvent then
        pcall(function()
