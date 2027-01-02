local MR = ...
local S, LP = MR.S, MR.LP
local Speed, Fly, NoClip, Iron = MR.Cfg.Speed, MR.Cfg.Fly, MR.Cfg.NoClip, MR.Cfg.Iron

local baseSpeed, boosted = nil, false

local contact = OverlapParams.new()
contact.FilterType = Enum.RaycastFilterType.Include
contact.MaxParts = 1

local function touching(root)
    local inc = {}
    for _, m in ipairs(MR.Targets.list()) do inc[#inc + 1] = m end
    for _, p in ipairs(S.Players:GetPlayers()) do
        if p ~= LP and p.Character then inc[#inc + 1] = p.Character end
    end
    if #inc == 0 then return false end
    contact.FilterDescendantsInstances = inc
    local pad = Speed.Range * 2
    return #workspace:GetPartBoundsInBox(root.CFrame, root.Size + Vector3.new(pad, pad, pad), contact) > 0
end

local function restoreSpeed()
    local hum = MR.humanoid()
    if hum and boosted and baseSpeed then hum.WalkSpeed = baseSpeed end
    boosted = false
    baseSpeed = nil
end

MR.loop(0.05, function()
    local hum, char = MR.humanoid()
    if not hum then
        boosted = false
        baseSpeed = nil
        return
    end
    local active = false
    if Speed.Enabled then
        local root = MR.rootOf(char)
        if root then
            active = touching(root)
        end
    end
    if active then
        if not boosted then
            baseSpeed = hum.WalkSpeed
            boosted = true
        end
        if hum.WalkSpeed ~= Speed.Value then hum.WalkSpeed = Speed.Value end
    elseif boosted then
        restoreSpeed()
    end
end, "speed")

table.insert(MR.Hooks, restoreSpeed)

local original = setmetatable({}, {__mode = "k"})
local clipParts, clipChar, clipStamp = {}, nil, 0

local function restoreCollide()
    for part, was in pairs(original) do
        if part.Parent then part.CanCollide = was end
        original[part] = nil
    end
end

MR.bind(S.RunService.Stepped, function()
    local char = LP.Character
    if not NoClip.Enabled or not char then
        if next(original) ~= nil then restoreCollide() end
        return
    end
    local now = os.clock()
    if char ~= clipChar or now - clipStamp > 0.5 then
        clipChar = char
        clipStamp = now
        table.clear(clipParts)
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then clipParts[#clipParts + 1] = part end
        end
    end
    for i = 1, #clipParts do
        local part = clipParts[i]
        if part.CanCollide then
            if original[part] == nil then original[part] = true end
            part.CanCollide = false
        end
    end
end, "noclip")

table.insert(MR.Hooks, restoreCollide)

local fly = {bg = nil, bv = nil, controls = nil, triedControls = false, jets = nil, frac = 0, tilt = CFrame.new()}

local CYAN = Color3.fromRGB(170, 235, 255)

local function clearJets()
    if fly.jets then
        for _, j in ipairs(fly.jets) do
            pcall(function() j.ball:Destroy() end)
            pcall(function() j.weld:Destroy() end)
            pcall(function() j.light:Destroy() end)
        end
        fly.jets = nil
    end
end

local function buildJets(char, hum)
    clearJets()
    local names
    if hum.RigType == Enum.HumanoidRigType.R6 then
        names = {"Left Arm", "Right Arm", "Left Leg", "Right Leg"}
    else
        names = {"LeftHand", "RightHand", "LeftFoot", "RightFoot"}
    end
    fly.jets = {}
    for i, n in ipairs(names) do
        local limb = char:FindFirstChild(n)
        if limb and limb:IsA("BasePart") then
            local ball = MR.new("Part", {Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = CYAN, Size = Vector3.new(0.5, 0.5, 0.5), Massless = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 0.15}, char)
            local weld = MR.new("Weld", {Part0 = limb, Part1 = ball, C0 = CFrame.new(0, -limb.Size.Y / 2, 0)}, ball)
            local light = MR.new("PointLight", {Color = CYAN, Range = 9, Brightness = 2, Shadows = false}, ball)
            fly.jets[#fly.jets + 1] = {ball = ball, weld = weld, light = light, limb = limb, leg = i > 2}
        end
    end
end

local JOINTS = {"Neck", "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "RightHip", "LeftHip", "RightKnee", "LeftKnee", "Waist"}

local function joints(char)
    if fly.jchar ~= char then
        fly.jchar = char
        fly.joints = {}
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("Motor6D") and table.find(JOINTS, d.Name) then fly.joints[d.Name] = d end
        end
    end
    return fly.joints
end

local function resetJoints()
    if fly.joints then
        for _, j in pairs(fly.joints) do
            if j.Parent then pcall(function() j.Transform = CFrame.new() end) end
        end
    end
    fly.joints = nil
    fly.jchar = nil
end

local function stopTracks(hum)
    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then return end
    for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
        pcall(function() t:Stop(0) end)
    end
end

local function ironPose(char, frac, lean)
    local j = joints(char)
    local A = CFrame.Angles
    local function set(name, idle, flight)
        local m = j[name]
        if m and m.Parent then m.Transform = idle:Lerp(flight, frac) end
    end
    local pitch = math.rad(lean) * 0.7 * frac
    set("Neck", CFrame.new(), A(pitch, 0, 0))
    set("RightShoulder", A(-0.25, 0, 0.5), A(0.1, 0, 0.12))
    set("LeftShoulder", A(-0.25, 0, -0.5), A(0.1, 0, -0.12))
    set("RightElbow", A(0.3, 0, 0), A(0, 0, 0))
    set("LeftElbow", A(0.3, 0, 0), A(0, 0, 0))
    set("RightHip", A(-0.3, 0, -0.06), A(0, 0, -0.04))
    set("LeftHip", A(-0.3, 0, 0.06), A(0, 0, 0.04))
    set("RightKnee", A(-0.55, 0, 0), A(0, 0, 0))
    set("LeftKnee", A(-0.55, 0, 0), A(0, 0, 0))
end

local function stopFly()
    if fly.bg then fly.bg:Destroy() fly.bg = nil end
    if fly.bv then fly.bv:Destroy() fly.bv = nil end
    clearJets()
    resetJoints()
    fly.frac = 0
    local hum = MR.humanoid()
    if hum then hum.PlatformStand = false end
end

local function moveVector()
    if not fly.triedControls then
        fly.triedControls = true
        pcall(function()
            local pm = require(LP:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 2))
            fly.controls = pm:GetControls()
        end)
    end
    if fly.controls then
        local ok, v = pcall(function() return fly.controls:GetMoveVector() end)
        if ok and typeof(v) == "Vector3" then return v.X, -v.Z end
    end
    local hum = MR.humanoid()
    if hum then
        local cam = workspace.CurrentCamera.CFrame
        local md = hum.MoveDirection
        return md:Dot(cam.RightVector), md:Dot(cam.LookVector)
    end
    return 0, 0
end

MR.bind(S.RunService.RenderStepped, function(dt)
    if not Fly.Enabled then
        if fly.bv or fly.bg then stopFly() end
        return
    end
    local hum, char = MR.humanoid()
    local root = hum and MR.rootOf(char)
    if not root then return end
    if not fly.bv or fly.bv.Parent ~= root then
        stopFly()
        fly.bg = MR.new("BodyGyro", {P = 2e4, D = 900, MaxTorque = Vector3.new(9e9, 9e9, 9e9), CFrame = root.CFrame}, root)
        fly.bv = MR.new("BodyVelocity", {MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero}, root)
    end
    local iron = Iron.Enabled
    if iron and Iron.Glow and not fly.jets then buildJets(char, hum) end
    if (not iron or not Iron.Glow) and fly.jets then clearJets() end
    hum.PlatformStand = true
    stopTracks(hum)
    local cam = workspace.CurrentCamera.CFrame
    local right, forward = moveVector()
    local vel = cam.RightVector * right + cam.LookVector * forward
    local up = 0
    if S.UserInputService:IsKeyDown(Enum.KeyCode.E) then up = up + 1 end
    if S.UserInputService:IsKeyDown(Enum.KeyCode.Q) then up = up - 1 end
    vel = vel + Vector3.new(0, up, 0)
    local mag = math.min(vel.Magnitude, 1)
    local t = os.clock()
    local bob = (iron and mag < 0.05) and math.sin(t * 2.2) * 1.2 or 0
    fly.bv.Velocity = vel * Fly.Speed + Vector3.new(0, bob, 0)
    fly.frac = fly.frac + (mag - fly.frac) * math.min(1, dt * 6)
    if not iron then
        fly.bg.CFrame = cam
        if fly.joints then resetJoints() end
        return
    end
    local look = cam.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 1e-3 then flat = Vector3.new(0, 0, -1) end
    local yaw = CFrame.lookAt(Vector3.zero, flat.Unit)
    local lean = math.rad(Iron.Lean) * fly.frac + math.rad(6)
    local roll = math.rad(Iron.Lean * 0.15) * -right * fly.frac
    fly.bg.CFrame = CFrame.new(root.Position) * yaw * CFrame.Angles(-lean, 0, roll)
    if hum.RigType == Enum.HumanoidRigType.R15 then ironPose(char, fly.frac, Iron.Lean) end
    if fly.jets then
        for _, j in ipairs(fly.jets) do
            if j.ball.Parent then
                local flick = 0.85 + 0.15 * math.sin(t * 40 + (j.leg and 1 or 0) * 2)
                local power = (0.35 + 0.65 * fly.frac) * flick
                local len = (0.4 + 2.2 * power) * (j.leg and 1.3 or 1)
                j.ball.Size = Vector3.new(0.45, len, 0.45)
                j.weld.C0 = CFrame.new(0, -j.limb.Size.Y / 2 - len / 2 + 0.1, 0)
                j.light.Brightness = 1 + 2.5 * power
                j.ball.Color = Color3.fromRGB(170, 235, 255):Lerp(Color3.new(1, 1, 1), power * 0.5)
            end
        end
    end
end, "fly")

table.insert(MR.Hooks, stopFly)

return "e05"
