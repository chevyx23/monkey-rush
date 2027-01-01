local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg

Cfg.Ghost = {Enabled = false, Lift = 14}
Cfg.Coins = {Enabled = false, Range = 150, Mode = 2, Tap = 0.1, Names = "goldcoin,coin,cash,money,gold,loot,gem,token,reward"}

local function fx()
    local f = workspace:FindFirstChild("MonkeyFx")
    if not f then
        f = MR.new("Folder", {Name = "MonkeyFx"}, workspace)
        MR.J:add(f)
    end
    return f
end

local g = {}

local function stopGhost()
    local cam = workspace.CurrentCamera
    if g.root and g.root.Parent then
        pcall(function()
            g.root.CFrame = g.orig
            g.root.AssemblyLinearVelocity = Vector3.zero
        end)
    end
    if g.char and g.char.Parent then
        for _, d in ipairs(g.char:GetDescendants()) do
            if d:IsA("BasePart") then pcall(function() d.LocalTransparencyModifier = 0 end) end
        end
    end
    if cam and g.hum and g.hum.Parent then pcall(function() cam.CameraSubject = g.hum end) end
    if g.clone then pcall(function() g.clone:Destroy() end) end
    if g.jumpConn then g.jumpConn:Disconnect() end
    g = {}
end

local function startGhost(hum, char, root)
    char.Archivable = true
    local clone = char:Clone()
    if not clone then return end
    for _, d in ipairs(clone:GetDescendants()) do
        if d:IsA("LuaSourceContainer") or d:IsA("Tool") then
            pcall(function() d:Destroy() end)
        elseif d:IsA("BasePart") then
            d.Anchored = true
            d.CanCollide = false
            d.CanQuery = false
            d.CanTouch = false
        end
    end
    clone.Name = "MonkeyGhost"
    local chum = clone:FindFirstChildOfClass("Humanoid")
    if not chum then
        clone:Destroy()
        return
    end
    chum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    clone.Parent = fx()
    local hip = hum.RigType == Enum.HumanoidRigType.R6 and 3 or (hum.HipHeight + root.Size.Y / 2)
    g = {char = char, hum = hum, root = root, orig = root.CFrame, clone = clone, chum = chum, vy = 0, hip = hip, jump = false}
    g.jumpConn = S.UserInputService.JumpRequest:Connect(function() g.jump = true end)
    local cam = workspace.CurrentCamera
    if cam then cam.CameraSubject = chum end
end

