local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg
local TS = S.TweenService

Cfg.Cape = {Enabled = false, Length = 4}
Cfg.JumpFx = {Enabled = false, Size = 1.2, Duration = 1}
Cfg.Headless = {Enabled = false}

function MR.accent()
    local UI = MR.UI
    return UI and UI.C.accent or Color3.fromRGB(129, 0, 255)
end

local fxFolder = MR.new("Folder", {Name = "MonkeyFx"}, workspace)
MR.J:add(fxFolder)

local function torsoOf(char)
    return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
end

local cape = {}

local function killCape()
    if cape.part then pcall(function() cape.part:Destroy() end) end
    cape = {}
end

MR.loop(0.25, function()
    local c = Cfg.Cape
    local hum, char = MR.humanoid()
    if not c.Enabled or not char then
        if cape.part then killCape() end
        return
    end
    local torso = torsoOf(char)
    if not torso then return end
    if cape.part and (not cape.part.Parent or cape.torso ~= torso or cape.len ~= c.Length) then killCape() end
    if not cape.part then
        local p = MR.new("Part", {Name = "MonkeyCape", Size = Vector3.new(torso.Size.X * 0.95, c.Length, 0.12), CanCollide = false, CanQuery = false, CanTouch = false, Massless = true, Material = Enum.Material.SmoothPlastic, Transparency = 0.6}, char)
        local m = MR.new("Motor6D", {Name = "MonkeyCapeMotor", Part0 = torso, Part1 = p, C1 = CFrame.new(0, c.Length / 2, 0)}, p)
        cape = {part = p, motor = m, torso = torso, len = c.Length}
    end
    cape.part.Color = MR.accent()
end, "cape")

MR.bind(S.RunService.RenderStepped, function()
    local m = cape.motor
    if not m or not m.Parent then return end
    local torso = cape.torso
    local v = torso.AssemblyLinearVelocity
    local flat = Vector3.new(v.X, 0, v.Z)
    local fwd = flat:Dot(torso.CFrame.LookVector)
    local sway = math.sin(os.clock() * 5) * 3 * math.clamp(flat.Magnitude / 16, 0, 1)
    local angle = 6 + math.clamp(fwd * 1.6, 0, 65) + math.clamp(-v.Y * 0.6, 0, 40) + sway
    m.C0 = CFrame.new(0, torso.Size.Y / 2 - 0.1, torso.Size.Z / 2 + 0.1) * CFrame.Angles(-math.rad(angle), 0, 0)
end, "cape-swing")

local jumpRings = {}

local function spawnRing(pos)
    local c = Cfg.JumpFx
    if #jumpRings >= 24 then
        local old = table.remove(jumpRings, 1)
        pcall(function() old.part:Destroy() end)
    end
    local part = MR.new("Part", {Shape = Enum.PartType.Cylinder, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = Vector3.new(0.05, 1, 1), CFrame = CFrame.new(pos + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2)}, fxFolder)
    local sg = MR.new("SurfaceGui", {Face = Enum.NormalId.Right, CanvasSize = Vector2.new(256, 256), LightInfluence = 0, AlwaysOnTop = false}, part)
    pcall(function() sg.Brightness = 2.5 end)
    local haloFrame = MR.new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, sg)
    MR.new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, haloFrame)
    local haloStroke = MR.new("UIStroke", {Thickness = 20, Transparency = 0.45}, haloFrame)
    local coreFrame = MR.new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, sg)
    MR.new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, coreFrame)
    local coreStroke = MR.new("UIStroke", {Thickness = 8, Transparency = 0.05}, coreFrame)
    jumpRings[#jumpRings + 1] = {part = part, haloStroke = haloStroke, coreStroke = coreStroke, born = os.clock(), max = c.Size * 2.8, life = math.max(0.1, c.Duration)}
end

MR.bind(S.RunService.RenderStepped, function()
    local now = os.clock()
    local col = MR.accent()
    local core = col:Lerp(Color3.new(1, 1, 1), 0.45)
    for i = #jumpRings, 1, -1 do
        local r = jumpRings[i]
        local age = now - r.born
        local t = math.min(1, age / r.life)
        local open = 1 - (1 - t) ^ 3
        local fade = (1 - t) ^ 2 * math.min(1, age / 0.08)
        if t >= 1 or fade <= 0.004 or not r.part.Parent then
            pcall(function() r.part:Destroy() end)
            table.remove(jumpRings, i)
        else
            local radius = r.max * (0.18 + 0.82 * open)
            r.part.Size = Vector3.new(0.05, radius * 2, radius * 2)
            local half = (0.025 + 0.02 * r.max / 2.8) * 2.8
            r.coreStroke.Thickness = math.clamp(half / radius * 256, 2, 40)
            r.haloStroke.Thickness = math.clamp(half * 4 / radius * 256, 4, 90)
            r.coreStroke.Color = core
            r.haloStroke.Color = col
            r.coreStroke.Transparency = 1 - 0.95 * fade
            r.haloStroke.Transparency = 1 - 0.55 * fade
        end
    end
end, "jumprings")

local function jumpEffect(hum)
    local root = hum.RootPart
    if not root then return end
    local drop = hum.RigType == Enum.HumanoidRigType.R6 and 3 or (hum.HipHeight + root.Size.Y / 2)
    spawnRing(root.Position - Vector3.new(0, drop - 0.1, 0))
end

local jumpHum, jumpConn

MR.loop(0.5, function()
    local hum = MR.humanoid()
    if hum == jumpHum then return end
    if jumpConn then
        jumpConn:Disconnect()
        jumpConn = nil
    end
    jumpHum = hum
    if hum then
        jumpConn = hum.StateChanged:Connect(function(_, new)
            if new == Enum.HumanoidStateType.Jumping and Cfg.JumpFx.Enabled then
                local ok, err = pcall(jumpEffect, hum)
                if not ok then MR.log("jumpfx", err) end
            end
        end)
        MR.J:add(jumpConn)
    end
end, "jumpfx")

local hidden = {}
local headAtt = {HatAttachment = true, HairAttachment = true, FaceFrontAttachment = true, FaceCenterAttachment = true}

local function hide(inst, prop)
    if hidden[inst] == nil then hidden[inst] = inst[prop] end
    inst[prop] = 1
end

local function unhide()
    for inst, v in pairs(hidden) do
        if inst.Parent then inst.Transparency = v end
        hidden[inst] = nil
    end
end

MR.loop(0.25, function()
    local hum, char = MR.humanoid()
    if not Cfg.Headless.Enabled or not char then
        if next(hidden) then unhide() end
        return
    end
    local head = char:FindFirstChild("Head")
    if head then
        hide(head, "Transparency")
        for _, d in ipairs(head:GetChildren()) do
            if d:IsA("Decal") then hide(d, "Transparency") end
        end
    end
    for _, a in ipairs(char:GetChildren()) do
        if a:IsA("Accessory") then
            local h = a:FindFirstChild("Handle")
            if h then
                for _, at in ipairs(h:GetChildren()) do
                    if at:IsA("Attachment") and headAtt[at.Name] then
                        hide(h, "Transparency")
                        break
                    end
                end
            end
        end
    end
end, "headless")

table.insert(MR.Hooks, function()
    killCape()
    unhide()
end)

return "e05c"
