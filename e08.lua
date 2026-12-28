local MR = ...
local S, LP = MR.S, MR.LP
local TS = S.TweenService

MR.GuiReady = false

local blur = MR.new("BlurEffect", {Size = 0}, S.Lighting)
MR.J:add(blur)
MR.Blur = blur

local gui = MR.new("ScreenGui", {Name = "MonkeyLoad", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 300, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, LP:WaitForChild("PlayerGui"))
MR.J:add(gui)
local bg = MR.new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BorderSizePixel = 0}, gui)

local function label(y, h, size, font, color)
    return MR.new("TextLabel", {Size = UDim2.new(1, 0, 0, h), Position = UDim2.fromScale(0, y), BackgroundTransparency = 1, Text = "", TextColor3 = color, Font = font, TextSize = size, TextTransparency = 1}, bg)
end

local title = label(0.36, 36, 24, Enum.Font.GothamBold, Color3.fromRGB(255, 255, 255))
local sub = label(0.44, 20, 13, Enum.Font.Gotham, Color3.fromRGB(180, 180, 180))
local pct = label(0.57, 16, 11, Enum.Font.Gotham, Color3.fromRGB(200, 200, 200))
pct.Text = "0%"
local status = label(0.61, 16, 11, Enum.Font.Gotham, Color3.fromRGB(160, 160, 160))

local barBg = MR.new("Frame", {Size = UDim2.fromOffset(200, 6), Position = UDim2.new(0.5, -100, 0.54, 0), BackgroundColor3 = Color3.fromRGB(25, 25, 25), BorderSizePixel = 0}, bg)
MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, barBg)
local bar = MR.new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(129, 0, 255), BorderSizePixel = 0}, barBg)
MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, bar)

local skipBtn = MR.new("TextButton", {Size = UDim2.fromOffset(70, 22), Position = UDim2.new(0.5, -35, 0.70, 0), BackgroundColor3 = Color3.fromRGB(15, 15, 15), Text = "Skip", TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.Gotham, TextSize = 12, Visible = false, AutoButtonColor = false}, bg)
MR.new("UICorner", {CornerRadius = UDim.new(0, 3)}, skipBtn)

local skipped, finished = false, false

local function fade(obj, to, t)
    TS:Create(obj, TweenInfo.new(t), {TextTransparency = to}):Play()
end

local function finish()
    if finished then return end
    finished = true
    MR.GuiReady = true
    if gui.Parent then gui:Destroy() end
end

local function progress(p)
    if skipped then return end
    local c = math.clamp(p, 0, 1)
    bar.Size = UDim2.fromScale(c, 1)
    pct.Text = math.floor(c * 100) .. "%"
    if c >= 0.23 and not skipBtn.Visible then skipBtn.Visible = true end
end

MR.bind(skipBtn.MouseButton1Click, function()
    if skipped then return end
    skipped = true
    for _, o in ipairs({title, sub, status, pct}) do fade(o, 1, 0.2) end
    TS:Create(barBg, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()
    TS:Create(bar, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()
    skipBtn.Visible = false
    task.wait(0.25)
    title.Text = "fuck you"
    title.TextTransparency = 1
    fade(title, 0, 0.35)
    task.wait(0.8)
    fade(title, 1, 0.25)
    task.wait(0.3)
    TS:Create(bg, TweenInfo.new(0.25), {BackgroundTransparency = 1}):Play()
    task.wait(0.3)
    finish()
end, "skip")

local function alive()
    return MR.Alive and not skipped
end

task.spawn(function()
    task.wait(0.1)
    if not alive() then return end
    title.Text = "welcome to monkey rush"
    fade(title, 0, 0.4)
    fade(pct, 0, 0.25)
    task.wait(0.25)
    sub.Text = "by chevyx23"
    fade(sub, 0, 0.3)
    task.wait(1.2)
    if not alive() then return end
    fade(title, 1, 0.25)
    fade(sub, 1, 0.25)
    task.wait(0.3)
    if not alive() then return end
    title.Text = "powered by grok 4.7"
    fade(title, 0, 0.3)
    task.wait(0.15)
    status.Text = "loading modules..."
    fade(status, 0, 0.2)
    for i = 1, 40 do
        if not alive() then return end
        progress(i / 100)
        task.wait(0.03)
    end
    status.Text = "vibecoding..."
    for i = 41, 75 do
        if not alive() then return end
        progress(i / 100)
        task.wait(0.015)
    end
    status.Text = "almost done"
    for i = 76, 100 do
        if not alive() then return end
        progress(i / 100)
        task.wait(0.012)
    end
    if not alive() then return end
    fade(title, 1, 0.2)
    fade(status, 1, 0.2)
    fade(pct, 1, 0.2)
    task.wait(0.25)
    TS:Create(bg, TweenInfo.new(0.25), {BackgroundTransparency = 1}):Play()
    task.wait(0.3)
    if not skipped then finish() end
end)

return "e08"
