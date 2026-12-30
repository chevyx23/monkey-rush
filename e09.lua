local MR = ...
local S, LP = MR.S, MR.LP
local UIS = S.UserInputService
local UI = MR.UI
local C = UI.C
local FONT, SEMI = UI.font, UI.semi
local WIDTH, HEAD, ROW, MAXH = 220, 41, 40, 601

UI.WIDTH, UI.ROW = WIDTH, ROW

local gui = MR.new("ScreenGui", {Name = "MonkeyRush", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false}, MR.guiParent())
MR.J:add(gui)
local click = UI.root(gui)
UI.gui, UI.click = gui, click

local drag = {active = nil}

MR.bind(UIS.InputChanged, function(input)
    local d = drag.active
    if d and input == d.input then
        local delta = (input.Position - d.start) / UI.scale
        d.win.Position = UDim2.fromOffset(d.pos.X.Offset + delta.X, d.pos.Y.Offset + delta.Y)
    end
end, "drag")

function UI.makeDraggable(win, handle)
    MR.bind(handle.InputBegan, function(input)
        if not UI.isPointer(input) then return end
        local d = {win = win, start = input.Position, pos = win.Position, input = nil}
        drag.active = d
        local ended
        ended = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                ended:Disconnect()
                if drag.active == d then drag.active = nil end
            end
        end)
    end, "drag")
    MR.bind(handle.InputChanged, function(input)
        local d = drag.active
        if d and d.win == win and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            d.input = input
        end
    end, "drag")
end

