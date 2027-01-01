local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg

Cfg.Relics = {Enabled = false, Count = 6, Spread = 2.6, Size = 1, Trail = 1, Bounce = 0.6, Drift = 0.5, Style = 1}

local K = 2.5

local function folder()
    local f = workspace:FindFirstChild("MonkeyFx")
    if not f then
        f = MR.new("Folder", {Name = "MonkeyFx"}, workspace)
        MR.J:add(f)
    end
    return f
end

local STYLES = {
    {"Comet", function() return ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(90, 170, 255)) end, Color3.fromRGB(200, 230, 255)},
    {"Fireball", function() return ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 60, 20)) end, Color3.fromRGB(255, 150, 50)},
    {"Rainbow", function()
        local k = {}
        for i = 0, 6 do k[#k + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 0.8, 1)) end
        return ColorSequence.new(k)
    end, Color3.fromRGB(255, 255, 255)},
    {"Neon", function() local c = MR.accent() return ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.5), c) end, nil},
    {"Electric", function() return ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(60, 240, 255)) end, Color3.fromRGB(150, 250, 255)},
    {"Sakura", function() return ColorSequence.new(Color3.fromRGB(255, 220, 235), Color3.fromRGB(255, 110, 170)) end, Color3.fromRGB(255, 170, 205)},
    {"Void", function() return ColorSequence.new(Color3.fromRGB(190, 90, 255), Color3.fromRGB(20, 0, 40)) end, Color3.fromRGB(150, 60, 230)},
    {"Aurora", function() return ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(90, 255, 170)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(70, 200, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 90, 255))}) end, Color3.fromRGB(120, 240, 210)}
}
MR.RelicStyleCount = #STYLES

function MR.relicStyle(i)
    return (STYLES[i] or STYLES[1])[1]
end

local relics = {}
local rng = Random.new()
local age = 0
local acc = 0
local builtStyle, builtTrail

local function killRelics()
    for _, r in ipairs(relics) do
        pcall(function() r.part:Destroy() end)
        pcall(function() r.halo:Destroy() end)
    end
    relics = {}
    builtStyle, builtTrail = nil, nil
end

local function rayParams()
    local p = RaycastParams.new()
    p.FilterType = Enum.RaycastFilterType.Exclude
    local ex = {folder()}
    if LP.Character then ex[#ex + 1] = LP.Character end
    local zs = workspace:FindFirstChild("Zombie Storage")
    if zs then ex[#ex + 1] = zs end
    p.FilterDescendantsInstances = ex
    p.IgnoreWater = true
    return p
end

local function newRelic(delay)
    local style = STYLES[Cfg.Relics.Style] or STYLES[1]
    local c = Cfg.Relics
    local size = 0.3 * K * 0.5 * c.Size * 2
    local part = MR.new("Part", {Shape = Enum.PartType.Ball, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Size = Vector3.new(size, size, size), Color = style[3] or MR.accent(), Transparency = 1}, folder())
    local halo = MR.new("Part", {Shape = Enum.PartType.Ball, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Size = Vector3.new(size * 2.4, size * 2.4, size * 2.4), Color = style[3] or MR.accent(), Transparency = 1}, folder())
    local a0 = MR.new("Attachment", {Position = Vector3.new(0, size * 0.4, 0)}, part)
    local a1 = MR.new("Attachment", {Position = Vector3.new(0, -size * 0.4, 0)}, part)
    local tr = MR.new("Trail", {Attachment0 = a0, Attachment1 = a1, Lifetime = 0.55 * c.Trail, LightEmission = 1, LightInfluence = 0, FaceCamera = true, Color = style[2](), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)}), WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)}), Enabled = false}, part)
    return {part = part, halo = halo, trail = tr, placed = false, wakeAt = age + delay, orbit = 0.55 + 0.45 * rng:NextNumber(), lift = rng:NextNumber(), grain = 0.82 + 0.3 * rng:NextNumber(), phase = rng:NextNumber() * math.pi * 2, pos = Vector3.zero, last = Vector3.zero, vel = Vector3.zero, size = size, born = 0}
end

local function place(r, root)
    local c = Cfg.Relics
    local ang = rng:NextNumber() * math.pi * 2
    local radius = c.Spread * K * r.orbit
    local base = root.Position - Vector3.new(0, 3, 0)
    r.pos = base + Vector3.new(math.cos(ang) * radius, 0.15 * K, math.sin(ang) * radius)
    r.last = r.pos
    r.vel = Vector3.new(-math.sin(ang) * 0.03, 0.14 + 0.08 * rng:NextNumber(), math.cos(ang) * 0.03) * K
    r.placed = true
    r.born = os.clock()
    r.trail.Enabled = false
    task.defer(function()
        if r.trail.Parent then r.trail.Enabled = true end
    end)
end

