local MR = ...
local S, LP = MR.S, MR.LP
local UI = MR.UI
local C = UI.C
local Cfg = MR.Cfg

Cfg.HealthBars = {Enabled = false}
Cfg.PlayerESP = {Enabled = false}
Cfg.Radar = {Enabled = false, Range = 150}
Cfg.Crosshair = {Enabled = false}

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

local function abbreviate(n)
    if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
    if n >= 1000 then return string.format("%.1fK", n / 1000) end
    return tostring(math.floor(n))
end

local bars = {}

local function makeBar(model, part)
    local gui = MR.new("BillboardGui", {Size = UDim2.fromOffset(70, 12), StudsOffset = Vector3.new(0, 2.4, 0), AlwaysOnTop = true, MaxDistance = 300, Adornee = part}, model)
    local back = MR.new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(20, 20, 20), BackgroundTransparency = 0.25, BorderSizePixel = 0}, gui)
    local fill = MR.new("Frame", {Size = UDim2.fromScale(1, 1), BorderSizePixel = 0}, back)
    local label = MR.new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBold, TextSize = 9, TextStrokeTransparency = 0.5}, back)
    return {gui = gui, fill = fill, label = label}
end

local function dropBar(model)
    local b = bars[model]
    if b then
        pcall(function() b.gui:Destroy() end)
        bars[model] = nil
    end
end

local function dropBars()
    for m in pairs(bars) do dropBar(m) end
end

MR.loop(0.1, function()
    if not Cfg.HealthBars.Enabled then
        if next(bars) then dropBars() end
        return
    end
    local alive = {}
    for _, model in ipairs(MR.Targets.list()) do
        alive[model] = true
        local hum = MR.Targets.humanoid(model)
        local part = MR.Targets.root(model)
        if hum and part then
            local b = bars[model]
            if not b or not b.gui.Parent then
                dropBar(model)
                b = makeBar(model, part)
                bars[model] = b
            end
            local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            b.fill.Size = UDim2.fromScale(ratio, 1)
            b.fill.BackgroundColor3 = Color3.fromHSV(ratio * 0.33, 0.85, 0.9)
            b.label.Text = abbreviate(hum.Health)
        end
    end
    for model in pairs(bars) do
        if not alive[model] or not model.Parent then dropBar(model) end
    end
end, "healthbars")

local pesp = {}

MR.loop(0.25, function()
    if not Cfg.PlayerESP.Enabled then
        if next(pesp) then dropAll(pesp) end
        return
    end
    local seen = {}
    for _, p in ipairs(S.Players:GetPlayers()) do
        if p ~= LP and p.Character then
            seen[p] = true
            local h = pesp[p]
            if not h or not h.Parent or h.Adornee ~= p.Character then
                drop(pesp, p)
                pesp[p] = MR.new("Highlight", {FillColor = Color3.fromRGB(60, 140, 255), OutlineColor = Color3.fromRGB(255, 255, 255), FillTransparency = 0.5, OutlineTransparency = 0, Adornee = p.Character}, p.Character)
            end
        end
    end
    for p in pairs(pesp) do
        if not seen[p] then drop(pesp, p) end
    end
end, "playeresp")

local SIZE = 150
local radarGui = MR.new("ScreenGui", {Name = "MonkeyRadar", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 95, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, LP:WaitForChild("PlayerGui"))
MR.J:add(radarGui)
local radarRoot = UI.root(radarGui)
local frame = MR.new("Frame", {Size = UDim2.fromOffset(SIZE, SIZE), Position = UDim2.fromOffset(20, 320), BackgroundColor3 = C.main, BackgroundTransparency = 0.25, BorderSizePixel = 0, Active = true}, radarRoot)
MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, frame)
local stroke = MR.new("UIStroke", {Thickness = 2}, frame)
UI.onTheme(function() stroke.Color = C.accent end)
local center = MR.new("Frame", {Size = UDim2.fromOffset(5, 5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = C.white, BorderSizePixel = 0}, frame)
MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, center)
UI.makeDraggable(frame, frame)

local dots = {}
local zombieColor = Color3.fromRGB(255, 70, 70)
local bossColor = Color3.fromRGB(190, 90, 255)
local playerColor = Color3.fromRGB(80, 160, 255)

local function getDot(i)
    local d = dots[i]
    if not d then
        d = MR.new("Frame", {Size = UDim2.fromOffset(5, 5), AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false}, frame)
        MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, d)
        dots[i] = d
    end
    return d
end

local function place(i, pos, rootPos, right, fwd, scale, half, color, size)
    local d = pos - rootPos
    local x, y = d:Dot(right) * scale, -d:Dot(fwd) * scale
    local len = math.sqrt(x * x + y * y)
    if len > half then
        x = x / len * half
        y = y / len * half
    end
    local dot = getDot(i)
    dot.Position = UDim2.new(0.5, x, 0.5, y)
    dot.Size = UDim2.fromOffset(size, size)
    dot.BackgroundColor3 = color
    dot.Visible = true
end

MR.loop(0.04, function()
    if not Cfg.Radar.Enabled then
        if radarGui.Enabled then radarGui.Enabled = false end
        return
    end
    if not radarGui.Enabled then radarGui.Enabled = true end
    local hum, char = MR.humanoid()
    local root = hum and MR.rootOf(char)
    local cam = workspace.CurrentCamera
    if not root or not cam then return end
    local look = cam.CFrame.LookVector
    local fwd = Vector3.new(look.X, 0, look.Z)
    if fwd.Magnitude < 0.01 then return end
    fwd = fwd.Unit
    local right = Vector3.new(-fwd.Z, 0, fwd.X)
    local half = SIZE / 2 - 4
    local scale = half / Cfg.Radar.Range
    local rp = root.Position
    local n = 0
    for _, m in ipairs(MR.Targets.list()) do
        if n >= 80 then break end
        local part = MR.Targets.root(m)
        if part then
            n = n + 1
            local boss = MR.Targets.isNamedBoss(m)
            place(n, part.Position, rp, right, fwd, scale, half, boss and bossColor or zombieColor, boss and 7 or 5)
        end
    end
    for _, p in ipairs(S.Players:GetPlayers()) do
        if p ~= LP and p.Character and n < 100 then
            local r = MR.rootOf(p.Character)
            if r then
                n = n + 1
                place(n, r.Position, rp, right, fwd, scale, half, playerColor, 5)
            end
        end
    end
    for i = n + 1, #dots do dots[i].Visible = false end
end, "radar")

local chGui = MR.new("ScreenGui", {Name = "MonkeyCrosshair", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 92, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, LP:WaitForChild("PlayerGui"))
MR.J:add(chGui)
local chParts = {}

local function arm(size, pos)
    chParts[#chParts + 1] = MR.new("Frame", {Size = size, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, BorderSizePixel = 0}, chGui)
end

arm(UDim2.fromOffset(2, 8), UDim2.new(0.5, 0, 0.5, -9))
arm(UDim2.fromOffset(2, 8), UDim2.new(0.5, 0, 0.5, 9))
arm(UDim2.fromOffset(8, 2), UDim2.new(0.5, -9, 0.5, 0))
arm(UDim2.fromOffset(8, 2), UDim2.new(0.5, 9, 0.5, 0))
UI.onTheme(function()
    for _, f in ipairs(chParts) do f.BackgroundColor3 = C.accent end
end)

MR.loop(0.2, function()
    chGui.Enabled = Cfg.Crosshair.Enabled
end, "crosshair")

table.insert(MR.Hooks, function()
    dropBars()
    dropAll(pesp)
end)

return "e11b"
