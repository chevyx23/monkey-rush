local function fail(msg)
    warn("[MonkeyRush] " .. msg)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {Title = "Monkey Rush", Text = msg, Duration = 8})
    end)
end
repeat task.wait() until game:IsLoaded()
local order = {}
local SRC = {}
order[#order + 1] = 'e00'
SRC['e00'] = [=====[local MR = ...
local S = {}
for _, n in ipairs({"Players", "ReplicatedStorage", "UserInputService", "RunService", "TweenService", "CollectionService", "Lighting", "TextService"}) do
    S[n] = game:GetService(n)
end
MR.S = S
MR.LP = S.Players.LocalPlayer
MR.Version = "2.0.0"
MR.Alive = true
MR.Errors = {}
MR.ErrorCount = 0
MR.ErrorKinds = 0
MR.Caps = {
    hookmeta = type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" and type(checkcaller) == "function",
    setnc = type(setnamecallmethod) == "function",
    writefile = type(writefile) == "function",
    clipboard = type(setclipboard) == "function"
}
MR.Cfg = {
    Debug = false,
    Aura = {Enabled = false, Rate = 0.04, MinRate = 0.02, MaxRate = 0.12, AutoRate = true, Headshot = true, Range = 0, WeaponRange = true, LOS = false, Spread = true, UseTemplate = true, Learn = false},
    Visual = {ESP = false, Tracers = false, NameTags = false},
    Speed = {Enabled = false, Value = 50, Range = 3},
    Fly = {Enabled = false, Speed = 50},
    NoClip = {Enabled = false}
}

local J = {items = {}}
MR.J = J
function J:add(x)
    self.items[#self.items + 1] = x
    return x
end
function J:clean()
    local items = self.items
    self.items = {}
    for i = #items, 1, -1 do
        local x = items[i]
        pcall(function()
            local t = typeof(x)
            if t == "RBXScriptConnection" then
                x:Disconnect()
            elseif t == "Instance" then
                x:Destroy()
            elseif t == "function" then
                x()
            elseif t == "table" then
                if x.Destroy then x:Destroy() elseif x.Remove then x:Remove() end
            end
        end)
    end
end

function MR.log(tag, err)
    MR.ErrorCount = MR.ErrorCount + 1
    local key = tostring(tag) .. ": " .. tostring(err)
    local e = MR.Errors[key]
    if e then
        e.n = e.n + 1
    elseif MR.ErrorKinds < 200 then
        MR.ErrorKinds = MR.ErrorKinds + 1
        MR.Errors[key] = {n = 1, t = os.time()}
        if MR.Cfg.Debug then print("[MonkeyRush] " .. key) end
    end
end

local guiHome
function MR.guiParent()
    if guiHome then return guiHome end
    if type(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and typeof(h) == "Instance" then
            guiHome = h
            return h
        end
    end
    local ok, cg = pcall(function()
        local c = game:GetService("CoreGui")
        local f = Instance.new("Folder")
        f.Parent = c
        f:Destroy()
        return c
    end)
    guiHome = ok and cg or LP:WaitForChild("PlayerGui")
    return guiHome
end

function MR.new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

function MR.bind(signal, fn, name)
    local c = signal:Connect(function(...)
        local ok, err = pcall(fn, ...)
        if not ok then MR.log(name or "event", err) end
    end)
    J:add(c)
    return c
end

function MR.loop(interval, fn, name)
    local th = task.spawn(function()
        while MR.Alive do
            local ok, err = pcall(fn)
            if not ok then MR.log(name or "loop", err) end
            local w = interval
            if type(interval) == "function" then
                local ok2, r = pcall(interval)
                w = ok2 and r or 0.1
            end
            task.wait(w)
        end
    end)
    J:add(function() pcall(task.cancel, th) end)
    return th
end

function MR.humanoid()
    local c = MR.LP.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if h and h.Health > 0 then return h, c end
end

function MR.rootOf(char)
    return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso"))
end

local prev = getgenv().MonkeyRush
if prev and prev ~= MR and type(prev.Unload) == "function" then
    pcall(prev.Unload)
end
getgenv().MonkeyRush = MR

MR.Hooks = {}
function MR.Unload()
    if not MR.Alive then return end
    MR.Alive = false
    for _, fn in ipairs(MR.Hooks) do pcall(fn) end
    J:clean()
    if getgenv().MonkeyRush == MR then getgenv().MonkeyRush = nil end
end

return "e00"
]=====]
order[#order + 1] = 'e01'
SRC['e01'] = [=====[local MR = ...
local S = MR.S

local T = {}
MR.Targets = T

local cache, stamp = {}, 0

local function aliveHumanoid(model)
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health > 0 then return hum end
end

local nameBoss = setmetatable({}, {__mode = "k"})

local function isBoss(model)
    if model:GetAttribute("Boss") == true or model:GetAttribute("$Boss") == true then return true end
    local c = nameBoss[model]
    if c == nil then
        local n = string.lower(model.Name)
        c = string.find(n, "boss", 1, true) ~= nil or string.find(n, "phantom", 1, true) ~= nil or string.find(n, "slime", 1, true) ~= nil or string.find(n, "king", 1, true) ~= nil
        nameBoss[model] = c
    end
    return c
end

function T.isNamedBoss(model)
    local n = model.Name
    return n == "Slime Zombie" or n == "Zombie King" or n == "Super Phantom"
end

local function isEnemy(model)
    if not model:IsA("Model") then return false end
    if S.Players:GetPlayerFromCharacter(model) then return false end
    if not aliveHumanoid(model) then return false end
    if S.CollectionService:HasTag(model, "Zombie") then return true end
    return isBoss(model)
end

function T.list()
    local now = os.clock()
    if now - stamp < 0.12 then return cache end
    stamp = now
    local out, seen = {}, {}
    local zs = workspace:FindFirstChild("Zombie Storage")
    if zs then
        for _, z in ipairs(zs:GetChildren()) do
            if not seen[z] and isEnemy(z) then
                seen[z] = true
                out[#out + 1] = z
            end
        end
    end
    for _, c in ipairs(workspace:GetChildren()) do
        if not seen[c] and isEnemy(c) then
            seen[c] = true
            out[#out + 1] = c
        end
    end
    cache = out
    return out
end

function T.humanoid(model)
    return model:FindFirstChildOfClass("Humanoid")
end

function T.root(model)
    return model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso") or model.PrimaryPart
end

function T.aim(model, headshot)
    if headshot then
        local head = model:FindFirstChild("Head")
        if head and head:IsA("BasePart") then return head end
    end
    return T.root(model)
end

local R = {}
MR.Rays = R

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = true
params.RespectCanCollide = true
local pStamp = 0

local function refresh()
    local now = os.clock()
    if now - pStamp < 0.12 then return end
    pStamp = now
    local f = {}
    for _, p in ipairs(S.Players:GetPlayers()) do
        if p.Character then f[#f + 1] = p.Character end
    end
    for _, m in ipairs(T.list()) do f[#f + 1] = m end
    params.FilterDescendantsInstances = f
end

function R.cast(origin, vec)
    refresh()
    return workspace:Raycast(origin, vec, params)
end

function R.clear(a, b)
    return R.cast(a, b - a) == nil
end

return "e01"
]=====]
order[#order + 1] = 'e03'
SRC['e03'] = [=====[local MR = ...
local LP = MR.LP

local A = {Templates = {}, Order = {}, Calls = {}, Diffs = {}, Capturing = false}
MR.Aura = A

local function clone(v, seen)
    if type(v) ~= "table" then return v end
    seen = seen or {}
    if seen[v] then return seen[v] end
    local c = {}
    seen[v] = c
    for k, x in pairs(v) do c[clone(k, seen)] = clone(x, seen) end
    local mt = getmetatable(v)
    if mt then setmetatable(c, mt) end
    return c
end
A.clone = clone

local function pathOf(inst)
    local ok, p = pcall(function() return inst:GetFullName() end)
    return ok and p or tostring(inst)
end

local function serialize(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t == "string" then return string.format("%q", v) end
    if t == "number" or t == "boolean" or t == "nil" then return tostring(v) end
    if t == "Instance" then return "Instance<" .. v.ClassName .. ">(" .. pathOf(v) .. ")" end
    if t == "table" then
        if depth > 5 then return "{...}" end
        local parts = {}
        local n = 0
        for k, x in pairs(v) do
            n = n + 1
            if n > 40 then parts[#parts + 1] = "..." break end
            parts[#parts + 1] = "[" .. serialize(k, depth + 1) .. "]=" .. serialize(x, depth + 1)
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    return t .. "(" .. tostring(v) .. ")"
end
A.serialize = serialize

local function diff(ours, real, path, out, depth)
    if depth > 6 or #out >= 40 then return end
    local to, tr = typeof(ours), typeof(real)
    if to ~= tr then
        out[#out + 1] = path .. ": ours is " .. to .. ", real is " .. tr
        return
    end
    if to == "table" then
        for k, v in pairs(real) do
            if ours[k] == nil then
                out[#out + 1] = path .. "[" .. tostring(k) .. "]: missing in ours, real is " .. typeof(v)
            else
                diff(ours[k], v, path .. "[" .. tostring(k) .. "]", out, depth + 1)
            end
        end
        for k in pairs(ours) do
            if real[k] == nil then out[#out + 1] = path .. "[" .. tostring(k) .. "]: extra in ours" end
        end
    end
end
A.diff = diff

local function shotLike(args)
    for i = 1, args.n do
        local a = args[i]
        if type(a) == "table" and (a.HumanoidTables ~= nil or a.LaserProperties ~= nil) then return true end
    end
    return false
end

local function refsTool(args, tool)
    for i = 1, args.n do
        local a = args[i]
        if a == tool then return true end
        if type(a) == "table" and (a.Tool == tool or a.RealTool == tool) then return true end
    end
    return false
end

local busy = false

local function record(remote, method, ...)
    local args = table.pack(...)
    local tool = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
    local shots = shotLike(args)
    local entry = {t = os.clock(), path = pathOf(remote), method = method, shot = shots, tool = tool and tool.Name or "none", args = serialize(args, 0)}
    A.Calls[#A.Calls + 1] = entry
    if #A.Calls > 60 then table.remove(A.Calls, 1) end
    if tool and shots and refsTool(args, tool) then
        local list = A.Templates[tool.Name]
        if not list then
            list = {}
            A.Templates[tool.Name] = list
        end
        local tpl
        for _, t in ipairs(list) do
            if t.remote == remote then tpl = t break end
        end
        if not tpl then
            tpl = {remote = remote, method = method}
            list[#list + 1] = tpl
        end
        tpl.args = clone(args)
        tpl.path = entry.path
        tpl.originOffset = nil
        local handle = tool:FindFirstChild("Handle")
        local a1 = args[1]
        local lp = type(a1) == "table" and type(a1.LaserProperties) == "table" and a1.LaserProperties[1]
        if handle and type(lp) == "table" and typeof(lp[4]) == "CFrame" then
            tpl.originOffset = handle.CFrame:PointToObjectSpace(lp[4].Position)
        end
        if A.onCapture then A.onCapture(tool, tpl) end
    end
end

local hooked = false
local old

function A.install()
    if hooked then return true end
    if not MR.Caps.hookmeta then return false end
    local function handler(self, ...)
        if A.Capturing and MR.Alive and not busy then
            local m = getnamecallmethod()
            if (m == "FireServer" or m == "InvokeServer") and typeof(self) == "Instance" and not checkcaller() then
                busy = true
                local ok, err = pcall(record, self, m, ...)
                busy = false
                if not ok then MR.log("capture", err) end
                if MR.Caps.setnc then pcall(setnamecallmethod, m) end
            end
        end
        return old(self, ...)
    end
    local ok = pcall(function()
        old = hookmetamethod(game, "__namecall", type(newcclosure) == "function" and newcclosure(handler) or handler)
    end)
    hooked = ok and old ~= nil
    return hooked
end

return "e03"
]=====]
order[#order + 1] = 'e04'
SRC['e04'] = [=====[local MR = ...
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
]=====]
order[#order + 1] = 'e05'
SRC['e05'] = [=====[local MR = ...
local S, LP = MR.S, MR.LP
local Speed, Fly, NoClip = MR.Cfg.Speed, MR.Cfg.Fly, MR.Cfg.NoClip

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
]=====]
order[#order + 1] = 'e05b'
SRC['e05b'] = [=====[local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg
local L = S.Lighting

Cfg.InfJump = {Enabled = false}
Cfg.HighJump = {Enabled = false, Value = 100}
Cfg.Fullbright = {Enabled = false}
Cfg.Time = {Enabled = false, Value = 14}
Cfg.Gravity = {Enabled = false, Value = 60}
Cfg.FOV = {Enabled = false, Value = 90}
Cfg.AntiAFK = {Enabled = false}

MR.bind(S.UserInputService.JumpRequest, function()
    if not Cfg.InfJump.Enabled then return end
    local hum = MR.humanoid()
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end, "infjump")

local jumpSaved

local function jumpRestore()
    if jumpSaved and jumpSaved.hum.Parent then
        jumpSaved.hum.JumpPower = jumpSaved.power
        jumpSaved.hum.JumpHeight = jumpSaved.height
    end
    jumpSaved = nil
end

MR.loop(0.1, function()
    local hum = MR.humanoid()
    if not Cfg.HighJump.Enabled or not hum then
        if jumpSaved then jumpRestore() end
        return
    end
    if jumpSaved and jumpSaved.hum ~= hum then jumpSaved = nil end
    if not jumpSaved then
        jumpSaved = {hum = hum, power = hum.JumpPower, height = hum.JumpHeight}
    end
    local v = Cfg.HighJump.Value
    if hum.UseJumpPower then
        if hum.JumpPower ~= v then hum.JumpPower = v end
    else
        local h = v * v / (2 * workspace.Gravity)
        if hum.JumpHeight ~= h then hum.JumpHeight = h end
    end
end, "highjump")

local lightSaved, fbOn, timeOn = nil, false, false

local function saveLight()
    lightSaved = {Brightness = L.Brightness, ClockTime = L.ClockTime, FogEnd = L.FogEnd, GlobalShadows = L.GlobalShadows, Ambient = L.Ambient, OutdoorAmbient = L.OutdoorAmbient}
end

local function restoreProps()
    if not lightSaved then return end
    L.Brightness = lightSaved.Brightness
    L.FogEnd = lightSaved.FogEnd
    L.GlobalShadows = lightSaved.GlobalShadows
    L.Ambient = lightSaved.Ambient
    L.OutdoorAmbient = lightSaved.OutdoorAmbient
end

MR.loop(0.25, function()
    local fb, tm = Cfg.Fullbright.Enabled, Cfg.Time.Enabled
    if (fb or tm) and not lightSaved then saveLight() end
    if fb then
        L.Brightness = 2
        L.FogEnd = 1000000
        L.GlobalShadows = false
        L.Ambient = Color3.fromRGB(178, 178, 178)
        L.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        fbOn = true
    elseif fbOn then
        restoreProps()
        fbOn = false
    end
    if tm then
        L.ClockTime = Cfg.Time.Value
        timeOn = true
    elseif timeOn then
        if lightSaved then L.ClockTime = lightSaved.ClockTime end
        timeOn = false
    end
    if not fbOn and not timeOn then lightSaved = nil end
end, "light")

local gravSaved

MR.loop(0.25, function()
    if Cfg.Gravity.Enabled then
        if not gravSaved then gravSaved = workspace.Gravity end
        if workspace.Gravity ~= Cfg.Gravity.Value then workspace.Gravity = Cfg.Gravity.Value end
    elseif gravSaved then
        workspace.Gravity = gravSaved
        gravSaved = nil
    end
end, "gravity")

local fovSaved

MR.bind(S.RunService.RenderStepped, function()
    local cam = workspace.CurrentCamera
    if not cam then return end
    if Cfg.FOV.Enabled then
        if not fovSaved then fovSaved = cam.FieldOfView end
        if cam.FieldOfView ~= Cfg.FOV.Value then cam.FieldOfView = Cfg.FOV.Value end
    elseif fovSaved then
        cam.FieldOfView = fovSaved
        fovSaved = nil
    end
end, "fov")

local okVU, VU = pcall(function() return game:GetService("VirtualUser") end)
if okVU and VU then
    MR.bind(LP.Idled, function()
        if not Cfg.AntiAFK.Enabled then return end
        VU:CaptureController()
        VU:ClickButton2(Vector2.new())
    end, "antiafk")
end

table.insert(MR.Hooks, function()
    restoreProps()
    if timeOn and lightSaved then L.ClockTime = lightSaved.ClockTime end
    if gravSaved then workspace.Gravity = gravSaved end
    jumpRestore()
    local cam = workspace.CurrentCamera
    if fovSaved and cam then cam.FieldOfView = fovSaved end
end)

return "e05b"
]=====]
order[#order + 1] = 'e05c'
SRC['e05c'] = [=====[local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg
local TS = S.TweenService

Cfg.Cape = {Enabled = false, Color = 1, Length = 4}
Cfg.Trail = {Enabled = false, Color = 11, Life = 8}
Cfg.JumpFx = {Enabled = false, Color = 1}
Cfg.Headless = {Enabled = false}
Cfg.Skin = {Enabled = false, Preset = 1}
Cfg.Anim = {Enabled = false, Pack = 1}

local PAL = {
    {"Purple", Color3.fromRGB(129, 0, 255)},
    {"Red", Color3.fromRGB(255, 40, 40)},
    {"Orange", Color3.fromRGB(255, 140, 20)},
    {"Yellow", Color3.fromRGB(255, 230, 40)},
    {"Green", Color3.fromRGB(50, 255, 90)},
    {"Cyan", Color3.fromRGB(0, 230, 255)},
    {"Blue", Color3.fromRGB(40, 90, 255)},
    {"Pink", Color3.fromRGB(255, 80, 200)},
    {"White", Color3.fromRGB(255, 255, 255)},
    {"Black", Color3.fromRGB(15, 15, 15)},
    {"Rainbow", nil}
}
MR.PaletteCount = #PAL

function MR.palette(i)
    local p = PAL[i] or PAL[1]
    if p[2] then return p[2] end
    return Color3.fromHSV((os.clock() * 0.25) % 1, 0.9, 1)
end

function MR.paletteName(i)
    return (PAL[i] or PAL[1])[1]
end

local fxFolder = MR.new("Folder", {Name = "MonkeyFx"}, workspace)
MR.J:add(fxFolder)

local function torsoOf(char)
    return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
end

local cape = {}

local function killCape()
    if cape.part then pcall(function() cape.part:Destroy() end) end
    cape = {}
end

MR.loop(0.25, function()
    local c = Cfg.Cape
    local hum, char = MR.humanoid()
    if not c.Enabled or not char then
        if cape.part then killCape() end
        return
    end
    local torso = torsoOf(char)
    if not torso then return end
    if cape.part and (not cape.part.Parent or cape.torso ~= torso or cape.len ~= c.Length) then killCape() end
    if not cape.part then
        local p = MR.new("Part", {Name = "MonkeyCape", Size = Vector3.new(torso.Size.X * 0.95, c.Length, 0.12), CanCollide = false, CanQuery = false, CanTouch = false, Massless = true, Material = Enum.Material.SmoothPlastic}, char)
        local m = MR.new("Motor6D", {Name = "MonkeyCapeMotor", Part0 = torso, Part1 = p, C1 = CFrame.new(0, c.Length / 2, 0)}, p)
        cape = {part = p, motor = m, torso = torso, len = c.Length}
    end
    cape.part.Color = MR.palette(c.Color)
end, "cape")

MR.bind(S.RunService.RenderStepped, function()
    local m = cape.motor
    if not m or not m.Parent then return end
    local torso = cape.torso
    local v = torso.AssemblyLinearVelocity
    local flat = Vector3.new(v.X, 0, v.Z)
    local fwd = flat:Dot(torso.CFrame.LookVector)
    local sway = math.sin(os.clock() * 5) * 3 * math.clamp(flat.Magnitude / 16, 0, 1)
    local angle = 6 + math.clamp(fwd * 1.6, 0, 65) + math.clamp(-v.Y * 0.6, 0, 40) + sway
    m.C0 = CFrame.new(0, torso.Size.Y / 2 - 0.1, torso.Size.Z / 2 + 0.1) * CFrame.Angles(-math.rad(angle), 0, 0)
end, "cape-swing")

local trail = {}

local function killTrail()
    for _, o in ipairs({trail.trail, trail.a0, trail.a1}) do
        if o then pcall(function() o:Destroy() end) end
    end
    trail = {}
end

local function trailColor(i)
    if i == MR.PaletteCount then
        local pts = {}
        for k = 0, 6 do
            pts[#pts + 1] = ColorSequenceKeypoint.new(k / 6, Color3.fromHSV(k / 7, 0.9, 1))
        end
        return ColorSequence.new(pts)
    end
    local col = MR.palette(i)
    return ColorSequence.new(col, col:Lerp(Color3.new(0, 0, 0), 0.4))
end

MR.loop(0.25, function()
    local c = Cfg.Trail
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not c.Enabled or not root then
        if trail.trail then killTrail() end
        return
    end
    if trail.trail and (not trail.trail.Parent or trail.root ~= root) then killTrail() end
    if not trail.trail then
        local a0 = MR.new("Attachment", {Name = "MonkeyTrail0", Position = Vector3.new(0, 0.9, 0)}, root)
        local a1 = MR.new("Attachment", {Name = "MonkeyTrail1", Position = Vector3.new(0, -0.9, 0)}, root)
        local tr = MR.new("Trail", {Attachment0 = a0, Attachment1 = a1, LightEmission = 1, MinLength = 0.05, FaceCamera = true, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})}, root)
        trail = {trail = tr, a0 = a0, a1 = a1, root = root, color = nil}
    end
    trail.trail.Lifetime = c.Life / 10
    if trail.color ~= c.Color then
        trail.color = c.Color
        trail.trail.Color = trailColor(c.Color)
    end
end, "trail")

local function ring(pos, color, size, delay)
    task.delay(delay, function()
        if not MR.Alive then return end
        local p = MR.new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = color, Transparency = 0.15, Size = Vector3.new(0.25, 1, 1), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)}, fxFolder)
        TS:Create(p, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(0.25, size, size), Transparency = 1}):Play()
        task.delay(0.6, function() p:Destroy() end)
    end)
end

local function jumpEffect(hum)
    local root = hum.RootPart
    if not root then return end
    local drop = hum.RigType == Enum.HumanoidRigType.R6 and 3 or (hum.HipHeight + root.Size.Y / 2)
    local pos = root.Position - Vector3.new(0, drop - 0.1, 0)
    local col = MR.palette(Cfg.JumpFx.Color)
    ring(pos, col, 16, 0)
    ring(pos, col, 10, 0.08)
    ring(pos, col, 5, 0.16)
end

local jumpHum, jumpConn

MR.loop(0.5, function()
    local hum = MR.humanoid()
    if hum == jumpHum then return end
    if jumpConn then
        jumpConn:Disconnect()
        jumpConn = nil
    end
    jumpHum = hum
    if hum then
        jumpConn = hum.StateChanged:Connect(function(_, new)
            if new == Enum.HumanoidStateType.Jumping and Cfg.JumpFx.Enabled then
                local ok, err = pcall(jumpEffect, hum)
                if not ok then MR.log("jumpfx", err) end
            end
        end)
        MR.J:add(jumpConn)
    end
end, "jumpfx")

local hidden = {}
local headAtt = {HatAttachment = true, HairAttachment = true, FaceFrontAttachment = true, FaceCenterAttachment = true}

local function hide(inst, prop)
    if hidden[inst] == nil then hidden[inst] = inst[prop] end
    inst[prop] = 1
end

local function unhide()
    for inst, v in pairs(hidden) do
        if inst.Parent then inst.Transparency = v end
        hidden[inst] = nil
    end
end

MR.loop(0.25, function()
    local hum, char = MR.humanoid()
    if not Cfg.Headless.Enabled or not char then
        if next(hidden) then unhide() end
        return
    end
    local head = char:FindFirstChild("Head")
    if head then
        hide(head, "Transparency")
        for _, d in ipairs(head:GetChildren()) do
            if d:IsA("Decal") then hide(d, "Transparency") end
        end
    end
    for _, a in ipairs(char:GetChildren()) do
        if a:IsA("Accessory") then
            local h = a:FindFirstChild("Handle")
            if h then
                for _, at in ipairs(h:GetChildren()) do
                    if at:IsA("Attachment") and headAtt[at.Name] then
                        hide(h, "Transparency")
                        break
                    end
                end
            end
        end
    end
end, "headless")

local SKINS = {
    {"Purple", Color3.fromRGB(129, 0, 255), Enum.Material.Neon},
    {"Gold", Color3.fromRGB(255, 200, 40), Enum.Material.Metal},
    {"Ice", Color3.fromRGB(150, 220, 255), Enum.Material.Ice},
    {"Lava", Color3.fromRGB(255, 80, 0), Enum.Material.Neon},
    {"Slime", Color3.fromRGB(80, 255, 80), Enum.Material.Neon},
    {"Void", Color3.fromRGB(10, 0, 20), Enum.Material.SmoothPlastic},
    {"Ghost", Color3.fromRGB(255, 255, 255), Enum.Material.ForceField},
    {"Glass", Color3.fromRGB(180, 230, 255), Enum.Material.Glass},
    {"Rainbow", nil, Enum.Material.Neon}
}
MR.SkinCount = #SKINS

function MR.skinName(i)
    return (SKINS[i] or SKINS[1])[1]
end

local skinSaved = {}
local clothSaved = {}

local function skinRestore()
    for p, s in pairs(skinSaved) do
        if p.Parent then
            p.Color = s[1]
            p.Material = s[2]
        end
        skinSaved[p] = nil
    end
    for o, s in pairs(clothSaved) do
        if o.Parent then
            if o:IsA("Shirt") then o.ShirtTemplate = s elseif o:IsA("Pants") then o.PantsTemplate = s else o.Graphic = s end
        end
        clothSaved[o] = nil
    end
end

MR.loop(0.2, function()
    local hum, char = MR.humanoid()
    if not Cfg.Skin.Enabled or not char then
        if next(skinSaved) or next(clothSaved) then skinRestore() end
        return
    end
    local def = SKINS[Cfg.Skin.Preset] or SKINS[1]
    local n = 0
    for _, p in ipairs(char:GetChildren()) do
        if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Name ~= "MonkeyCape" then
            n = n + 1
            if not skinSaved[p] then skinSaved[p] = {p.Color, p.Material} end
            p.Material = def[3]
            p.Color = def[2] or Color3.fromHSV(((os.clock() * 0.3) + n * 0.09) % 1, 0.85, 1)
        elseif p:IsA("Shirt") or p:IsA("Pants") or p:IsA("ShirtGraphic") then
            if clothSaved[p] == nil then
                clothSaved[p] = p:IsA("Shirt") and p.ShirtTemplate or p:IsA("Pants") and p.PantsTemplate or p.Graphic
            end
            if p:IsA("Shirt") then p.ShirtTemplate = "" elseif p:IsA("Pants") then p.PantsTemplate = "" else p.Graphic = "" end
        end
    end
end, "skin")

local PACKS = {
    {"Levitation", idle = {616006778, 616008087}, walk = 616013216, run = 616010382, jump = 616008936, fall = 616005863, climb = 616003713},
    {"Ninja", idle = {656117400, 656118341}, walk = 656121766, run = 656118852, jump = 656117878, fall = 656115606, climb = 656114359},
    {"Zombie", idle = {616158929, 616160636}, walk = 616168032, run = 616163682, jump = 616161997, fall = 616157476, climb = 616156119},
    {"Robot", idle = {616088211, 616089559}, walk = 616095330, run = 616091570, jump = 616090535, fall = 616087089, climb = 616086039},
    {"Stylish", idle = {616136790, 616138447}, walk = 616146177, run = 616140816, jump = 616139451, fall = 616134815, climb = 616133594},
    {"Superhero", idle = {616111295, 616113536}, walk = 616122287, run = 616117076, jump = 616115533, fall = 616108001, climb = 616104706},
    {"Vampire", idle = {1083445855, 1083450166}, walk = 1083473930, run = 1083462077, jump = 1083455352, fall = 1083443587, climb = 1083439238},
    {"Werewolf", idle = {1083195517, 1083214717}, walk = 1083178339, run = 1083216690, jump = 1083218792, fall = 1083189019, climb = 1083182000},
    {"Mage", idle = {707742142, 707855907}, walk = 707897309, run = 707861613, jump = 707853694, fall = 707829716, climb = 707826056},
    {"Pirate", idle = {750781874, 750782770}, walk = 750785693, run = 750783738, jump = 750782230, fall = 750780242, climb = 750779899},
    {"Toy", idle = {782841498, 782845736}, walk = 782843345, run = 782842708, jump = 782847020, fall = 782846423, climb = 782843869},
    {"Cartoony", idle = {742637544, 742638445}, walk = 742640026, run = 742638842, jump = 742637942, fall = 742637151, climb = 742636889},
    {"Astronaut", idle = {891621366, 891633237}, walk = 891636393, run = 891636393, jump = 891627522, fall = 891617961, climb = 891609353},
    {"Bubbly", idle = {910004836, 910009958}, walk = 910034870, run = 910025107, jump = 910016857, fall = 910001910, climb = 909997997},
    {"Elder", idle = {845397899, 845400520}, walk = 845403856, run = 845386501, jump = 845398858, fall = 845396048, climb = 845392038},
    {"Knight", idle = {657595757, 657568135}, walk = 657552124, run = 657564596, jump = 658409194, fall = 657600338, climb = 658360781}
}
MR.PackCount = #PACKS

function MR.packName(i)
    return (PACKS[i] or PACKS[1])[1]
end

local animSaved = {}
local animApplied = setmetatable({}, {__mode = "k"})

local function animSlot(animate, folder, name)
    local f = animate:FindFirstChild(folder)
    return f and f:FindFirstChild(name)
end

local function animSet(animate, pack)
    local list = {
        {animSlot(animate, "idle", "Animation1"), pack.idle[1]},
        {animSlot(animate, "idle", "Animation2"), pack.idle[2]},
        {animSlot(animate, "walk", "WalkAnim"), pack.walk},
        {animSlot(animate, "run", "RunAnim"), pack.run},
        {animSlot(animate, "jump", "JumpAnim"), pack.jump},
        {animSlot(animate, "fall", "FallAnim"), pack.fall},
        {animSlot(animate, "climb", "ClimbAnim"), pack.climb}
    }
    local n = 0
    for _, e in ipairs(list) do
        local obj, id = e[1], e[2]
        if obj and obj:IsA("Animation") then
            if animSaved[obj] == nil then animSaved[obj] = obj.AnimationId end
            obj.AnimationId = "rbxassetid://" .. id
            n = n + 1
        end
    end
    return n
end

local function animRestart(hum, animate)
    for _, t in ipairs(hum:GetPlayingAnimationTracks()) do t:Stop(0) end
    animate.Disabled = true
    task.wait()
    animate.Disabled = false
end

local function animRestore()
    local animate
    for obj, id in pairs(animSaved) do
        if obj.Parent then
            obj.AnimationId = id
            animate = animate or obj:FindFirstAncestor("Animate")
        end
        animSaved[obj] = nil
    end
    local hum = MR.humanoid()
    if hum and animate and animate:IsA("LocalScript") then pcall(animRestart, hum, animate) end
end

local warned = false

local function animApply()
    local hum, char = MR.humanoid()
    local animate = char and char:FindFirstChild("Animate")
    if not hum or not animate then return end
    if hum.RigType ~= Enum.HumanoidRigType.R15 then
        if not warned and MR.Notify then
            warned = true
            MR.Notify("Animations", "needs an R15 character", "alert")
        end
        return
    end
    local pack = PACKS[Cfg.Anim.Pack] or PACKS[1]
    local n = animSet(animate, pack)
    animApplied[animate] = Cfg.Anim.Pack
    if n == 0 then
        if not warned and MR.Notify then
            warned = true
            MR.Notify("Animations", "this game has no standard Animate script", "alert")
        end
        return
    end
    if animate:IsA("LocalScript") then pcall(animRestart, hum, animate) end
end

MR.loop(0.5, function()
    local hum, char = MR.humanoid()
    local animate = char and char:FindFirstChild("Animate")
    if not Cfg.Anim.Enabled then
        if next(animSaved) then animRestore() end
        if animate then animApplied[animate] = nil end
        warned = false
        return
    end
    if animate and animApplied[animate] ~= Cfg.Anim.Pack then animApply() end
end, "anim")

table.insert(MR.Hooks, function()
    killCape()
    killTrail()
    unhide()
    skinRestore()
    local hum, char = MR.humanoid()
    local animate = char and char:FindFirstChild("Animate")
    for obj, id in pairs(animSaved) do
        if obj.Parent then obj.AnimationId = id end
    end
    if hum and animate and animate:IsA("LocalScript") and next(animSaved) then
        task.spawn(function() pcall(animRestart, hum, animate) end)
    end
end)

return "e05c"
]=====]
order[#order + 1] = 'e05d'
SRC['e05d'] = [=====[local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg
local L = S.Lighting

Cfg.Sky = {Enabled = false, Preset = 1}
Cfg.Music = {Enabled = false, Track = 1, Volume = 50, Loop = true, Sky = true, Lyrics = true}

local Sky = {users = {}}
MR.Sky = Sky

local saved
local cc, atm, atmCreated

local function claim()
    if saved then return end
    saved = {
        ClockTime = L.ClockTime,
        Ambient = L.Ambient,
        OutdoorAmbient = L.OutdoorAmbient,
        ColorShift_Top = L.ColorShift_Top,
        ColorShift_Bottom = L.ColorShift_Bottom
    }
    cc = MR.new("ColorCorrectionEffect", {Name = "MonkeyTint"}, L)
    atm = L:FindFirstChildOfClass("Atmosphere")
    if atm then
        atmCreated = false
        saved.atm = {Color = atm.Color, Decay = atm.Decay, Density = atm.Density, Haze = atm.Haze, Glare = atm.Glare}
    else
        atmCreated = true
        atm = MR.new("Atmosphere", {Name = "MonkeyAtmosphere", Density = 0.3, Haze = 1.2, Glare = 0.2, Offset = 0.25}, L)
    end
end

function Sky.set(owner, p)
    claim()
    Sky.users[owner] = true
    cc.TintColor = Color3.new(1, 1, 1):Lerp(p.tint, p.amount)
    atm.Color = p.atm
    atm.Decay = p.atm
    L.ColorShift_Top = p.atm:Lerp(Color3.new(0, 0, 0), 0.5)
    L.ColorShift_Bottom = p.atm:Lerp(Color3.new(0, 0, 0), 0.5)
    if p.ambient then
        L.Ambient = p.ambient
        L.OutdoorAmbient = p.ambient
    end
    if p.clock and not Cfg.Time.Enabled then L.ClockTime = p.clock end
end

function Sky.release(owner)
    Sky.users[owner] = nil
    if next(Sky.users) or not saved then return end
    for k, v in pairs(saved) do
        if k ~= "atm" then L[k] = v end
    end
    if cc then cc:Destroy() end
    if atmCreated then
        if atm then atm:Destroy() end
    elseif atm and saved.atm then
        for k, v in pairs(saved.atm) do atm[k] = v end
    end
    cc, atm, saved = nil, nil, nil
end

local SKIES = {
    {"Sunset", Color3.fromRGB(255, 160, 110), 0.35, Color3.fromRGB(255, 140, 90), 17.8, Color3.fromRGB(120, 80, 70)},
    {"Night", Color3.fromRGB(90, 110, 200), 0.45, Color3.fromRGB(40, 50, 110), 0, Color3.fromRGB(40, 45, 80)},
    {"Purple", Color3.fromRGB(170, 90, 255), 0.45, Color3.fromRGB(140, 70, 220), nil, nil},
    {"Pink", Color3.fromRGB(255, 120, 200), 0.4, Color3.fromRGB(255, 110, 190), nil, nil},
    {"Ocean", Color3.fromRGB(80, 190, 255), 0.4, Color3.fromRGB(70, 170, 230), nil, nil},
    {"Void", Color3.fromRGB(30, 0, 50), 0.6, Color3.fromRGB(10, 0, 25), 0, Color3.fromRGB(20, 0, 35)},
    {"Rainbow", nil, 0.4, nil, nil, nil}
}
MR.SkyCount = #SKIES

function MR.skyName(i)
    return (SKIES[i] or SKIES[1])[1]
end

local music = {sound = nil, lyrics = {}, idx = 1, files = {}, names = {}, level = 0}
MR.Music = music

local function can()
    return type(listfiles) == "function" and type(getcustomasset) == "function" and type(isfile) == "function" and type(readfile) == "function"
end

local DIR = "MonkeyRush/music"

function music.scan()
    music.files, music.names = {}, {}
    if not can() then return false end
    if type(makefolder) == "function" then
        pcall(makefolder, "MonkeyRush")
        pcall(makefolder, DIR)
    end
    local ok, list = pcall(listfiles, DIR)
    if not ok or type(list) ~= "table" then return false end
    table.sort(list)
    for _, p in ipairs(list) do
        local low = string.lower(p)
        local ext = string.sub(low, -4)
        if ext == ".mp3" or ext == ".ogg" or ext == ".wav" then
            music.files[#music.files + 1] = p
            music.names[#music.names + 1] = string.match(p, "([^/\\]+)%.%w+$") or p
        end
    end
    return true
end

function MR.trackName(i)
    return music.names[i] or "none found"
end

local function parseLrc(text)
    local out = {}
    for line in string.gmatch(text, "[^\r\n]+") do
        local stamps, rest = {}, line
        while true do
            local mm, ss, tail = string.match(rest, "^%s*%[(%d+):(%d+%.?%d*)%](.*)$")
            if not mm then break end
            stamps[#stamps + 1] = tonumber(mm) * 60 + tonumber(ss)
            rest = tail
        end
        if #stamps > 0 then
            rest = string.gsub(rest, "<%d+:%d+%.?%d*>", "")
            rest = string.match(rest, "^%s*(.-)%s*$")
            for _, t in ipairs(stamps) do out[#out + 1] = {t = t, text = rest} end
        end
    end
    table.sort(out, function(a, b) return a.t < b.t end)
    return out
end

local gui = MR.new("ScreenGui", {Name = "MonkeyLyrics", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 150, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false}, MR.guiParent())
MR.J:add(gui)
local box = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 80), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.93, 0), BackgroundTransparency = 1}, gui)
local cur = MR.new("TextLabel", {Size = UDim2.new(1, -40, 0, 40), Position = UDim2.fromOffset(20, 0), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 26, TextStrokeTransparency = 0.3, TextWrapped = true}, box)
local nxt = MR.new("TextLabel", {Size = UDim2.new(1, -40, 0, 30), Position = UDim2.fromOffset(20, 44), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.fromRGB(200, 200, 200), Font = Enum.Font.Gotham, TextSize = 18, TextStrokeTransparency = 0.6, TextWrapped = true}, box)

function music.stop()
    if music.sound then
        pcall(function() music.sound:Stop() end)
        pcall(function() music.sound:Destroy() end)
        music.sound = nil
    end
    music.lyrics = {}
    music.idx = 1
    gui.Enabled = false
    Sky.release("music")
end

function music.play(i)
    music.stop()
    local path = music.files[i]
    if not path then
        MR.Notify("Music", "no mp3 in MonkeyRush/music", "alert")
        return false
    end
    local ok, asset = pcall(getcustomasset, path)
    if not ok or type(asset) ~= "string" or asset == "" then
        MR.Notify("Music", "this executor can't load that file", "alert")
        return false
    end
    local snd = MR.new("Sound", {Name = "MonkeyMusic", SoundId = asset, Volume = Cfg.Music.Volume / 50, Looped = Cfg.Music.Loop}, game:GetService("SoundService"))
    music.sound = snd
    snd:Play()
    local lrc = string.sub(path, 1, -5) .. ".lrc"
    local okF, has = pcall(isfile, lrc)
    if okF and has then
        local okR, body = pcall(readfile, lrc)
        if okR and type(body) == "string" then music.lyrics = parseLrc(body) end
    end
    music.idx = 1
    task.delay(6, function()
        if music.sound == snd and not snd.IsLoaded then
            MR.Notify("Music", "file did not load", "alert")
        end
    end)
    return true
end

MR.bind(S.RunService.RenderStepped, function()
    local snd = music.sound
    local mc = Cfg.Music
    if not snd or not snd.Parent then
        gui.Enabled = false
        return
    end
    snd.Volume = mc.Volume / 50
    snd.Looped = mc.Loop
    local lyr = music.lyrics
    if mc.Lyrics and #lyr > 0 then
        gui.Enabled = true
        local pos = snd.TimePosition
        local i = music.idx
        if i > #lyr or lyr[i].t > pos then i = 1 end
        while i < #lyr and lyr[i + 1].t <= pos do i = i + 1 end
        music.idx = i
        local line = lyr[i]
        if line.t <= pos then
            cur.Text = line.text
            nxt.Text = lyr[i + 1] and lyr[i + 1].text or ""
        else
            cur.Text = ""
            nxt.Text = line.text
        end
    else
        gui.Enabled = false
    end
    if mc.Sky then
        local target = math.clamp(snd.PlaybackLoudness / 400, 0, 1)
        music.level = music.level + (target - music.level) * 0.25
        local hue = (os.clock() * 0.06 + music.level * 0.1) % 1
        Sky.set("music", {tint = Color3.fromHSV(hue, 0.8, 1), amount = 0.25 + 0.5 * music.level, atm = Color3.fromHSV(hue, 0.7, 1)})
    else
        Sky.release("music")
    end
end, "music")

MR.bind(S.RunService.RenderStepped, function()
    local c = Cfg.Sky
    if not c.Enabled then
        if Sky.users.sky then Sky.release("sky") end
        return
    end
    if Sky.users.music and music.sound and Cfg.Music.Sky then return end
    local def = SKIES[c.Preset] or SKIES[1]
    if def[2] then
        Sky.set("sky", {tint = def[2], amount = def[3], atm = def[4], clock = def[5], ambient = def[6]})
    else
        local col = Color3.fromHSV((os.clock() * 0.05) % 1, 0.7, 1)
        Sky.set("sky", {tint = col, amount = def[3], atm = col})
    end
end, "sky")

music.scan()

table.insert(MR.Hooks, function()
    music.stop()
    Sky.users = {}
    Sky.release("sky")
end)

return "e05d"
]=====]
order[#order + 1] = 'e05e'
SRC['e05e'] = [=====[local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg
local L = S.Lighting
local TS = S.TweenService
local RS = S.RunService

Cfg.AutoEquip = {Enabled = false}
Cfg.CamLock = {Enabled = false, Smooth = 35, Range = 0}
Cfg.FaceTarget = {Enabled = false}
Cfg.Breadcrumbs = {Enabled = false, Color = 1, Life = 8}
Cfg.BoxESP = {Enabled = false}
Cfg.DmgNumbers = {Enabled = false}
Cfg.BHop = {Enabled = false}
Cfg.Spin = {Enabled = false, Speed = 10}
Cfg.SlowFall = {Enabled = false, Speed = 20}
Cfg.NoFog = {Enabled = false}
Cfg.NoShadows = {Enabled = false}
Cfg.Brightness = {Enabled = false, Value = 3}
Cfg.NoEffects = {Enabled = false}
Cfg.Stats = {Enabled = false}
Cfg.Zoom = {Enabled = false}
Cfg.FpsUnlock = {Enabled = false}
Cfg.Glow = {Enabled = false, Color = 1}
Cfg.Sparkles = {Enabled = false, Color = 1}

local fx = workspace:FindFirstChild("MonkeyFx")
if not fx then
    fx = MR.new("Folder", {Name = "MonkeyFx"}, workspace)
    MR.J:add(fx)
end

local function nearest(root, range, needSight)
    local best, bd = nil, math.huge
    local sorted = {}
    for _, m in ipairs(MR.Targets.list()) do
        local hum = MR.Targets.humanoid(m)
        local part = MR.Targets.aim(m, true)
        if hum and part and hum.Health > 0 then
            local d = (part.Position - root.Position).Magnitude
            if range <= 0 or d <= range then sorted[#sorted + 1] = {part = part, d = d} end
        end
    end
    table.sort(sorted, function(a, b) return a.d < b.d end)
    local tests = 0
    for _, c in ipairs(sorted) do
        if not needSight then return c.part end
        tests = tests + 1
        if tests > 4 then break end
        if MR.Rays.clear(workspace.CurrentCamera.CFrame.Position, c.part.Position) then return c.part end
    end
    return best
end

MR.loop(0.5, function()
    if not Cfg.AutoEquip.Enabled then return end
    local hum, char = MR.humanoid()
    if not hum or char:FindFirstChildOfClass("Tool") then return end
    local bp = LP:FindFirstChildOfClass("Backpack")
    if not bp then return end
    local pick
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") then
            pick = pick or t
            if MR.Aura.isGun and MR.Aura.isGun(t) then
                pick = t
                break
            end
        end
    end
    if pick then hum:EquipTool(pick) end
end, "autoequip")

RS:BindToRenderStep("MonkeyCamLock", Enum.RenderPriority.Camera.Value + 1, function()
    if not MR.Alive or not Cfg.CamLock.Enabled then return end
    local hum, char = MR.humanoid()
    local root = hum and MR.rootOf(char)
    local cam = workspace.CurrentCamera
    if not root or not cam then return end
    local part = nearest(root, Cfg.CamLock.Range, true)
    if not part then return end
    local want = CFrame.lookAt(cam.CFrame.Position, part.Position)
    cam.CFrame = cam.CFrame:Lerp(want, math.clamp(Cfg.CamLock.Smooth / 100, 0.05, 1))
end)
MR.J:add(function() pcall(function() RS:UnbindFromRenderStep("MonkeyCamLock") end) end)

MR.bind(RS.Heartbeat, function(dt)
    local hum, char = MR.humanoid()
    local root = hum and MR.rootOf(char)
    if not root then return end
    if Cfg.FaceTarget.Enabled then
        local part = nearest(root, 0, false)
        if part then
            local p = part.Position
            root.CFrame = CFrame.lookAt(root.Position, Vector3.new(p.X, root.Position.Y, p.Z))
        end
    end
    if Cfg.Spin.Enabled then
        root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(Cfg.Spin.Speed * 36 * dt), 0)
    end
    if Cfg.SlowFall.Enabled then
        local v = root.AssemblyLinearVelocity
        if v.Y < -Cfg.SlowFall.Speed then
            root.AssemblyLinearVelocity = Vector3.new(v.X, -Cfg.SlowFall.Speed, v.Z)
        end
    end
end, "movefx")

MR.loop(0.05, function()
    if not Cfg.BHop.Enabled then return end
    local hum = MR.humanoid()
    if hum and hum.MoveDirection.Magnitude > 0 and hum.FloorMaterial ~= Enum.Material.Air then
        hum.Jump = true
    end
end, "bhop")

local crumbs = {}
local lastCrumb

MR.loop(0.1, function()
    local c = Cfg.Breadcrumbs
    if not c.Enabled then
        if #crumbs > 0 then
            for _, p in ipairs(crumbs) do pcall(function() p:Destroy() end) end
            crumbs = {}
        end
        lastCrumb = nil
        return
    end
    local hum, char = MR.humanoid()
    local root = hum and MR.rootOf(char)
    if not root then return end
    local drop = hum.RigType == Enum.HumanoidRigType.R6 and 2.6 or (hum.HipHeight + root.Size.Y / 2 - 0.2)
    local pos = root.Position - Vector3.new(0, drop, 0)
    if lastCrumb and (pos - lastCrumb).Magnitude < 2.5 then return end
    lastCrumb = pos
    local p = MR.new("Part", {Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = MR.palette(c.Color), Transparency = 0.1, Position = pos}, fx)
    crumbs[#crumbs + 1] = p
    TS:Create(p, TweenInfo.new(c.Life, Enum.EasingStyle.Linear), {Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2)}):Play()
    task.delay(c.Life + 0.1, function()
        local i = table.find(crumbs, p)
        if i then table.remove(crumbs, i) end
        p:Destroy()
    end)
    while #crumbs > 150 do
        local old = table.remove(crumbs, 1)
        old:Destroy()
    end
end, "breadcrumbs")

local boxes = setmetatable({}, {__mode = "k"})

local function clearBoxes()
    for m, b in pairs(boxes) do
        pcall(function() b:Destroy() end)
        boxes[m] = nil
    end
end

MR.loop(0.25, function()
    if not Cfg.BoxESP.Enabled then
        if next(boxes) then clearBoxes() end
        return
    end
    local n = 0
    for _, m in ipairs(MR.Targets.list()) do
        n = n + 1
        if n > 60 then break end
        local b = boxes[m]
        if not b or not b.Parent then
            local root = MR.Targets.root(m)
            if root then
                boxes[m] = MR.new("BoxHandleAdornment", {Adornee = root, Size = m:GetExtentsSize(), AlwaysOnTop = true, ZIndex = 1, Transparency = 0.65, Color3 = MR.Targets.isNamedBoss(m) and Color3.fromRGB(180, 60, 255) or Color3.fromRGB(255, 60, 60)}, m)
            end
        end
    end
end, "boxesp")

local lastHp = setmetatable({}, {__mode = "k"})
local active = 0

local function abbr(n)
    if n >= 1e6 then return string.format("%.1fM", n / 1e6) end
    if n >= 1e3 then return string.format("%.1fK", n / 1e3) end
    return tostring(math.floor(n))
end

local function popup(part, amount)
    if active >= 25 then return end
    active = active + 1
    local bb = MR.new("BillboardGui", {Size = UDim2.fromOffset(100, 30), StudsOffset = Vector3.new(math.random(-10, 10) / 10, 2, 0), AlwaysOnTop = true, Adornee = part}, part)
    local lbl = MR.new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = abbr(amount), TextColor3 = Color3.fromRGB(255, 220, 80), Font = Enum.Font.GothamBold, TextSize = 20, TextStrokeTransparency = 0.3}, bb)
    TS:Create(bb, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {StudsOffset = bb.StudsOffset + Vector3.new(0, 3, 0)}):Play()
    TS:Create(lbl, TweenInfo.new(0.8, Enum.EasingStyle.Linear), {TextTransparency = 1, TextStrokeTransparency = 1}):Play()
    task.delay(0.85, function()
        active = active - 1
        bb:Destroy()
    end)
end

MR.loop(0.1, function()
    if not Cfg.DmgNumbers.Enabled then return end
    for _, m in ipairs(MR.Targets.list()) do
        local hum = MR.Targets.humanoid(m)
        local part = MR.Targets.root(m)
        if hum and part then
            local hp = hum.Health
            local prev = lastHp[hum]
            if prev and hp < prev then popup(part, prev - hp) end
            lastHp[hum] = hp
        end
    end
end, "dmgnumbers")

local saved = {}

local function keep(key, getter)
    if saved[key] == nil then saved[key] = getter() end
end

local fxState = setmetatable({}, {__mode = "k"})

MR.loop(0.25, function()
    local atm = L:FindFirstChildOfClass("Atmosphere")
    if Cfg.NoFog.Enabled then
        keep("FogEnd", function() return L.FogEnd end)
        keep("FogStart", function() return L.FogStart end)
        L.FogEnd = 1000000
        L.FogStart = 999999
        if atm and atm.Name ~= "MonkeyAtmosphere" then
            keep("atmDensity", function() return atm.Density end)
            keep("atmHaze", function() return atm.Haze end)
            atm.Density = 0
            atm.Haze = 0
        end
    elseif saved.FogEnd ~= nil then
        L.FogEnd = saved.FogEnd
        L.FogStart = saved.FogStart
        if atm and saved.atmDensity ~= nil then
            atm.Density = saved.atmDensity
            atm.Haze = saved.atmHaze
        end
        saved.FogEnd, saved.FogStart, saved.atmDensity, saved.atmHaze = nil, nil, nil, nil
    end
    if Cfg.NoShadows.Enabled then
        keep("Shadows", function() return L.GlobalShadows end)
        L.GlobalShadows = false
    elseif saved.Shadows ~= nil then
        L.GlobalShadows = saved.Shadows
        saved.Shadows = nil
    end
    if Cfg.Brightness.Enabled then
        keep("Brightness", function() return L.Brightness end)
        L.Brightness = Cfg.Brightness.Value
    elseif saved.Brightness ~= nil then
        L.Brightness = saved.Brightness
        saved.Brightness = nil
    end
    if Cfg.NoEffects.Enabled then
        for _, e in ipairs(L:GetChildren()) do
            if e:IsA("PostEffect") and e.Name ~= "MonkeyTint" then
                if fxState[e] == nil then fxState[e] = e.Enabled end
                e.Enabled = false
            end
        end
    else
        for e, v in pairs(fxState) do
            if e.Parent then e.Enabled = v end
            fxState[e] = nil
        end
    end
end, "worldfx")

local statGui = MR.new("ScreenGui", {Name = "MonkeyStats", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 120, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false}, MR.guiParent())
MR.J:add(statGui)
local statLbl = MR.new("TextLabel", {Size = UDim2.fromOffset(220, 22), Position = UDim2.new(0, 10, 0.3, 0), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.4}, statGui)
local frames = 0

MR.bind(RS.RenderStepped, function() frames = frames + 1 end, "fps")

MR.loop(0.5, function()
    statGui.Enabled = Cfg.Stats.Enabled and MR.GuiReady == true
    if not Cfg.Stats.Enabled then return end
    local t0 = os.clock()
    local f0 = frames
    task.wait(0.5)
    local fps = (frames - f0) / math.max(os.clock() - t0, 0.001)
    local ping = 0
    pcall(function() ping = LP:GetNetworkPing() * 1000 end)
    statLbl.Text = string.format("FPS %d   PING %d ms   ZOMBIES %d", math.floor(fps + 0.5), math.floor(ping + 0.5), #MR.Targets.list())
end, "stats")

local zoomSaved
local fpsSaved

MR.loop(0.5, function()
    if Cfg.Zoom.Enabled then
        if not zoomSaved then zoomSaved = {LP.CameraMaxZoomDistance, LP.CameraMinZoomDistance} end
        LP.CameraMaxZoomDistance = 1000
        LP.CameraMinZoomDistance = 0.5
    elseif zoomSaved then
        LP.CameraMaxZoomDistance = zoomSaved[1]
        LP.CameraMinZoomDistance = zoomSaved[2]
        zoomSaved = nil
    end
    if type(setfpscap) == "function" then
        if Cfg.FpsUnlock.Enabled then
            if not fpsSaved then fpsSaved = true end
            pcall(setfpscap, 999)
        elseif fpsSaved then
            pcall(setfpscap, 60)
            fpsSaved = nil
        end
    end
end, "misc")

local glow, spark

local function killGlow()
    if glow then pcall(function() glow:Destroy() end) glow = nil end
end

local function killSpark()
    if spark then pcall(function() spark:Destroy() end) spark = nil end
end

MR.loop(0.25, function()
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if Cfg.Glow.Enabled and char then
        if glow and (not glow.Parent or glow.Adornee ~= char) then killGlow() end
        if not glow then
            glow = MR.new("Highlight", {Name = "MonkeyGlow", Adornee = char, FillTransparency = 0.6, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, char)
        end
        local col = MR.palette(Cfg.Glow.Color)
        glow.FillColor = col
        glow.OutlineColor = col
    else
        killGlow()
    end
    if Cfg.Sparkles.Enabled and root then
        if spark and (not spark.Parent or spark.Parent ~= root) then killSpark() end
        if not spark then
            spark = MR.new("ParticleEmitter", {Name = "MonkeySparkles", Rate = 25, Lifetime = NumberRange.new(0.8, 1.2), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(360, 360), LightEmission = 1, Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0)})}, root)
        end
        spark.Color = ColorSequence.new(MR.palette(Cfg.Sparkles.Color))
    else
        killSpark()
    end
end, "glowfx")

table.insert(MR.Hooks, function()
    for _, p in ipairs(crumbs) do pcall(function() p:Destroy() end) end
    clearBoxes()
    killGlow()
    killSpark()
    if saved.FogEnd ~= nil then
        L.FogEnd = saved.FogEnd
        L.FogStart = saved.FogStart
    end
    if saved.Shadows ~= nil then L.GlobalShadows = saved.Shadows end
    if saved.Brightness ~= nil then L.Brightness = saved.Brightness end
    for e, v in pairs(fxState) do
        if e.Parent then e.Enabled = v end
    end
    if zoomSaved then
        LP.CameraMaxZoomDistance = zoomSaved[1]
        LP.CameraMinZoomDistance = zoomSaved[2]
    end
    if fpsSaved and type(setfpscap) == "function" then pcall(setfpscap, 60) end
end)

return "e05e"
]=====]
order[#order + 1] = 'e06'
SRC['e06'] = [=====[local MR = ...
local S, LP = MR.S, MR.LP
local V = MR.Cfg.Visual

local highlights, tags, lines = {}, {}, {}
local tracerGui = MR.new("ScreenGui", {Name = "MonkeyTracers", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, MR.guiParent())
MR.J:add(tracerGui)

local palette = {
    ["Zombie King"] = {Color3.fromRGB(40, 180, 60), Color3.fromRGB(120, 70, 30)},
    ["Slime Zombie"] = {Color3.fromRGB(140, 40, 200), Color3.fromRGB(180, 80, 255)},
    ["Super Phantom"] = {Color3.fromRGB(20, 20, 20), Color3.fromRGB(180, 30, 30)}
}
local defaultPair = {Color3.fromRGB(255, 50, 50), Color3.fromRGB(255, 255, 255)}

local function colors(model)
    local p = palette[model.Name] or defaultPair
    return p[1], p[2]
end

local function drop(map, key)
    local o = map[key]
    if o then
        pcall(function() o:Destroy() end)
        map[key] = nil
    end
end

local function dropAll(map)
    for k in pairs(map) do drop(map, k) end
end

local function setLine(frame, a, b)
    local d = b - a
    local len = d.Magnitude
    frame.Size = UDim2.fromOffset(len, 1.5)
    frame.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
    frame.Rotation = math.deg(math.atan2(d.Y, d.X))
    frame.Visible = true
end

MR.bind(S.RunService.RenderStepped, function()
    if not V.ESP and not V.Tracers and not V.NameTags then
        if next(highlights) or next(tags) or next(lines) then
            dropAll(highlights)
            dropAll(tags)
            dropAll(lines)
        end
        return
    end
    local cam = workspace.CurrentCamera
    local vp = cam.ViewportSize
    local alive, bosses = {}, {}
    for _, model in ipairs(MR.Targets.list()) do
        alive[model] = true
        if V.ESP then
            local h = highlights[model]
            if not h or not h.Parent then
                local fill, outline = colors(model)
                h = MR.new("Highlight", {FillColor = fill, OutlineColor = outline, FillTransparency = 0.45, OutlineTransparency = 0, Adornee = model}, model)
                highlights[model] = h
            end
        else
            drop(highlights, model)
        end
        if MR.Targets.isNamedBoss(model) then
            bosses[model] = true
            local part = MR.Targets.root(model)
            if part then
                if V.Tracers then
                    local f = lines[model]
                    if not f then
                        f = MR.new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 60, 60), BackgroundTransparency = 0.2, BorderSizePixel = 0, Visible = false}, tracerGui)
                        lines[model] = f
                    end
                    local sp = cam:WorldToViewportPoint(part.Position)
                    if sp.Z > 0 then
                        setLine(f, Vector2.new(vp.X / 2, vp.Y / 2), Vector2.new(sp.X, sp.Y))
                    else
                        f.Visible = false
                    end
                else
                    drop(lines, model)
                end
                if V.NameTags then
                    if not tags[model] then
                        local bb = MR.new("BillboardGui", {Size = UDim2.fromOffset(100, 20), StudsOffset = Vector3.new(0, 3.2, 0), AlwaysOnTop = true, MaxDistance = 400, Adornee = part}, model)
                        MR.new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = model.Name, TextColor3 = Color3.fromRGB(255, 80, 80), Font = Enum.Font.GothamBold, TextSize = 12, TextStrokeTransparency = 0.5}, bb)
                        tags[model] = bb
                    end
                else
                    drop(tags, model)
                end
            end
        end
    end
    for model in pairs(highlights) do
        if not alive[model] or not model.Parent then drop(highlights, model) end
    end
    for model in pairs(lines) do
        if not bosses[model] or not model.Parent then drop(lines, model) end
    end
    for model in pairs(tags) do
        if not bosses[model] or not model.Parent then drop(tags, model) end
    end
end, "visuals")

table.insert(MR.Hooks, function()
    dropAll(highlights)
    dropAll(tags)
    dropAll(lines)
end)

return "e06"
]=====]
order[#order + 1] = 'e07'
SRC['e07'] = [=====[local MR = ...
local S, LP = MR.S, MR.LP
local TS = S.TweenService

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local C = {
    main = rgb(26, 25, 26),
    white = rgb(255, 255, 255),
    dim = rgb(214, 214, 214),
    hover = rgb(31, 30, 31),
    opt = rgb(21, 21, 21),
    track = rgb(35, 35, 35),
    knobOff = rgb(62, 62, 62),
    knobHover = rgb(120, 120, 120),
    dots = rgb(120, 120, 120),
    arrow = rgb(140, 140, 140),
    arrowHover = rgb(220, 220, 220),
    label = rgb(83, 83, 83),
    band = rgb(20, 20, 20),
    shade = rgb(10, 10, 10)
}

local UI = {C = C, themed = {}, roots = {}, scaleHooks = {}, windows = {}, rows = {}, mods = {}}
UI.font = Enum.Font.Arial
UI.semi = Enum.Font.ArialBold
UI.hue = (4 + 129 / 255) / 6
UI.touch = S.UserInputService.TouchEnabled
MR.UI = UI

C.accent = Color3.fromHSV(UI.hue, 1, 1)

local function autoScale()
    local cam = workspace.CurrentCamera
    local v = cam and cam.ViewportSize or Vector2.new(1920, 1080)
    if UI.touch then
        return math.clamp(math.floor(v.Y / 2340 * 20 + 0.5) / 20, 0.4, 0.8)
    end
    return math.max(v.X / 1920, 0.68)
end
UI.autoScale = autoScale
UI.auto = true
UI.scale = autoScale()

function UI.onTheme(fn)
    fn()
    UI.themed[#UI.themed + 1] = fn
    return function()
        local i = table.find(UI.themed, fn)
        if i then table.remove(UI.themed, i) end
    end
end

function UI.setHue(h)
    UI.hue = h
    C.accent = Color3.fromHSV(h, 1, 1)
    for _, fn in ipairs(UI.themed) do
        local ok, err = pcall(fn)
        if not ok then MR.log("theme", err) end
    end
end

function UI.root(gui)
    local scale = MR.new("UIScale", {Scale = UI.scale})
    local frame = MR.new("Frame", {Size = UDim2.fromScale(1 / UI.scale, 1 / UI.scale), BackgroundTransparency = 1, BorderSizePixel = 0}, gui)
    scale.Parent = frame
    UI.roots[#UI.roots + 1] = {frame = frame, scale = scale}
    return frame
end

function UI.setScale(s)
    s = math.clamp(s, 0.35, 1.5)
    UI.scale = s
    for _, r in ipairs(UI.roots) do
        r.scale.Scale = s
        r.frame.Size = UDim2.fromScale(1 / s, 1 / s)
    end
    for _, fn in ipairs(UI.scaleHooks) do pcall(fn) end
end

function UI.designHeight()
    local cam = workspace.CurrentCamera
    return (cam and cam.ViewportSize.Y or 400) / UI.scale
end

function UI.tween(o, info, props)
    if type(info) == "number" then info = TweenInfo.new(info, Enum.EasingStyle.Linear) end
    TS:Create(o, info, props):Play()
end
UI.fast = TweenInfo.new(0.16, Enum.EasingStyle.Linear)

function UI.isPointer(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function UI.textSize(text, size, font)
    local ok, v = pcall(function()
        return S.TextService:GetTextSize(text, size, font or UI.font, Vector2.new(10000, 10000))
    end)
    if ok and v then return v.X, v.Y end
    return #text * size * 0.55, size + 2
end

function UI.chevron(parent, w, h, rot, getColor, thick)
    thick = thick or 1.6
    local f = MR.new("Frame", {Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Rotation = rot or 0}, parent)
    local len = math.sqrt((w / 2) ^ 2 + h ^ 2)
    local ang = math.deg(math.atan2(h, w / 2))
    local a = MR.new("Frame", {Size = UDim2.fromOffset(len, thick), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w / 4, h / 2), Rotation = ang, BorderSizePixel = 0}, f)
    local b = MR.new("Frame", {Size = UDim2.fromOffset(len, thick), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w * 3 / 4, h / 2), Rotation = -ang, BorderSizePixel = 0}, f)
    local function paint()
        local c = getColor()
        a.BackgroundColor3 = c
        b.BackgroundColor3 = c
    end
    paint()
    return f, paint
end

function UI.dots(parent)
    local f = MR.new("Frame", {Size = UDim2.fromOffset(3, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1}, parent)
    local d = {}
    for i = 0, 2 do
        local dot = MR.new("Frame", {Size = UDim2.fromOffset(3, 3), Position = UDim2.fromOffset(0, i * 6.5), BorderSizePixel = 0}, f)
        MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, dot)
        d[#d + 1] = dot
    end
    return function(c)
        for _, x in ipairs(d) do x.BackgroundColor3 = c end
    end
end

function UI.cross(parent, size, color)
    local f = MR.new("Frame", {Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1}, parent)
    local len = size * 1.35
    for _, rot in ipairs({45, -45}) do
        MR.new("Frame", {Size = UDim2.fromOffset(len, 1.5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = rot, BackgroundColor3 = color, BorderSizePixel = 0}, f)
    end
    return f
end

function UI.ring(parent, size, thick, color)
    local f = MR.new("Frame", {Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1}, parent)
    MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, f)
    local st = MR.new("UIStroke", {Color = color, Thickness = thick}, f)
    return f, st
end

local notifGui = MR.new("ScreenGui", {Name = "MonkeyNotifs", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 200, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, MR.guiParent())
MR.J:add(notifGui)
local notifRoot = UI.root(notifGui)
local live = {}
local expo = TweenInfo.new(0.4, Enum.EasingStyle.Exponential)

local function restack()
    for i, n in ipairs(live) do
        UI.tween(n, expo, {Position = UDim2.new(1, 0, 1, -(29 + 78 * i))})
    end
end

function MR.Notify(title, text, kind, duration)
    if not MR.Alive then return end
    local ntype = kind == true and "alert" or (type(kind) == "string" and kind or "info")
    duration = duration or 3.5
    text = text or ""
    local plain = string.gsub(text, "<[^>]+>", "")
    local width = math.max(UI.textSize(plain, 14) + 80, 266)
    local i = #live + 1
    local card = MR.new("Frame", {Size = UDim2.fromOffset(width, 75), Position = UDim2.new(1, 0, 1, -(29 + 78 * i)), BackgroundColor3 = C.main, BorderSizePixel = 0, ZIndex = 5}, notifRoot)
    MR.new("UICorner", {CornerRadius = UDim.new(0, 6)}, card)
    MR.new("UIStroke", {Color = C.shade, Thickness = 1, Transparency = 0.4}, card)
    local tint = ntype == "alert" and rgb(250, 50, 56) or ntype == "warning" and rgb(236, 129, 43) or rgb(220, 220, 220)
    local ring = UI.ring(card, 26, 2, C.white)
    ring.Position = UDim2.fromOffset(12, 22)
    ring.ZIndex = 5
    MR.new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = ntype == "info" and "i" or "!", TextColor3 = C.white, Font = UI.semi, TextSize = 14, ZIndex = 5}, ring)
    MR.new("TextLabel", {Size = UDim2.new(1, -56, 0, 20), Position = UDim2.fromOffset(46, 16), BackgroundTransparency = 1, Text = title or "", TextColor3 = rgb(209, 209, 209), Font = UI.semi, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5}, card)
    MR.new("TextLabel", {Size = UDim2.new(1, -56, 0, 20), Position = UDim2.fromOffset(46, 43), BackgroundTransparency = 1, Text = text, RichText = true, TextColor3 = rgb(170, 170, 170), Font = UI.font, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5}, card)
    local bar = MR.new("Frame", {Size = UDim2.new(1, -13, 0, 2), Position = UDim2.new(0, 3, 1, -4), BackgroundColor3 = tint, BorderSizePixel = 0, ZIndex = 5}, card)
    live[#live + 1] = card
    UI.tween(card, expo, {AnchorPoint = Vector2.new(1, 0)})
    UI.tween(bar, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.fromOffset(0, 2)})
    task.delay(duration, function()
        UI.tween(card, expo, {AnchorPoint = Vector2.new(0, 0)})
        task.wait(0.25)
        local idx = table.find(live, card)
        if idx then table.remove(live, idx) end
        card:Destroy()
        restack()
    end)
end

return "e07"
]=====]
order[#order + 1] = 'e07b'
SRC['e07b'] = [=====[local MR = ...

local BASE = "https://raw.githubusercontent.com/chevyx23/monkey-rush/main/assets/"
local DIR = "MonkeyRush_assets"
local SIG = "\137PNG"

local Img = {Enabled = true, ids = {}, failed = {}, waiting = {}, slots = {}}
MR.Img = Img

function Img.supported()
    return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function" and type(getcustomasset) == "function" and type(makefolder) == "function" and type(isfolder) == "function"
end

local function fetchFile(name)
    local path = DIR .. "/" .. name .. ".png"
    local okFile, exists = pcall(isfile, path)
    if okFile and exists then
        local okRead, body = pcall(readfile, path)
        if okRead and type(body) == "string" and string.sub(body, 1, 4) == SIG then
            return path
        end
        if type(delfile) == "function" then pcall(delfile, path) end
    end
    local ok, body = pcall(game.HttpGet, game, BASE .. name .. ".png?t=" .. os.time())
    if not ok or type(body) ~= "string" or #body < 70 or string.sub(body, 1, 4) ~= SIG then return nil end
    if not pcall(writefile, path, body) then return nil end
    return path
end

function Img.fetch(name, cb)
    if Img.ids[name] then
        cb(Img.ids[name])
        return
    end
    if Img.failed[name] or not Img.supported() then return end
    local queue = Img.waiting[name]
    if queue then
        queue[#queue + 1] = cb
        return
    end
    Img.waiting[name] = {cb}
    task.spawn(function()
        local okDir, hasDir = pcall(isfolder, DIR)
        if not (okDir and hasDir) then pcall(makefolder, DIR) end
        local path = fetchFile(name)
        local id
        if path then
            local ok, res = pcall(getcustomasset, path)
            if ok and type(res) == "string" and res ~= "" then id = res end
        end
        local list = Img.waiting[name]
        Img.waiting[name] = nil
        if not id then
            Img.failed[name] = true
            return
        end
        Img.ids[name] = id
        if not MR.Alive then return end
        for _, f in ipairs(list) do pcall(f, id) end
    end)
end

function Img.slot(name, parent, props, hide)
    local p = {BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Visible = false}
    for k, v in pairs(props) do p[k] = v end
    local label = MR.new("ImageLabel", p, parent)
    local slot = {label = label, hide = hide or {}, loaded = false}
    function slot.apply()
        local on = slot.loaded and Img.Enabled
        label.Visible = on
        for _, o in ipairs(slot.hide) do o.Visible = not on end
    end
    Img.slots[#Img.slots + 1] = slot
    Img.fetch(name, function(id)
        if label.Parent then
            label.Image = id
            slot.loaded = true
            slot.apply()
        end
    end)
    return slot
end

function Img.setEnabled(v)
    Img.Enabled = v
    for _, s in ipairs(Img.slots) do pcall(s.apply) end
end

return "e07b"
]=====]
order[#order + 1] = 'e08'
SRC['e08'] = [=====[local MR = ...
local S = MR.S

local blur = MR.new("BlurEffect", {Size = 0}, S.Lighting)
MR.J:add(blur)
MR.Blur = blur
MR.GuiReady = true

return "e08"
]=====]
order[#order + 1] = 'e09'
SRC['e09'] = [=====[local MR = ...
local S, LP = MR.S, MR.LP
local UIS = S.UserInputService
local UI = MR.UI
local C = UI.C
local FONT, SEMI = UI.font, UI.semi
local WIDTH, HEAD, ROW, MAXH = 220, 41, 40, 601

UI.WIDTH, UI.ROW = WIDTH, ROW

local gui = MR.new("ScreenGui", {Name = "MonkeyRush", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false}, MR.guiParent())
MR.J:add(gui)
local click = UI.root(gui)
UI.gui, UI.click = gui, click

local drag = {active = nil}

MR.bind(UIS.InputChanged, function(input)
    local d = drag.active
    if d and input == d.input then
        local delta = (input.Position - d.start) / UI.scale
        d.win.Position = UDim2.fromOffset(d.pos.X.Offset + delta.X, d.pos.Y.Offset + delta.Y)
    end
end, "drag")

function UI.makeDraggable(win, handle)
    MR.bind(handle.InputBegan, function(input)
        if not UI.isPointer(input) then return end
        local d = {win = win, start = input.Position, pos = win.Position, input = nil}
        drag.active = d
        local ended
        ended = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                ended:Disconnect()
                if drag.active == d then drag.active = nil end
            end
        end)
    end, "drag")
    MR.bind(handle.InputChanged, function(input)
        local d = drag.active
        if d and d.win == win and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            d.input = input
        end
    end, "drag")
end

function UI.window(name, x, y)
    local win = MR.new("Frame", {Name = name, Size = UDim2.fromOffset(WIDTH, HEAD), Position = UDim2.fromOffset(x, y), BackgroundColor3 = C.main, BorderSizePixel = 0, Active = true, ClipsDescendants = true}, click)
    MR.new("UICorner", {CornerRadius = UDim.new(0, 5)}, win)
    MR.new("UIStroke", {Color = C.shade, Thickness = 1, Transparency = 0.45}, win)
    local header = MR.new("Frame", {Size = UDim2.new(1, 0, 0, HEAD), BackgroundTransparency = 1, Active = true}, win)
    MR.new("TextLabel", {Size = UDim2.new(1, -60, 1, 0), Position = UDim2.fromOffset(14, 0), BackgroundTransparency = 1, Text = name, TextColor3 = C.dim, Font = FONT, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left}, header)
    local arrowBtn = MR.new("TextButton", {Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -40, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, header)
    local arrowHover = false
    local arrow, paintArrow = UI.chevron(arrowBtn, 9, 4, 180, function() return arrowHover and C.arrowHover or C.arrow end)
    local children = MR.new("ScrollingFrame", {Position = UDim2.fromOffset(0, HEAD), Size = UDim2.new(1, 0, 1, -HEAD), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageTransparency = 0.75, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y}, win)
    local list = MR.new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}, children)
    local divider = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, HEAD - 1), BackgroundColor3 = C.white, BackgroundTransparency = 0.928, BorderSizePixel = 0, Visible = false}, win)

    local Win = {frame = win, children = children, expanded = true, order = 0, mods = {}}
    UI.windows[name] = Win

    local function layout()
        local content = list.AbsoluteContentSize.Y / UI.scale
        children.CanvasSize = UDim2.fromOffset(0, content)
        local cap = math.min(MAXH, UI.designHeight() - y - 8)
        local h = Win.expanded and math.min(HEAD + content, math.max(cap, HEAD + ROW)) or HEAD
        win.Size = UDim2.fromOffset(WIDTH, h)
        children.Visible = Win.expanded
        divider.Visible = Win.expanded and children.CanvasPosition.Y > 10
    end
    Win.layout = layout
    MR.bind(list:GetPropertyChangedSignal("AbsoluteContentSize"), layout, "layout")
    MR.bind(children:GetPropertyChangedSignal("CanvasPosition"), function()
        divider.Visible = Win.expanded and children.CanvasPosition.Y > 10
    end, "scroll")
    UI.scaleHooks[#UI.scaleHooks + 1] = layout

    function Win:expand()
        self.expanded = not self.expanded
        arrow.Rotation = self.expanded and 180 or 0
        layout()
    end
    MR.bind(arrowBtn.MouseButton1Click, function() Win:expand() end, "expand")
    MR.bind(arrowBtn.MouseButton2Click, function() Win:expand() end, "expand")
    MR.bind(arrowBtn.MouseEnter, function() arrowHover = true paintArrow() end)
    MR.bind(arrowBtn.MouseLeave, function() arrowHover = false paintArrow() end)
    UI.makeDraggable(win, header)

    local function nextOrder()
        Win.order = Win.order + 1
        return Win.order
    end

    function Win:sort()
        table.sort(self.mods, function(a, b) return a.name < b.name end)
        for i, m in ipairs(self.mods) do m.holder.LayoutOrder = i end
    end

    function Win:action(label, cb)
        local btn = MR.new("TextButton", {Size = UDim2.new(1, 0, 0, ROW), BackgroundColor3 = C.main, BorderSizePixel = 0, Text = label, TextColor3 = C.dim, Font = FONT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, LayoutOrder = nextOrder()}, children)
        MR.new("UIPadding", {PaddingLeft = UDim.new(0, 14)}, btn)
        MR.bind(btn.MouseButton1Click, cb, "action")
        MR.bind(btn.MouseEnter, function() btn.BackgroundColor3 = C.hover btn.TextColor3 = C.white end)
        MR.bind(btn.MouseLeave, function() btn.BackgroundColor3 = C.main btn.TextColor3 = C.dim end)
        UI.rows[#UI.rows + 1] = {holder = btn, name = string.lower(label)}
    end

    function Win:module(label, cb, noHud)
        local holder = MR.new("Frame", {Name = label, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder()}, children)
        MR.new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, holder)
        local row = MR.new("TextButton", {Size = UDim2.new(1, 0, 0, ROW), BackgroundColor3 = C.main, BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = 1}, holder)
        local text = MR.new("TextLabel", {Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(14, 0), BackgroundTransparency = 1, Text = label, TextColor3 = C.dim, Font = FONT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left}, row)
        local line = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = Color3.new(0.19, 0.19, 0.19), BackgroundTransparency = 0.52, BorderSizePixel = 0, Visible = false}, row)
        local dotsBtn = MR.new("TextButton", {Size = UDim2.fromOffset(25, ROW), Position = UDim2.new(1, -25, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false}, row)
        local dotHolder = MR.new("Frame", {Size = UDim2.fromOffset(3, 16), Position = UDim2.fromOffset(4, 12), BackgroundTransparency = 1}, dotsBtn)
        local setDots = UI.dots(dotHolder)
        local opts = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.opt, BorderSizePixel = 0, Visible = false, LayoutOrder = 2}, holder)
        MR.new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}, opts)
        UI.rows[#UI.rows + 1] = {holder = holder, name = string.lower(label)}
        Win.mods[#Win.mods + 1] = {name = label, holder = holder}

        local mod = {enabled = false, open = false, n = 0, body = children, label = label, win = name}
        UI.mods[#UI.mods + 1] = mod
        local hovered, dotsHover = false, false

        local function paint()
            if mod.enabled then
                row.BackgroundColor3 = C.accent
                text.TextColor3 = C.white
                setDots(dotsHover and C.dim or C.white)
            else
                local lit = hovered or mod.open
                row.BackgroundColor3 = lit and C.hover or C.main
                text.TextColor3 = lit and C.white or C.dim
                setDots(dotsHover and C.white or C.dots)
            end
            line.Visible = mod.enabled
        end
        UI.onTheme(paint)

        function mod.set(on, silent)
            on = on and true or false
            if mod.enabled == on then return end
            mod.enabled = on
            paint()
            if not noHud and UI.hudSet then UI.hudSet(label, on) end
            if cb then
                local ok, err = pcall(cb, on)
                if not ok then MR.log("module " .. label, err) end
            end
            if not silent and UI.toggleNotify then UI.toggleNotify(label, on) end
        end

        local function toggleOpen()
            if mod.n == 0 then return end
            mod.open = not mod.open
            opts.Visible = mod.open
            paint()
        end

        MR.bind(row.MouseButton1Click, function() mod.set(not mod.enabled) end, "module")
        MR.bind(row.MouseButton2Click, toggleOpen, "module")
        MR.bind(dotsBtn.MouseButton1Click, toggleOpen, "module")
        MR.bind(dotsBtn.MouseButton2Click, toggleOpen, "module")
        MR.bind(row.MouseEnter, function() hovered = true paint() end)
        MR.bind(row.MouseLeave, function() hovered = false paint() end)
        MR.bind(dotsBtn.MouseEnter, function() dotsHover = true paint() end)
        MR.bind(dotsBtn.MouseLeave, function() dotsHover = false paint() end)

        function mod.addOpt(h)
            mod.n = mod.n + 1
            dotsBtn.Visible = true
            h.LayoutOrder = mod.n
            h.Parent = opts
        end
        function mod:toggle(...) return UI.optToggle(self, ...) end
        function mod:slider(...) return UI.optSlider(self, ...) end
        function mod:button(...) return UI.optButton(self, ...) end

        return mod
    end

    return Win
end

return "e09"
]=====]
order[#order + 1] = 'e10'
SRC['e10'] = [=====[local MR = ...
local UIS = MR.S.UserInputService
local UI = MR.UI
local C = UI.C
local FONT = UI.font

function UI.optToggle(mod, name, default, ocb)
    local state = false
    local hovered = false
    local r = MR.new("TextButton", {Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.opt, BorderSizePixel = 0, AutoButtonColor = false, Text = name, TextColor3 = C.dim, Font = FONT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left}, nil)
    MR.new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, r)
    local holder = MR.new("Frame", {Size = UDim2.fromOffset(22, 12), Position = UDim2.new(1, -30, 0, 9), BackgroundColor3 = C.knobOff, BorderSizePixel = 0}, r)
    MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, holder)
    local knob = MR.new("Frame", {Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = C.main, BorderSizePixel = 0}, holder)
    MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, knob)
    local function show()
        UI.tween(holder, UI.fast, {BackgroundColor3 = state and C.accent or (hovered and C.knobHover or C.knobOff)})
        UI.tween(knob, UI.fast, {Position = UDim2.fromOffset(state and 12 or 2, 2)})
    end
    UI.onTheme(function() holder.BackgroundColor3 = state and C.accent or (hovered and C.knobHover or C.knobOff) end)
    local api = {}
    function api.get() return state end
    mod.opts = mod.opts or {}
    mod.opts[name] = api
    function api.set(v, silent)
        state = v and true or false
        show()
        if not silent and ocb then
            local ok, err = pcall(ocb, state)
            if not ok then MR.log("option " .. name, err) end
        end
    end
    MR.bind(r.MouseEnter, function() hovered = true if not state then show() end end)
    MR.bind(r.MouseLeave, function() hovered = false if not state then show() end end)
    MR.bind(r.MouseButton1Click, function() api.set(not state) end, "option")
    mod.addOpt(r)
    if default then api.set(true, true) end
    return api
end

function UI.optSlider(mod, name, min, max, default, ocb, step, fmt)
    step = step or 1
    local r = MR.new("TextButton", {Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = C.opt, BorderSizePixel = 0, AutoButtonColor = false, Text = ""}, nil)
    MR.new("TextLabel", {Size = UDim2.new(0.6, -10, 0, 30), Position = UDim2.fromOffset(10, 2), BackgroundTransparency = 1, Text = name, TextColor3 = C.dim, Font = FONT, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left}, r)
    local valueBtn = MR.new("TextButton", {Size = UDim2.fromOffset(80, 15), Position = UDim2.new(1, -89, 0, 9), BackgroundTransparency = 1, Text = "", TextColor3 = C.dim, Font = FONT, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, AutoButtonColor = false}, r)
    local valueBox = MR.new("TextBox", {Size = valueBtn.Size, Position = valueBtn.Position, BackgroundTransparency = 1, Text = "", TextColor3 = C.dim, Font = FONT, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, ClearTextOnFocus = false, Visible = false}, r)
    local bkg = MR.new("Frame", {Size = UDim2.new(1, -20, 0, 2), Position = UDim2.fromOffset(10, 37), BackgroundColor3 = C.track, BorderSizePixel = 0}, r)
    local fill = MR.new("Frame", {Size = UDim2.fromScale(0.04, 1), BorderSizePixel = 0}, bkg)
    local knobHolder = MR.new("Frame", {Size = UDim2.fromOffset(24, 4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), BackgroundColor3 = C.opt, BorderSizePixel = 0}, fill)
    local knob = MR.new("Frame", {Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BorderSizePixel = 0}, knobHolder)
    MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, knob)
    UI.onTheme(function()
        fill.BackgroundColor3 = C.accent
        knob.BackgroundColor3 = C.accent
    end)
    local value = default
    local function text()
        if fmt then return fmt(value) end
        if step < 1 then return string.format("%.2f", value) end
        return tostring(math.floor(value + 0.5))
    end
    local function show()
        local rel = math.clamp((value - min) / (max - min), 0.04, 0.96)
        UI.tween(fill, UI.fast, {Size = UDim2.fromScale(rel, 1)})
        valueBtn.Text = text()
    end
    local api = {}
    function api.get() return value end
    mod.opts = mod.opts or {}
    mod.opts[name] = api
    function api.set(v, silent)
        if v ~= v or v == math.huge or v == -math.huge then return end
        local nv = math.clamp(math.floor(v / step + 0.5) * step, min, max)
        local changed = nv ~= value
        value = nv
        show()
        if not silent and changed and ocb then
            local ok, err = pcall(ocb, value)
            if not ok then MR.log("option " .. name, err) end
        end
    end
    local function fromInput(input)
        local w = bkg.AbsoluteSize.X
        if w <= 0 then return end
        local rel = math.clamp((input.Position.X - bkg.AbsolutePosition.X) / w, 0, 1)
        api.set(min + (max - min) * rel)
    end
    MR.bind(r.InputBegan, function(input)
        if UI.isPointer(input) and (input.Position.Y - r.AbsolutePosition.Y) > 20 * UI.scale then
            mod.body.ScrollingEnabled = false
            fromInput(input)
            local moved
            moved = UIS.InputChanged:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
                    local ok, err = pcall(fromInput, i)
                    if not ok then MR.log("slider", err) end
                end
            end)
            local ended
            ended = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    moved:Disconnect()
                    ended:Disconnect()
                    mod.body.ScrollingEnabled = true
                end
            end)
        end
    end, "slider")
    MR.bind(valueBtn.MouseButton1Click, function()
        valueBtn.Visible = false
        valueBox.Visible = true
        valueBox.Text = tostring(value)
        valueBox:CaptureFocus()
    end, "slider")
    MR.bind(valueBox.FocusLost, function(enter)
        valueBtn.Visible = true
        valueBox.Visible = false
        local n = tonumber(valueBox.Text)
        if enter and n then api.set(n) end
    end, "slider")
    api.set(value, true)
    mod.addOpt(r)
    return api
end

function UI.optButton(mod, name, bcb)
    local r = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.opt, BorderSizePixel = 0}, nil)
    local btn = MR.new("TextButton", {Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 5), BackgroundColor3 = C.track, BorderSizePixel = 0, Text = name, TextColor3 = C.dim, Font = FONT, TextSize = 13, AutoButtonColor = false}, r)
    MR.new("UICorner", {CornerRadius = UDim.new(0, 4)}, btn)
    MR.bind(btn.MouseEnter, function() btn.BackgroundColor3 = C.knobOff btn.TextColor3 = C.white end)
    MR.bind(btn.MouseLeave, function() btn.BackgroundColor3 = C.track btn.TextColor3 = C.dim end)
    MR.bind(btn.MouseButton1Click, bcb, "button")
    mod.addOpt(r)
end

function UI.optBind(mod)
    local r = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.opt, BorderSizePixel = 0}, nil)
    MR.new("TextLabel", {Size = UDim2.new(0.5, -10, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1, Text = "Bind", TextColor3 = C.dim, Font = FONT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left}, r)
    local btn = MR.new("TextButton", {Size = UDim2.fromOffset(90, 22), Position = UDim2.new(1, -100, 0, 6), BackgroundColor3 = C.track, BorderSizePixel = 0, Text = "None", TextColor3 = C.dim, Font = FONT, TextSize = 12, AutoButtonColor = false}, r)
    MR.new("UICorner", {CornerRadius = UDim.new(0, 4)}, btn)
    local api = {}
    function api.setKey(k)
        mod.key = k
        btn.Text = k and k.Name or "None"
    end
    MR.bind(btn.MouseButton1Click, function()
        UI.binding = api
        btn.Text = "..."
    end, "bind")
    mod.addOpt(r)
    return api
end

MR.bind(UIS.InputBegan, function(input, processed)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local b = UI.binding
    if b then
        UI.binding = nil
        if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
            b.setKey(nil)
        else
            b.setKey(input.KeyCode)
        end
        return
    end
    if processed then return end
    for _, m in ipairs(UI.mods) do
        if m.key == input.KeyCode then m.set(not m.enabled) end
    end
end, "keybind")

return "e10"
]=====]
order[#order + 1] = 'e11'
SRC['e11'] = [=====[local MR = ...
local LP = MR.LP
local UI = MR.UI
local C = UI.C

local hudGui = MR.new("ScreenGui", {Name = "MonkeyHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 90, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, MR.guiParent())
MR.J:add(hudGui)
UI.hudGui = hudGui
UI.hudShown = true
UI.toggleNotifications = true

local root = UI.root(hudGui)
local list = MR.new("Frame", {Size = UDim2.fromOffset(420, 600), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 44), BackgroundTransparency = 1}, root)
MR.new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right}, list)

local logo = MR.new("TextLabel", {AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30), BackgroundTransparency = 1, Text = "MONKEY RUSH", TextColor3 = C.white, Font = UI.semi, TextSize = 24, LayoutOrder = -1000000}, list)
MR.new("UIPadding", {PaddingRight = UDim.new(0, 4)}, logo)

local entries = {}
local expo = TweenInfo.new(0.3, Enum.EasingStyle.Exponential)
local bgColor = Color3.fromRGB(22, 21, 22)

function UI.hudSet(name, on)
    local e = entries[name]
    if not on then
        if not e then return end
        entries[name] = nil
        e.alive = false
        if e.off then e.off() end
        UI.tween(e.holder, expo, {Size = UDim2.fromOffset(0, 0)})
        task.delay(0.35, function() e.holder:Destroy() end)
        return
    end
    if e then return end
    local w, h = UI.textSize(name, 15)
    local holder = MR.new("Frame", {Name = name, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ClipsDescendants = true, LayoutOrder = -math.floor(w)}, list)
    local bg = MR.new("Frame", {Size = UDim2.new(1, 3, 1, 0), BackgroundColor3 = bgColor, BackgroundTransparency = 0.5, BorderSizePixel = 0}, holder)
    local text = MR.new("TextLabel", {Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(4, 2), BackgroundTransparency = 1, Text = name, Font = UI.font, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left}, holder)
    local bar = MR.new("Frame", {Size = UDim2.new(0, 2, 1, 0), Position = UDim2.new(1, -2, 0, 0), BorderSizePixel = 0}, bg)
    local entry = {holder = holder, alive = true}
    entries[name] = entry
    entry.off = UI.onTheme(function()
        if entry.alive then
            text.TextColor3 = C.accent
            bar.BackgroundColor3 = C.accent
        end
    end)
    UI.tween(holder, expo, {Size = UDim2.fromOffset(w + 10, h + 5)})
end

function UI.toggleNotify(label, on)
    if not UI.toggleNotifications then return end
    local state = on and "<font color='#5AFF5A'>Enabled</font>" or "<font color='#FF5A5A'>Disabled</font>"
    MR.Notify("Module Toggled", label .. "<font color='#FFFFFF'> has been </font>" .. state .. "<font color='#FFFFFF'>!</font>", "info", 0.75)
end

return "e11"
]=====]
order[#order + 1] = 'e12'
SRC['e12'] = [=====[local MR = ...
local S, LP = MR.S, MR.LP
local UIS, TS = S.UserInputService, S.TweenService
local UI = MR.UI
local C = UI.C
local Cfg = MR.Cfg
local A = MR.Aura
local Img = MR.Img
local FONT, SEMI = UI.font, UI.semi
local W = UI.WIDTH

local Combat = UI.window("Combat", 236, 60)
local Visuals = UI.window("Visuals", 468, 60)
local Movement = UI.window("Movement", 700, 60)
local Misc = UI.window("Misc", 932, 60)
local World = UI.window("World", 1164, 60)
local Cosmetics = UI.window("Cosmetics", 1396, 60)
local MusicWin = UI.window("Music", 1628, 60)

local aura = Combat:module("Aura", function(on) Cfg.Aura.Enabled = on end)
aura:slider("Fire rate", 20, 150, math.floor(Cfg.Aura.Rate * 1000 + 0.5), function(v) Cfg.Aura.Rate = v / 1000 end, 1, function(v) return v .. " ms" end)
aura:slider("Range", 0, 2000, Cfg.Aura.Range, function(v) Cfg.Aura.Range = v end, 10, function(v) return v == 0 and "unlimited" or tostring(v) end)
aura:toggle("Headshot", Cfg.Aura.Headshot, function(v) Cfg.Aura.Headshot = v end)
aura:toggle("Auto rate", Cfg.Aura.AutoRate, function(v) Cfg.Aura.AutoRate = v end)
aura:toggle("Weapon range limit", Cfg.Aura.WeaponRange, function(v) Cfg.Aura.WeaponRange = v end)
aura:toggle("Line of sight", Cfg.Aura.LOS, function(v) Cfg.Aura.LOS = v end)
aura:toggle("Spread across zombies", Cfg.Aura.Spread, function(v) Cfg.Aura.Spread = v end)
aura:toggle("Use learned payload", Cfg.Aura.UseTemplate, function(v) Cfg.Aura.UseTemplate = v end)
local learn
learn = aura:toggle("Learn payload", false, function(v)
    if not A.setLearn(v) and v then
        learn.set(false, true)
        MR.Notify("Aura", "learn mode needs hookmetamethod", "alert")
    elseif v then
        MR.Notify("Aura", "fire your gun manually to capture", "info")
    end
end)

Combat:module("Auto Equip", function(on) Cfg.AutoEquip.Enabled = on end)
local camLock = Combat:module("Camera Lock", function(on) Cfg.CamLock.Enabled = on end)
camLock:slider("Smoothness", 5, 100, Cfg.CamLock.Smooth, function(v) Cfg.CamLock.Smooth = v end, 5, function(v) return v .. "%" end)
camLock:slider("Range", 0, 500, Cfg.CamLock.Range, function(v) Cfg.CamLock.Range = v end, 10, function(v) return v == 0 and "unlimited" or tostring(v) end)
Combat:module("Face Target", function(on) Cfg.FaceTarget.Enabled = on end)

Visuals:module("ESP", function(on) Cfg.Visual.ESP = on end)
Visuals:module("Tracers", function(on) Cfg.Visual.Tracers = on end)
Visuals:module("NameTags", function(on) Cfg.Visual.NameTags = on end)
local crumbMod = Visuals:module("Breadcrumbs", function(on) Cfg.Breadcrumbs.Enabled = on end)
crumbMod:slider("Colour", 1, MR.PaletteCount, Cfg.Breadcrumbs.Color, function(v) Cfg.Breadcrumbs.Color = math.floor(v + 0.5) end, 1, function(v) return MR.paletteName(math.floor(v + 0.5)) end)
crumbMod:slider("Lifetime", 2, 30, Cfg.Breadcrumbs.Life, function(v) Cfg.Breadcrumbs.Life = v end, 1, function(v) return v .. " s" end)
Visuals:module("Box ESP", function(on) Cfg.BoxESP.Enabled = on end)
Visuals:module("Damage Numbers", function(on) Cfg.DmgNumbers.Enabled = on end)
local fov = Visuals:module("FOV", function(on) Cfg.FOV.Enabled = on end)
fov:slider("Field of view", 30, 120, Cfg.FOV.Value, function(v) Cfg.FOV.Value = v end)

local speed = Movement:module("Speed", function(on) Cfg.Speed.Enabled = on end)
speed:slider("Speed", 16, 120, Cfg.Speed.Value, function(v) Cfg.Speed.Value = v end)
speed:slider("Contact range", 1, 20, Cfg.Speed.Range, function(v) Cfg.Speed.Range = v end)
local fly = Movement:module("Fly", function(on) Cfg.Fly.Enabled = on end)
fly:slider("Speed", 10, 150, Cfg.Fly.Speed, function(v) Cfg.Fly.Speed = v end)
Movement:module("Bunny Hop", function(on) Cfg.BHop.Enabled = on end)
local spinMod = Movement:module("Spin", function(on) Cfg.Spin.Enabled = on end)
spinMod:slider("Speed", 1, 30, Cfg.Spin.Speed, function(v) Cfg.Spin.Speed = v end)
local sfMod = Movement:module("Slow Fall", function(on) Cfg.SlowFall.Enabled = on end)
sfMod:slider("Fall speed", 5, 60, Cfg.SlowFall.Speed, function(v) Cfg.SlowFall.Speed = v end, 5)
Movement:module("No Clip", function(on) Cfg.NoClip.Enabled = on end)
Movement:module("Infinite Jump", function(on) Cfg.InfJump.Enabled = on end)
local hj = Movement:module("High Jump", function(on) Cfg.HighJump.Enabled = on end)
hj:slider("Power", 50, 250, Cfg.HighJump.Value, function(v) Cfg.HighJump.Value = v end, 5)

World:module("Fullbright", function(on) Cfg.Fullbright.Enabled = on end)
local tm = World:module("Time", function(on) Cfg.Time.Enabled = on end)
tm:slider("Clock time", 0, 24, Cfg.Time.Value, function(v) Cfg.Time.Value = v end, 0.5, function(v) return string.format("%.1f", v) end)
local grav = World:module("Gravity", function(on) Cfg.Gravity.Enabled = on end)
grav:slider("Gravity", 10, 300, Cfg.Gravity.Value, function(v) Cfg.Gravity.Value = v end, 5)

local function colorSlider(mod, c)
    mod:slider("Colour", 1, MR.PaletteCount, c.Color, function(v) c.Color = math.floor(v + 0.5) end, 1, function(v) return MR.paletteName(math.floor(v + 0.5)) end)
end

local cape = Cosmetics:module("Cape", function(on) Cfg.Cape.Enabled = on end)
colorSlider(cape, Cfg.Cape)
cape:slider("Length", 2, 7, Cfg.Cape.Length, function(v) Cfg.Cape.Length = v end, 0.5)
local trailMod = Cosmetics:module("Player Trails", function(on) Cfg.Trail.Enabled = on end)
colorSlider(trailMod, Cfg.Trail)
trailMod:slider("Length", 2, 30, Cfg.Trail.Life, function(v) Cfg.Trail.Life = v end, 1)
local jumpMod = Cosmetics:module("Jump Effect", function(on) Cfg.JumpFx.Enabled = on end)
colorSlider(jumpMod, Cfg.JumpFx)
Cosmetics:module("Headless", function(on) Cfg.Headless.Enabled = on end)
local skinMod = Cosmetics:module("Skin Changer", function(on) Cfg.Skin.Enabled = on end)
skinMod:slider("Skin", 1, MR.SkinCount, Cfg.Skin.Preset, function(v) Cfg.Skin.Preset = math.floor(v + 0.5) end, 1, function(v) return MR.skinName(math.floor(v + 0.5)) end)
local glowMod = Cosmetics:module("Glow", function(on) Cfg.Glow.Enabled = on end)
colorSlider(glowMod, Cfg.Glow)
local sparkMod = Cosmetics:module("Sparkles", function(on) Cfg.Sparkles.Enabled = on end)
colorSlider(sparkMod, Cfg.Sparkles)
local animMod = Cosmetics:module("Animation Changer", function(on) Cfg.Anim.Enabled = on end)
animMod:slider("Pack", 1, MR.PackCount, Cfg.Anim.Pack, function(v) Cfg.Anim.Pack = math.floor(v + 0.5) end, 1, function(v) return MR.packName(math.floor(v + 0.5)) end)

World:module("No Fog", function(on) Cfg.NoFog.Enabled = on end)
World:module("No Shadows", function(on) Cfg.NoShadows.Enabled = on end)
World:module("Remove Effects", function(on) Cfg.NoEffects.Enabled = on end)
local brMod = World:module("Brightness", function(on) Cfg.Brightness.Enabled = on end)
brMod:slider("Level", 0, 10, Cfg.Brightness.Value, function(v) Cfg.Brightness.Value = v end, 0.5)
local skyMod = World:module("Custom Sky", function(on) Cfg.Sky.Enabled = on end)
skyMod:slider("Sky", 1, MR.SkyCount, Cfg.Sky.Preset, function(v) Cfg.Sky.Preset = math.floor(v + 0.5) end, 1, function(v) return MR.skyName(math.floor(v + 0.5)) end)

local mus
mus = MusicWin:module("Music Player", function(on)
    Cfg.Music.Enabled = on
    if on then
        MR.Music.scan()
        if not MR.Music.play(Cfg.Music.Track) then
            Cfg.Music.Enabled = false
            mus.set(false, true)
        end
    else
        MR.Music.stop()
    end
end)
mus:slider("Volume", 0, 100, Cfg.Music.Volume, function(v) Cfg.Music.Volume = v end, 5)
mus:toggle("Loop", Cfg.Music.Loop, function(v) Cfg.Music.Loop = v end)
mus:toggle("Sky reacts to music", Cfg.Music.Sky, function(v) Cfg.Music.Sky = v end)
mus:toggle("Show lyrics", Cfg.Music.Lyrics, function(v) Cfg.Music.Lyrics = v end)
mus:button("Next track", function()
    local m = MR.Music
    if #m.files == 0 then m.scan() end
    if #m.files == 0 then
        MR.Notify("Music", "put mp3 files in MonkeyRush/music", "alert")
        return
    end
    Cfg.Music.Track = Cfg.Music.Track % #m.files + 1
    MR.Notify("Music", MR.trackName(Cfg.Music.Track), "info")
    if Cfg.Music.Enabled then m.play(Cfg.Music.Track) end
end)
mus:button("Rescan files", function()
    local m = MR.Music
    m.scan()
    if Cfg.Music.Track > #m.files then Cfg.Music.Track = 1 end
    MR.Notify("Music", #m.files .. " files found", "info")
end)

Misc:module("Anti AFK", function(on) Cfg.AntiAFK.Enabled = on end)
Misc:module("Stats Display", function(on) Cfg.Stats.Enabled = on end)
Misc:module("Zoom Unlock", function(on) Cfg.Zoom.Enabled = on end)
Misc:module("FPS Unlock", function(on) Cfg.FpsUnlock.Enabled = on end)

for _, m in ipairs(UI.mods) do UI.optBind(m) end

for _, w in ipairs({Combat, Visuals, Movement, Misc, World, Cosmetics, MusicWin}) do w:sort() end

local panel = MR.new("Frame", {Name = "GUICategory", Size = UDim2.fromOffset(W, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(6, 60), BackgroundColor3 = C.main, BorderSizePixel = 0, ClipsDescendants = true, Active = true}, UI.click)
MR.new("UICorner", {CornerRadius = UDim.new(0, 5)}, panel)
MR.new("UIStroke", {Color = C.shade, Thickness = 1, Transparency = 0.45}, panel)
MR.new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}, panel)

local top = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 37), BackgroundTransparency = 1, Active = true, LayoutOrder = 0}, panel)
local logo = MR.new("TextLabel", {Size = UDim2.fromOffset(130, 18), Position = UDim2.fromOffset(11, 10), BackgroundTransparency = 1, Text = "MONKEY RUSH", TextColor3 = C.white, Font = SEMI, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left}, top)
local tag = MR.new("TextLabel", {Size = UDim2.fromOffset(24, 14), Position = UDim2.fromOffset(122, 9), BackgroundTransparency = 1, Text = "V2", Font = SEMI, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left}, top)
UI.onTheme(function() tag.TextColor3 = C.accent end)
Img.slot("logo", top, {Size = UDim2.fromOffset(120, 20), Position = UDim2.fromOffset(11, 9)}, {logo, tag})
UI.makeDraggable(panel, top)

local gearBtn = MR.new("TextButton", {Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -40, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, top)
local gearRing, gearStroke = UI.ring(gearBtn, 14, 2, C.dots)
gearRing.Position = UDim2.fromOffset(15, 12)
local gearDot = MR.new("Frame", {Size = UDim2.fromOffset(4, 4), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = C.dots, BorderSizePixel = 0}, gearRing)
MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, gearDot)
Img.slot("gear", gearBtn, {Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(12, 12)}, {gearRing})
MR.bind(gearBtn.MouseEnter, function() gearStroke.Color = C.white gearDot.BackgroundColor3 = C.white end)
MR.bind(gearBtn.MouseLeave, function() gearStroke.Color = C.dots gearDot.BackgroundColor3 = C.dots end)

local function plainRow(text, order)
    local btn = MR.new("TextButton", {Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.main, BorderSizePixel = 0, Text = text, TextColor3 = C.dim, Font = FONT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, LayoutOrder = order}, panel)
    MR.new("UIPadding", {PaddingLeft = UDim.new(0, 14)}, btn)
    return btn
end

for i, def in ipairs({{"Combat", Combat}, {"Visuals", Visuals}, {"Movement", Movement}, {"World", World}, {"Cosmetics", Cosmetics}, {"Music", MusicWin}, {"Misc", Misc}}) do
    local btn = plainRow(def[1], i)
    local enabled, hovered = true, false
    local ah = MR.new("Frame", {Size = UDim2.fromOffset(10, 10), Position = UDim2.new(1, -20, 0.5, -5), BackgroundTransparency = 1}, btn)
    UI.chevron(ah, 8, 4, -90, function() return C.dots end)
    local function paint()
        btn.TextColor3 = enabled and C.accent or (hovered and C.white or C.dim)
        btn.BackgroundColor3 = (enabled or hovered) and C.hover or C.main
    end
    UI.onTheme(paint)
    ah.Position = UDim2.new(1, -14, 0.5, -5)
    MR.bind(btn.MouseEnter, function() hovered = true paint() end)
    MR.bind(btn.MouseLeave, function() hovered = false paint() end)
    MR.bind(btn.MouseButton1Click, function()
        enabled = not enabled
        def[2].frame.Visible = enabled
        UI.tween(ah, UI.fast, {Position = UDim2.new(1, enabled and -14 or -20, 0.5, -5)})
        paint()
    end, "category")
end

local band = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = C.band, BorderSizePixel = 0, LayoutOrder = 10}, panel)
MR.new("TextLabel", {Size = UDim2.new(1, -10, 1, 0), Position = UDim2.fromOffset(14, 0), BackgroundTransparency = 1, Text = "MISC", TextColor3 = C.label, Font = FONT, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left}, band)
local unload = plainRow("Unload", 11)
MR.bind(unload.MouseEnter, function() unload.BackgroundColor3 = C.hover unload.TextColor3 = C.white end)
MR.bind(unload.MouseLeave, function() unload.BackgroundColor3 = C.main unload.TextColor3 = C.dim end)
MR.bind(unload.MouseButton1Click, function() MR.Unload() end, "unload")

local shown, blurOn = true, true
local function setBlur(on)
    UI.tween(MR.Blur, TweenInfo.new(0.2, Enum.EasingStyle.Linear), {Size = on and 24 or 0})
end

local pane = MR.new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(22, 21, 22), BorderSizePixel = 0, Visible = false, ZIndex = 5, Active = true}, panel)
MR.new("TextLabel", {Size = UDim2.new(1, -60, 0, 20), Position = UDim2.fromOffset(14, 11), BackgroundTransparency = 1, Text = "Settings", TextColor3 = C.white, Font = FONT, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5}, pane)
local close = MR.new("TextButton", {Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -35, 0, 9), BackgroundColor3 = C.white, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 5}, pane)
MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, close)
local cross = UI.cross(close, 9, C.dim)
for _, c in ipairs(cross:GetChildren()) do c.ZIndex = 5 end
MR.bind(close.MouseEnter, function() close.BackgroundTransparency = 0.6 end)
MR.bind(close.MouseLeave, function() close.BackgroundTransparency = 1 end)
MR.bind(close.MouseButton1Click, function() pane.Visible = false end, "settings")
MR.bind(gearBtn.MouseButton1Click, function() pane.Visible = true end, "settings")

