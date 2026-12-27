                            label.Parent = bb
                            nametags[model] = bb
                        end
                    else
                        if nametags[model] then
                            nametags[model]:Destroy()
                            nametags[model] = nil
                        end
                    end
                end
            end
        end
    end
    for model, h in pairs(highlights) do
        if not currentESP[model] or not model.Parent then
            if h and h.Parent then h:Destroy() end
            highlights[model] = nil
        end
    end
    for model, t in pairs(tracers) do
        if not currentNamedBoss[model] or not model.Parent then
            if t then pcall(function() t:Remove() end) end
            tracers[model] = nil
        end
    end
    for model, n in pairs(nametags) do
        if not currentNamedBoss[model] or not model.Parent then
            if n and n.Parent then n:Destroy() end
            nametags[model] = nil
        end
    end
end)
local fireCount = 0
local lastCheck = tick()
local currentRate = getgenv().Aura.Firerate
task.spawn(function()
    while true do
        task.wait(1)
        if getgenv().Aura.AutoRate and getgenv().Aura.Enabled then
            local now = tick()
            local cps = fireCount / math.max(now - lastCheck, 0.001)
            fireCount = 0
            lastCheck = now
            if cps > 25 then
                currentRate = math.min(currentRate + 0.01, getgenv().Aura.MaxRate)
            elseif cps < 12 then
                currentRate = math.max(currentRate - 0.005, getgenv().Aura.MinRate)
            end
        else
            currentRate = getgenv().Aura.Firerate
        end
    end
end)
task.spawn(function()
    while true do
        if getgenv().Aura.Enabled then
            local tool = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
            if tool then
                local t = getClosest()
                if t then
                    if tool:FindFirstChild("GunController") then
                        fireGun(tool, t)
                    else
                        fireMelee(tool, t)
                    end
                    fireCount = fireCount + 1
                end
            end
        end
        task.wait(math.max(currentRate, getgenv().Aura.MinRate))
    end
end)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MonkeyRush"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
ScreenGui.Enabled = false
ScreenGui.Parent = LP:WaitForChild("PlayerGui")
task.spawn(function()
    while not guiReady do task.wait(0.1) end
    ScreenGui.Enabled = true
    TweenService:Create(blur, TweenInfo.new(0.25), {Size = 10}):Play()
    task.wait(0.15)
    notify("Monkey", "loaded", false, 3)
end)
local SearchBar = Instance.new("TextBox")
SearchBar.Size = UDim2.new(0, 140, 0, 18)
SearchBar.Position = UDim2.new(0.5, -70, 0, 8)
SearchBar.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
SearchBar.Text = ""
SearchBar.PlaceholderText = "Search"
SearchBar.PlaceholderColor3 = Color3.fromRGB(80, 80, 80)
SearchBar.TextColor3 = Color3.fromRGB(255, 255, 255)
SearchBar.Font = Enum.Font.Gotham
SearchBar.TextSize = 11
SearchBar.ClearTextOnFocus = false
SearchBar.TextXAlignment = Enum.TextXAlignment.Left
SearchBar.Parent = ScreenGui
local searchCorner = Instance.new("UICorner")
searchCorner.CornerRadius = UDim.new(0, 3)
searchCorner.Parent = SearchBar
local searchStroke = Instance.new("UIStroke")
searchStroke.Color = Color3.fromRGB(40, 40, 40)
searchStroke.Thickness = 1
searchStroke.Parent = SearchBar
local searchPad = Instance.new("UIPadding")
searchPad.PaddingLeft = UDim.new(0, 6)
searchPad.Parent = SearchBar
local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 100, 0, 0)
Sidebar.AutomaticSize = Enum.AutomaticSize.Y
Sidebar.Position = UDim2.new(0, 8, 0, 32)
Sidebar.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
Sidebar.BorderSizePixel = 0
Sidebar.Parent = ScreenGui
local sideCorner = Instance.new("UICorner")
sideCorner.CornerRadius = UDim.new(0, 3)
sideCorner.Parent = Sidebar
local sideStroke = Instance.new("UIStroke")
sideStroke.Color = Color3.fromRGB(35, 35, 35)
sideStroke.Thickness = 1
sideStroke.Parent = Sidebar
local sideList = Instance.new("UIListLayout")
sideList.Padding = UDim.new(0, 0)
sideList.SortOrder = Enum.SortOrder.LayoutOrder
sideList.Parent = Sidebar
local MonkeyTitle = Instance.new("TextLabel")
MonkeyTitle.Size = UDim2.new(1, 0, 0, 18)
MonkeyTitle.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
MonkeyTitle.Text = "MONKEY RUSH"
MonkeyTitle.TextColor3 = Color3.fromRGB(180, 60, 255)
MonkeyTitle.Font = Enum.Font.GothamBold
MonkeyTitle.TextSize = 10
MonkeyTitle.TextXAlignment = Enum.TextXAlignment.Left
MonkeyTitle.LayoutOrder = 0
MonkeyTitle.Parent = Sidebar
local titlePad = Instance.new("UIPadding")
titlePad.PaddingLeft = UDim.new(0, 6)
titlePad.Parent = MonkeyTitle
local function createCategoryButton(name, panel, order)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 16)
    btn.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(180, 180, 180)
