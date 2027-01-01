local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg

Cfg.HitFx = {Enabled = false, Amount = 3, Size = 0.4}
Cfg.Grade = {Enabled = false, Saturation = 0.25, Contrast = 0.1, Brightness = 0, Tint = 0.15}
Cfg.MotionBlur = {Enabled = false, Strength = 0.5}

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

local grade
local blur
local lastLook
local smooth = 0

MR.bind(S.RunService.RenderStepped, function(dt)
    local g = Cfg.Grade
    if g.Enabled then
        if not grade or not grade.Parent then
            grade = MR.new("ColorCorrectionEffect", {Name = "MonkeyGrade"}, S.Lighting)
        end
        grade.Saturation = g.Saturation
        grade.Contrast = g.Contrast
        grade.Brightness = g.Brightness
        grade.TintColor = Color3.new(1, 1, 1):Lerp(MR.accent(), g.Tint)
    elseif grade then
        grade:Destroy()
        grade = nil
    end
    local m = Cfg.MotionBlur
    local cam = workspace.CurrentCamera
    if m.Enabled and cam then
        if not blur or not blur.Parent then
            blur = MR.new("BlurEffect", {Name = "MonkeyMotion", Size = 0}, S.Lighting)
        end
        local look = cam.CFrame.LookVector
        if lastLook and dt > 0 then
            local dot = math.clamp(look:Dot(lastLook), -1, 1)
            local deg = math.deg(math.acos(dot)) / dt
            local target = math.clamp((deg - 40) * 0.04 * m.Strength * 2, 0, 22)
            smooth = smooth + (target - smooth) * math.min(1, dt * 12)
            blur.Size = smooth
        end
        lastLook = look
    else
        lastLook = nil
        smooth = 0
        if blur then
            blur:Destroy()
            blur = nil
        end
    end
end, "gradeblur")

table.insert(MR.Hooks, function()
    if grade then pcall(function() grade:Destroy() end) end
    if blur then pcall(function() blur:Destroy() end) end
    for _, s in ipairs(sparks) do pcall(function() s.part:Destroy() end) end
    sparks = {}
end)

return "e05i"