function UI.window(name, x, y)
    local win = MR.new("Frame", {Name = name, Size = UDim2.fromOffset(WIDTH, HEAD), Position = UDim2.fromOffset(x, y), BackgroundColor3 = C.main, BorderSizePixel = 0, Active = true, ClipsDescendants = true}, click)
    MR.new("UICorner", {CornerRadius = UDim.new(0, 5)}, win)
    MR.new("UIStroke", {Color = C.shade, Thickness = 1, Transparency = 0.45}, win)
    local header = MR.new("Frame", {Size = UDim2.new(1, 0, 0, HEAD), BackgroundTransparency = 1, Active = true}, win)
    MR.new("TextLabel", {Size = UDim2.new(1, -60, 1, 0), Position = UDim2.fromOffset(14, 0), BackgroundTransparency = 1, Text = name, TextColor3 = C.dim, Font = FONT, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left}, header)
    local arrowBtn = MR.new("TextButton", {Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -40, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, header)
    local arrowHover = false
    local arrow, paintArrow = UI.chevron(arrowBtn, 9, 4, 180, function() return arrowHover and C.arrowHover or C.arrow end)
    local children = MR.new("ScrollingFrame", {Position = UDim2.fromOffset(0, HEAD), Size = UDim2.new(1, 0, 1, -HEAD), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageTransparency = 0.75, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y}, win)
    local list = MR.new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}, children)
    local divider = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, HEAD - 1), BackgroundColor3 = C.white, BackgroundTransparency = 0.928, BorderSizePixel = 0, Visible = false}, win)

    local Win = {frame = win, children = children, expanded = true, order = 0, mods = {}}
    UI.windows[name] = Win

    local function layout()
        local content = list.AbsoluteContentSize.Y / UI.scale
        children.CanvasSize = UDim2.fromOffset(0, content)
        local cap = math.min(MAXH, UI.designHeight() - y - 8)
        local h = Win.expanded and math.min(HEAD + content, math.max(cap, HEAD + ROW)) or HEAD
        win.Size = UDim2.fromOffset(WIDTH, h)
        children.Visible = Win.expanded
        divider.Visible = Win.expanded and children.CanvasPosition.Y > 10
    end
    Win.layout = layout
    MR.bind(list:GetPropertyChangedSignal("AbsoluteContentSize"), layout, "layout")
    MR.bind(children:GetPropertyChangedSignal("CanvasPosition"), function()
        divider.Visible = Win.expanded and children.CanvasPosition.Y > 10
    end, "scroll")
    UI.scaleHooks[#UI.scaleHooks + 1] = layout

    function Win:expand()
        self.expanded = not self.expanded
        arrow.Rotation = self.expanded and 180 or 0
        layout()
    end
    MR.bind(arrowBtn.MouseButton1Click, function() Win:expand() end, "expand")
    MR.bind(arrowBtn.MouseButton2Click, function() Win:expand() end, "expand")
    MR.bind(arrowBtn.MouseEnter, function() arrowHover = true paintArrow() end)
    MR.bind(arrowBtn.MouseLeave, function() arrowHover = false paintArrow() end)
    UI.makeDraggable(win, header)

    local function nextOrder()
        Win.order = Win.order + 1
        return Win.order
    end

    function Win:sort()
        table.sort(self.mods, function(a, b) return a.name < b.name end)
        for i, m in ipairs(self.mods) do m.holder.LayoutOrder = i end
    end

    function Win:action(label, cb)
        local btn = MR.new("TextButton", {Size = UDim2.new(1, 0, 0, ROW), BackgroundColor3 = C.main, BorderSizePixel = 0, Text = label, TextColor3 = C.dim, Font = FONT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, LayoutOrder = nextOrder()}, children)
        MR.new("UIPadding", {PaddingLeft = UDim.new(0, 14)}, btn)
        MR.bind(btn.MouseButton1Click, cb, "action")
        MR.bind(btn.MouseEnter, function() btn.BackgroundColor3 = C.hover btn.TextColor3 = C.white end)
        MR.bind(btn.MouseLeave, function() btn.BackgroundColor3 = C.main btn.TextColor3 = C.dim end)
        UI.rows[#UI.rows + 1] = {holder = btn, name = string.lower(label)}
    end

    function Win:module(label, cb, noHud)
        local holder = MR.new("Frame", {Name = label, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder()}, children)
        MR.new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, holder)
        local row = MR.new("TextButton", {Size = UDim2.new(1, 0, 0, ROW), BackgroundColor3 = C.main, BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = 1}, holder)
        local text = MR.new("TextLabel", {Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(14, 0), BackgroundTransparency = 1, Text = label, TextColor3 = C.dim, Font = FONT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left}, row)
        local line = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = Color3.new(0.19, 0.19, 0.19), BackgroundTransparency = 0.52, BorderSizePixel = 0, Visible = false}, row)
        local dotsBtn = MR.new("TextButton", {Size = UDim2.fromOffset(25, ROW), Position = UDim2.new(1, -25, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false}, row)
        local dotHolder = MR.new("Frame", {Size = UDim2.fromOffset(3, 16), Position = UDim2.fromOffset(4, 12), BackgroundTransparency = 1}, dotsBtn)
        local setDots = UI.dots(dotHolder)
        local opts = MR.new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.opt, BorderSizePixel = 0, Visible = false, LayoutOrder = 2}, holder)
        MR.new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}, opts)
        UI.rows[#UI.rows + 1] = {holder = holder, name = string.lower(label)}
        Win.mods[#Win.mods + 1] = {name = label, holder = holder}

        local mod = {enabled = false, open = false, n = 0, body = children, label = label, win = name}
        UI.mods[#UI.mods + 1] = mod
        local hovered, dotsHover = false, false

        local function paint()
            if mod.enabled then
                row.BackgroundColor3 = C.accent
                text.TextColor3 = C.white
                setDots(dotsHover and C.dim or C.white)
            else
                local lit = hovered or mod.open
                row.BackgroundColor3 = lit and C.hover or C.main
                text.TextColor3 = lit and C.white or C.dim
                setDots(dotsHover and C.white or C.dots)
            end
            line.Visible = mod.enabled
        end
        UI.onTheme(paint)

        function mod.set(on, silent)
            on = on and true or false
            if mod.enabled == on then return end
            mod.enabled = on
            paint()
            if not noHud and UI.hudSet then UI.hudSet(label, on) end
            if cb then
                local ok, err = pcall(cb, on)
                if not ok then MR.log("module " .. label, err) end
            end
            if not silent and UI.toggleNotify then UI.toggleNotify(label, on) end
        end

        local function toggleOpen()
            if mod.n == 0 then return end
            mod.open = not mod.open
            opts.Visible = mod.open
            paint()
        end

        MR.bind(row.MouseButton1Click, function() mod.set(not mod.enabled) end, "module")
        MR.bind(row.MouseButton2Click, toggleOpen, "module")
        MR.bind(dotsBtn.MouseButton1Click, toggleOpen, "module")
        MR.bind(dotsBtn.MouseButton2Click, toggleOpen, "module")
        MR.bind(row.MouseEnter, function() hovered = true paint() end)
        MR.bind(row.MouseLeave, function() hovered = false paint() end)
        MR.bind(dotsBtn.MouseEnter, function() dotsHover = true paint() end)
        MR.bind(dotsBtn.MouseLeave, function() dotsHover = false paint() end)

        function mod.addOpt(h)
            mod.n = mod.n + 1
            dotsBtn.Visible = true
            h.LayoutOrder = mod.n
            h.Parent = opts
        end
        function mod:toggle(...) return UI.optToggle(self, ...) end
        function mod:slider(...) return UI.optSlider(self, ...) end
        function mod:button(...) return UI.optButton(self, ...) end

        return mod
    end

    return Win
end

return "e09"
