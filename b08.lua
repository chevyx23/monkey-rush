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
    btn.Font = Enum.Font.SourceSans
    btn.TextSize = 11
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.AutoButtonColor = false
    btn.LayoutOrder = order
    btn.Parent = Sidebar
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 4)
    pad.Parent = btn
    btn.MouseButton1Click:Connect(function()
        panel.Visible = not panel.Visible
    end)
    return btn
end
local function createPanel(name, x)
    local panel = Instance.new("Frame")
    panel.Name = name
    panel.Size = UDim2.new(0, 100, 0, 0)
    panel.AutomaticSize = Enum.AutomaticSize.Y
    panel.Position = UDim2.new(0, x, 0, 26)
    panel.BackgroundColor3 = Color3.fromRGB(6, 6, 6)
    panel.BorderSizePixel = 0
    panel.Parent = ScreenGui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 2)
    corner.Parent = panel
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(32, 32, 32)
    stroke.Thickness = 1
    stroke.Parent = panel
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 14)
    title.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    title.Text = name
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.SourceSansBold
    title.TextSize = 11
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = panel
    local titlePad = Instance.new("UIPadding")
    titlePad.PaddingLeft = UDim.new(0, 4)
    titlePad.Parent = title
    local titleCorner = Instance.new("UICorner")
    titleCorner.CornerRadius = UDim.new(0, 2)
    titleCorner.Parent = title
    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 1)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Parent = panel
    return panel
end
local Combat = createPanel("Combat", 98)
local Visuals = createPanel("Visuals", 202)
local Movement = createPanel("Movement", 306)
local Misc = createPanel("Misc", 410)
createCategoryButton("Combat", Combat, 1)
createCategoryButton("Visuals", Visuals, 2)
createCategoryButton("Movement", Movement, 3)
createCategoryButton("Misc", Misc, 4)
local allRows = {}
local function createToggle(parent, name, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -2, 0, 14)
    row.BackgroundTransparency = 1
    row.Parent = parent
    row.Name = name
    table.insert(allRows, {row = row, name = string.lower(name), parent = parent})
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(180, 180, 180)
    btn.Font = Enum.Font.SourceSans
    btn.TextSize = 11
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.AutoButtonColor = false
    btn.Parent = row
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 4)
    pad.Parent = btn
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 1)
    corner.Parent = btn
    local enabled = false
    btn.MouseButton1Click:Connect(function()
        enabled = not enabled
        btn.BackgroundColor3 = enabled and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(10, 10, 10)
        btn.TextColor3 = enabled and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(180, 180, 180)
        callback(enabled)
    end)
    return btn
end
createToggle(Combat, "Aura", function(on) getgenv().Aura.Enabled = on end)
createToggle(Combat, "Bring All", function(on) getgenv().BringAll = on end)
createToggle(Visuals, "ESP", function(on) getgenv().ESP = on end)
