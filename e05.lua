local MR = ...
local S, LP = MR.S, MR.LP
local Speed, Fly, NoClip = MR.Cfg.Speed, MR.Cfg.Fly, MR.Cfg.NoClip

local baseSpeed, boosted, lingerUntil = nil, false, 0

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
            local now = os.clock()
            local r2 = Speed.Range * Speed.Range
            local rp = root.Position
            for _, model in ipairs(MR.Targets.list()) do
                local part = MR.Targets.root(model)
                if part then
                    local d = rp - part.Position
                    if d:Dot(d) <= r2 then
                        lingerUntil = now + 0.25
                        break
                    end
                end
            end
            active = now < lingerUntil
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

local fly = {bg = nil, bv = nil, controls = nil, triedControls = false}

local function stopFly()
    if fly.bg then fly.bg:Destroy() fly.bg = nil end
    if fly.bv then fly.bv:Destroy() fly.bv = nil end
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

MR.bind(S.RunService.RenderStepped, function()
    if not Fly.Enabled then
        if fly.bv or fly.bg then stopFly() end
        return
    end
    local hum, char = MR.humanoid()
    local root = hum and MR.rootOf(char)
    if not root then return end
    if not fly.bv or fly.bv.Parent ~= root then
        stopFly()
        fly.bg = MR.new("BodyGyro", {P = 9e4, MaxTorque = Vector3.new(9e9, 9e9, 9e9), CFrame = root.CFrame}, root)
        fly.bv = MR.new("BodyVelocity", {MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero}, root)
    end
    hum.PlatformStand = true
    local cam = workspace.CurrentCamera.CFrame
    local right, forward = moveVector()
    local vel = cam.RightVector * right + cam.LookVector * forward
    local up = 0
    if S.UserInputService:IsKeyDown(Enum.KeyCode.E) then up = up + 1 end
    if S.UserInputService:IsKeyDown(Enum.KeyCode.Q) then up = up - 1 end
    vel = vel + Vector3.new(0, up, 0)
    fly.bv.Velocity = vel * Fly.Speed
    fly.bg.CFrame = cam
end, "fly")

table.insert(MR.Hooks, stopFly)

return "e05"
