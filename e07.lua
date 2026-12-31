local MR = ...
local S, LP = MR.S, MR.LP
local TS = S.TweenService

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local C = {
    main = rgb(26, 25, 26),
    white = rgb(255, 255, 255),
    dim = rgb(214, 214, 214),
    hover = rgb(31, 30, 31),
    opt = rgb(21, 21, 21),
    track = rgb(35, 35, 35),
    knobOff = rgb(62, 62, 62),
    knobHover = rgb(120, 120, 120),
    dots = rgb(120, 120, 120),
    arrow = rgb(140, 140, 140),
    arrowHover = rgb(220, 220, 220),
    label = rgb(83, 83, 83),
    band = rgb(20, 20, 20),
    shade = rgb(10, 10, 10)
}

local UI = {C = C, themed = {}, roots = {}, scaleHooks = {}, windows = {}, rows = {}, mods = {}}
UI.font = Enum.Font.Arial
UI.semi = Enum.Font.ArialBold
UI.defaultAccent = Color3.fromRGB(128, 33, 94)
UI.hue = UI.defaultAccent:ToHSV()
UI.touch = S.UserInputService.TouchEnabled
MR.UI = UI

C.accent = UI.defaultAccent

local function autoScale()
    local cam = workspace.CurrentCamera
    local v = cam and cam.ViewportSize or Vector2.new(1920, 1080)
    if UI.touch then
        return math.clamp(math.floor(v.Y / 2340 * 20 + 0.5) / 20, 0.4, 0.8)
    end
    return math.max(v.X / 1920, 0.68)
end
UI.autoScale = autoScale
UI.auto = true
UI.scale = autoScale()

