local MR = ...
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
local camLock = Combat:module("Camera Lock", function(on) Cfg.CamLock.Enabled = on end)
camLock:slider("Smoothness", 5, 100, Cfg.CamLock.Smooth, function(v) Cfg.CamLock.Smooth = v end, 5, function(v) return v .. "%" end)
camLock:slider("Range", 0, 500, Cfg.CamLock.Range, function(v) Cfg.CamLock.Range = v end, 10, function(v) return v == 0 and "unlimited" or tostring(v) end)
Combat:module("Face Target", function(on) Cfg.FaceTarget.Enabled = on end)

Visuals:module("ESP", function(on) Cfg.Visual.ESP = on end)
Visuals:module("Tracers", function(on) Cfg.Visual.Tracers = on end)
Visuals:module("NameTags", function(on) Cfg.Visual.NameTags = on end)
local crumbMod = Visuals:module("Breadcrumbs", function(on) Cfg.Breadcrumbs.Enabled = on end)
crumbMod:slider("Colour", 1, MR.PaletteCount, Cfg.Breadcrumbs.Color, function(v) Cfg.Breadcrumbs.Color = math.floor(v + 0.5) end, 1, function(v) return MR.paletteName(math.floor(v + 0.5)) end)
crumbMod:slider("Lifetime", 2, 30, Cfg.Breadcrumbs.Life, function(v) Cfg.Breadcrumbs.Life = v end, 1, function(v) return v .. " s" end)
Visuals:module("Box ESP", function(on) Cfg.BoxESP.Enabled = on end)
Visuals:module("Damage Numbers", function(on) Cfg.DmgNumbers.Enabled = on end)
local fov = Visuals:module("FOV", function(on) Cfg.FOV.Enabled = on end)
fov:slider("Field of view", 30, 120, Cfg.FOV.Value, function(v) Cfg.FOV.Value = v end)

local speed = Movement:module("Speed", function(on) Cfg.Speed.Enabled = on end)
speed:slider("Speed", 16, 120, Cfg.Speed.Value, function(v) Cfg.Speed.Value = v end)
speed:slider("Contact range", 1, 20, Cfg.Speed.Range, function(v) Cfg.Speed.Range = v end)
local fly = Movement:module("Fly", function(on) Cfg.Fly.Enabled = on end)
fly:slider("Speed", 10, 150, Cfg.Fly.Speed, function(v) Cfg.Fly.Speed = v end)
Movement:module("Bunny Hop", function(on) Cfg.BHop.Enabled = on end)
local spinMod = Movement:module("Spin", function(on) Cfg.Spin.Enabled = on end)
spinMod:slider("Speed", 1, 30, Cfg.Spin.Speed, function(v) Cfg.Spin.Speed = v end)
local sfMod = Movement:module("Slow Fall", function(on) Cfg.SlowFall.Enabled = on end)
sfMod:slider("Fall speed", 5, 60, Cfg.SlowFall.Speed, function(v) Cfg.SlowFall.Speed = v end, 5)
Movement:module("No Clip", function(on) Cfg.NoClip.Enabled = on end)
Movement:module("Infinite Jump", function(on) Cfg.InfJump.Enabled = on end)
local hj = Movement:module("High Jump", function(on) Cfg.HighJump.Enabled = on end)
hj:slider("Power", 50, 250, Cfg.HighJump.Value, function(v) Cfg.HighJump.Value = v end, 5)

World:module("Fullbright", function(on) Cfg.Fullbright.Enabled = on end)
local tm = World:module("Time", function(on) Cfg.Time.Enabled = on end)
tm:slider("Clock time", 0, 24, Cfg.Time.Value, function(v) Cfg.Time.Value = v end, 0.5, function(v) return string.format("%.1f", v) end)
local grav = World:module("Gravity", function(on) Cfg.Gravity.Enabled = on end)
grav:slider("Gravity", 10, 300, Cfg.Gravity.Value, function(v) Cfg.Gravity.Value = v end, 5)

local function colorSlider(mod, c)
    mod:slider("Colour", 1, MR.PaletteCount, c.Color, function(v) c.Color = math.floor(v + 0.5) end, 1, function(v) return MR.paletteName(math.floor(v + 0.5)) end)
end

local cape = Cosmetics:module("Cape", function(on) Cfg.Cape.Enabled = on end)
colorSlider(cape, Cfg.Cape)
cape:slider("Length", 2, 7, Cfg.Cape.Length, function(v) Cfg.Cape.Length = v end, 0.5)
local trailMod = Cosmetics:module("Player Trails", function(on) Cfg.Trail.Enabled = on end)
colorSlider(trailMod, Cfg.Trail)
trailMod:slider("Length", 2, 30, Cfg.Trail.Life, function(v) Cfg.Trail.Life = v end, 1)
local jumpMod = Cosmetics:module("Jump Effect", function(on) Cfg.JumpFx.Enabled = on end)
colorSlider(jumpMod, Cfg.JumpFx)
Cosmetics:module("Headless", function(on) Cfg.Headless.Enabled = on end)
local skinMod = Cosmetics:module("Skin Changer", function(on) Cfg.Skin.Enabled = on end)
skinMod:slider("Skin", 1, MR.SkinCount, Cfg.Skin.Preset, function(v) Cfg.Skin.Preset = math.floor(v + 0.5) end, 1, function(v) return MR.skinName(math.floor(v + 0.5)) end)
local glowMod = Cosmetics:module("Glow", function(on) Cfg.Glow.Enabled = on end)
colorSlider(glowMod, Cfg.Glow)
local sparkMod = Cosmetics:module("Sparkles", function(on) Cfg.Sparkles.Enabled = on end)
colorSlider(sparkMod, Cfg.Sparkles)
local animMod = Cosmetics:module("Animation Changer", function(on) Cfg.Anim.Enabled = on end)
animMod:slider("Pack", 1, MR.PackCount, Cfg.Anim.Pack, function(v) Cfg.Anim.Pack = math.floor(v + 0.5) end, 1, function(v) return MR.packName(math.floor(v + 0.5)) end)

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
UI.optSlider(settings, "Hue", 0, 360, math.floor(UI.hue * 360 + 0.5), function(v) UI.setHue(v / 360) end)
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
local star = MR.new("TextButton", {Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -48, 0, 8), BackgroundColor3 = Color3.new(0, 0, 0), Text = "", AutoButtonColor = false}, starGui)
MR.new("UICorner", {CornerRadius = UDim.new(0, 8)}, star)
local fallback = MR.new("Frame", {Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1}, star)
local function edge(a, b)
    local d = b - a
    MR.new("Frame", {Size = UDim2.fromOffset(d.Magnitude, 2.5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2), Rotation = math.deg(math.atan2(d.Y, d.X)), BackgroundColor3 = C.white, BorderSizePixel = 0}, fallback)
end
for _, base in ipairs({-90, 90}) do
    local pts = {}
    for k = 0, 2 do
        local ang = math.rad(base + k * 120)
        pts[k + 1] = Vector2.new(14 + 12.5 * math.cos(ang), 14 + 12.5 * math.sin(ang))
    end
    edge(pts[1], pts[2])
    edge(pts[2], pts[3])
    edge(pts[3], pts[1])
end
Img.slot("toggle", star, {Size = UDim2.fromScale(0.9, 0.9), Position = UDim2.fromScale(0.05, 0.05)}, {fallback})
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
