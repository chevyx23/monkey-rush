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

A.Stats = {shots = 0, damage = 0, since = os.clock(), stop = nil}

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

function A.pick(tool, gun, o, count)
    local limit = Cfg.Range > 0 and Cfg.Range or math.huge
    if gun and Cfg.WeaponRange then
        local r = tool:GetAttribute("Range")
        if type(r) == "number" and r > 0 then limit = math.min(limit, r) end
    end
    local cands = {}
    for _, model in ipairs(MR.Targets.list()) do
        local hum = MR.Targets.humanoid(model)
        local part = MR.Targets.aim(model, Cfg.Headshot)
        if hum and part and hum.Health > 0 then
            local d = (part.Position - o).Magnitude
            if d <= limit then cands[#cands + 1] = {model = model, hum = hum, part = part, d = d} end
        end
    end
    table.sort(cands, function(a, b) return a.d < b.d end)
    local out = {}
    local needLos = gun and Cfg.LOS
    local tests = 0
    for _, c in ipairs(cands) do
        if #out >= count then break end
        if needLos then
            tests = tests + 1
            if tests > 12 then break end
            if MR.Rays.clear(o, c.part.Position) then out[#out + 1] = c end
        else
            out[#out + 1] = c
        end
    end
    return out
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
    local list = A.pick(tool, gun, o, math.max(1, math.floor(Cfg.Targets)))
    for _, t in ipairs(list) do
        if gun then
            A.fireGun(tool, t.hum, t.part.Position)
        else
            A.fireMelee(tool, t.model, t.hum, t.part)
        end
    end
    fireCount = fireCount + #list
    A.Stats.shots = A.Stats.shots + #list
end, "aura")

local seenHp = setmetatable({}, {__mode = "k"})
local statsWasOn = false

MR.loop(0.2, function()
    local st = A.Stats
    if Cfg.Enabled and not statsWasOn then
        st.shots, st.damage, st.since, st.stop = 0, 0, os.clock(), nil
        statsWasOn = true
    elseif not Cfg.Enabled and statsWasOn then
        st.stop = os.clock()
        statsWasOn = false
    end
    if not Cfg.Enabled then return end
    for _, model in ipairs(MR.Targets.list()) do
        local hum = MR.Targets.humanoid(model)
        if hum then
            local hp = hum.Health
            local prev = seenHp[hum]
            if prev and hp < prev then st.damage = st.damage + (prev - hp) end
            seenHp[hum] = hp
        end
    end
end, "aura-stats")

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

function A.dump()
    local text = A.report()
    local where = {}
    if MR.Caps.clipboard then
        if pcall(setclipboard, text) then where[#where + 1] = "clipboard" end
    end
    if MR.Caps.writefile then
        if pcall(writefile, "MonkeyRush_diag.txt", text) then where[#where + 1] = "MonkeyRush_diag.txt" end
    end
    if #where == 0 then
        print(text)
        where[1] = "console"
    end
    return table.concat(where, " + ")
end

table.insert(MR.Hooks, function() A.Capturing = false end)

return "e04"
