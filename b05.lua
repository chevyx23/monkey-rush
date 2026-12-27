        pcall(function()
            remoteFunction:InvokeServer({Name = tool.Name, HumanoidsFound = {t.hum}, Direction = direction})
        end)
    end
    if remoteEvent then
        pcall(function()
            local boost = tool:GetAttribute("Boost") or 0
            local boostDur = tool:GetAttribute("BoostDuration") or 0
            remoteEvent:FireServer({boost, boostDur})
        end)
    end
end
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
    if not getgenv().ESP and not getgenv().Tracers and not getgenv().NameTags then
        clearVisuals()
        return
    end
    local allTargets = collectTargets()
    local currentESP = {}
    local currentNamedBoss = {}
    for _, model in pairs(allTargets) do
        if model and model.Parent then
            currentESP[model] = true
            if getgenv().ESP then
                local fill, outline = getESPColors(model)
                if not highlights[model] then
                    local h = Instance.new("Highlight")
                    h.FillColor = fill
                    h.OutlineColor = outline
                    h.FillTransparency = 0.45
                    h.OutlineTransparency = 0
                    h.Adornee = model
                    h.Parent = model
                    highlights[model] = h
                else
                    highlights[model].FillColor = fill
                    highlights[model].OutlineColor = outline
                end
            else
                if highlights[model] then