local function stepRelic(r, root, hum, moveV, params)
    local c = Cfg.Relics
    if not r.placed then
        if age < r.wakeAt then return end
        place(r, root)
    end
    r.last = r.pos
    local feet = root.Position - Vector3.new(0, 3, 0)
    local d = r.pos - feet
    local flat = Vector3.new(d.X, 0, d.Z)
    local flatM = flat.Magnitude
    local height = 5
    local hover = feet.Y + (0.35 + r.lift * (height / K + 0.2)) * K + 0.16 * K * math.sin((age + r.phase * 16) * 0.045)
    local leash = c.Spread * K * 3 + 8 * K
    if flatM > leash or math.abs(r.pos.Y - hover) > leash then
        place(r, root)
        return
    end
    local n = flatM > 1e-4 and flat / flatM or Vector3.new(1, 0, 0)
    local pull = (c.Spread * K * r.orbit - flatM) * 0.012
    local swirl = c.Drift * 0.0025 * K
    local v = r.vel
    local vx = v.X + n.X * pull - n.Z * swirl + moveV.X * 0.035
    local vz = v.Z + n.Z * pull + n.X * swirl + moveV.Z * 0.035
    local w = (age + r.phase * 20) * 0.06
    vx = vx + math.sin(w) * 0.003 * K
    vz = vz + math.cos(w * 1.31) * 0.003 * K
    local vy = v.Y - 0.016 * K
    local sink = hover - r.pos.Y
    if sink > 0 then vy = vy + math.min(sink, 1.5 * K) * 0.045 end
    local nv = Vector3.new(vx, vy, vz) * 0.982
    local sp = nv.Magnitude
    local maxS = 0.9 * K
    if sp > maxS then nv = nv * (maxS / sp) end
    local half = r.size * r.grain * 0.5
    if sp > 1e-4 then
        local dist = nv.Magnitude + half
        local hit = workspace:Raycast(r.pos, nv.Unit * dist, params)
        if hit then
            local nrm = hit.Normal
            nv = nv - (1 + c.Bounce) * nv:Dot(nrm) * nrm
            if nrm.Y > 0.5 then nv = Vector3.new(nv.X * 0.86, nv.Y, nv.Z * 0.86) end
            r.pos = hit.Position + nrm * (half + 0.05)
        else
            r.pos = r.pos + nv
        end
    end
    r.vel = nv
end

local function knock(a, b)
    if not (a.placed and b.placed) then return end
    local d = b.pos - a.pos
    local reach = Cfg.Relics.Size * 0.3 * K * (a.grain + b.grain) * 0.5 * 0.95
    local m = d.Magnitude
    if m >= reach or m < 1e-4 then return end
    local n = d / m
    local push = (reach - m) * 0.5
    a.pos = a.pos - n * push
    b.pos = b.pos + n * push
    local closing = (a.vel - b.vel):Dot(n)
    if closing > 0 then
        local imp = closing * (1 + Cfg.Relics.Bounce) * 0.5
        a.vel = a.vel - n * imp
        b.vel = b.vel + n * imp
    end
end

local lastPos
local moveV = Vector3.zero

MR.bind(S.RunService.Heartbeat, function(dt)
    local c = Cfg.Relics
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not c.Enabled or not root then
        if #relics > 0 then killRelics() end
        lastPos = nil
        return
    end
    if builtStyle ~= c.Style or builtTrail ~= c.Trail then
        killRelics()
        builtStyle, builtTrail = c.Style, c.Trail
    end
    local want = math.clamp(math.floor(c.Count + 0.5), 1, 32)
    while #relics < want do relics[#relics + 1] = newRelic((#relics) * 3) end
    while #relics > want do
        local r = table.remove(relics)
        r.part:Destroy()
        r.halo:Destroy()
    end
    acc = acc + math.min(dt, 0.1)
    local params
    while acc >= 0.05 do
        acc = acc - 0.05
        age = age + 1
        params = params or rayParams()
        local p = root.Position
        if lastPos then
            local dv = (p - lastPos)
            moveV = Vector3.new(dv.X, 0, dv.Z) / K * 0.5
        end
        lastPos = p
        for _, r in ipairs(relics) do stepRelic(r, root, hum, moveV, params) end
        for i = 1, #relics do
            for j = i + 1, #relics do knock(relics[i], relics[j]) end
        end
    end
    local alpha = acc / 0.05
    local t = os.clock()
    for _, r in ipairs(relics) do
        if r.placed then
            local fade = math.clamp((t - r.born) / 0.6, 0, 1)
            local p = r.last:Lerp(r.pos, alpha)
            r.part.Position = p
            r.halo.Position = p
            r.part.Transparency = 1 - fade * 0.95
            r.halo.Transparency = 1 - fade * 0.15
            if Cfg.Relics.Style == 3 then
                local col = Color3.fromHSV((t * 0.25 + r.phase) % 1, 0.7, 1)
                r.part.Color = col
                r.halo.Color = col
            elseif Cfg.Relics.Style == 4 then
                local col = MR.accent():Lerp(Color3.new(1, 1, 1), 0.4)
                r.part.Color = col
                r.halo.Color = col
            end
        end
    end
end, "relics")

table.insert(MR.Hooks, function()
    killRelics()
end)

return "e05f"
