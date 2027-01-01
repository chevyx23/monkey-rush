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

Cfg.Cape = {Enabled = false, Length = 4}
Cfg.JumpFx = {Enabled = false, Size = 1.2, Duration = 1}
Cfg.Headless = {Enabled = false}

function MR.accent()
    local UI = MR.UI
    return UI and UI.C.accent or Color3.fromRGB(129, 0, 255)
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
        local p = MR.new("Part", {Name = "MonkeyCape", Size = Vector3.new(torso.Size.X * 0.95, c.Length, 0.12), CanCollide = false, CanQuery = false, CanTouch = false, Massless = true, Material = Enum.Material.SmoothPlastic, Transparency = 0.6}, char)
        local m = MR.new("Motor6D", {Name = "MonkeyCapeMotor", Part0 = torso, Part1 = p, C1 = CFrame.new(0, c.Length / 2, 0)}, p)
        cape = {part = p, motor = m, torso = torso, len = c.Length}
    end
    cape.part.Color = MR.accent()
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

local jumpRings = {}

local function spawnRing(pos)
    local c = Cfg.JumpFx
    if #jumpRings >= 24 then
        local old = table.remove(jumpRings, 1)
        pcall(function() old.part:Destroy() end)
    end
    local part = MR.new("Part", {Shape = Enum.PartType.Cylinder, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = Vector3.new(0.05, 1, 1), CFrame = CFrame.new(pos + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2)}, fxFolder)
    local sg = MR.new("SurfaceGui", {Face = Enum.NormalId.Right, CanvasSize = Vector2.new(256, 256), LightInfluence = 0, AlwaysOnTop = false}, part)
    pcall(function() sg.Brightness = 2.5 end)
    local haloFrame = MR.new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, sg)
    MR.new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, haloFrame)
    local haloStroke = MR.new("UIStroke", {Thickness = 20, Transparency = 0.45}, haloFrame)
    local coreFrame = MR.new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, sg)
    MR.new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, coreFrame)
    local coreStroke = MR.new("UIStroke", {Thickness = 8, Transparency = 0.05}, coreFrame)
    jumpRings[#jumpRings + 1] = {part = part, haloStroke = haloStroke, coreStroke = coreStroke, born = os.clock(), max = c.Size * 2.8, life = math.max(0.1, c.Duration)}
end

MR.bind(S.RunService.RenderStepped, function()
    local now = os.clock()
    local col = MR.accent()
    local core = col:Lerp(Color3.new(1, 1, 1), 0.45)
    for i = #jumpRings, 1, -1 do
        local r = jumpRings[i]
        local age = now - r.born
        local t = math.min(1, age / r.life)
        local open = 1 - (1 - t) ^ 3
        local fade = (1 - t) ^ 2 * math.min(1, age / 0.08)
        if t >= 1 or fade <= 0.004 or not r.part.Parent then
            pcall(function() r.part:Destroy() end)
            table.remove(jumpRings, i)
        else
            local radius = r.max * (0.18 + 0.82 * open)
            r.part.Size = Vector3.new(0.05, radius * 2, radius * 2)
            local half = (0.025 + 0.02 * r.max / 2.8) * 2.8
            r.coreStroke.Thickness = math.clamp(half / radius * 256, 2, 40)
            r.haloStroke.Thickness = math.clamp(half * 4 / radius * 256, 4, 90)
            r.coreStroke.Color = core
            r.haloStroke.Color = col
            r.coreStroke.Transparency = 1 - 0.95 * fade
            r.haloStroke.Transparency = 1 - 0.55 * fade
        end
    end
end, "jumprings")

local function jumpEffect(hum)
    local root = hum.RootPart
    if not root then return end
    local drop = hum.RigType == Enum.HumanoidRigType.R6 and 3 or (hum.HipHeight + root.Size.Y / 2)
    spawnRing(root.Position - Vector3.new(0, drop - 0.1, 0))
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

table.insert(MR.Hooks, function()
    killCape()
    unhide()
end)

return "e05c"
]=====]
order[#order + 1] = 'e05d'
SRC['e05d'] = [=====[local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg
local L = S.Lighting

Cfg.Sky = {Enabled = false, Preset = 1}
Cfg.Music = {Enabled = false, Track = 1, Volume = 50, Loop = true, Sky = true, Lyrics = true, Lyrics3D = true, Gradient = 35, Emoji = true, Title = true, Stars = true}

local Sky = {users = {}}
MR.Sky = Sky

local saved
local cc, atm, atmCreated, dome
local domeColor = Color3.new(1, 1, 1)
local lastPaint = 0

local PAL = {
    top = Color3.fromRGB(255, 79, 176),
    deep = Color3.fromRGB(194, 24, 107),
    dusk = Color3.fromRGB(28, 4, 24),
    night = Color3.fromRGB(8, 3, 16),
    haze = Color3.fromRGB(60, 10, 48),
    glow = Color3.fromRGB(255, 79, 176)
}

local function peepShade(e)
    local y = 0.72 - e / 60
    local d = math.max(0, y + 0.83)
    local col
    if d < 0.05 then
        col = PAL.top:Lerp(PAL.deep, d / 0.05)
    elseif d < 0.3 then
        col = PAL.deep:Lerp(PAL.dusk, (d - 0.05) / 0.25)
    else
        col = PAL.dusk:Lerp(PAL.night, math.min(1, (d - 0.3) / 0.5))
    end
    local haze = math.clamp(1 - math.max(0, 0.72 - y) / 0.4, 0, 1)
    col = col:Lerp(PAL.haze, haze * 0.6)
    local glow = math.clamp(1 - math.abs(e) / 22, 0, 1) * 0.42
    return Color3.new(math.min(1, col.R + PAL.glow.R * glow), math.min(1, col.G + PAL.glow.G * glow), math.min(1, col.B + PAL.glow.B * glow))
end

local RINGS = {-15, -5, 5, 15, 25, 35, 45, 55, 65, 75, 85}
local SEGS = 24
local DOME_R = 900

local function buildDome()
    local model = MR.new("Model", {Name = "MonkeySkyDome"}, nil)
    local anchor = MR.new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new()}, model)
    model.PrimaryPart = anchor
    local rings = {}
    for ri, e in ipairs(RINGS) do
        local er = math.rad(e)
        local ring = {e = e, parts = {}}
        local w = 2 * DOME_R * math.cos(er) * math.tan(math.rad(180 / SEGS)) * 1.12 + 2
        local h = 2 * DOME_R * math.tan(math.rad(5.5)) * 1.15
        for i = 1, SEGS do
            local az = (i - 0.5) / SEGS * math.pi * 2
            local pos = Vector3.new(math.cos(er) * math.cos(az), math.sin(er), math.cos(er) * math.sin(az)) * DOME_R
            ring.parts[i] = MR.new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Size = Vector3.new(w, h, 2), CFrame = CFrame.lookAt(pos, Vector3.zero)}, model)
        end
        rings[ri] = ring
    end
    local rng = Random.new(11)
    local stars = {}
    for i = 1, 140 do
        local az = rng:NextNumber(0, math.pi * 2)
        local el = math.rad(rng:NextNumber(-1.5, 86))
        local sz = rng:NextNumber(3, 8)
        stars[i] = {part = MR.new("Part", {Shape = Enum.PartType.Ball, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = Color3.new(1, 0.9, 0.97), Size = Vector3.new(sz, sz, sz), Position = Vector3.new(math.cos(el) * math.cos(az), math.sin(el), math.cos(el) * math.sin(az)) * (DOME_R - 25)}, model), phase = rng:NextNumber(0, 6.28), speed = rng:NextNumber(0.6, 2.2)}
    end
    local bokeh = {}
    for i = 1, 12 do
        local az = rng:NextNumber(0, math.pi * 2)
        local el = math.rad(rng:NextNumber(4, 60))
        local sz = rng:NextNumber(60, 150)
        bokeh[i] = {part = MR.new("Part", {Shape = Enum.PartType.Ball, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Transparency = 0.9, Size = Vector3.new(sz, sz, sz), Position = Vector3.new(math.cos(el) * math.cos(az), math.sin(el), math.cos(el) * math.sin(az)) * (DOME_R - 60)}, model), phase = rng:NextNumber(0, 6.28)}
    end
    model.Parent = workspace
    return {model = model, rings = rings, stars = stars, bokeh = bokeh, at = Vector3.zero}
