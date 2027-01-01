local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg

local function weaponEvent()
    local rem = S.ReplicatedStorage:FindFirstChild("Remotes")
    local ev = rem and rem:FindFirstChild("WeaponEvent") or S.ReplicatedStorage:FindFirstChild("WeaponEvent")
    if ev and ev:IsA("RemoteEvent") then return ev end
end

local function bossTarget(from)
    local zs = workspace:FindFirstChild("Zombie Storage")
    if not zs then return nil end
    local best, bestD
    for _, m in ipairs(zs:GetChildren()) do
        if m:IsA("Model") and MR.Targets.isNamedBoss(m) then
            local hum = m:FindFirstChildOfClass("Humanoid")
            local part = (Cfg.Aura.Headshot and m:FindFirstChild("Head")) or m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
            if hum and hum.Health > 0 and part then
                local d = (part.Position - from).Magnitude
                if (Cfg.CamLock.Range <= 0 or d <= Cfg.CamLock.Range) and (not bestD or d < bestD) then
                    best, bestD = {hum = hum, part = part}, d
                end
            end
        end
    end
    return best
end

local function tracer(a, b)
    local f = workspace:FindFirstChild("MonkeyFx")
    if not f then
        f = MR.new("Folder", {Name = "MonkeyFx"}, workspace)
        MR.J:add(f)
    end
    local d = (b - a).Magnitude
    if d < 0.5 then return end
    local p = MR.new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = MR.accent(), Size = Vector3.new(0.18, 0.18, d), CFrame = CFrame.lookAt((a + b) / 2, b)}, f)
    local tw = S.TweenService:Create(p, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 1, Size = Vector3.new(0.02, 0.02, d)})
    tw:Play()
    task.delay(0.3, function() pcall(function() p:Destroy() end) end)
end

local function redirect(args)
    local a = args[1]
    if type(a) ~= "table" then return end
    local lp = type(a.LaserProperties) == "table" and a.LaserProperties[1]
    local ht = type(a.HumanoidTables) == "table" and a.HumanoidTables[1]
    if type(lp) ~= "table" or type(ht) ~= "table" then return end
    local o = typeof(lp[4]) == "CFrame" and lp[4].Position
    if not o then return end
    local t = bossTarget(o)
    if not t then return end
    local v = t.part.Position - o
    if v.Magnitude < 0.01 then return end
    local dir = v.Unit
    lp[3] = dir
    lp[4] = CFrame.new(o, o + dir)
    lp[5] = t.part.Position
    if typeof(lp[8]) == "Vector3" then lp[8] = -dir end
    ht.THumanoid = t.hum
    local hitPos = t.part.Position
    task.defer(function() pcall(tracer, o, hitPos) end)
end

local hooked = false
local old
local busy = false

local function install()
    if hooked or not MR.Caps.hookmeta then return end
    local function handler(self, ...)
        if Cfg.CamLock.Enabled and MR.Alive and not busy and typeof(self) == "Instance" then
            local m = getnamecallmethod()
            if m == "FireServer" and self.Name == "WeaponEvent" and not checkcaller() then
                busy = true
                local packed = table.pack(...)
                pcall(redirect, packed)
                busy = false
                if MR.Caps.setnc then pcall(setnamecallmethod, m) end
                return old(self, table.unpack(packed, 1, packed.n))
            end
        end
        return old(self, ...)
    end
    local ok = pcall(function()
        old = hookmetamethod(game, "__namecall", type(newcclosure) == "function" and newcclosure(handler) or handler)
    end)
    hooked = ok and old ~= nil
end

install()

local KS = {seen = 0, start = nil, total = nil, src = nil, kind = nil}
MR.KillStats = KS

local watched = setmetatable({}, {__mode = "k"})

local function watch(z)
    if watched[z] then return end
    local hum = z:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    watched[z] = true
    local c = hum.Died:Connect(function() KS.seen = KS.seen + 1 end)
    MR.J:add(c)
end

local function matchName(n, word)
    return string.find(string.lower(n), word, 1, true) ~= nil
end

local function findStat()
    local cands = {}
    local ls = LP:FindFirstChild("leaderstats")
    if ls then
        for _, v in ipairs(ls:GetChildren()) do
            if v:IsA("ValueBase") and type(v.Value) == "number" then cands[#cands + 1] = {name = v.Name, inst = v, kind = "value"} end
        end
    end
    for k, v in pairs(LP:GetAttributes()) do
        if type(v) == "number" then cands[#cands + 1] = {name = k, kind = "attr"} end
    end
    for _, word in ipairs({"zombie", "kill"}) do
        for _, c in ipairs(cands) do
            if matchName(c.name, word) and not matchName(c.name, "left") then return c, cands end
        end
    end
    return nil, cands
end

local function readStat()
    if KS.kind == "value" then return KS.src.Value end
    if KS.kind == "attr" then return LP:GetAttribute(KS.src) end
end

local scanned = false

MR.loop(1, function()
    local zs = workspace:FindFirstChild("Zombie Storage")
    if zs then
        for _, z in ipairs(zs:GetChildren()) do
            if z:IsA("Model") then pcall(watch, z) end
        end
    end
    if not KS.kind then
        local c, cands = findStat()
        if c then
            KS.kind = c.kind
            KS.src = c.inst or c.name
            KS.label = c.name
            KS.start = readStat()
        elseif not scanned then
            scanned = true
            local names = {}
            for _, x in ipairs(cands) do names[#names + 1] = x.kind .. ":" .. x.name end
            pcall(function()
                if writefile then
                    if makefolder and isfolder and not isfolder("MonkeyRush") then makefolder("MonkeyRush") end
                    writefile("MonkeyRush/stat-scan.txt", table.concat(names, "\n"))
                end
            end)
        end
    end
    if KS.kind then
        local v = readStat()
        if type(v) == "number" then KS.total = v end
    end
end, "killstats")

function KS.session()
    if KS.kind and KS.start and KS.total then return math.max(KS.total - KS.start, 0) end
    return KS.seen
end

return "e05j"
