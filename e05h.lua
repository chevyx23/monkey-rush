local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg

Cfg.Coins = {Enabled = false, Range = 150, Mode = 1, Tap = 0.25, Delay = 0.4}

local drops = {}
local collectRemote
local dropConn

local function fx()
    local f = workspace:FindFirstChild("MonkeyFx")
    if not f then
        f = MR.new("Folder", {Name = "MonkeyFx"}, workspace)
        MR.J:add(f)
    end
    return f
end

MR.loop(1, function()
    local rf = S.ReplicatedStorage:FindFirstChild("Remotes")
    if not rf then return end
    local cr = rf:FindFirstChild("CollectGold")
    if cr and cr:IsA("RemoteEvent") then collectRemote = cr end
    local gd = rf:FindFirstChild("GoldDropped")
    if gd and gd:IsA("RemoteEvent") and not dropConn then
        dropConn = gd.OnClientEvent:Connect(function(id, amount, pos)
            if type(id) == "string" and typeof(pos) == "Vector3" then
                drops[id] = {id = id, amount = amount, pos = pos, at = os.clock(), tries = 0, nextAt = 0}
            end
        end)
        MR.J:add(dropConn)
    end
end, "coinremote")

local function collect(d)
    d.tries = d.tries + 1
    d.nextAt = os.clock() + 1.2
    if collectRemote then pcall(function() collectRemote:FireServer(d.id) end) end
    if d.tries >= 3 then drops[d.id] = nil end
end

MR.loop(0.15, function()
    local c = Cfg.Coins
    if not c.Enabled then
        if next(drops) then drops = {} end
        return
    end
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not root or not collectRemote then return end
    local now = os.clock()
    local here = root.Position
    local list = {}
    for id, d in pairs(drops) do
        if now - d.at > 90 then
            drops[id] = nil
        elseif now - d.at >= c.Delay and now >= d.nextAt and (d.pos - here).Magnitude <= c.Range then
            list[#list + 1] = d
        end
    end
    if #list == 0 then return end
    if c.Mode == 1 then
        for _, d in ipairs(list) do collect(d) end
        return
    end
    table.sort(list, function(x, y) return (x.pos - here).Magnitude < (y.pos - here).Magnitude end)
    local spots = {}
    for _, d in ipairs(list) do
        local hit
        for _, sp in ipairs(spots) do
            if (sp.pos - d.pos).Magnitude < 6 then
                hit = sp
                break
            end
        end
        if hit then
            hit.ids[#hit.ids + 1] = d
        elseif #spots < 4 then
            spots[#spots + 1] = {pos = d.pos, ids = {d}}
        end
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
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then pcall(function() p.LocalTransparencyModifier = 1 end) end
        end
    end
    for _, sp in ipairs(spots) do
        pcall(function()
            root.CFrame = CFrame.new(sp.pos + Vector3.new(0, 2, 0))
            root.AssemblyLinearVelocity = Vector3.zero
        end)
        task.wait(c.Tap)
        for _, d in ipairs(sp.ids) do collect(d) end
        task.wait(0.03)
    end
    pcall(function()
        root.CFrame = home
        root.AssemblyLinearVelocity = Vector3.zero
    end)
    if pin then
        if cam and hum and hum.Parent then cam.CameraSubject = hum end
        pin:Destroy()
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then pcall(function() p.LocalTransparencyModifier = 0 end) end
        end
    end
end, "coins")

function MR.coinScan()
    local lines = {"remote=" .. tostring(collectRemote ~= nil), "listening=" .. tostring(dropConn ~= nil)}
    local n = 0
    local now = os.clock()
    for id, d in pairs(drops) do
        n = n + 1
        if n <= 30 then
            lines[#lines + 1] = id .. " amount=" .. tostring(d.amount) .. " age=" .. string.format("%.1f", now - d.at) .. " tries=" .. d.tries
        end
    end
    lines[#lines + 1] = "tracked=" .. n
    local text = table.concat(lines, "\n")
    pcall(function()
        if writefile then
            if makefolder and isfolder and not isfolder("MonkeyRush") then makefolder("MonkeyRush") end
            writefile("MonkeyRush/coin-scan.txt", text)
        end
    end)
    if MR.Notify then MR.Notify("Coins", n .. " drops tracked", false, 3) end
    return text
end

return "e05h"
