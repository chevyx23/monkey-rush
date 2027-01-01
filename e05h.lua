local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg

Cfg.Coins = {Enabled = false, Range = 150, Mode = 2, Tap = 0.35, Delay = 0.4}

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

local dbg = {}
local dbgDirty = false

local function note(text)
    if #dbg >= 120 then return end
    dbg[#dbg + 1] = string.format("%.2f ", os.clock()) .. text
    dbgDirty = true
end

local function rootDist(pos)
    local _, char = MR.humanoid()
    local r = char and MR.rootOf(char)
    if not r then return -1 end
    return math.floor((r.Position - pos).Magnitude * 10) / 10
end

MR.loop(2, function()
    if not dbgDirty then return end
    dbgDirty = false
    pcall(function()
        if writefile then
            if makefolder and isfolder and not isfolder("MonkeyRush") then makefolder("MonkeyRush") end
            writefile("MonkeyRush/coin-debug.txt", table.concat(dbg, "\n"))
        end
    end)
end, "coindbg")

local goldSrc, goldKind, goldLast

local function goldMatch(name)
    local low = string.lower(name)
    return string.find(low, "gold", 1, true) or string.find(low, "coin", 1, true) or string.find(low, "cash", 1, true) or string.find(low, "money", 1, true)
end

local function findGold()
    local ls = LP:FindFirstChild("leaderstats")
    if ls then
        for _, v in ipairs(ls:GetChildren()) do
            if v:IsA("ValueBase") and goldMatch(v.Name) then return v, "value" end
        end
    end
    for k, v in pairs(LP:GetAttributes()) do
        if type(v) == "number" and goldMatch(k) then return k, "attr" end
    end
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextLabel") and goldMatch(d.Name) and string.find(d.Text, "%d") then return d, "label" end
        end
    end
    return nil
end

local function readGold()
    if goldKind == "value" then return goldSrc.Value end
    if goldKind == "attr" then return LP:GetAttribute(goldSrc) end
    if goldKind == "label" then return goldSrc.Text end
end

MR.loop(0.5, function()
    if not goldSrc then
        goldSrc, goldKind = findGold()
        if goldSrc then
            note("GOLD source " .. goldKind .. " " .. (typeof(goldSrc) == "Instance" and goldSrc:GetFullName() or tostring(goldSrc)))
            goldLast = readGold()
            note("GOLD start " .. tostring(goldLast))
        end
        return
    end
    if typeof(goldSrc) == "Instance" and not goldSrc.Parent then
        goldSrc = nil
        return
    end
    local now = readGold()
    if now ~= goldLast then
        note("GOLD " .. tostring(goldLast) .. " -> " .. tostring(now))
        goldLast = now
    end
end, "goldprobe")

local hookOld

local function hookHandler(self, ...)
    if collectRemote and self == collectRemote and MR.Alive then
        local m = getnamecallmethod()
        if m == "FireServer" and not checkcaller() then
            local n = select("#", ...)
            local id = ...
            local d = type(id) == "string" and drops[id]
            if d then
                local near = -1
                local _, ch = MR.humanoid()
                local rt = ch and MR.rootOf(ch)
                local gf = workspace:FindFirstChild("GoldDrops")
                if rt and gf then
                    for _, p in ipairs(gf:GetChildren()) do
                        if p:IsA("BasePart") then
                            local m = (p.Position - rt.Position).Magnitude
                            if near < 0 or m < near then near = m end
                        end
                    end
                end
                note("GAME fire " .. id .. " args=" .. n .. " since drop=" .. string.format("%.2f", os.clock() - d.at) .. " distDrop=" .. rootDist(d.pos) .. " nearestCoinPart=" .. string.format("%.1f", near) .. " ours=" .. tostring(d.tries > 0) .. " done=" .. tostring(d.done))
            else
                note("GAME fire unknown id args=" .. n)
            end
            if MR.Caps.setnc then pcall(setnamecallmethod, m) end
        end
    end
    return hookOld(self, ...)
end

MR.loop(1, function()
    local rf = S.ReplicatedStorage:FindFirstChild("Remotes")
    if not rf then return end
    local cr = rf:FindFirstChild("CollectGold")
    if cr and cr:IsA("RemoteEvent") then collectRemote = cr end
    if not MR.remoteListed then
        MR.remoteListed = true
        local names = {}
        for _, r in ipairs(rf:GetChildren()) do names[#names + 1] = r.ClassName .. ":" .. r.Name end
        note("REMOTES " .. table.concat(names, ", "))
    end
    if not hookOld and collectRemote and MR.Caps.hookmeta then
        pcall(function()
            hookOld = hookmetamethod(game, "__namecall", type(newcclosure) == "function" and newcclosure(hookHandler) or hookHandler)
        end)
    end
    local gd = rf:FindFirstChild("GoldDropped")
    if gd and gd:IsA("RemoteEvent") and not dropConn then
        dropConn = gd.OnClientEvent:Connect(function(id, amount, pos)
            if type(id) == "string" and typeof(pos) == "Vector3" then
                drops[id] = {id = id, amount = amount, pos = pos, at = os.clock(), tries = 0, nextAt = 0}
                note("DROP " .. id .. " amount=" .. tostring(amount) .. " dist=" .. rootDist(pos))
            end
        end)
        MR.J:add(dropConn)
    end
end, "coinremote")

local function collect(d)
    d.tries = d.tries + 1
    d.nextAt = os.clock() + 1.2
    if collectRemote then
        pcall(function() collectRemote:FireServer(d.id) end)
        note("OURS fire " .. d.id .. " try=" .. d.tries .. " mode=" .. Cfg.Coins.Mode .. " dist=" .. rootDist(d.pos))
    end
    if d.tries >= 3 then d.done = true end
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
        if now - d.at > 150 then
            drops[id] = nil
        elseif not d.done and now - d.at >= c.Delay and now >= d.nextAt and (d.pos - here).Magnitude <= c.Range then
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
        task.wait(c.Tap * 0.5)
        local gf = workspace:FindFirstChild("GoldDrops")
        if gf and firetouchinterest then
            for _, p in ipairs(gf:GetChildren()) do
                if p:IsA("BasePart") and (p.Position - sp.pos).Magnitude < 40 then
                    pcall(firetouchinterest, root, p, 0)
                    pcall(firetouchinterest, root, p, 1)
                end
            end
        end
        task.wait(c.Tap * 0.5)
        local before = goldKind == "attr" and LP:GetAttribute(goldSrc) or nil
        local credited = false
        local attempts = 0
        for _ = 1, 3 do
            attempts = attempts + 1
            for _, d in ipairs(sp.ids) do
                if attempts == 1 then
                    collect(d)
                elseif collectRemote then
                    pcall(function() collectRemote:FireServer(d.id) end)
                end
            end
            task.wait(0.18)
            if before == nil then break end
            local nowGold = LP:GetAttribute(goldSrc)
            if type(nowGold) == "number" and type(before) == "number" and nowGold > before then
                credited = true
                break
            end
        end
        note("SPOT ids=" .. #sp.ids .. " attempts=" .. attempts .. " credited=" .. tostring(credited))
        if credited then
            for _, d in ipairs(sp.ids) do d.done = true end
        end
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