local paneList = MR.new("Frame", {Size = UDim2.new(1, 0, 1, -40), Position = UDim2.fromOffset(0, 40), BackgroundTransparency = 1, ZIndex = 5}, pane)
MR.new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, paneList)
local settings = {body = {}, n = 0}
function settings.addOpt(h)
    settings.n = settings.n + 1
    h.LayoutOrder = settings.n
    h.ZIndex = 5
    h.Parent = paneList
    for _, d in ipairs(h:GetDescendants()) do
        if d:IsA("GuiObject") then d.ZIndex = 5 end
    end
end
UI.optSlider(settings, "Hue", 0, 360, math.floor(UI.hue * 360 + 0.5), function(v) UI.setHue(v / 360) end)
local autoToggle
local scaleSlider
autoToggle = UI.optToggle(settings, "Auto scale", true, function(v)
    UI.auto = v
    if v then
        UI.setScale(UI.autoScale())
        scaleSlider.set(math.floor(UI.scale * 100 + 0.5), true)
    end
end)
scaleSlider = UI.optSlider(settings, "GUI scale", 35, 120, math.floor(UI.scale * 100 + 0.5), function(v)
    UI.auto = false
    autoToggle.set(false, true)
    UI.setScale(v / 100)
end, 5, function(v) return v .. "%" end)
MR.loop(1, function()
    if not UI.auto then return end
    local want = UI.autoScale()
    if math.abs(want - UI.scale) > 0.001 then
        UI.setScale(want)
        scaleSlider.set(math.floor(UI.scale * 100 + 0.5), true)
    end
end, "autoscale")
UI.optToggle(settings, "Background blur", true, function(v)
    blurOn = v
    if shown then setBlur(v) end
end)
UI.optButton(settings, "Reset saved settings", function() MR.Config.reset() end)
UI.optToggle(settings, "Module notifications", true, function(v) UI.toggleNotifications = v end)
UI.optToggle(settings, "Custom images", true, function(v) Img.setEnabled(v) end)
UI.optToggle(settings, "Text GUI", true, function(v)
    UI.hudShown = v
    UI.hudGui.Enabled = v and MR.GuiReady
end)

