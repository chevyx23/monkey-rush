    btn.Font = Enum.Font.Gotham
    btn.TextSize = 11
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.AutoButtonColor = false
    btn.LayoutOrder = order
    btn.Parent = Sidebar
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 6)
    pad.Parent = btn
    btn.MouseButton1Click:Connect(function()
        panel.Visible = not panel.Visible
    end)
    return btn
end
local function createPanel(name, x)
    local panel = Instance.new("Frame")
    panel.Name = name
    panel.Size = UDim2.new(0, 120, 0, 0)
    panel.AutomaticSize = Enum.AutomaticSize.Y
    panel.Position = UDim2.new(0, x, 0, 32)
    panel.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
    panel.BorderSizePixel = 0
    panel.Parent = ScreenGui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 3)
    corner.Parent = panel
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(35, 35, 35)
    stroke.Thickness = 1
    stroke.Parent = panel
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 16)
    title.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
    title.Text = name
    title.TextColor3 = Color3.fromRGB(180, 60, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 11
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = panel
    local titlePad = Instance.new("UIPadding")
    titlePad.PaddingLeft = UDim.new(0, 6)
    titlePad.Parent = title
    local titleCorner = Instance.new("UICorner")
    titleCorner.CornerRadius = UDim.new(0, 3)
    titleCorner.Parent = title
    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 0)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Parent = panel
    return panel
end
local Combat = createPanel("Combat", 116)
local Visuals = createPanel("Visuals", 244)
local Movement = createPanel("Movement", 372)
local Misc = createPanel("Misc", 500)
createCategoryButton("Combat", Combat, 1)
createCategoryButton("Visuals", Visuals, 2)
createCategoryButton("Movement", Movement, 3)
createCategoryButton("Misc", Misc, 4)
local allRows = {}
local function createToggle(parent, name, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 16)
    row.BackgroundTransparency = 1
    row.Parent = parent
    row.Name = name
    table.insert(allRows, {row = row, name = string.lower(name), parent = parent})
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(200, 200, 200)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 11
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.AutoButtonColor = false
    btn.Parent = row
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 6)
    pad.Parent = btn
    local enabled = false
    btn.MouseButton1Click:Connect(function()
        enabled = not enabled
        btn.BackgroundColor3 = enabled and Color3.fromRGB(160, 50, 220) or Color3.fromRGB(14, 14, 14)
        btn.TextColor3 = enabled and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(200, 200, 200)
        callback(enabled)
    end)
    return btn
end
createToggle(Combat, "Aura", function(on) getgenv().Aura.Enabled = on end)
createToggle(Combat, "Bring All", function(on) getgenv().BringAll = on end)
local function createSlider(parent, name, min, max, default, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 32)
    row.BackgroundTransparency = 1
    row.Parent = parent
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -8, 0, 12)
    label.Position = UDim2.new(0, 4, 0, 2)
    label.BackgroundTransparency = 1
    label.Text = name .. ": " .. default
    label.TextColor3 = Color3.fromRGB(180, 180, 180)
    label.Font = Enum.Font.Gotham
    label.TextSize = 10
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = row
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -8, 0, 6)
    bar.Position = UDim2.new(0, 4, 0, 18)
    bar.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    bar.BorderSizePixel = 0
    bar.Parent = row
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(140, 40, 200)
    fill.BorderSizePixel = 0
    fill.Parent = bar
    local dragging = false
    local function update(input)
        local rel = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local val = math.floor(min + (max - min) * rel + 0.5)
        fill.Size = UDim2.new(rel, 0, 1, 0)
        label.Text = name .. ": " .. val
        callback(val)
    end
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            update(input)
        end
    end)
    bar.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            update(input)
        end
    end)
    return row
end
createSlider(Combat, "Firerate (ms)", 20, 150, 40, function(v) getgenv().Aura.Firerate = v / 1000 end)
createSlider(Combat, "Range", 0, 2000, 0, function(v) getgenv().Aura.Range = (v == 0) and 99999 or v end)
createToggle(Visuals, "ESP", function(on) getgenv().ESP = on end)
