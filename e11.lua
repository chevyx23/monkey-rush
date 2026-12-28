local MR = ...
local LP = MR.LP
local UI = MR.UI
local C = UI.C

local hudGui = MR.new("ScreenGui", {Name = "MonkeyHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 90, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, LP:WaitForChild("PlayerGui"))
MR.J:add(hudGui)
UI.hudGui = hudGui
UI.hudShown = true
UI.toggleNotifications = true

local root = UI.root(hudGui)
local list = MR.new("Frame", {Size = UDim2.fromOffset(420, 600), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 44), BackgroundTransparency = 1}, root)
MR.new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right}, list)

local logo = MR.new("TextLabel", {AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30), BackgroundTransparency = 1, Text = "MONKEY RUSH", TextColor3 = C.white, Font = UI.semi, TextSize = 24, LayoutOrder = -1000000}, list)
MR.new("UIPadding", {PaddingRight = UDim.new(0, 4)}, logo)

local entries = {}
local expo = TweenInfo.new(0.3, Enum.EasingStyle.Exponential)
local bgColor = Color3.fromRGB(22, 21, 22)

function UI.hudSet(name, on)
    local e = entries[name]
    if not on then
        if not e then return end
        entries[name] = nil
        e.alive = false
        if e.off then e.off() end
        UI.tween(e.holder, expo, {Size = UDim2.fromOffset(0, 0)})
        task.delay(0.35, function() e.holder:Destroy() end)
        return
    end
    if e then return end
    local w, h = UI.textSize(name, 15)
    local holder = MR.new("Frame", {Name = name, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ClipsDescendants = true, LayoutOrder = -math.floor(w)}, list)
    local bg = MR.new("Frame", {Size = UDim2.new(1, 3, 1, 0), BackgroundColor3 = bgColor, BackgroundTransparency = 0.5, BorderSizePixel = 0}, holder)
    local text = MR.new("TextLabel", {Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(4, 2), BackgroundTransparency = 1, Text = name, Font = UI.font, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left}, holder)
    local bar = MR.new("Frame", {Size = UDim2.new(0, 2, 1, 0), Position = UDim2.new(1, -2, 0, 0), BorderSizePixel = 0}, bg)
    local entry = {holder = holder, alive = true}
    entries[name] = entry
    entry.off = UI.onTheme(function()
        if entry.alive then
            text.TextColor3 = C.accent
            bar.BackgroundColor3 = C.accent
        end
    end)
    UI.tween(holder, expo, {Size = UDim2.fromOffset(w + 10, h + 5)})
end

function UI.toggleNotify(label, on)
    if not UI.toggleNotifications then return end
    local state = on and "<font color='#5AFF5A'>Enabled</font>" or "<font color='#FF5A5A'>Disabled</font>"
    MR.Notify("Module Toggled", label .. "<font color='#FFFFFF'> has been </font>" .. state .. "<font color='#FFFFFF'>!</font>", "info", 0.75)
end

return "e11"
