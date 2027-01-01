local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg

Cfg.HitFx = {Enabled = false, Amount = 3, Size = 0.4}
Cfg.Freecam = {Enabled = false, Speed = 40, Sens = 0.4}

local function fx()
    local f = workspace:FindFirstChild("MonkeyFx")
    if not f then
        f = MR.new("Folder", {Name = "MonkeyFx"}, workspace)
        MR.J:add(f)
    end
    return f
end

local rng = Random.new()
local sparks = {}
local MAXSP = 90
local lastHit = setmetatable({}, {__mode = "k"})
local watched = setmetatable({}, {__mode = "k"})

local function burst(pos, n)
    local col = MR.accent()
    local size = Cfg.HitFx.Size
    for _ = 1, n do
        if #sparks >= MAXSP then
            local old = table.remove(sparks, 1)
            pcall(function() old.part:Destroy() end)
        end
        local p = MR.new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Size = Vector3.new(size, size, size * 2.4), Color = col:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.6)), CFrame = CFrame.new(pos)}, fx())
        local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.1, 1), rng:NextNumber(-1, 1))
        if dir.Magnitude < 0.05 then dir = Vector3.new(0, 1, 0) end
        sparks[#sparks + 1] = {part = p, vel = dir.Unit * rng:NextNumber(10, 24), born = os.clock(), life = rng:NextNumber(0.3, 0.6)}
    end
end

local function watchZombie(z)
    if watched[z] then return end
    local hum = z:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    watched[z] = true
    local last = hum.Health
    local c = hum.HealthChanged:Connect(function(h)
        local dropped = h < last
        last = h
        if not dropped or not Cfg.HitFx.Enabled then return end
        local now = os.clock()
        if lastHit[z] and now - lastHit[z] < 0.09 then return end
        lastHit[z] = now
        local root = z:FindFirstChild("HumanoidRootPart") or z.PrimaryPart
        if root then burst(root.Position + Vector3.new(0, 1, 0), math.floor(Cfg.HitFx.Amount + 0.5)) end
    end)
    MR.J:add(c)
end

MR.loop(1, function()
    if not Cfg.HitFx.Enabled then return end
    local zs = workspace:FindFirstChild("Zombie Storage")
    if not zs then return end
    for _, z in ipairs(zs:GetChildren()) do
        if z:IsA("Model") then pcall(watchZombie, z) end
    end
end, "hitwatch")

MR.bind(S.RunService.Heartbeat, function(dt)
    local now = os.clock()
    for i = #sparks, 1, -1 do
        local s = sparks[i]
        local t = (now - s.born) / s.life
        if t >= 1 or not s.part.Parent then
            pcall(function() s.part:Destroy() end)
            table.remove(sparks, i)
        else
            s.vel = s.vel - Vector3.new(0, 30 * dt, 0)
            local np = s.part.Position + s.vel * dt
            s.part.CFrame = CFrame.lookAt(np, np + s.vel)
            s.part.Transparency = t * t
        end
    end
end, "hitsparks")

local fc = {}
local yaw, pitch = 0, 0
local upHeld, downHeld = false, false
local fcGui

local function stopFreecam()
    pcall(function() S.RunService:UnbindFromRenderStep("MonkeyFreecam") end)
    local cam = workspace.CurrentCamera
    local hum = fc.hum
    if hum and hum.Parent then
        pcall(function()
            hum.WalkSpeed = fc.walk or 16
            if fc.useJP then hum.JumpPower = fc.jump or 50 else hum.JumpHeight = fc.jumpH or 7.2 end
        end)
    end
    if cam then
        cam.CameraType = Enum.CameraType.Custom
        if hum and hum.Parent then cam.CameraSubject = hum end
    end
    if fcGui then
        fcGui:Destroy()
        fcGui = nil
    end
    MR.FreecamActive = false
    fc = {}
    upHeld, downHeld = false, false
end

local function makeButton(parent, text, pos, onDown)
    local b = MR.new("TextButton", {Size = UDim2.fromOffset(64, 64), Position = pos, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, Text = text, TextColor3 = Color3.new(1, 1, 1), TextSize = 28, Font = Enum.Font.GothamBold, AutoButtonColor = false}, parent)
    MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, b)
    MR.new("UIStroke", {Color = MR.accent(), Thickness = 2}, b)
    b.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then onDown(true) end
    end)
    b.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then onDown(false) end
    end)
    return b
