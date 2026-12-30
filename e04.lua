local MR = ...
local S = MR.S
local A = MR.Aura
local Cfg = MR.Cfg.Aura

local function weaponEvent()
    local rem = S.ReplicatedStorage:FindFirstChild("Remotes")
    local ev = rem and rem:FindFirstChild("WeaponEvent") or S.ReplicatedStorage:FindFirstChild("WeaponEvent")
    if ev and ev:IsA("RemoteEvent") then return ev end
end

local function isGun(tool)
    if A.Templates[tool.Name] then return true end
    for _, c in ipairs(tool:GetChildren()) do
        if string.find(string.lower(c.Name), "gun", 1, true) then return true end
    end
    return false
end
A.isGun = isGun

local slotFlip = setmetatable({}, {__mode = "k"})

local function nextSlot(tool)
    local n = (slotFlip[tool] or 0) % 2 + 1
    slotFlip[tool] = n
    return n
end

local function origin(tool, fallback)
    local handle = tool:FindFirstChild("Handle")
    if not handle then return fallback end
    local list = A.Templates[tool.Name]
    local off = list and list[1] and list[1].originOffset
    if off then return handle.CFrame:PointToWorldSpace(off) end
    return handle.Position
end

local function aimDir(o, pos)
    local v = pos - o
    if v.Magnitude < 0.01 then return Vector3.new(0, 0, -1) end
    return v.Unit
end

function A.buildPayload(tool, hum, pos, o)
    local handle = tool:FindFirstChild("Handle")
    local head = Cfg.Headshot
    local dir = aimDir(o, pos)
    return {
        RealTool = tool,
        RRR = tool,
        Tool = "RRR" .. nextSlot(tool),
        HumanoidTables = {{THumanoid = hum, HeadHits = head and 1 or 0, BodyHits = head and 0 or 1}},
        LaserProperties = {{
            handle and handle.Material.Name or "Plastic",
            tool:GetAttribute("BulletColor") or BrickColor.new("Toothpaste"),
            dir,
            CFrame.new(o, o + dir),
            pos,
            tool:GetAttribute("Range") or 900,
            true,
            -dir
        }}
    }
end

local function patch(args, tool, hum, pos, o)
    for i = 1, args.n do
        local a = args[i]
        if a == nil then continue end
        if type(a) == "table" then
            if type(a.Tool) == "string" then
                local base = string.match(a.Tool, "^(%D+)%d+$")
                if base then a.Tool = base .. nextSlot(tool) end
            elseif a.Tool ~= nil then
                a.Tool = tool
            end
            if a.RealTool ~= nil then a.RealTool = tool end
            if typeof(a.RRR) == "Instance" then a.RRR = tool end
            if type(a.HumanoidTables) == "table" then
                local ht = a.HumanoidTables[1]
                if type(ht) ~= "table" then
                    ht = {}
                    a.HumanoidTables[1] = ht
                end
                ht.THumanoid = hum
                ht.HeadHits = Cfg.Headshot and 1 or 0
                ht.BodyHits = Cfg.Headshot and 0 or 1
            end
            local lp = type(a.LaserProperties) == "table" and a.LaserProperties[1]
            if type(lp) == "table" then
                if typeof(lp[3]) == "Vector3" then lp[3] = aimDir(o, pos) end
                if typeof(lp[4]) == "CFrame" then lp[4] = CFrame.new(o, o + aimDir(o, pos)) end
                if typeof(lp[5]) == "Vector3" then lp[5] = pos end
            end
        elseif a == tool or typeof(a) == "Instance" and a:IsA("Tool") then
            args[i] = tool
        end
    end
    return args
end

local function send(remote, method, args)
    if method == "InvokeServer" then
        task.spawn(function() pcall(function() remote:InvokeServer(table.unpack(args, 1, args.n)) end) end)
    else
        remote:FireServer(table.unpack(args, 1, args.n))
    end
end

function A.fireGun(tool, hum, pos)
    local o = origin(tool, pos)
    local list = Cfg.UseTemplate and A.Templates[tool.Name]
    if list and #list > 0 then
        for _, tpl in ipairs(list) do
            pcall(function()
                send(tpl.remote, tpl.method, patch(A.clone(tpl.args), tool, hum, pos, o))
            end)
        end
        return
    end
    local ev = weaponEvent()
    if not ev then return end
    pcall(function() ev:FireServer(A.buildPayload(tool, hum, pos, o)) end)
end

local remoteCache = setmetatable({}, {__mode = "k"})