local searchBox = MR.new("Frame", {Size = UDim2.fromOffset(220, 34), Position = UDim2.new(0.5, -110, 0, 12), BackgroundColor3 = C.main, BorderSizePixel = 0}, UI.click)
MR.new("UICorner", {CornerRadius = UDim.new(0, 6)}, searchBox)
MR.new("UIStroke", {Color = C.shade, Thickness = 1, Transparency = 0.45}, searchBox)
local search = MR.new("TextBox", {Size = UDim2.new(1, -44, 1, 0), Position = UDim2.fromOffset(14, 0), BackgroundTransparency = 1, Text = "", PlaceholderText = "Search", PlaceholderColor3 = C.dots, TextColor3 = C.white, Font = FONT, TextSize = 14, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left}, searchBox)
local lens = UI.ring(searchBox, 11, 1.5, C.dots)
lens.Position = UDim2.new(1, -28, 0.5, -8)
local handle = MR.new("Frame", {Size = UDim2.fromOffset(6, 1.5), Position = UDim2.new(1, -19, 0.5, 4), BackgroundColor3 = C.dots, BorderSizePixel = 0, Rotation = 45}, searchBox)
Img.slot("search", searchBox, {Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -30, 0.5, -8)}, {lens, handle})
MR.bind(search:GetPropertyChangedSignal("Text"), function()
    local q = string.lower(search.Text)
    for _, r in ipairs(UI.rows) do
        r.holder.Visible = q == "" or string.find(r.name, q, 1, true) ~= nil
    end
end, "search")

