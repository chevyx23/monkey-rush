local MR = ...
local UIS = MR.S.UserInputService
local UI = MR.UI
local C = UI.C
local FONT = UI.font

function UI.optToggle(mod, name, default, ocb)
    local state = false
    local hovered = false
    local r = MR.new("TextButton", {Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.opt, BorderSizePixel = 0, AutoButtonColor = false, Text = name, TextColor3 = C.dim, Font = FONT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left}, nil)
    MR.new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, r)
    local holder = MR.new("Frame", {Size = UDim2.fromOffset(22, 12), Position = UDim2.new(1, -30, 0, 9), BackgroundColor3 = C.knobOff, BorderSizePixel = 0}, r)
    MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, holder)
    local knob = MR.new("Frame", {Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = C.main, BorderSizePixel = 0}, holder)
    MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, knob)
    local function show()
        UI.tween(holder, UI.fast, {BackgroundColor3 = state and C.accent or (hovered and C.knobHover or C.knobOff)})
        UI.tween(knob, UI.fast, {Position = UDim2.fromOffset(state and 12 or 2, 2)})
    end
    UI.onTheme(function() holder.BackgroundColor3 = state and C.accent or (hovered and C.knobHover or C.knobOff) end)
    local api = {}
    function api.get() return state end
    mod.opts = mod.opts or {}
    mod.opts[name] = api
    function api.set(v, silent)
        state = v and true or false
        show()
        if not silent and ocb then
            local ok, err = pcall(ocb, state)
            if not ok then MR.log("option " .. name, err) end
        end
    end
    MR.bind(r.MouseEnter, function() hovered = true if not state then show() end end)
    MR.bind(r.MouseLeave, function() hovered = false if not state then show() end end)
    MR.bind(r.MouseButton1Click, function() api.set(not state) end, "option")
    mod.addOpt(r)
    if default then api.set(true, true) end
    return api
end

function UI.optSlider(mod, name, min, max, default, ocb, step, fmt)
    step = step or 1
    local r = MR.new("TextButton", {Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = C.opt, BorderSizePixel = 0, AutoButtonColor = false, Text = ""}, nil)
    MR.new("TextLabel", {Size = UDim2.new(0.6, -10, 0, 30), Position = UDim2.fromOffset(10, 2), BackgroundTransparency = 1, Text = name, TextColor3 = C.dim, Font = FONT, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left}, r)
    local valueBtn = MR.new("TextButton", {Size = UDim2.fromOffset(80, 15), Position = UDim2.new(1, -89, 0, 9), BackgroundTransparency = 1, Text = "", TextColor3 = C.dim, Font = FONT, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, AutoButtonColor = false}, r)
    local valueBox = MR.new("TextBox", {Size = valueBtn.Size, Position = valueBtn.Position, BackgroundTransparency = 1, Text = "", TextColor3 = C.dim, Font = FONT, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, ClearTextOnFocus = false, Visible = false}, r)
    local bkg = MR.new("Frame", {Size = UDim2.new(1, -20, 0, 2), Position = UDim2.fromOffset(10, 37), BackgroundColor3 = C.track, BorderSizePixel = 0}, r)
    local fill = MR.new("Frame", {Size = UDim2.fromScale(0.04, 1), BorderSizePixel = 0}, bkg)
    local knobHolder = MR.new("Frame", {Size = UDim2.fromOffset(24, 4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), BackgroundColor3 = C.opt, BorderSizePixel = 0}, fill)
    local knob = MR.new("Frame", {Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BorderSizePixel = 0}, knobHolder)
    MR.new("UICorner", {CornerRadius = UDim.new(1, 0)}, knob)
    UI.onTheme(function()
        fill.BackgroundColor3 = C.accent
        knob.BackgroundColor3 = C.accent
    end)
    local value = default
    local function text()
        if fmt then return fmt(value) end
        if step < 1 then return string.format("%.2f", value) end
        return tostring(math.floor(value + 0.5))
    end
    local function show()
        local rel = math.clamp((value - min) / (max - min), 0.04, 0.96)
        UI.tween(fill, UI.fast, {Size = UDim2.fromScale(rel, 1)})
        valueBtn.Text = text()
    end
    local api = {}
    function api.get() return value end
    mod.opts = mod.opts or {}
    mod.opts[name] = api
    function api.set(v, silent)
        if v ~= v or v == math.huge or v == -math.huge then return end
        local nv = math.clamp(math.floor(v / step + 0.5) * step, min, max)
        local changed = nv ~= value
        value = nv
        show()
        if not silent and changed and ocb then
            local ok, err = pcall(ocb, value)
            if not ok then MR.log("option " .. name, err) end
        end
    end
    local function fromInput(input)
        local w = bkg.AbsoluteSize.X
        if w <= 0 then return end
        local rel = math.clamp((input.Position.X - bkg.AbsolutePosition.X) / w, 0, 1)
        api.set(min + (max - min) * rel)
    end
    MR.bind(r.InputBegan, function(input)
        if UI.isPointer(input) and (input.Position.Y - r.AbsolutePosition.Y) > 20 * UI.scale then
            mod.body.ScrollingEnabled = false
            fromInput(input)
            local moved
            moved = UIS.InputChanged:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
                    local ok, err = pcall(fromInput, i)
                    if not ok then MR.log("slider", err) end
                end
            end)
            local ended
            ended = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    moved:Disconnect()
                    ended:Disconnect()
                    mod.body.ScrollingEnabled = true
                end
            end)
        end
    end, "slider")
    MR.bind(valueBtn.MouseButton1Click, function()
        valueBtn.Visible = false
        valueBox.Visible = true
        valueBox.Text = tostring(value)
        valueBox:CaptureFocus()
    end, "slider")
    MR.bind(valueBox.FocusLost, function(enter)
        valueBtn.Visible = true
        valueBox.Visible = false
        local n = tonumber(valueBox.Text)
        if enter and n then api.set(n) end
    end, "slider")
    api.set(value, true)
    mod.addOpt(r)
    return api