MR.bind(S.RunService.Heartbeat, function(dt)
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not Cfg.Ghost.Enabled or not root then
        if g.char then stopGhost() end
        return
    end
    if g.char ~= char then
        if g.char then stopGhost() end
        startGhost(hum, char, root)
    end
    if not g.char then return end
    local md = hum.MoveDirection
    local p = g.orig.Position
    local face = g.orig.LookVector
    if md.Magnitude > 0.05 then
        p = p + Vector3.new(md.X, 0, md.Z) * hum.WalkSpeed * dt
        face = Vector3.new(md.X, 0, md.Z)
    end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    local ex = {g.clone, char, fx()}
    local zs = workspace:FindFirstChild("Zombie Storage")
    if zs then ex[#ex + 1] = zs end
    for _, pl in ipairs(S.Players:GetPlayers()) do
        if pl.Character then ex[#ex + 1] = pl.Character end
    end
    rp.FilterDescendantsInstances = ex
    local hit = workspace:Raycast(p + Vector3.new(0, 4, 0), Vector3.new(0, -600, 0), rp)
    local groundY = hit and hit.Position.Y + g.hip or nil
    local grounded = groundY ~= nil and p.Y <= groundY + 0.2 and g.vy <= 0
    if hum.Jump then
        hum.Jump = false
        g.jump = true
    end
    if g.jump then
        g.jump = false
        if grounded then
            g.vy = hum.UseJumpPower and hum.JumpPower or math.sqrt(2 * workspace.Gravity * hum.JumpHeight)
        end
    end
    if grounded then
        g.vy = 0
    else
        g.vy = g.vy - workspace.Gravity * dt
    end
    local ny = p.Y + g.vy * dt
    if groundY and ny <= groundY then
        ny = groundY
        g.vy = 0
    end
    p = Vector3.new(p.X, ny, p.Z)
    if face.Magnitude < 1e-3 then face = Vector3.new(0, 0, -1) end
    g.orig = CFrame.lookAt(p, p + Vector3.new(face.X, 0, face.Z))
    g.clone:PivotTo(g.orig)
    root.CFrame = g.orig + Vector3.new(0, Cfg.Ghost.Lift, 0)
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
end, "ghost")

MR.bind(S.RunService.RenderStepped, function()
    if not g.char or not g.chum then return end
    local cam = workspace.CurrentCamera
    if cam and cam.CameraSubject ~= g.chum then cam.CameraSubject = g.chum end
end, "ghostcam")

MR.loop(0.25, function()
    if not g.char then return end
    for _, d in ipairs(g.char:GetDescendants()) do
        if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end
    end
end, "ghosthide")

local pending = {}
local tried = setmetatable({}, {__mode = "k"})

local function excluded(inst)
    if LP.Character and inst:IsDescendantOf(LP.Character) then return true end
    local zs = workspace:FindFirstChild("Zombie Storage")
    if zs and inst:IsDescendantOf(zs) then return true end
    local f = workspace:FindFirstChild("MonkeyFx")
    if f and inst:IsDescendantOf(f) then return true end
    for _, p in ipairs(S.Players:GetPlayers()) do
        if p.Character and inst:IsDescendantOf(p.Character) then return true end
    end
    return false
end

local function nameHit(inst)
    local low = string.lower(inst.Name)
    for word in string.gmatch(string.lower(Cfg.Coins.Names), "[^,%s]+") do
        if string.find(low, word, 1, true) then return true end
    end
    return false
end

MR.bind(workspace.DescendantAdded, function(inst)
    if not Cfg.Coins.Enabled then return end
    if inst:IsA("BasePart") and not excluded(inst) then
        pending[inst] = os.clock()
    end
end, "coinadd")

local function candidateRoot(inst)
    local m = inst:FindFirstAncestorOfClass("Model")
    return m
end

MR.loop(0.2, function()
    local c = Cfg.Coins
    if not c.Enabled then
        if next(pending) then pending = {} end
        return
    end
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not root then return end
    local here = Cfg.Ghost.Enabled and g.orig and g.orig.Position or root.Position
    local now = os.clock()
    local gold = workspace:FindFirstChild("GoldDrops")
    if gold then
        for _, d in ipairs(gold:GetDescendants()) do
            if d:IsA("BasePart") and not pending[d] then pending[d] = now end
        end
    end
    local list = {}
    for inst, at in pairs(pending) do
        if not inst.Parent or now - at > 60 then
            pending[inst] = nil
        elseif (inst.Position - here).Magnitude <= c.Range then
            local isCoin = gold ~= nil and inst:IsDescendantOf(gold) or nameHit(inst) or (inst.Parent and nameHit(inst.Parent))
            if isCoin then
                tried[inst] = (tried[inst] or 0) + 1
                if tried[inst] >= 6 then pending[inst] = nil end
                list[#list + 1] = inst
            end
        end
    end
    if #list == 0 then return end
    if c.Mode == 1 then
        for _, inst in ipairs(list) do
            pcall(function()
                inst.CanCollide = false
                inst.CFrame = CFrame.new(root.Position)
            end)
        end
    elseif c.Mode == 3 then
        for _, inst in ipairs(list) do
            pcall(firetouchinterest, root, inst, 0)
            pcall(firetouchinterest, root, inst, 1)
        end
    else
        table.sort(list, function(x, y) return (x.Position - here).Magnitude < (y.Position - here).Magnitude end)
        local spots = {}
        for _, inst in ipairs(list) do
            local placed = false
            for _, sp in ipairs(spots) do
                if (sp - inst.Position).Magnitude < 3 then
                    placed = true
                    break
                end
            end
            if not placed then spots[#spots + 1] = inst.Position end
            if #spots >= 4 then break end
        end
        local ghost = Cfg.Ghost.Enabled and g.orig
        local home = ghost and (g.orig + Vector3.new(0, Cfg.Ghost.Lift, 0)) or root.CFrame
        local cam = workspace.CurrentCamera
        local pin
        if not ghost and cam then
            pin = Instance.new("Part")
            pin.Anchored = true
            pin.CanCollide = false
            pin.CanQuery = false
            pin.CanTouch = false
            pin.Transparency = 1
            pin.Size = Vector3.new(1, 1, 1)
            pin.CFrame = root.CFrame
            pin.Parent = fx()
            cam.CameraSubject = pin
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("BasePart") then pcall(function() d.LocalTransparencyModifier = 1 end) end
            end
        end
        for _, sp in ipairs(spots) do
            pcall(function()
                root.CFrame = CFrame.new(sp + Vector3.new(0, 2, 0))
                root.AssemblyLinearVelocity = Vector3.zero
            end)
            task.wait(c.Tap)
        end
        pcall(function()
            root.CFrame = home
            root.AssemblyLinearVelocity = Vector3.zero
        end)
        if pin then
            if cam and hum and hum.Parent then cam.CameraSubject = hum end
            pin:Destroy()
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("BasePart") then pcall(function() d.LocalTransparencyModifier = 0 end) end
            end
        end
    end
end, "coins")

function MR.coinScan()
    local here = (LP.Character and MR.rootOf(LP.Character) and MR.rootOf(LP.Character).Position) or Vector3.zero
    local lines = {"firetouchinterest=" .. tostring(firetouchinterest ~= nil)}
    local n = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("BasePart") and not excluded(d) and (d.Position - here).Magnitude <= 200 then
            local touch = d:FindFirstChildWhichIsA("TouchTransmitter") ~= nil
            local prompt = d:FindFirstChildWhichIsA("ProximityPrompt") ~= nil
            if touch or prompt or nameHit(d) then
                n = n + 1
                if n <= 60 then
                    lines[#lines + 1] = d.ClassName .. " | " .. d:GetFullName() .. " | touch=" .. tostring(touch) .. " prompt=" .. tostring(prompt) .. " anchored=" .. tostring(d.Anchored)
                end
            end
        end
    end
    lines[#lines + 1] = "candidates=" .. n
    local text = table.concat(lines, "\n")
    pcall(function()
        if writefile then
            if makefolder and isfolder and not isfolder("MonkeyRush") then makefolder("MonkeyRush") end
            writefile("MonkeyRush/coin-scan.txt", text)
        end
    end)
    if MR.Notify then MR.Notify("Coins", n .. " candidates, saved to MonkeyRush/coin-scan.txt", false, 4) end
    return text
end

table.insert(MR.Hooks, stopGhost)

return "e05h"