local starGui = MR.new("ScreenGui", {Name = "MonkeyToggle", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 101, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, MR.guiParent())
MR.J:add(starGui)
local star = MR.new("TextButton", {Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -48, 0, 8), BackgroundColor3 = Color3.new(0, 0, 0), Text = "", AutoButtonColor = false}, starGui)
MR.new("UICorner", {CornerRadius = UDim.new(0, 8)}, star)
local fallback = MR.new("Frame", {Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1}, star)
local function edge(a, b)
    local d = b - a
    MR.new("Frame", {Size = UDim2.fromOffset(d.Magnitude, 2.5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2), Rotation = math.deg(math.atan2(d.Y, d.X)), BackgroundColor3 = C.white, BorderSizePixel = 0}, fallback)
end
for _, base in ipairs({-90, 90}) do
    local pts = {}
    for k = 0, 2 do
        local ang = math.rad(base + k * 120)
        pts[k + 1] = Vector2.new(14 + 12.5 * math.cos(ang), 14 + 12.5 * math.sin(ang))
    end
    edge(pts[1], pts[2])
    edge(pts[2], pts[3])
    edge(pts[3], pts[1])
end
Img.slot("toggle", star, {Size = UDim2.fromScale(0.9, 0.9), Position = UDim2.fromScale(0.05, 0.05)}, {fallback})
local starStroke = MR.new("UIStroke", {Thickness = 1}, star)
UI.onTheme(function() starStroke.Color = C.accent end)