end

function UI.optButton(mod, name, bcb)
    local r = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.opt, BorderSizePixel = 0}, nil)
    local btn = MR.new("TextButton", {Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 5), BackgroundColor3 = C.track, BorderSizePixel = 0, Text = name, TextColor3 = C.dim, Font = FONT, TextSize = 13, AutoButtonColor = false}, r)
    MR.new("UICorner", {CornerRadius = UDim.new(0, 4)}, btn)
    MR.bind(btn.MouseEnter, function() btn.BackgroundColor3 = C.knobOff btn.TextColor3 = C.white end)
    MR.bind(btn.MouseLeave, function() btn.BackgroundColor3 = C.track btn.TextColor3 = C.dim end)
    MR.bind(btn.MouseButton1Click, bcb, "button")
    mod.addOpt(r)
end

function UI.optBind(mod)
    local r = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.opt, BorderSizePixel = 0}, nil)
    MR.new("TextLabel", {Size = UDim2.new(0.5, -10, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1, Text = "Bind", TextColor3 = C.dim, Font = FONT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left}, r)
    local btn = MR.new("TextButton", {Size = UDim2.fromOffset(90, 22), Position = UDim2.new(1, -100, 0, 6), BackgroundColor3 = C.track, BorderSizePixel = 0, Text = "None", TextColor3 = C.dim, Font = FONT, TextSize = 12, AutoButtonColor = false}, r)
    MR.new("UICorner", {CornerRadius = UDim.new(0, 4)}, btn)
    local api = {}
    function api.setKey(k)
        mod.key = k
        btn.Text = k and k.Name or "None"
    end
    MR.bind(btn.MouseButton1Click, function()
        UI.binding = api
        btn.Text = "..."
    end, "bind")
    mod.addOpt(r)
    return api
end

MR.bind(UIS.InputBegan, function(input, processed)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local b = UI.binding
    if b then
        UI.binding = nil
        if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
            b.setKey(nil)
        else
            b.setKey(input.KeyCode)
        end
        return
    end
    if processed then return end
    for _, m in ipairs(UI.mods) do
        if m.key == input.KeyCode then m.set(not m.enabled) end
    end
end, "keybind")

return "e10"