end

local function paintDome(d, base, grad, level)
    for _, ring in ipairs(d.rings) do
        local col = base:Lerp(peepShade(ring.e), grad)
        for _, p in ipairs(ring.parts) do p.Color = col end
    end
    local sc = base:Lerp(Color3.new(1, 1, 1), 0.7)
    local show = Cfg.Music.Stars and Sky.users.music
    local t = os.clock()
    for _, s in ipairs(d.stars) do
        s.part.Color = sc
        s.part.Transparency = show and (0.15 + 0.7 * (0.5 + 0.5 * math.sin(t * s.speed + s.phase))) or 1
    end
    for _, b in ipairs(d.bokeh) do
        b.part.Color = base:Lerp(Color3.new(1, 1, 1), 0.25)
        b.part.Transparency = show and (0.93 - 0.08 * level - 0.03 * math.sin(t * 0.7 + b.phase)) or 1
    end
end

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
    dome = buildDome()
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
    domeColor = p.atm
    local now = os.clock()
    if now - lastPaint > 0.08 then
        lastPaint = now
        paintDome(dome, p.atm, p.grad or 0, p.level or 0)
    end
    L.ColorShift_Top = p.atm:Lerp(Color3.new(0, 0, 0), 0.5)
    L.ColorShift_Bottom = p.atm:Lerp(Color3.new(0, 0, 0), 0.5)
    if p.ambient then
        L.Ambient = p.ambient
        L.OutdoorAmbient = p.ambient
    end
    if p.clock and not Cfg.Time.Enabled then L.ClockTime = p.clock end
end

MR.bind(S.RunService.RenderStepped, function()
    local cam = workspace.CurrentCamera
    if dome and dome.model.Parent and cam then
        local cp = cam.CFrame.Position
        if (cp - dome.at).Magnitude > 8 then
            dome.at = cp
            dome.model:PivotTo(CFrame.new(cp))
        end
    end
end, "skydome")

function Sky.release(owner)
    Sky.users[owner] = nil
    if next(Sky.users) or not saved then return end
    for k, v in pairs(saved) do
        if k ~= "atm" then L[k] = v end
    end
    if cc then cc:Destroy() end
    if dome then dome.model:Destroy() end
    if atmCreated then
        if atm then atm:Destroy() end
    elseif atm and saved.atm then
        for k, v in pairs(saved.atm) do atm[k] = v end
    end
    cc, atm, dome, saved = nil, nil, nil, nil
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

local gui = MR.new("ScreenGui", {Name = "MonkeyLyrics", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false}, MR.guiParent())
MR.J:add(gui)
local box = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 170), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.36, 0), BackgroundTransparency = 1}, gui)
local cur = MR.new("TextLabel", {Size = UDim2.new(1, -60, 0, 100), Position = UDim2.fromOffset(30, 0), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBlack, TextSize = 46, TextStrokeTransparency = 0.35, TextWrapped = true}, box)
local nxt = MR.new("TextLabel", {Size = UDim2.new(1, -60, 0, 50), Position = UDim2.fromOffset(30, 108), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.fromRGB(235, 235, 235), TextTransparency = 0.35, Font = Enum.Font.GothamBold, TextSize = 24, TextStrokeTransparency = 0.7, TextWrapped = true}, box)

function music.stop()
    if music.sound then
        pcall(function() music.sound:Stop() end)
        pcall(function() music.sound:Destroy() end)
        music.sound = nil
    end
    music.lyrics = {}
    music.idx = 1
    gui.Enabled = false
    music.clearWorld()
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
    local stem = string.sub(path, 1, -5)
    for _, cand in ipairs({stem .. ".lrc", stem .. ".lrc.txt", stem .. ".txt"}) do
        local okF, has = pcall(isfile, cand)
        if okF and has then
            local okR, body = pcall(readfile, cand)
            if okR and type(body) == "string" then
                music.lyrics = parseLrc(body)
                if #music.lyrics > 0 then break end
            end
        end
    end
    music.idx = 1
    task.delay(6, function()
        if music.sound == snd and not snd.IsLoaded then
            MR.Notify("Music", "file did not load", "alert")
        end
    end)
    return true
end

local lines = {}
local worldText
local orb, halo

local function worldFolder()
    local f = workspace:FindFirstChild("MonkeyFx")
    if not f then
        f = MR.new("Folder", {Name = "MonkeyFx"}, workspace)
        MR.J:add(f)
    end
    return f
end

local EMOJI = {
    {"💔", {"heartbreak", "heartbroken", "brokenhearted"}},
    {"❤️", {"heart", "hearts"}},
    {"💋", {"kiss", "kisses", "kissing", "kissed"}},
    {"🤗", {"hug", "hugs", "hold", "holding", "embrace", "cuddle"}},
    {"💖", {"love", "loved", "lover", "lovers", "loving", "baby", "darling", "honey"}},
    {"😊", {"shy", "blush", "blushing", "crush", "cute"}},
    {"😢", {"cry", "cried", "crying", "cries", "tears", "tear", "weep"}},
    {"😔", {"sad", "lonely", "alone", "pain", "hurt", "hurts", "sorrow", "goodbye"}},
    {"😂", {"laugh", "laughing", "haha", "funny", "lol", "smile", "smiling"}},
    {"😈", {"sin", "sins", "sinner", "sinners", "devil", "hell", "evil", "demon", "danger", "dangerous", "wicked"}},
    {"🔥", {"fire", "burn", "burning", "flame", "flames", "lit", "blaze"}},
    {"😠", {"angry", "mad", "hate", "rage", "fury"}},
    {"😮", {"wow", "omg", "shock", "shocked", "crazy", "insane"}},
    {"😎", {"cool", "swag", "drip", "boss", "flex", "fresh"}},
    {"💰", {"money", "cash", "rich", "dollar", "dollars", "millionaire", "paid"}},
    {"⭐", {"star", "stars", "shine", "shining", "sparkle"}},
    {"🌙", {"moon", "night", "midnight", "tonight", "dream", "dreams", "dreaming"}},
    {"😴", {"sleep", "sleeping", "tired", "asleep"}},
    {"🤔", {"think", "thinking", "thought", "wonder", "why", "maybe", "guess"}},
    {"🎵", {"dance", "dancing", "song", "songs", "music", "sing", "singing", "melody", "beat"}}
}

