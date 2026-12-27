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

local function bringAll()
    local char = LP.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end
    local root = char.HumanoidRootPart
    local look = root.CFrame.LookVector
    local targets = collectTargets()
    for i, model in pairs(targets) do
        local part = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso") or model.PrimaryPart
        if part then
            local offset = look * 15 + root.CFrame.RightVector * ((i % 5) - 2) * 3
            part.CFrame = CFrame.new(root.Position + offset, root.Position)
        end
    end
end
getgenv().BringAll = false
task.spawn(function()
    while true do
        if getgenv().BringAll then bringAll() end
        task.wait(0.1)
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
