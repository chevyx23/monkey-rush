local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg
local L = S.Lighting

Cfg.Sky = {Enabled = false, Preset = 1}
Cfg.Music = {Enabled = false, Track = 1, Volume = 50, Loop = true, Sky = true, Lyrics = true}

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
