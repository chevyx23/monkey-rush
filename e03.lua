local MR = ...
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

A.Hurt = {}

local function watchHealth(hum)
    local last = hum.Health
    MR.bind(hum.HealthChanged, function(h)
        if h < last then
            local char = LP.Character
            local root = char and MR.rootOf(char)
            local near = {}
            if root then
                for _, m in ipairs(MR.Targets.list()) do
                    local part = MR.Targets.root(m)
                    if part then
                        local d = (part.Position - root.Position).Magnitude
                        if d < 30 then near[#near + 1] = m.Name .. " " .. string.format("%.1f", d) end
                    end
                end
            end
            A.Hurt[#A.Hurt + 1] = string.format("%.2f hp %.0f -> %.0f near: %s", os.clock(), last, h, #near > 0 and table.concat(near, ", ") or "nothing within 30 studs")
            if #A.Hurt > 30 then table.remove(A.Hurt, 1) end
        end
        last = h
    end, "hurt")
end

local function trackCharacter(char)
    local hum = char:WaitForChild("Humanoid", 10)
    if hum then watchHealth(hum) end
end

if LP.Character then task.spawn(trackCharacter, LP.Character) end
MR.bind(LP.CharacterAdded, function(c) task.spawn(trackCharacter, c) end, "hurt")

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

function A.report()
    local out = {"MonkeyRush " .. MR.Version .. " diagnostics", "time " .. os.date("%Y-%m-%d %H:%M:%S"), "placeId " .. tostring(game.PlaceId), ""}
    out[#out + 1] = "== equipped tool =="
    local ch = LP.Character
    local eq = ch and ch:FindFirstChildOfClass("Tool")
    if eq then
        out[#out + 1] = eq.Name .. " isGun=" .. tostring(A.isGun and A.isGun(eq))
        for _, c in ipairs(eq:GetChildren()) do
            out[#out + 1] = "  " .. c.ClassName .. " " .. c.Name
        end
    else
        out[#out + 1] = "none equipped"
    end
    out[#out + 1] = ""
    out[#out + 1] = "== captured shot templates =="
    local any = false
    for toolName, list in pairs(A.Templates) do
        for _, t in ipairs(list) do
            any = true
            out[#out + 1] = toolName .. " via " .. t.method .. " " .. t.path
            out[#out + 1] = "  args: " .. serialize(t.args, 0)
            out[#out + 1] = "  originOffset(handle space): " .. tostring(t.originOffset)
        end
    end
    if not any then out[#out + 1] = "none captured" end
    out[#out + 1] = ""
    out[#out + 1] = "== payload shape diff (ours vs real) =="
    if #A.Diffs == 0 then out[#out + 1] = "none recorded" end
    for _, d in ipairs(A.Diffs) do out[#out + 1] = d end
    out[#out + 1] = ""
    out[#out + 1] = "== real gun fire rate (from calls seen while learning) =="
    local n, first, last = 0, nil, nil
    for _, c in ipairs(A.Calls) do
        if c.shot then
            n = n + 1
            first = first or c.t
            last = c.t
        end
    end
    if n > 1 and last > first then
        out[#out + 1] = string.format("%d shots in %.2f s = %.1f shots/s", n, last - first, (n - 1) / (last - first))
    else
        out[#out + 1] = "not enough shots captured"
    end
    out[#out + 1] = ""
    out[#out + 1] = "== aura stats (since Aura was last turned on) =="
    local st = A.Stats
    if st and st.shots > 0 then
        local dt = math.max((st.stop or os.clock()) - st.since, 0.001)
        out[#out + 1] = string.format("shots sent %d in %.1f s = %.1f/s, targets per tick %s, fire rate %s", st.shots, dt, st.shots / dt, tostring(MR.Cfg.Aura.Targets), tostring(MR.Cfg.Aura.Rate))
        out[#out + 1] = string.format("damage seen on targets %.0f = %.1f/s (approximate)", st.damage, st.damage / dt)
    else
        out[#out + 1] = "no aura shots recorded"
    end
    out[#out + 1] = ""
    out[#out + 1] = "== remote calls seen while learning (latest last) =="
    for _, c in ipairs(A.Calls) do
        out[#out + 1] = c.method .. " " .. c.path .. " tool=" .. c.tool .. " shot=" .. tostring(c.shot) .. " " .. c.args
    end
    out[#out + 1] = ""
    out[#out + 1] = "== times your health dropped (latest last) =="
    if #A.Hurt == 0 then out[#out + 1] = "none recorded" end
    for _, h in ipairs(A.Hurt) do out[#out + 1] = h end
    out[#out + 1] = ""
    out[#out + 1] = "== remotes in ReplicatedStorage =="
    local rc = 0
    for _, c in ipairs(MR.S.ReplicatedStorage:GetDescendants()) do
        if c:IsA("RemoteEvent") or c:IsA("RemoteFunction") then
            rc = rc + 1
            if rc > 120 then break end
            out[#out + 1] = c.ClassName .. " " .. pathOf(c)
        end
    end
    if rc == 0 then out[#out + 1] = "none found" end
    out[#out + 1] = ""
    out[#out + 1] = "== swallowed script errors =="
    local n = 0
    for k, e in pairs(MR.Errors) do
        n = n + 1
        if n > 40 then break end
        out[#out + 1] = e.n .. "x " .. k
    end
    if n == 0 then out[#out + 1] = "none" end
    return table.concat(out, "\n")
end

return "e03"
