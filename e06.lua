local MR = ...
local S, LP = MR.S, MR.LP
local V = MR.Cfg.Visual

local highlights, tags, lines = {}, {}, {}
local tracerGui = MR.new("ScreenGui", {Name = "MonkeyTracers", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, LP:WaitForChild("PlayerGui"))
MR.J:add(tracerGui)

local palette = {
    ["Zombie King"] = {Color3.fromRGB(40, 180, 60), Color3.fromRGB(120, 70, 30)},
    ["Slime Zombie"] = {Color3.fromRGB(140, 40, 200), Color3.fromRGB(180, 80, 255)},
    ["Super Phantom"] = {Color3.fromRGB(20, 20, 20), Color3.fromRGB(180, 30, 30)}
}
local defaultPair = {Color3.fromRGB(255, 50, 50), Color3.fromRGB(255, 255, 255)}

local function colors(model)
    local p = palette[model.Name] or defaultPair
    return p[1], p[2]
end

local function drop(map, key)
    local o = map[key]
    if o then
        pcall(function() o:Destroy() end)
        map[key] = nil
    end
end

local function dropAll(map)
    for k in pairs(map) do drop(map, k) end
end

local function setLine(frame, a, b)
    local d = b - a
    local len = d.Magnitude
    frame.Size = UDim2.fromOffset(len, 1.5)
    frame.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
    frame.Rotation = math.deg(math.atan2(d.Y, d.X))
    frame.Visible = true
end

MR.bind(S.RunService.RenderStepped, function()
    if not V.ESP and not V.Tracers and not V.NameTags then
        if next(highlights) or next(tags) or next(lines) then
            dropAll(highlights)
            dropAll(tags)
            dropAll(lines)
        end
        return
    end
    local cam = workspace.CurrentCamera
    local vp = cam.ViewportSize
    local alive, bosses = {}, {}
    for _, model in ipairs(MR.Targets.list()) do
        alive[model] = true
        if V.ESP then
            local h = highlights[model]
            if not h or not h.Parent then
                local fill, outline = colors(model)
                h = MR.new("Highlight", {FillColor = fill, OutlineColor = outline, FillTransparency = 0.45, OutlineTransparency = 0, Adornee = model}, model)
                highlights[model] = h
            end
        else
            drop(highlights, model)
        end
        if MR.Targets.isNamedBoss(model) then
            bosses[model] = true
            local part = MR.Targets.root(model)
            if part then
                if V.Tracers then
                    local f = lines[model]
                    if not f then
                        f = MR.new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 60, 60), BackgroundTransparency = 0.2, BorderSizePixel = 0, Visible = false}, tracerGui)
                        lines[model] = f
                    end
                    local sp = cam:WorldToViewportPoint(part.Position)
                    if sp.Z > 0 then
                        setLine(f, Vector2.new(vp.X / 2, vp.Y / 2), Vector2.new(sp.X, sp.Y))
                    else
                        f.Visible = false
                    end
                else
                    drop(lines, model)
                end
                if V.NameTags then
                    if not tags[model] then
                        local bb = MR.new("BillboardGui", {Size = UDim2.fromOffset(100, 20), StudsOffset = Vector3.new(0, 3.2, 0), AlwaysOnTop = true, MaxDistance = 400, Adornee = part}, model)
                        MR.new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = model.Name, TextColor3 = Color3.fromRGB(255, 80, 80), Font = Enum.Font.GothamBold, TextSize = 12, TextStrokeTransparency = 0.5}, bb)
                        tags[model] = bb
                    end
                else
                    drop(tags, model)
                end
            end
        end
    end
    for model in pairs(highlights) do
        if not alive[model] or not model.Parent then drop(highlights, model) end
    end
    for model in pairs(lines) do
        if not bosses[model] or not model.Parent then drop(lines, model) end
    end
    for model in pairs(tags) do
        if not bosses[model] or not model.Parent then drop(tags, model) end
    end
end, "visuals")

table.insert(MR.Hooks, function()
    dropAll(highlights)
    dropAll(tags)
    dropAll(lines)
end)

return "e06"