end

local function startFreecam(hum)
    local cam = workspace.CurrentCamera
    if not cam then return end
    fc = {hum = hum, walk = hum.WalkSpeed, jump = hum.JumpPower, jumpH = hum.JumpHeight, useJP = hum.UseJumpPower, pos = cam.CFrame.Position}
    local x, y = cam.CFrame:ToEulerAnglesYXZ()
    pitch, yaw = x, y
    hum.WalkSpeed = 0
    if hum.UseJumpPower then hum.JumpPower = 0 else hum.JumpHeight = 0 end
    cam.CameraType = Enum.CameraType.Scriptable
    MR.FreecamActive = true
    fcGui = MR.new("ScreenGui", {Name = "MonkeyFreecamUI", ResetOnSpawn = false, DisplayOrder = 60, IgnoreGuiInset = true}, MR.guiParent())
    makeButton(fcGui, "▲", UDim2.new(1, -170, 1, -250), function(v) upHeld = v end)
    makeButton(fcGui, "▼", UDim2.new(1, -170, 1, -170), function(v) downHeld = v end)
    S.RunService:BindToRenderStep("MonkeyFreecam", Enum.RenderPriority.Camera.Value + 2, function(dt)
        local c = workspace.CurrentCamera
        if not c or not fc.hum then return end
        c.CameraType = Enum.CameraType.Scriptable
        local rot = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0)
        local look, right = rot.LookVector, rot.RightVector
        local md = fc.hum.MoveDirection
        local flat = Vector3.new(look.X, 0, look.Z)
        local fwd, rt = 0, 0
        if flat.Magnitude > 1e-3 then
            flat = flat.Unit
            fwd = md:Dot(flat)
            rt = md:Dot(Vector3.new(right.X, 0, right.Z).Unit)
        end
        local ud = 0
        local UIS = S.UserInputService
        if upHeld or UIS:IsKeyDown(Enum.KeyCode.E) then ud = ud + 1 end
        if downHeld or UIS:IsKeyDown(Enum.KeyCode.Q) then ud = ud - 1 end
        local move = look * fwd + right * rt + Vector3.new(0, ud, 0)
        local speed = Cfg.Freecam.Speed * (UIS:IsKeyDown(Enum.KeyCode.LeftShift) and 2.5 or 1)
        fc.pos = fc.pos + move * speed * dt
        c.CFrame = CFrame.new(fc.pos) * rot
    end)
end

MR.bind(S.UserInputService.InputChanged, function(input, gp)
    if not fc.hum then return end
    local t = input.UserInputType
    local dx, dy
    if t == Enum.UserInputType.Touch and not gp then
        dx, dy = input.Delta.X, input.Delta.Y
    elseif t == Enum.UserInputType.MouseMovement and S.UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        dx, dy = input.Delta.X, input.Delta.Y
    end
    if dx then
        local k = Cfg.Freecam.Sens * 0.008
        yaw = yaw - dx * k
        pitch = math.clamp(pitch - dy * k, -1.5, 1.5)
    end
end, "freecamlook")

MR.bind(S.RunService.Heartbeat, function()
    local hum = MR.humanoid()
    if not Cfg.Freecam.Enabled then
        if fc.hum then stopFreecam() end
        return
    end
    if hum and fc.hum ~= hum then
        if fc.hum then stopFreecam() end
        startFreecam(hum)
    end
end, "freecam")

table.insert(MR.Hooks, function()
    stopFreecam()
    for _, s in ipairs(sparks) do pcall(function() s.part:Destroy() end) end
    sparks = {}
end)

return "e05i"
