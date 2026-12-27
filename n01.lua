skipBtn.Text = "Skip"
skipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
skipBtn.Font = Enum.Font.SourceSans
skipBtn.TextSize = 12
skipBtn.Visible = false
skipBtn.Parent = loadBg
local skipCorner = Instance.new("UICorner")
skipCorner.CornerRadius = UDim.new(0, 3)
skipCorner.Parent = skipBtn
local skipped = false
local skipDebounce = false
skipBtn.MouseButton1Click:Connect(function()
    if skipped or skipDebounce then return end
    skipDebounce = true
    skipped = true
    TweenService:Create(loadTitle, TweenInfo.new(0.2), {TextTransparency = 1}):Play()
    TweenService:Create(loadSub, TweenInfo.new(0.2), {TextTransparency = 1}):Play()
    TweenService:Create(statusText, TweenInfo.new(0.2), {TextTransparency = 1}):Play()
    TweenService:Create(percentLabel, TweenInfo.new(0.2), {TextTransparency = 1}):Play()
    TweenService:Create(barBg, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()
    skipBtn.Visible = false
    task.wait(0.25)
    loadTitle.Text = "fuck you"
    loadTitle.TextTransparency = 1
    TweenService:Create(loadTitle, TweenInfo.new(0.35), {TextTransparency = 0}):Play()
    task.wait(0.8)
    TweenService:Create(loadTitle, TweenInfo.new(0.25), {TextTransparency = 1}):Play()
    task.wait(0.3)
    TweenService:Create(loadBg, TweenInfo.new(0.25), {BackgroundTransparency = 1}):Play()
    task.wait(0.3)
    LoadGui:Destroy()
    guiReady = true
end)
local function fadeIn(obj, t)
    TweenService:Create(obj, TweenInfo.new(t or 0.35), {TextTransparency = 0}):Play()
end
local function fadeOut(obj, t)
    TweenService:Create(obj, TweenInfo.new(t or 0.25), {TextTransparency = 1}):Play()
end
local function setProgress(p)
    if skipped then return end
    local c = math.clamp(p, 0, 1)
    loadBar.Size = UDim2.new(c, 0, 1, 0)
    percentLabel.Text = math.floor(c * 100) .. "%"
    if c >= 0.23 and not skipBtn.Visible then skipBtn.Visible = true end
end
task.spawn(function()
    task.wait(0.1)
    loadTitle.Text = "welcome to grok zombie rush"
    fadeIn(loadTitle, 0.4)
    fadeIn(percentLabel, 0.25)
    task.wait(0.25)
    loadSub.Text = "by chevyx23"
    fadeIn(loadSub, 0.3)
    task.wait(1.2)
    if skipped then return end
    fadeOut(loadTitle, 0.25)
    fadeOut(loadSub, 0.25)
    task.wait(0.3)
    if skipped then return end
    loadTitle.Text = "powered by grok 4.7"
    fadeIn(loadTitle, 0.3)
    task.wait(0.15)
    statusText.Text = "loading modules..."
    fadeIn(statusText, 0.2)
    for i = 1, 40 do if skipped then return end setProgress(i/100) task.wait(0.03) end
    if skipped then return end
    statusText.Text = "vibecoding..."
    for i = 41, 75 do if skipped then return end setProgress(i/100) task.wait(0.015) end
    if skipped then return end
    statusText.Text = "almost done"
    for i = 76, 100 do if skipped then return end setProgress(i/100) task.wait(0.012) end
    if skipped then return end
    fadeOut(loadTitle, 0.2)
    fadeOut(statusText, 0.2)
    fadeOut(percentLabel, 0.2)
    task.wait(0.25)
    TweenService:Create(loadBg, TweenInfo.new(0.25), {BackgroundTransparency = 1}):Play()
    task.wait(0.3)
    LoadGui:Destroy()
    guiReady = true
end)
local NotifGui = Instance.new("ScreenGui")
NotifGui.Name = "GrokNotifs"
NotifGui.ResetOnSpawn = false
NotifGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
NotifGui.Parent = LP:WaitForChild("PlayerGui")
local notifList = Instance.new("Frame")
notifList.Size = UDim2.new(0, 240, 1, -16)
notifList.Position = UDim2.new(1, -250, 0, 8)