local function meleeRemotes(tool)
    local c = remoteCache[tool]
    if c and os.clock() - c.t < 5 then return c.list end
    local list = {}
    local controller = tool:FindFirstChild("MeleeController") or tool:FindFirstChild("phantomController ") or tool:FindFirstChild("phantomController")
    if controller then
        for _, v in ipairs(controller:GetDescendants()) do
            if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") then list[#list + 1] = v end
        end
    end
    for _, v in ipairs(tool:GetDescendants()) do
        if (v:IsA("RemoteEvent") or v:IsA("RemoteFunction")) and not table.find(list, v) then list[#list + 1] = v end
    end
    remoteCache[tool] = {t = os.clock(), list = list}
    return list
end

function A.fireMelee(tool, model, hum, part)
    for _, rem in ipairs(meleeRemotes(tool)) do
        pcall(function()
            if rem:IsA("RemoteEvent") then
                rem:FireServer(hum)
                rem:FireServer(part)
                rem:FireServer(model)
                rem:FireServer({Hit = part, Humanoid = hum, Position = part.Position})
            else
                rem:InvokeServer(hum)
                rem:InvokeServer(part)
            end
        end)
    end
    local ev = weaponEvent()
    if ev then
        pcall(function()
            ev:FireServer({RealTool = tool, Tool = tool, HumanoidTables = {{THumanoid = hum, HeadHits = 0, BodyHits = 1}}, LaserProperties = {}})
        end)
    end
end

local function flat(a, b)
    local dx, dz = a.X - b.X, a.Z - b.Z
    return math.sqrt(dx * dx + dz * dz)
end

function A.cands(tool, gun, o, range, weaponRange, headshot)
    local limit = range > 0 and range or math.huge
    if gun and weaponRange then
        local r = tool:GetAttribute("Range")
        if type(r) == "number" and r > 0 then limit = math.min(limit, r) end
    end
    local cands = {}
    for _, model in ipairs(MR.Targets.list()) do
        local hum = MR.Targets.humanoid(model)
        local part = MR.Targets.aim(model, headshot)
        if hum and part and hum.Health > 0 then
            local d = flat(part.Position, o)
            if d <= limit then cands[#cands + 1] = {model = model, hum = hum, part = part, d = d} end
        end
    end
    table.sort(cands, function(a, b) return a.d < b.d end)
    return cands
end

local lastShot = setmetatable({}, {__mode = "k"})

function A.pick(tool, gun, o)
    local cands = A.cands(tool, gun, o, Cfg.Range, Cfg.WeaponRange, Cfg.Headshot)
    if gun and Cfg.LOS then
        local pool, tests = {}, 0
        for _, c in ipairs(cands) do
            tests = tests + 1
            if tests > 12 then break end
            if MR.Rays.clear(o, c.part.Position) then pool[#pool + 1] = c end
        end
        cands = pool
    end
    if #cands == 0 then return nil end
    local best = cands[1]
    if Cfg.Spread then
        local bt = math.huge
        for _, c in ipairs(cands) do
            local t = lastShot[c.model] or 0
            if t < bt then
                best, bt = c, t
            end
        end
    end
    lastShot[best.model] = os.clock()
    return best
end

local fireCount, lastCheck, curRate = 0, os.clock(), Cfg.Rate

MR.loop(1, function()
    if Cfg.AutoRate and Cfg.Enabled then
        local now = os.clock()
        local cps = fireCount / math.max(now - lastCheck, 0.001)
        fireCount = 0
        lastCheck = now
        if cps > 25 then
            curRate = math.min(curRate + 0.01, Cfg.MaxRate)
        elseif cps < 12 then
            curRate = math.max(curRate - 0.005, Cfg.MinRate)
        end
    else
        curRate = Cfg.Rate
    end
end, "aura-rate")

MR.loop(function()
    if not Cfg.Enabled then return 0.1 end
    return math.max(curRate, Cfg.MinRate)
end, function()
    if not Cfg.Enabled then return end
    local hum, char = MR.humanoid()
    if not hum then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then return end
    local gun = isGun(tool)
    local root = MR.rootOf(char)
    local o = gun and origin(tool, root and root.Position or Vector3.zero) or (root and root.Position or Vector3.zero)
    local t = A.pick(tool, gun, o)
    if not t then return end
    if gun then
        A.fireGun(tool, t.hum, t.part.Position)
    else
        A.fireMelee(tool, t.model, t.hum, t.part)
    end
    fireCount = fireCount + 1
end, "aura")

local SC = MR.Cfg.Silent

local beamQueue = {}
local beamFolder = MR.new("Folder", {Name = "MonkeyBeams"}, workspace)
MR.J:add(beamFolder)

local function drawBeam(o, pos, color)
    local len = (pos - o).Magnitude
    if len < 0.5 then return end
    local p = MR.new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = color, Transparency = 0.1, Size = Vector3.new(0.14, 0.14, len), CFrame = CFrame.lookAt(o, pos) * CFrame.new(0, 0, -len / 2)}, beamFolder)
    S.TweenService:Create(p, TweenInfo.new(0.2, Enum.EasingStyle.Linear), {Transparency = 1}):Play()
    task.delay(0.22, function() p:Destroy() end)
end

MR.bind(S.RunService.RenderStepped, function()
    local n = #beamQueue
    if n == 0 then return end
    local q = beamQueue
    beamQueue = {}
    for i = 1, n do
        local b = q[i]
        drawBeam(b[1], b[2], b[3])
    end
end, "beams")

local lastReal = 0

local function LPchar()
    return MR.LP.Character
end

local function redirect(remote, ...)
    if remote ~= A.SilentRemote then return end
    lastReal = os.clock()
    local tgt = A.SilentTarget
    if not tgt then return end
    local a = ...
    if type(a) ~= "table" or a.RealTool ~= A.SilentTool then return end
    local ht, lps = a.HumanoidTables, a.LaserProperties
    if type(ht) ~= "table" or type(lps) ~= "table" then return end
    local hum, part = tgt.hum, tgt.part
    if hum.Health <= 0 or not part.Parent then return end
    local entry = ht[1]
    if type(entry) ~= "table" then
        entry = {}
        ht[1] = entry
    end
    entry.THumanoid = hum
    entry.HeadHits = SC.Headshot and 1 or 0
    entry.BodyHits = SC.Headshot and 0 or 1
    local pos = part.Position
    for _, lp in ipairs(lps) do
        if type(lp) == "table" and typeof(lp[4]) == "CFrame" then
            local o = lp[4].Position
            local dir = aimDir(o, pos)
            lp[3] = dir
            lp[4] = CFrame.new(o, o + dir)
            lp[5] = pos
            if SC.Tracer and #beamQueue < 30 then
                beamQueue[#beamQueue + 1] = {o, pos, typeof(lp[2]) == "BrickColor" and lp[2].Color or Color3.fromRGB(0, 255, 255)}
            end
        end
    end
end

function A.setSilent(on)
    if on then
        if not A.install() then return false end
        A.SilentFn = redirect
    else
        A.SilentFn = nil
        A.SilentTarget = nil
    end
    return true
end

local held

local function release()
    local t = held
    held = nil
    if t then pcall(function() t:Deactivate() end) end
end

MR.loop(0.05, function()
    if not SC.Enabled then
        A.SilentTarget = nil
        if held then release() end
        return
    end
    local hum, char = MR.humanoid()
    local tool = char and char:FindFirstChildOfClass("Tool")
    if not tool or not isGun(tool) then
        A.SilentTarget = nil
        A.SilentTool = nil
        if held then release() end
        return
    end
    local root = MR.rootOf(char)
    local o = origin(tool, root and root.Position or Vector3.zero)
    local cands = A.cands(tool, true, o, SC.Range, true, SC.Headshot)
    local t = cands[1]
    if SC.Priority == 2 then
        local tests = 0
        for _, c in ipairs(cands) do
            if MR.Targets.isBossTarget(c.model) then
                tests = tests + 1
                if tests > 4 then break end
                if MR.Rays.clear(o, c.part.Position) then
                    t = c
                    break
                end
            end
        end
    end
    A.SilentRemote = weaponEvent()
    A.SilentTool = tool
    A.SilentTarget = t
    if SC.AutoShoot and t then
        if held ~= tool then
            release()
            held = tool
            pcall(function() tool:Activate() end)
        end
    elseif held then
        release()
    end
end, "silent-aim")

MR.loop(0.05, function()
    if not SC.Enabled or not SC.AutoShoot then return end
    local t = A.SilentTarget
    local tool = A.SilentTool
    if not t or not tool or tool.Parent ~= LPchar() then return end
    if os.clock() - lastReal < 0.35 then return end
    if t.hum.Health <= 0 or not t.part.Parent then return end
    A.fireGun(tool, t.hum, t.part.Position)
    if SC.Tracer and #beamQueue < 30 then
        beamQueue[#beamQueue + 1] = {origin(tool, t.part.Position), t.part.Position, Color3.fromRGB(0, 255, 255)}
    end
end, "silent-fire")

table.insert(MR.Hooks, function()
    A.SilentFn = nil
    A.SilentTarget = nil
    release()
end)

A.onCapture = function(tool, tpl)
    local a1 = tpl.args[1]
    local ours
    local realHum = type(a1) == "table" and type(a1.HumanoidTables) == "table" and type(a1.HumanoidTables[1]) == "table" and a1.HumanoidTables[1].THumanoid
    local lp = type(a1) == "table" and type(a1.LaserProperties) == "table" and a1.LaserProperties[1]
    local pos = type(lp) == "table" and typeof(lp[5]) == "Vector3" and lp[5] or Vector3.zero
    local o = origin(tool, pos)
    ours = A.buildPayload(tool, realHum, pos, o)
    local out = {}
    A.diff({ours}, {a1}, tool.Name .. " " .. tpl.path, out, 0)
    A.Diffs = out
    if MR.Notify then
        MR.Notify("Aura", "captured " .. tool.Name .. " (" .. #out .. " diffs)", false, 2.5)
    end
end

function A.setLearn(on)
    Cfg.Learn = on
    if on then
        if not A.install() then
            Cfg.Learn = false
            A.Capturing = false
            return false
        end
        A.Capturing = true
    else
        A.Capturing = false
    end
    return true
end

table.insert(MR.Hooks, function() A.Capturing = false end)

return "e04"
