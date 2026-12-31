local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg
local L = S.Lighting

Cfg.Sky = {Enabled = false, Preset = 1}
Cfg.Music = {Enabled = false, Track = 1, Volume = 50, Loop = true, Sky = true, Lyrics = true, Lyrics3D = true}

local Sky = {users = {}}
MR.Sky = Sky

local saved
local cc, atm, atmCreated, dome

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
    dome = MR.new("Part", {Name = "MonkeySkyDome", Shape = Enum.PartType.Ball, Size = Vector3.new(2000, 2000, 2000), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Transparency = 0}, workspace)
    MR.new("SpecialMesh", {MeshType = Enum.MeshType.Sphere, Scale = Vector3.new(-1, 1, 1)}, dome)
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
    dome.Color = p.atm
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
    if dome and dome.Parent and cam then dome.CFrame = CFrame.new(cam.CFrame.Position) end
end, "skydome")

function Sky.release(owner)
    Sky.users[owner] = nil
    if next(Sky.users) or not saved then return end
    for k, v in pairs(saved) do
        if k ~= "atm" then L[k] = v end
    end
    if cc then cc:Destroy() end
    if dome then dome:Destroy() end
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

local function buildLine(text, yaw)
    local chars = {}
    for _, cp in utf8.codes(text) do
        chars[#chars + 1] = utf8.char(cp)
        if #chars >= 70 then break end
    end
    local n = #chars
    if n == 0 then return nil end
    local R = 300
    local step = math.min(2.6, 120 / n)
    local w = R * math.rad(step)
    local h = w * 1.7
    local model = MR.new("Model", {Name = "MonkeyLyrics3D"}, nil)
    local anchor = MR.new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new()}, model)
    model.PrimaryPart = anchor
    local labels = {}
    local mid = (n + 1) / 2
    for i, ch in ipairs(chars) do
        if ch ~= " " then
            local theta = math.rad((i - mid) * step)
            local pos = (CFrame.Angles(0, -theta, 0) * CFrame.new(0, 0, -R)).Position + Vector3.new(0, R * 0.3, 0)
            local part = MR.new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = Vector3.new(w * 1.05, h, 0.2), CFrame = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0))}, model)
            local sg = MR.new("SurfaceGui", {Face = Enum.NormalId.Front, CanvasSize = Vector2.new(80, 136), LightInfluence = 0}, part)
            pcall(function() sg.Brightness = 3 end)
            labels[#labels + 1] = MR.new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = ch, TextScaled = true, Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1}, sg)
        end
    end
    model:PivotTo(CFrame.new(workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, yaw, 0))
    model.Parent = worldFolder()
    return {model = model, labels = labels, yaw = yaw, born = os.clock(), dying = nil}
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
    clearShapes()
    if orb then orb:Destroy() orb = nil end
    if halo then halo:Destroy() halo = nil end
end

local function camYaw(cam)
    local look = cam.CFrame.LookVector
    return math.atan2(-look.X, -look.Z)
end

local lastColor = 0

local function updateWorld(text, cam, col, level)
    if text ~= worldText then
        worldText = text
        for _, l in ipairs(lines) do
            if not l.dying then l.dying = os.clock() end
        end
        if text and text ~= "" then
            local l = buildLine(text, camYaw(cam))
            if l then lines[#lines + 1] = l end
        end
    end
    local now = os.clock()
    local recolor = now - lastColor > 0.08
    if recolor then lastColor = now end
    local pos = cam.CFrame.Position
    for i = #lines, 1, -1 do
        local l = lines[i]
        local alpha
        if l.dying then
            alpha = 1 - math.clamp((now - l.dying) / 0.35, 0, 1)
            if alpha <= 0 then
                l.model:Destroy()
                table.remove(lines, i)
            end
        else
            alpha = math.clamp((now - l.born) / 0.35, 0, 1)
        end
        if alpha and alpha > 0 and l.model.Parent then
            l.model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, l.yaw, 0))
            if recolor then
                for _, lb in ipairs(l.labels) do
                    lb.TextTransparency = 1 - alpha
                    lb.TextColor3 = col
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
        Sky.set("music", {tint = col, amount = 0.3 + 0.4 * music.level, atm = col})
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
