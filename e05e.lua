local MR = ...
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
local statLbl = MR.new("TextLabel", {Size = UDim2.fromOffset(360, 44), Position = UDim2.new(0, 10, 0.3, 0), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.4}, statGui)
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
    local ks = MR.KillStats
    local sess = ks and ks.session() or 0
    local total = ks and ks.total and tostring(ks.total) or "n/a"
    statLbl.Text = string.format("FPS %d   PING %d ms   ZOMBIES %d\nKilled this session %d   Total destroyed %s", math.floor(fps + 0.5), math.floor(ping + 0.5), #MR.Targets.list(), sess, total)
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
