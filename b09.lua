createToggle(Visuals, "Tracers", function(on) getgenv().Tracers = on end)
createToggle(Visuals, "NameTags", function(on) getgenv().NameTags = on end)
createToggle(Movement, "Speed", function(on) getgenv().Speed = on end)
createToggle(Movement, "No Clip", function(on) getgenv().NoClip = on end)
createToggle(Movement, "Fly", function(on) getgenv().Fly = on toggleFly(on) end)
SearchBar:GetPropertyChangedSignal("Text"):Connect(function()
    local query = string.lower(SearchBar.Text)
    for _, data in pairs(allRows) do
        data.row.Visible = query == "" or string.find(data.name, query, 1, true)
    end
end)
local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(0, 28, 0, 28)
toggleBtn.Position = UDim2.new(1, -36, 0, 4)
toggleBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
toggleBtn.Text = "✡"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 16
toggleBtn.Parent = ScreenGui
local corner4 = Instance.new("UICorner")
corner4.CornerRadius = UDim.new(1, 0)
corner4.Parent = toggleBtn
local panels = {Combat, Visuals, Movement, Misc, Sidebar, SearchBar}
local shown = true
toggleBtn.MouseButton1Click:Connect(function()
    shown = not shown
    for _, p in pairs(panels) do p.Visible = shown end
    TweenService:Create(blur, TweenInfo.new(0.2), {Size = shown and 10 or 0}):Play()
end)
print("Grok Zombie Rush loaded")