local EMOJI_INDEX = {}
for _, e in ipairs(EMOJI) do
    for _, w in ipairs(e[2]) do
        if not EMOJI_INDEX[w] then EMOJI_INDEX[w] = e[1] end
    end
end

local function matchEmoji(text)
    local low = text:lower()
    if low:find("broken heart", 1, true) or low:find("break my heart", 1, true) then return "💔" end
    for word in low:gmatch("%a+") do
        if EMOJI_INDEX[word] then return EMOJI_INDEX[word] end
    end
    return nil
end

local lastEmojiAt = 0
local emojiRight = true
local viewYaw
local titleText
local titleLineObj

local function buildLine(text, elev, maxStep, withEmoji)
    local chars = {}
    for _, cp in utf8.codes(text) do
        chars[#chars + 1] = utf8.char(cp)
        if #chars >= 70 then break end
    end
    local n = #chars
    if n == 0 then return nil end
    local er = math.rad(elev)
    local R = 300
    local Rh = R * math.cos(er)
    local step = math.min(maxStep, 120 / n)
    local w = R * math.rad(step)
    local h = w * 1.7
    local model = MR.new("Model", {Name = "MonkeyLyrics3D"}, nil)
    local anchor = MR.new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new()}, model)
    model.PrimaryPart = anchor
    local labels = {}
    local mid = (n + 1) / 2
    local function glyph(ch, idx, scale)
        local theta = math.rad((idx - mid) * step)
        local pos = (CFrame.Angles(0, -theta, 0) * CFrame.new(0, 0, -Rh)).Position + Vector3.new(0, R * math.sin(er), 0)
        local part = MR.new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = Vector3.new(w * 1.05 * scale, h * scale, 0.2), CFrame = CFrame.lookAt(pos, Vector3.zero)}, model)
        local sg = MR.new("SurfaceGui", {Face = Enum.NormalId.Front, CanvasSize = Vector2.new(80, 136), LightInfluence = 0}, part)
        pcall(function() sg.Brightness = 3 end)
        local lb = MR.new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = ch, TextScaled = true, Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1, TextStrokeTransparency = 1}, sg)
        labels[#labels + 1] = lb
        return part
    end
    for i, ch in ipairs(chars) do
        if ch ~= " " then glyph(ch, i, 1) end
    end
    local emoji, emojiLabel
    if withEmoji and Cfg.Music.Emoji and os.clock() - lastEmojiAt > 5 then
        local em = matchEmoji(text)
        if em then
            lastEmojiAt = os.clock()
            local idx = emojiRight and (n + 2.2) or -1.2
            emojiRight = not emojiRight
            emoji = glyph(em, idx, 1.8)
            emojiLabel = labels[#labels]
            emojiLabel.Font = Enum.Font.SourceSans
        end
    end
    local baseLocal = emoji and emoji.CFrame
    model:PivotTo(CFrame.new(workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, viewYaw or 0, 0))
    model.Parent = worldFolder()
    return {model = model, labels = labels, born = os.clock(), dying = nil, emoji = emoji, emojiLabel = emojiLabel, base = baseLocal, anchor = anchor}
end

local shapes = {}

local function clearShapes()
    for _, s in ipairs(shapes) do
        pcall(function() s.part:Destroy() end)
        if s.box then pcall(function() s.box:Destroy() end) end
    end
    shapes = {}
end

local function buildShapes()
    local folder = worldFolder()
    local rng = Random.new(7)
    for i = 1, 16 do
        local kind = (i - 1) % 4 + 1
        local base = {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon}
        local dims = Vector3.new(1, 1, 1)
        local part, box
        if kind == 1 then
            base.Transparency = 1
            part = MR.new("Part", base, folder)
            box = MR.new("SelectionBox", {Adornee = part, LineThickness = 0.3, SurfaceTransparency = 1}, folder)
        elseif kind == 2 then
            base.Transparency = 1
            part = MR.new("WedgePart", base, folder)
            box = MR.new("SelectionBox", {Adornee = part, LineThickness = 0.3, SurfaceTransparency = 1}, folder)
        elseif kind == 3 then
            base.Shape = Enum.PartType.Cylinder
            base.Transparency = 0.35
            dims = Vector3.new(0.08, 1, 1)
            part = MR.new("Part", base, folder)
        else
            base.Shape = Enum.PartType.Ball
            base.Transparency = 0.2
            dims = Vector3.new(0.45, 0.45, 0.45)
            part = MR.new("Part", base, folder)
        end
        local az = rng:NextNumber(0, math.pi * 2)
        local el = math.rad(rng:NextNumber(8, 70))
        shapes[#shapes + 1] = {
            part = part,
            box = box,
            dims = dims,
            size = rng:NextNumber(14, 38),
            r = rng:NextNumber(220, 520),
            dir = Vector3.new(math.cos(el) * math.cos(az), math.sin(el), math.cos(el) * math.sin(az)),
            phase = rng:NextNumber(0, 6.28),
            sx = rng:NextNumber(-0.6, 0.6),
            sy = rng:NextNumber(-0.6, 0.6),
            sz = rng:NextNumber(-0.6, 0.6)
        }
    end
end

local function updateShapes(cam, col, level)
    if #shapes == 0 then buildShapes() end
    local t = os.clock()
    local cp = cam.CFrame.Position
    for _, s in ipairs(shapes) do
        local size = s.size * (1 + level * 0.35)
        s.part.Size = s.dims * size
        s.part.CFrame = CFrame.new(cp + s.dir * s.r + Vector3.new(0, math.sin(t * 0.5 + s.phase) * 8, 0)) * CFrame.Angles(t * s.sx, t * s.sy, t * s.sz)
        s.part.Color = col
        if s.box then s.box.Color3 = col end
    end
end

function music.clearWorld()
    for _, l in ipairs(lines) do pcall(function() l.model:Destroy() end) end
    lines = {}
    worldText = nil
    titleText = nil
    titleLineObj = nil
    viewYaw = nil
    clearShapes()
    if orb then orb:Destroy() orb = nil end
    if halo then halo:Destroy() halo = nil end
end

local function camYaw(cam)
    local look = cam.CFrame.LookVector
    return math.atan2(-look.X, -look.Z)
end

local lastColor = 0
local lastFrame = os.clock()

local function wrapPi(x)
    return (x + math.pi) % (math.pi * 2) - math.pi
end

local function dieLine(l)
    if l and not l.dying then l.dying = os.clock() end
end

local function updateWorld(text, cam, col, level)
    local now = os.clock()
    local dt = math.min(now - lastFrame, 0.1)
    lastFrame = now
    local target = camYaw(cam)
    if not viewYaw then viewYaw = target end
    viewYaw = viewYaw + wrapPi(target - viewYaw) * math.min(1, dt * 2.2)
    if text ~= worldText then
        worldText = text
        for _, l in ipairs(lines) do
            if not l.title then dieLine(l) end
        end
        if text and text ~= "" then
            local l = buildLine(text, 28, 2.6, true)
            if l then lines[#lines + 1] = l end
        end
    end
    local wantTitle = Cfg.Music.Title and music.names[Cfg.Music.Track] or nil
    if wantTitle then wantTitle = wantTitle:gsub("[_]+", " ") end
    if wantTitle ~= titleText then
        titleText = wantTitle
        dieLine(titleLineObj)
        titleLineObj = nil
        if titleText and titleText ~= "" then
            titleLineObj = buildLine(titleText, 22.5, 1.5, false)
            if titleLineObj then
                titleLineObj.title = true
                lines[#lines + 1] = titleLineObj
            end
        end
    end
    local recolor = now - lastColor > 0.08
    if recolor then lastColor = now end
    local pos = cam.CFrame.Position
    local rot = CFrame.new(pos) * CFrame.Angles(0, viewYaw, 0)
    local glowCol = Color3.fromHSV((col:ToHSV()), 0.82, 1)
    for i = #lines, 1, -1 do
        local l = lines[i]
        local alpha
        if l.dying then
            alpha = 1 - math.clamp((now - l.dying) / 0.4, 0, 1)
            if alpha <= 0 then
                l.model:Destroy()
                if l == titleLineObj then titleLineObj = nil end
                table.remove(lines, i)
            end
        else
            alpha = math.clamp((now - l.born) / 0.4, 0, 1)
        end
        if alpha and alpha > 0 and l.model.Parent then
            local rise = (1 - alpha) * 0.028 * 300
            l.model:PivotTo(rot * CFrame.new(0, -rise, 0))
            if l.emoji and l.base then
                l.emoji.CFrame = l.anchor.CFrame * l.base * CFrame.new(0, math.sin(now * 2 + l.born) * 2.5, 0)
            end
            if recolor then
                for _, lb in ipairs(l.labels) do
                    lb.TextTransparency = 1 - alpha
                    if lb ~= l.emojiLabel then
                        lb.TextColor3 = l.title and col:Lerp(Color3.new(1, 1, 1), 0.05) or col
                        lb.TextStrokeColor3 = glowCol
                        lb.TextStrokeTransparency = 1 - 0.55 * alpha
                    end
                end
            end
        end
    end
end

local function updateOrb(cam, col, level)
    if not orb then
        orb = MR.new("Part", {Name = "MonkeyOrb", Shape = Enum.PartType.Ball, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon}, worldFolder())
        halo = MR.new("Part", {Name = "MonkeyHalo", Shape = Enum.PartType.Ball, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Transparency = 0.8}, worldFolder())
    end
    local p = cam.CFrame.Position + Vector3.new(0.45, 0.8, -0.4).Unit * 650
    local s = 70 + level * 60
    orb.Size = Vector3.new(s, s, s)
    orb.Position = p
    orb.Color = col:Lerp(Color3.new(1, 1, 1), 0.6)
    halo.Size = Vector3.new(s * 2.4, s * 2.4, s * 2.4)
    halo.Position = p
    halo.Color = col
end

MR.bind(S.RunService.RenderStepped, function()
    local snd = music.sound
    local mc = Cfg.Music
    local cam = workspace.CurrentCamera
    if not snd or not snd.Parent or not cam then
        gui.Enabled = false
        return
    end
    snd.Volume = mc.Volume / 50
    snd.Looped = mc.Loop
    local target = math.clamp(snd.PlaybackLoudness / 400, 0, 1)
    music.level = music.level + (target - music.level) * 0.25
    local h, s0 = MR.accent():ToHSV()
    local hue = (h + math.sin(os.clock() * 0.35) * 0.05 + music.level * 0.04) % 1
    local col = Color3.fromHSV(hue, math.clamp(s0 * 0.85, 0, 1), 0.45 + 0.55 * music.level)
    local line
    local lyr = music.lyrics
    if mc.Lyrics and #lyr > 0 then
        local pos = snd.TimePosition
        local i = music.idx
        if i > #lyr or lyr[i].t > pos then i = 1 end
        while i < #lyr and lyr[i + 1].t <= pos do i = i + 1 end
        music.idx = i
        if lyr[i].t <= pos then
            line = lyr[i]
            cur.Text = line.text
            nxt.Text = lyr[i + 1] and lyr[i + 1].text or ""
        else
            cur.Text = ""
            nxt.Text = lyr[i].text
        end
    else
        cur.Text = ""
        nxt.Text = ""
    end
    gui.Enabled = mc.Lyrics and not mc.Lyrics3D and #lyr > 0
    if mc.Lyrics and mc.Lyrics3D then
        local ok, err = pcall(updateWorld, line and line.text or "", cam, Color3.fromHSV(hue, 0.35, 1), music.level)
        if not ok then MR.log("lyrics3d", err) end
    elseif worldText then
        music.clearWorld()
    end
    if mc.Sky then
        Sky.set("music", {tint = col, amount = 0.3 + 0.4 * music.level, atm = col, grad = mc.Gradient / 100, level = music.level})
        local ok, err = pcall(updateOrb, cam, col, music.level)
        if not ok then MR.log("orb", err) end
        local ok2, err2 = pcall(updateShapes, cam, Color3.fromHSV(hue, 0.55, 1), music.level)
        if not ok2 then MR.log("shapes", err2) end
    else
        Sky.release("music")
        clearShapes()
        if orb then
            orb:Destroy()
            orb = nil
            if halo then halo:Destroy() halo = nil end
        end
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
Cfg.Breadcrumbs = {Enabled = false, Life = 8}
Cfg.Spin = {Enabled = false, Speed = 10}
Cfg.SlowFall = {Enabled = false, Speed = 20}
Cfg.NoFog = {Enabled = false}
Cfg.NoShadows = {Enabled = false}
Cfg.Brightness = {Enabled = false, Value = 3}
Cfg.NoEffects = {Enabled = false}
Cfg.Stats = {Enabled = false}
Cfg.Zoom = {Enabled = false}
Cfg.FpsUnlock = {Enabled = false}
Cfg.Glow = {Enabled = false}

local function nearest(root, range, needSight, bossOnly)
    local best, bd = nil, math.huge
    local sorted = {}
    for _, m in ipairs(MR.Targets.list()) do
        local hum = MR.Targets.humanoid(m)
        local part = MR.Targets.aim(m, true)
        if hum and part and hum.Health > 0 and (not bossOnly or MR.Targets.isNamedBoss(m)) then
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
    local part = nearest(root, Cfg.CamLock.Range, true, true)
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

local crumb = {}

local function killCrumb()
    for _, o in ipairs({crumb.trail, crumb.a0, crumb.a1}) do
        if o then pcall(function() o:Destroy() end) end
    end
    crumb = {}
end

MR.loop(0.25, function()
    local c = Cfg.Breadcrumbs
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not c.Enabled or not root then
        if crumb.trail then killCrumb() end
        return
    end
    if crumb.trail and (not crumb.trail.Parent or crumb.root ~= root) then killCrumb() end
    if not crumb.trail then
        local drop = hum.RigType == Enum.HumanoidRigType.R6 and 3 or (hum.HipHeight + root.Size.Y / 2)
        local a0 = MR.new("Attachment", {Name = "MonkeyCrumb0", Position = Vector3.new(0, -(drop - 0.5), 0)}, root)
        local a1 = MR.new("Attachment", {Name = "MonkeyCrumb1", Position = Vector3.new(0, -(drop - 0.05), 0)}, root)
        local tr = MR.new("Trail", {Attachment0 = a0, Attachment1 = a1, LightEmission = 1, MinLength = 0.05, FaceCamera = true, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})}, root)
        crumb = {trail = tr, a0 = a0, a1 = a1, root = root}
    end
    local col = MR.accent()
    crumb.trail.Lifetime = c.Life / 10
    crumb.trail.Color = ColorSequence.new(col, col:Lerp(Color3.new(0, 0, 0), 0.4))
end, "breadcrumbs")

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

local glow

local function killGlow()
    if glow then pcall(function() glow:Destroy() end) glow = nil end
end

MR.loop(0.25, function()
    local hum, char = MR.humanoid()
    if Cfg.Glow.Enabled and char then
        if glow and (not glow.Parent or glow.Adornee ~= char) then killGlow() end
        if not glow then
            glow = MR.new("Highlight", {Name = "MonkeyGlow", Adornee = char, FillTransparency = 0.6, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, char)
        end
        local col = MR.accent()
        glow.FillColor = col
        glow.OutlineColor = col
    else
        killGlow()
    end
end, "glowfx")

table.insert(MR.Hooks, function()
    killCrumb()
    killGlow()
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
order[#order + 1] = 'e05f'
SRC['e05f'] = [=====[local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg

Cfg.Relics = {Enabled = false, Count = 6, Spread = 2.6, Size = 1, Trail = 1, Bounce = 0.6, Drift = 0.5, Style = 1}
Cfg.Sparks = {Enabled = false, Kills = true, Footsteps = false, Burst = 26, Life = 1.4}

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

local sparks = {}
local MAXSP = 240
local GLYPHS = {"✦", "✧", "✶", "✺"}

local function sparkBurst(pos, n, life)
    local col = MR.accent()
    local f = folder()
    for _ = 1, n do
        if #sparks >= MAXSP then
            local old = table.remove(sparks, 1)
            pcall(function() old.part:Destroy() end)
        end
        local anchor = MR.new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), Position = pos}, f)
        local bb = MR.new("BillboardGui", {Size = UDim2.fromOffset(34, 34), AlwaysOnTop = false, LightInfluence = 0}, anchor)
        local lb = MR.new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = GLYPHS[rng:NextInteger(1, #GLYPHS)], TextScaled = true, Font = Enum.Font.GothamBlack, TextColor3 = col:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.6)), TextStrokeColor3 = col, TextStrokeTransparency = 0.5}, bb)
        local a = rng:NextNumber(0, math.pi * 2)
        local up = rng:NextNumber(0.2, 1)
        local spd = rng:NextNumber(6, 16)
        sparks[#sparks + 1] = {part = anchor, label = lb, vel = Vector3.new(math.cos(a) * (1 - up * 0.5), up, math.sin(a) * (1 - up * 0.5)) * spd, born = os.clock(), life = life * rng:NextNumber(0.6, 1.1)}
    end
end

MR.bind(S.RunService.Heartbeat, function(dt)
    local now = os.clock()
    for i = #sparks, 1, -1 do
        local s = sparks[i]
        local t = (now - s.born) / s.life
        if t >= 1 or not s.part.Parent then
            pcall(function() s.part:Destroy() end)
            table.remove(sparks, i)
        else
            s.vel = s.vel * (1 - 1.8 * dt) - Vector3.new(0, 14 * dt, 0)
            s.part.Position = s.part.Position + s.vel * dt
            s.label.TextTransparency = t * t
            s.label.TextStrokeTransparency = 0.5 + 0.5 * t
        end
    end
end, "sparks")

local watched = setmetatable({}, {__mode = "k"})

local function watchZombie(z)
    if watched[z] then return end
    local hum = z:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    watched[z] = true
    local root = z:FindFirstChild("HumanoidRootPart") or z.PrimaryPart
    local c = hum.Died:Connect(function()
        if Cfg.Sparks.Enabled and Cfg.Sparks.Kills and root and root.Parent then
            sparkBurst(root.Position, math.floor(Cfg.Sparks.Burst + 0.5), Cfg.Sparks.Life)
        end
    end)
    MR.J:add(c)
end

MR.loop(1, function()
    if not Cfg.Sparks.Enabled then return end
    local zs = workspace:FindFirstChild("Zombie Storage")
    if not zs then return end
    for _, z in ipairs(zs:GetChildren()) do
        if z:IsA("Model") then pcall(watchZombie, z) end
    end
end, "sparkwatch")

local stepAt = 0

MR.loop(0.05, function()
    local c = Cfg.Sparks
    if not (c.Enabled and c.Footsteps) then return end
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not hum or not root then return end
    if hum.MoveDirection.Magnitude < 0.1 or hum.FloorMaterial == Enum.Material.Air then return end
    local now = os.clock()
    if now - stepAt < 0.12 then return end
    stepAt = now
    sparkBurst(root.Position - Vector3.new(0, 2.8, 0), 1, c.Life * 0.6)
end, "sparksteps")

table.insert(MR.Hooks, function()
    killRelics()
    for _, s in ipairs(sparks) do pcall(function() s.part:Destroy() end) end
    sparks = {}
end)

return "e05f"
]=====]
order[#order + 1] = 'e05g'
SRC['e05g'] = [=====[local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg

Cfg.AirStuck = {Enabled = false}
Cfg.AutoJump = {Enabled = false, Always = false}
Cfg.Spider = {Enabled = false, Speed = 25}
Cfg.AntiVoid = {Enabled = false, Depth = 60}

local function params(char)
    local p = RaycastParams.new()
    p.FilterType = Enum.RaycastFilterType.Exclude
    local ex = {char}
    local fx = workspace:FindFirstChild("MonkeyFx")
    if fx then ex[#ex + 1] = fx end
    local zs = workspace:FindFirstChild("Zombie Storage")
    if zs then ex[#ex + 1] = zs end
    p.FilterDescendantsInstances = ex
    return p
end

local stuckRoot, stuckCF

local function releaseStuck()
    if stuckRoot and stuckRoot.Parent then
        pcall(function() stuckRoot.Anchored = false end)
    end
    stuckRoot, stuckCF = nil, nil
end

MR.bind(S.RunService.Heartbeat, function()
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not Cfg.AirStuck.Enabled or not root then
        if stuckRoot then releaseStuck() end
        return
    end
    if stuckRoot ~= root then
        releaseStuck()
        stuckRoot, stuckCF = root, root.CFrame
        root.Anchored = true
    end
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
end, "airstuck")

MR.bind(S.RunService.Heartbeat, function()
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not hum or not root then return end
    local c = Cfg.AutoJump
    if c.Enabled then
        local grounded = hum.FloorMaterial ~= Enum.Material.Air
        if grounded and hum.MoveDirection.Magnitude > 0.1 then
            if c.Always then
                hum.Jump = true
            else
                local dir = hum.MoveDirection.Unit
                local low = workspace:Raycast(root.Position - Vector3.new(0, 2, 0), dir * 3, params(char))
                if low then
                    local high = workspace:Raycast(root.Position + Vector3.new(0, 3.5, 0), dir * 3, params(char))
                    if not high then hum.Jump = true end
                end
            end
        end
    end
    local sp = Cfg.Spider
    if sp.Enabled and hum.MoveDirection.Magnitude > 0.1 then
        local dir = hum.MoveDirection.Unit
        local hit = workspace:Raycast(root.Position, dir * 2.6, params(char))
        if hit and math.abs(hit.Normal.Y) < 0.5 then
            local v = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(v.X * 0.2, sp.Speed, v.Z * 0.2)
        end
    end
end, "autojump")

local safeCF
local safeAt = 0

MR.bind(S.RunService.Heartbeat, function()
    local c = Cfg.AntiVoid
    if not c.Enabled then
        safeCF = nil
        return
    end
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not hum or not root then return end
    local now = os.clock()
    if hum.FloorMaterial ~= Enum.Material.Air and now - safeAt > 0.25 then
        safeAt = now
        safeCF = root.CFrame
    end
    if safeCF and root.Position.Y < safeCF.Position.Y - c.Depth then
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = safeCF + Vector3.new(0, 4, 0)
    end
end, "antivoid")

table.insert(MR.Hooks, releaseStuck)

return "e05g"
]=====]
order[#order + 1] = 'e05h'
SRC['e05h'] = [=====[local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg

Cfg.Coins = {Enabled = false, Range = 150, Mode = 2, Tap = 0.1, Names = "goldcoin,coin,cash,money,gold,loot,gem,token,reward"}

local function fx()
    local f = workspace:FindFirstChild("MonkeyFx")
    if not f then
        f = MR.new("Folder", {Name = "MonkeyFx"}, workspace)
        MR.J:add(f)
    end
    return f
end

local CR = {tpl = nil, n = 0, logged = 0, notified = false, warned = false}
MR.CoinRemote = CR

local function remotesFolder()
    return S.ReplicatedStorage:FindFirstChild("Remotes")
end

local function describe(v, depth)
    local t = typeof(v)
    if t == "Instance" then return "Instance(" .. v.ClassName .. " " .. v:GetFullName() .. ")" end
    if t == "table" then
        if (depth or 0) > 2 then return "table" end
        local parts = {}
        local n = 0
        for k, x in pairs(v) do
            n = n + 1
            if n > 8 then
                parts[#parts + 1] = "..."
                break
            end
            parts[#parts + 1] = tostring(k) .. "=" .. describe(x, (depth or 0) + 1)
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    return t .. "(" .. tostring(v) .. ")"
end

local function dump(tag, ...)
    if CR.logged >= 14 then return end
    CR.logged = CR.logged + 1
    local packed = table.pack(...)
    local parts = {}
    for i = 1, packed.n do parts[i] = describe(packed[i]) end
    local line = tag .. " " .. table.concat(parts, " | ")
    pcall(function()
        if writefile then
            if makefolder and isfolder and not isfolder("MonkeyRush") then makefolder("MonkeyRush") end
            local old = (isfile and isfile("MonkeyRush/coin-remote.txt")) and readfile("MonkeyRush/coin-remote.txt") or ""
            writefile("MonkeyRush/coin-remote.txt", old .. line .. "\n")
        end
    end)
end

local hookOld
local collectRemote

local function hookHandler(self, ...)
    if collectRemote and self == collectRemote and MR.Alive then
        local m = getnamecallmethod()
        if m == "FireServer" and not checkcaller() then
            CR.tpl = table.pack(...)
            CR.n = CR.n + 1
            pcall(dump, "CollectGold", ...)
            if not CR.notified and MR.Notify then
                CR.notified = true
                MR.Notify("Coins", "learned the collect payload", false, 3)
            end
            if MR.Caps.setnc then pcall(setnamecallmethod, m) end
        end
    end
    return hookOld(self, ...)
end

MR.loop(1, function()
    local rf = remotesFolder()
    if not rf then return end
    local cr = rf:FindFirstChild("CollectGold")
    if cr and cr ~= collectRemote then collectRemote = cr end
    local gd = rf:FindFirstChild("GoldDropped")
    if gd and gd:IsA("RemoteEvent") and not CR.dropConn then
        CR.dropConn = gd.OnClientEvent:Connect(function(...)
            pcall(dump, "GoldDropped", ...)
        end)
        MR.J:add(CR.dropConn)
    end
    if not hookOld and MR.Caps.hookmeta then
        pcall(function()
            hookOld = hookmetamethod(game, "__namecall", type(newcclosure) == "function" and newcclosure(hookHandler) or hookHandler)
        end)
    end
end, "coinremote")

local function fireCollect(coin)
    local tpl = CR.tpl
    if not tpl or not collectRemote then return false end
    local args = {}
    for i = 1, tpl.n do
        local v = tpl[i]
        if typeof(v) == "Instance" and v:IsA("BasePart") then v = coin end
        args[i] = v
    end
    return pcall(function() collectRemote:FireServer(table.unpack(args, 1, tpl.n)) end)
end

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
    local here = root.Position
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
    elseif c.Mode == 4 then
        if not CR.tpl then
            if not CR.warned and MR.Notify then
                CR.warned = true
                MR.Notify("Coins", "pick up one coin normally first so I can learn the payload", "alert")
            end
            return
        end
        for _, inst in ipairs(list) do fireCollect(inst) end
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
        local home = root.CFrame
        local cam = workspace.CurrentCamera
        local pin
        if cam then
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
    local gold = workspace:FindFirstChild("GoldDrops")
    local sample = gold and gold:FindFirstChildWhichIsA("BasePart", true)
    if sample then
        lines[#lines + 1] = "sample coin " .. sample:GetFullName()
        for k, v in pairs(sample:GetAttributes()) do lines[#lines + 1] = "attr " .. tostring(k) .. "=" .. tostring(v) end
        for _, d in ipairs(sample:GetDescendants()) do lines[#lines + 1] = "child " .. d.ClassName .. " " .. d.Name end
        lines[#lines + 1] = "anchored=" .. tostring(sample.Anchored) .. " cancollide=" .. tostring(sample.CanCollide) .. " owner=" .. tostring(pcall(function() return sample:GetNetworkOwner() end))
        for k, v in pairs(sample.Parent:GetAttributes()) do lines[#lines + 1] = "parentattr " .. tostring(k) .. "=" .. tostring(v) end
    end
    local RS = S.ReplicatedStorage
    for _, d in ipairs(RS:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("BindableEvent") then
            local low = string.lower(d.Name)
            if string.find(low, "gold", 1, true) or string.find(low, "coin", 1, true) or string.find(low, "collect", 1, true) or string.find(low, "pick", 1, true) or string.find(low, "drop", 1, true) or string.find(low, "loot", 1, true) then
                lines[#lines + 1] = "remote " .. d.ClassName .. " " .. d:GetFullName()
            end
        end
    end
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

return "e05h"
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
UI.defaultAccent = Color3.fromRGB(128, 33, 94)
UI.hue = UI.defaultAccent:ToHSV()
UI.touch = S.UserInputService.TouchEnabled
MR.UI = UI

C.accent = UI.defaultAccent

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

function UI.setAccent(color)
    UI.hue = color:ToHSV()
    C.accent = color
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
local camLock = Combat:module("Boss Camera Lock", function(on) Cfg.CamLock.Enabled = on end)
camLock:slider("Smoothness", 5, 100, Cfg.CamLock.Smooth, function(v) Cfg.CamLock.Smooth = v end, 5, function(v) return v .. "%" end)
camLock:slider("Range", 0, 500, Cfg.CamLock.Range, function(v) Cfg.CamLock.Range = v end, 10, function(v) return v == 0 and "unlimited" or tostring(v) end)
Combat:module("Face Target", function(on) Cfg.FaceTarget.Enabled = on end)

Visuals:module("ESP", function(on) Cfg.Visual.ESP = on end)
Visuals:module("Tracers", function(on) Cfg.Visual.Tracers = on end)
Visuals:module("NameTags", function(on) Cfg.Visual.NameTags = on end)
local crumbMod = Visuals:module("Breadcrumbs", function(on) Cfg.Breadcrumbs.Enabled = on end)
crumbMod:slider("Lifetime", 2, 30, Cfg.Breadcrumbs.Life, function(v) Cfg.Breadcrumbs.Life = v end, 1, function(v) return v .. " s" end)
local fov = Visuals:module("FOV", function(on) Cfg.FOV.Enabled = on end)
fov:slider("Field of view", 30, 120, Cfg.FOV.Value, function(v) Cfg.FOV.Value = v end)

local speed = Movement:module("Speed", function(on) Cfg.Speed.Enabled = on end)
speed:slider("Speed", 16, 120, Cfg.Speed.Value, function(v) Cfg.Speed.Value = v end)
speed:slider("Contact range", 1, 20, Cfg.Speed.Range, function(v) Cfg.Speed.Range = v end)
local fly = Movement:module("Fly", function(on) Cfg.Fly.Enabled = on end)
fly:slider("Speed", 10, 150, Cfg.Fly.Speed, function(v) Cfg.Fly.Speed = v end)
local spinMod = Movement:module("Spin", function(on) Cfg.Spin.Enabled = on end)
spinMod:slider("Speed", 1, 30, Cfg.Spin.Speed, function(v) Cfg.Spin.Speed = v end)
local sfMod = Movement:module("Slow Fall", function(on) Cfg.SlowFall.Enabled = on end)
sfMod:slider("Fall speed", 5, 60, Cfg.SlowFall.Speed, function(v) Cfg.SlowFall.Speed = v end, 5)
Movement:module("No Clip", function(on) Cfg.NoClip.Enabled = on end)
Movement:module("Air Stuck", function(on) Cfg.AirStuck.Enabled = on end)
local ajMod = Movement:module("Auto Jump", function(on) Cfg.AutoJump.Enabled = on end)
ajMod:toggle("Always jump", Cfg.AutoJump.Always, function(v) Cfg.AutoJump.Always = v end)
local spMod = Movement:module("Spider", function(on) Cfg.Spider.Enabled = on end)
spMod:slider("Climb speed", 10, 60, Cfg.Spider.Speed, function(v) Cfg.Spider.Speed = v end, 5)
local avMod = Movement:module("Anti Void", function(on) Cfg.AntiVoid.Enabled = on end)
avMod:slider("Fall depth", 20, 300, Cfg.AntiVoid.Depth, function(v) Cfg.AntiVoid.Depth = v end, 10)
Movement:module("Infinite Jump", function(on) Cfg.InfJump.Enabled = on end)

World:module("Fullbright", function(on) Cfg.Fullbright.Enabled = on end)
local tm = World:module("Time", function(on) Cfg.Time.Enabled = on end)
tm:slider("Clock time", 0, 24, Cfg.Time.Value, function(v) Cfg.Time.Value = v end, 0.5, function(v) return string.format("%.1f", v) end)
local grav = World:module("Gravity", function(on) Cfg.Gravity.Enabled = on end)
grav:slider("Gravity", 10, 300, Cfg.Gravity.Value, function(v) Cfg.Gravity.Value = v end, 5)

local cape = Cosmetics:module("Cape", function(on) Cfg.Cape.Enabled = on end)
cape:slider("Length", 2, 7, Cfg.Cape.Length, function(v) Cfg.Cape.Length = v end, 0.5)
local jumpMod = Cosmetics:module("Jump Circles", function(on) Cfg.JumpFx.Enabled = on end)
jumpMod:slider("Size", 0.5, 3, Cfg.JumpFx.Size, function(v) Cfg.JumpFx.Size = v end, 0.1)
jumpMod:slider("Duration", 0.3, 3, Cfg.JumpFx.Duration, function(v) Cfg.JumpFx.Duration = v end, 0.1)
local relMod = Cosmetics:module("Floating Relics", function(on) Cfg.Relics.Enabled = on end)
relMod:slider("Style", 1, MR.RelicStyleCount, Cfg.Relics.Style, function(v) Cfg.Relics.Style = math.floor(v + 0.5) end, 1, function(v) return MR.relicStyle(math.floor(v + 0.5)) end)
relMod:slider("Count", 1, 32, Cfg.Relics.Count, function(v) Cfg.Relics.Count = math.floor(v + 0.5) end, 1)
relMod:slider("Size", 0.5, 2.5, Cfg.Relics.Size, function(v) Cfg.Relics.Size = v end, 0.1)
relMod:slider("Spread", 1.2, 6, Cfg.Relics.Spread, function(v) Cfg.Relics.Spread = v end, 0.1)
relMod:slider("Trail length", 0.2, 3, Cfg.Relics.Trail, function(v) Cfg.Relics.Trail = v end, 0.1)
relMod:slider("Bounce", 0.1, 0.95, Cfg.Relics.Bounce, function(v) Cfg.Relics.Bounce = v end, 0.05)
relMod:slider("Drift", 0, 2.5, Cfg.Relics.Drift, function(v) Cfg.Relics.Drift = v end, 0.1)
local spkMod = Cosmetics:module("Sparks", function(on) Cfg.Sparks.Enabled = on end)
spkMod:toggle("Zombie kill burst", Cfg.Sparks.Kills, function(v) Cfg.Sparks.Kills = v end)
spkMod:toggle("Footsteps", Cfg.Sparks.Footsteps, function(v) Cfg.Sparks.Footsteps = v end)
spkMod:slider("Burst size", 4, 80, Cfg.Sparks.Burst, function(v) Cfg.Sparks.Burst = v end, 1)
spkMod:slider("Lifetime", 0.3, 4, Cfg.Sparks.Life, function(v) Cfg.Sparks.Life = v end, 0.1)
Cosmetics:module("Glow", function(on) Cfg.Glow.Enabled = on end)
Cosmetics:module("Headless", function(on) Cfg.Headless.Enabled = on end)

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
mus:slider("Sky gradient", 0, 100, Cfg.Music.Gradient, function(v) Cfg.Music.Gradient = v end, 5)
mus:toggle("Stars and bokeh", Cfg.Music.Stars, function(v) Cfg.Music.Stars = v end)
mus:toggle("Lyric emoji", Cfg.Music.Emoji, function(v) Cfg.Music.Emoji = v end)
mus:toggle("Song title in sky", Cfg.Music.Title, function(v) Cfg.Music.Title = v end)
mus:toggle("3D lyrics in sky", Cfg.Music.Lyrics3D, function(v) Cfg.Music.Lyrics3D = v end)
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

local coinMod = Misc:module("Coin Collector", function(on) Cfg.Coins.Enabled = on end)
coinMod:slider("Range", 20, 400, Cfg.Coins.Range, function(v) Cfg.Coins.Range = v end, 10)
coinMod:slider("Method", 1, 4, Cfg.Coins.Mode, function(v) Cfg.Coins.Mode = math.floor(v + 0.5) end, 1, function(v) local m = {"Pull to me", "Teleport tap", "Touch", "Remote (silent)"} return m[math.floor(v + 0.5)] end)
coinMod:slider("Tap time", 0.04, 0.3, Cfg.Coins.Tap, function(v) Cfg.Coins.Tap = v end, 0.01, function(v) return string.format("%.2fs", v) end)
coinMod:button("Scan nearby coins", function() pcall(MR.coinScan) end)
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
local THEMES = {
    {"Video Pink", UI.defaultAccent},
    {"Hot Pink", Color3.fromHSV(320 / 360, 0.75, 1)},
    {"Purple", Color3.fromRGB(129, 0, 255)},
    {"Red", Color3.fromHSV(0, 1, 1)},
    {"Orange", Color3.fromHSV(0.07, 1, 1)},
    {"Yellow", Color3.fromHSV(0.14, 1, 1)},
    {"Green", Color3.fromHSV(0.33, 1, 1)},
    {"Cyan", Color3.fromHSV(0.5, 1, 1)},
    {"Blue", Color3.fromHSV(0.62, 1, 1)}
}
UI.themeIndex = 1
UI.THEMES = THEMES
local hueSlider
local themeSlider
function UI.setTheme(i)
    i = math.clamp(math.floor(i + 0.5), 1, #THEMES)
    UI.themeIndex = i
    UI.setAccent(THEMES[i][2])
    if hueSlider then hueSlider.set(math.floor(UI.hue * 360 + 0.5), true) end
    if themeSlider then themeSlider.set(i, true) end
end
themeSlider = UI.optSlider(settings, "Theme", 1, #THEMES, 1, function(v) UI.setTheme(v) end, 1, function(v) return THEMES[math.floor(v + 0.5)][1] end)
hueSlider = UI.optSlider(settings, "Hue", 0, 360, math.floor(UI.hue * 360 + 0.5), function(v) UI.setHue(v / 360) end)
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
local star = MR.new("TextButton", {Size = UDim2.fromOffset(44, 44), Position = UDim2.new(1, -52, 0, 8), BackgroundColor3 = Color3.new(0, 0, 0), Text = "", AutoButtonColor = false}, starGui)
MR.new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, star)
MR.new("UIAspectRatioConstraint", {AspectRatio = 1}, star)
local spinner = MR.new("Frame", {Size = UDim2.fromOffset(36, 36), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1}, star)
local function edge(a, b)
    local d = b - a
    MR.new("Frame", {Size = UDim2.fromOffset(d.Magnitude + 3, 3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2), Rotation = math.deg(math.atan2(d.Y, d.X)), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, spinner)
end
for _, base in ipairs({-90, 90}) do
    local pts = {}
    for k = 0, 2 do
        local ang = math.rad(base + k * 120)
        pts[k + 1] = Vector2.new(18 + 14.5 * math.cos(ang), 18 + 14.5 * math.sin(ang))
    end
    edge(pts[1], pts[2])
    edge(pts[2], pts[3])
    edge(pts[3], pts[1])
end
MR.bind(S.RunService.RenderStepped, function()
    spinner.Rotation = (os.clock() * 60) % 360
end, "starspin")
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
    local out = {opts = {}, pos = {}, on = {}, themeName = UI.THEMES[UI.themeIndex][1]}
    for _, mod in ipairs(UI.mods) do
        if mod.label then
            local key = mod.win .. "/" .. mod.label
            if mod.opts then
                local t = {}
                for name, api in pairs(mod.opts) do
                    if not SKIP[name] and api.get then t[name] = api.get() end
                end
                out.opts[key] = t
            end
            out.on[key] = mod.enabled and true or false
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
    if type(data.on) == "table" then
        for _, mod in ipairs(UI.mods) do
            if data.on[mod.win .. "/" .. mod.label] == true and mod.set then
                local ok, err = pcall(mod.set, true)
                if not ok then MR.log("config", err) end
            end
        end
    end
    if type(data.themeName) == "string" then
        for i, t in ipairs(UI.THEMES) do
            if t[1] == data.themeName then
                UI.setTheme(i)
                break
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