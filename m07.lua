            if n and n.Parent then n:Destroy() end
            nametags[model] = nil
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
                    if tool:FindFirstChild("GunController") or tool:FindFirstChild("DualGunController") then
                        fireGun(tool, t)
                    else
                        fireMelee(tool, t)
                    end
                end
            end
        end
        task.wait(getgenv().Aura.Firerate or 0.045)
    end
end)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "GrokZombieRush"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
ScreenGui.Enabled = false
ScreenGui.Parent = LP:WaitForChild("PlayerGui")
task.spawn(function()
    while not guiReady do task.wait(0.1) end
    ScreenGui.Enabled = true
    TweenService:Create(blur, TweenInfo.new(0.25), {Size = 10}):Play()
    task.wait(0.15)
    notify("Grok", "loaded", false, 3)
end)
local SearchBar = Instance.new("TextBox")
SearchBar.Size = UDim2.new(0, 120, 0, 16)
SearchBar.Position = UDim2.new(0.5, -60, 0, 6)
SearchBar.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
SearchBar.Text = ""
SearchBar.PlaceholderText = "Search"
SearchBar.PlaceholderColor3 = Color3.fromRGB(70, 70, 70)
SearchBar.TextColor3 = Color3.fromRGB(255, 255, 255)
SearchBar.Font = Enum.Font.SourceSans
SearchBar.TextSize = 11
SearchBar.ClearTextOnFocus = false
SearchBar.TextXAlignment = Enum.TextXAlignment.Left
SearchBar.Parent = ScreenGui
local searchCorner = Instance.new("UICorner")
searchCorner.CornerRadius = UDim.new(0, 2)
searchCorner.Parent = SearchBar
local searchStroke = Instance.new("UIStroke")
searchStroke.Color = Color3.fromRGB(35, 35, 35)
searchStroke.Thickness = 1
searchStroke.Parent = SearchBar
local searchPad = Instance.new("UIPadding")
searchPad.PaddingLeft = UDim.new(0, 4)
searchPad.Parent = SearchBar
local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 88, 0, 0)
Sidebar.AutomaticSize = Enum.AutomaticSize.Y
Sidebar.Position = UDim2.new(0, 6, 0, 26)
Sidebar.BackgroundColor3 = Color3.fromRGB(4, 4, 4)
Sidebar.BorderSizePixel = 0
Sidebar.Parent = ScreenGui
local sideCorner = Instance.new("UICorner")
sideCorner.CornerRadius = UDim.new(0, 2)
sideCorner.Parent = Sidebar
local sideStroke = Instance.new("UIStroke")
sideStroke.Color = Color3.fromRGB(30, 30, 30)
sideStroke.Thickness = 1
sideStroke.Parent = Sidebar
local sideList = Instance.new("UIListLayout")
sideList.Padding = UDim.new(0, 0)
sideList.SortOrder = Enum.SortOrder.LayoutOrder
sideList.Parent = Sidebar
local GrokTitle = Instance.new("TextLabel")
GrokTitle.Size = UDim2.new(1, 0, 0, 16)
GrokTitle.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
GrokTitle.Text = "GROK 4.7"
GrokTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
GrokTitle.Font = Enum.Font.SourceSansBold
GrokTitle.TextSize = 11
GrokTitle.TextXAlignment = Enum.TextXAlignment.Left
GrokTitle.LayoutOrder = 0
GrokTitle.Parent = Sidebar
local titlePad = Instance.new("UIPadding")
titlePad.PaddingLeft = UDim.new(0, 4)
titlePad.Parent = GrokTitle
local function createCategoryButton(name, panel, order)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 14)
    btn.BackgroundColor3 = Color3.fromRGB(4, 4, 4)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(170, 170, 170)
