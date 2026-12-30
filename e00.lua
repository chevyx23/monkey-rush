local MR = ...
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
    Silent = {Enabled = false, AutoShoot = true, Headshot = true, Range = 0, Tracer = true, Priority = 1},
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
