local MR = ...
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
