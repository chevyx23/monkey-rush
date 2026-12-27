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
            local realPos = part.Position
            local d = (root - realPos).Magnitude
            if d <= getgenv().Aura.Range then
                local score = d + (hum.Health * 0.04)
                if score < bestScore then
                    bestScore = score
                    best = {hum = hum, part = part, pos = realPos, model = model}
                end
            end
        end
    end
    return best
end
local function fireGun(tool, t)
    local handle = tool:FindFirstChild("Handle") or tool:FindFirstChild("Handle2")
    local muzzlePos = handle and handle.Position or t.pos
    local dir = (t.pos - muzzlePos).Unit
    local cfg = tool:FindFirstChild("Configuration")
    local range = (cfg and cfg:FindFirstChild("Range") and cfg.Range.Value) or tool:GetAttribute("Range") or 300
    local mat = (cfg and cfg:FindFirstChild("Material") and cfg.Material.Value) or Enum.Material.Plastic
    local bc = (cfg and cfg:FindFirstChild("BrickColor") and cfg.BrickColor.Value) or tool:GetAttribute("BulletColor") or BrickColor.new("White")
    local laser = {mat, bc, dir, CFrame.new(muzzlePos, muzzlePos + dir), t.pos, range, true, Vector3.new(0, 1, 0)}
    local payload = {
        RealTool = tool,
        HumanoidTables = {{THumanoid = t.hum, HeadHits = 1, BodyHits = 0}},
        LaserProperties = {laser},
        Tool = "RRR1",
        RRR = tool
    }
    pcall(function()
        if WeaponEvent then WeaponEvent:FireServer(payload) end
    end)
    pcall(function()
        local wf = RS:FindFirstChild("WeaponFunction")
        if wf then wf:InvokeServer(payload) end
    end)
    pcall(function()
        local ar = RS:FindFirstChild("AuraRemote")
        if ar then ar:FireServer(t.hum, 100) end
    end)
    pcall(function()
        local gc = tool:FindFirstChild("GunController") or tool:FindFirstChild("DualGunController")
        if gc and gc:FindFirstChild("RemoteFunction") then
            gc.RemoteFunction:InvokeServer(payload)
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