local function setShown(v)
    shown = v
    UI.gui.Enabled = v
    setBlur(v and blurOn)
end
MR.bind(star.MouseButton1Click, function() setShown(not shown) end, "star")
MR.bind(UIS.InputBegan, function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.RightShift and starGui.Enabled then setShown(not shown) end
end, "hotkey")

task.spawn(function()
    while MR.Alive and not MR.GuiReady do task.wait(0.1) end
    if not MR.Alive then return end
    starGui.Enabled = true
    UI.hudGui.Enabled = UI.hudShown
    setShown(true)
    task.wait(0.15)
    MR.Notify("Monkey Rush", "Loaded v" .. MR.Version, "info", 3)
end)

table.insert(MR.Hooks, function()
    if MR.Blur then MR.Blur.Size = 0 end
end)

return "e12"
]=====]
order[#order + 1] = 'e13'
SRC['e13'] = [=====[local MR = ...
local S = MR.S
local UI = MR.UI
local TS = S.TweenService
local HS = game:GetService("HttpService")

local FILE = "MonkeyRush/config.json"
local SKIP = {["Learn payload"] = true}
local Cf = {}
MR.Config = Cf

local function usable()
    return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
end

function UI.clamp()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize / UI.scale
    for _, w in pairs(UI.windows) do
        local f = w.frame
        local x = math.clamp(f.Position.X.Offset, 0, math.max(vp.X - f.Size.X.Offset, 0))
        local y = math.clamp(f.Position.Y.Offset, 0, math.max(vp.Y - 40, 0))
        f.Position = UDim2.fromOffset(x, y)
    end
end
table.insert(UI.scaleHooks, UI.clamp)

local function snapshot()
    local out = {opts = {}, pos = {}}
    for _, mod in ipairs(UI.mods) do
        if mod.label and mod.opts then
            local t = {}
            for name, api in pairs(mod.opts) do
                if not SKIP[name] and api.get then t[name] = api.get() end
            end
            out.opts[mod.win .. "/" .. mod.label] = t
        end
    end
    for name, w in pairs(UI.windows) do
        local p = w.frame.Position
        out.pos[name] = {p.X.Offset, p.Y.Offset}
    end
    return out
end

function Cf.load()
    if not usable() then return end
    local okE, has = pcall(isfile, FILE)
    if not okE or not has then return end
    local okR, body = pcall(readfile, FILE)
    if not okR or type(body) ~= "string" then return end
    local okD, data = pcall(function() return HS:JSONDecode(body) end)
    if not okD or type(data) ~= "table" then return end
    for _, mod in ipairs(UI.mods) do
        local t = type(data.opts) == "table" and data.opts[mod.win .. "/" .. mod.label]
        if type(t) == "table" and mod.opts then
            for name, v in pairs(t) do
                local api = mod.opts[name]
                if api and not SKIP[name] and (type(v) == "number" or type(v) == "boolean") then
                    local ok, err = pcall(api.set, v)
                    if not ok then MR.log("config", err) end
                end
            end
        end
    end
    if type(data.pos) == "table" then
        for name, p in pairs(data.pos) do
            local w = UI.windows[name]
            if w and type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number" then
                w.frame.Position = UDim2.fromOffset(p[1], p[2])
            end
        end
    end
end

local last

function Cf.reset()
    if usable() and type(delfile) == "function" then
        pcall(delfile, FILE)
    end
    last = nil
    Cf.paused = true
    MR.Notify("Settings", "saved settings cleared, re-run the script", "info")
end

Cf.load()
UI.clamp()

local okS, text = pcall(function() return HS:JSONEncode(snapshot()) end)
last = okS and text or nil

MR.loop(2, function()
    if not usable() or MR.Config.paused then return end
    local ok, enc = pcall(function() return HS:JSONEncode(snapshot()) end)
    if not ok or enc == last then return end
    last = enc
    if type(makefolder) == "function" and type(isfolder) == "function" then
        local okF, has = pcall(isfolder, "MonkeyRush")
        if okF and not has then pcall(makefolder, "MonkeyRush") end
    end
    pcall(writefile, FILE, enc)
end, "config-save")

local order = {"Combat", "Visuals", "Movement", "World", "Cosmetics", "Music", "Misc"}
for i, name in ipairs(order) do
    local w = UI.windows[name]
    if w then
        local f = w.frame
        local target = f.Position
        f.Position = target + UDim2.fromOffset(0, -26)
        task.delay((i - 1) * 0.04, function()
            if f.Parent then
                TS:Create(f, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = target}):Play()
            end
        end)
    end
end

return "e13"
]=====]
local compiled = {}
for _, name in ipairs(order) do
    local fn, err = loadstring(SRC[name], "=" .. name)
    if not fn then return fail("syntax error in " .. name .. ": " .. tostring(err)) end
    compiled[#compiled + 1] = {name = name, fn = fn}
end
local MR = {}
for _, c in ipairs(compiled) do
    local ok, ret = pcall(c.fn, MR)
    if not ok then
        if MR.Unload then pcall(MR.Unload) end
        return fail("runtime error in " .. c.name .. ": " .. tostring(ret))
    end
    if ret ~= c.name then
        if MR.Unload then pcall(MR.Unload) end
        return fail(c.name .. " did not finish")
    end
end