function UI.onTheme(fn)
    fn()
    UI.themed[#UI.themed + 1] = fn
    return function()
        local i = table.find(UI.themed, fn)
        if i then table.remove(UI.themed, i) end
    end
end

function UI.setHue(h)
    UI.hue = h
    C.accent = Color3.fromHSV(h, 1, 1)
    for _, fn in ipairs(UI.themed) do
        local ok, err = pcall(fn)
        if not ok then MR.log("theme", err) end
    end
end

function UI.setAccent(color)
    UI.hue = color:ToHSV()
    C.accent = color
    for _, fn in ipairs(UI.themed) do
        local ok, err = pcall(fn)
        if not ok then MR.log("theme", err) end
    end
end

function UI.root(gui)
    local scale = MR.new("UIScale", {Scale = UI.scale})
    local frame = MR.new("Frame", {Size = UDim2.fromScale(1 / UI.scale, 1 / UI.scale), BackgroundTransparency = 1, BorderSizePixel = 0}, gui)
    scale.Parent = frame
    UI.roots[#UI.roots + 1] = {frame = frame, scale = scale}
    return frame
end

function UI.setScale(s)
    s = math.clamp(s, 0.35, 1.5)
    UI.scale = s
    for _, r in ipairs(UI.roots) do
        r.scale.Scale = s
        r.frame.Size = UDim2.fromScale(1 / s, 1 / s)
    end
    for _, fn in ipairs(UI.scaleHooks) do pcall(fn) end
end

function UI.designHeight()
    local cam = workspace.CurrentCamera
    return (cam and cam.ViewportSize.Y or 400) / UI.scale
end

function UI.tween(o, info, props)
    if type(info) == "number" then info = TweenInfo.new(info, Enum.EasingStyle.Linear) end
    TS:Create(o, info, props):Play()
end
UI.fast = TweenInfo.new(0.16, Enum.EasingStyle.Linear)

function UI.isPointer(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function UI.textSize(text, size, font)
    local ok, v = pcall(function()
        return S.TextService:GetTextSize(text, size, font or UI.font, Vector2.new(10000, 10000))
    end)
    if ok and v then return v.X, v.Y end
    return #text * size * 0.55, size + 2
end

function UI.chevron(parent, w, h, rot, getColor, thick)
    thick = thick or 1.6
    local f = MR.new("Frame", {Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Rotation = rot or 0}, parent)
    local len = math.sqrt((w / 2) ^ 2 + h ^ 2)
    local ang = math.deg(math.atan2(h, w / 2))
    local a = MR.new("Frame", {Size = UDim2.fromOffset(len, thick), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w / 4, h / 2), Rotation = ang, BorderSizePixel = 0}, f)
    local b = MR.new("Frame", {Size = UDim2.fromOffset(len, thick), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w * 3 / 4, h / 2), Rotation = -ang, BorderSizePixel = 0}, f)
    local function paint()
        local c = getColor()
        a.BackgroundColor3 = c
        b.BackgroundColor3 = c
    end
    paint()
    return f, paint
end

function UI.dots(parent)
    local f = MR.new("Frame", {Size = UDim2.fromOffset(3, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1}, parent)
    local d = {}
    for i = 0, 2 do
        local dot = MR.new("Frame", {Size = UDim2.fromOffset(3, 3), Position = UDim2.fromOffset(0, i * 6.5), BorderSizePixel = 0}, f)
        MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, dot)
        d[#d + 1] = dot
    end
    return function(c)
        for _, x in ipairs(d) do x.BackgroundColor3 = c end
    end
end

function UI.cross(parent, size, color)
    local f = MR.new("Frame", {Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1}, parent)
    local len = size * 1.35
    for _, rot in ipairs({45, -45}) do
        MR.new("Frame", {Size = UDim2.fromOffset(len, 1.5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = rot, BackgroundColor3 = color, BorderSizePixel = 0}, f)
    end
    return f
end

function UI.ring(parent, size, thick, color)
    local f = MR.new("Frame", {Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1}, parent)
    MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, f)
    local st = MR.new("UIStroke", {Color = color, Thickness = thick}, f)
    return f, st
end

local notifGui = MR.new("ScreenGui", {Name = "MonkeyNotifs", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 200, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, MR.guiParent())
MR.J:add(notifGui)
local notifRoot = UI.root(notifGui)
local live = {}
local expo = TweenInfo.new(0.4, Enum.EasingStyle.Exponential)

local function restack()
    for i, n in ipairs(live) do
        UI.tween(n, expo, {Position = UDim2.new(1, 0, 1, -(29 + 78 * i))})
    end
end

function MR.Notify(title, text, kind, duration)
    if not MR.Alive then return end
    local ntype = kind == true and "alert" or (type(kind) == "string" and kind or "info")
    duration = duration or 3.5
    text = text or ""
    local plain = string.gsub(text, "<[^>]+>", "")
    local width = math.max(UI.textSize(plain, 14) + 80, 266)
    local i = #live + 1
    local card = MR.new("Frame", {Size = UDim2.fromOffset(width, 75), Position = UDim2.new(1, 0, 1, -(29 + 78 * i)), BackgroundColor3 = C.main, BorderSizePixel = 0, ZIndex = 5}, notifRoot)
    MR.new("UICorner", {CornerRadius = UDim.new(0, 6)}, card)
    MR.new("UIStroke", {Color = C.shade, Thickness = 1, Transparency = 0.4}, card)
    local tint = ntype == "alert" and rgb(250, 50, 56) or ntype == "warning" and rgb(236, 129, 43) or rgb(220, 220, 220)
    local ring = UI.ring(card, 26, 2, C.white)
    ring.Position = UDim2.fromOffset(12, 22)
    ring.ZIndex = 5
    MR.new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = ntype == "info" and "i" or "!", TextColor3 = C.white, Font = UI.semi, TextSize = 14, ZIndex = 5}, ring)
    MR.new("TextLabel", {Size = UDim2.new(1, -56, 0, 20), Position = UDim2.fromOffset(46, 16), BackgroundTransparency = 1, Text = title or "", TextColor3 = rgb(209, 209, 209), Font = UI.semi, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5}, card)
    MR.new("TextLabel", {Size = UDim2.new(1, -56, 0, 20), Position = UDim2.fromOffset(46, 43), BackgroundTransparency = 1, Text = text, RichText = true, TextColor3 = rgb(170, 170, 170), Font = UI.font, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5}, card)
    local bar = MR.new("Frame", {Size = UDim2.new(1, -13, 0, 2), Position = UDim2.new(0, 3, 1, -4), BackgroundColor3 = tint, BorderSizePixel = 0, ZIndex = 5}, card)
    live[#live + 1] = card
    UI.tween(card, expo, {AnchorPoint = Vector2.new(1, 0)})
    UI.tween(bar, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.fromOffset(0, 2)})
    task.delay(duration, function()
        UI.tween(card, expo, {AnchorPoint = Vector2.new(0, 0)})
        task.wait(0.25)
        local idx = table.find(live, card)
        if idx then table.remove(live, idx) end
        card:Destroy()
        restack()
    end)
end

return "e07"
