local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg
local TS = S.TweenService

Cfg.Cape = {Enabled = false, Color = 1, Length = 4}
Cfg.ChinaHat = {Enabled = false, Color = 1}
Cfg.Trail = {Enabled = false, Color = 11, Life = 8}
Cfg.JumpFx = {Enabled = false, Color = 1}
Cfg.Headless = {Enabled = false}
Cfg.Skin = {Enabled = false, Preset = 1}
Cfg.Anim = {Enabled = false, Pack = 1}

local PAL = {
    {"Purple", Color3.fromRGB(129, 0, 255)},
    {"Red", Color3.fromRGB(255, 40, 40)},
    {"Orange", Color3.fromRGB(255, 140, 20)},
    {"Yellow", Color3.fromRGB(255, 230, 40)},
    {"Green", Color3.fromRGB(50, 255, 90)},
    {"Cyan", Color3.fromRGB(0, 230, 255)},
    {"Blue", Color3.fromRGB(40, 90, 255)},
    {"Pink", Color3.fromRGB(255, 80, 200)},
    {"White", Color3.fromRGB(255, 255, 255)},
    {"Black", Color3.fromRGB(15, 15, 15)},
    {"Rainbow", nil}
}
MR.PaletteCount = #PAL

function MR.palette(i)
    local p = PAL[i] or PAL[1]
    if p[2] then return p[2] end
    return Color3.fromHSV((os.clock() * 0.25) % 1, 0.9, 1)
end

function MR.paletteName(i)
    return (PAL[i] or PAL[1])[1]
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
        local p = MR.new("Part", {Name = "MonkeyCape", Size = Vector3.new(torso.Size.X * 0.95, c.Length, 0.12), CanCollide = false, CanQuery = false, CanTouch = false, Massless = true, Material = Enum.Material.SmoothPlastic}, char)
        local m = MR.new("Motor6D", {Name = "MonkeyCapeMotor", Part0 = torso, Part1 = p, C1 = CFrame.new(0, c.Length / 2, 0)}, p)
        cape = {part = p, motor = m, torso = torso, len = c.Length}
    end
    cape.part.Color = MR.palette(c.Color)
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

local hat = {}

local function killHat()
    if hat.folder then pcall(function() hat.folder:Destroy() end) end
    hat = {}
end

MR.loop(0.25, function()
    local c = Cfg.ChinaHat
    local hum, char = MR.humanoid()
    local head = char and char:FindFirstChild("Head")
    if not c.Enabled or not head then
        if hat.folder then killHat() end
        return
    end
    if hat.folder and (not hat.folder.Parent or hat.head ~= head) then killHat() end
    if not hat.folder then
        local folder = MR.new("Folder", {Name = "MonkeyHat"}, char)
        local parts = {}
        for i = 1, 8 do
            local t = (i - 1) / 7
            local r = 1.9 * (1 - t) + 0.12
            local y = head.Size.Y / 2 + 0.08 + (i - 1) * 0.15
            local p = MR.new("Part", {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, r * 2, r * 2), CanCollide = false, CanQuery = false, CanTouch = false, Massless = true, Material = Enum.Material.Neon, Transparency = 0.1, CFrame = head.CFrame * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2)}, folder)
            MR.new("WeldConstraint", {Part0 = head, Part1 = p}, p)
            parts[i] = p
        end
        hat = {folder = folder, head = head, parts = parts}
    end
    local col = MR.palette(c.Color)
    for _, p in ipairs(hat.parts) do p.Color = col end
end, "chinahat")

local trail = {}

local function killTrail()
    for _, o in ipairs({trail.trail, trail.a0, trail.a1}) do
        if o then pcall(function() o:Destroy() end) end
    end
    trail = {}
end

local function trailColor(i)
    if i == MR.PaletteCount then
        local pts = {}
        for k = 0, 6 do
            pts[#pts + 1] = ColorSequenceKeypoint.new(k / 6, Color3.fromHSV(k / 7, 0.9, 1))
        end
        return ColorSequence.new(pts)
    end
    local col = MR.palette(i)
    return ColorSequence.new(col, col:Lerp(Color3.new(0, 0, 0), 0.4))
end

MR.loop(0.25, function()
    local c = Cfg.Trail
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not c.Enabled or not root then
        if trail.trail then killTrail() end
        return
    end
    if trail.trail and (not trail.trail.Parent or trail.root ~= root) then killTrail() end
    if not trail.trail then
        local a0 = MR.new("Attachment", {Name = "MonkeyTrail0", Position = Vector3.new(0, 0.9, 0)}, root)
        local a1 = MR.new("Attachment", {Name = "MonkeyTrail1", Position = Vector3.new(0, -0.9, 0)}, root)
        local tr = MR.new("Trail", {Attachment0 = a0, Attachment1 = a1, LightEmission = 1, MinLength = 0.05, FaceCamera = true, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})}, root)
        trail = {trail = tr, a0 = a0, a1 = a1, root = root, color = nil}
    end
    trail.trail.Lifetime = c.Life / 10
    if trail.color ~= c.Color then
        trail.color = c.Color
        trail.trail.Color = trailColor(c.Color)
    end
end, "trail")

local function ring(pos, color, size, delay)
    task.delay(delay, function()
        if not MR.Alive then return end
        local p = MR.new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = color, Transparency = 0.15, Size = Vector3.new(0.25, 1, 1), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)}, fxFolder)
        TS:Create(p, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(0.25, size, size), Transparency = 1}):Play()
        task.delay(0.6, function() p:Destroy() end)
    end)
end

local function jumpEffect(hum)
    local root = hum.RootPart
    if not root then return end
    local drop = hum.RigType == Enum.HumanoidRigType.R6 and 3 or (hum.HipHeight + root.Size.Y / 2)
    local pos = root.Position - Vector3.new(0, drop - 0.1, 0)
    local col = MR.palette(Cfg.JumpFx.Color)
    ring(pos, col, 16, 0)
    ring(pos, col, 10, 0.08)
    ring(pos, col, 5, 0.16)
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

local SKINS = {
    {"Gold", Color3.fromRGB(255, 200, 40), Enum.Material.Metal},
    {"Ice", Color3.fromRGB(150, 220, 255), Enum.Material.Ice},
    {"Lava", Color3.fromRGB(255, 80, 0), Enum.Material.Neon},
    {"Slime", Color3.fromRGB(80, 255, 80), Enum.Material.Neon},
    {"Void", Color3.fromRGB(10, 0, 20), Enum.Material.SmoothPlastic},
    {"Ghost", Color3.fromRGB(255, 255, 255), Enum.Material.ForceField},
    {"Glass", Color3.fromRGB(180, 230, 255), Enum.Material.Glass},
    {"Rainbow", nil, Enum.Material.Neon}
}
MR.SkinCount = #SKINS

function MR.skinName(i)
    return (SKINS[i] or SKINS[1])[1]
end

local skinSaved = {}
local clothSaved = {}

local function skinRestore()
    for p, s in pairs(skinSaved) do
        if p.Parent then
            p.Color = s[1]
            p.Material = s[2]
        end
        skinSaved[p] = nil
    end
    for o, s in pairs(clothSaved) do
        if o.Parent then
            if o:IsA("Shirt") then o.ShirtTemplate = s elseif o:IsA("Pants") then o.PantsTemplate = s else o.Graphic = s end
        end
        clothSaved[o] = nil
    end
end

MR.loop(0.2, function()
    local hum, char = MR.humanoid()
    if not Cfg.Skin.Enabled or not char then
        if next(skinSaved) or next(clothSaved) then skinRestore() end
        return
    end
    local def = SKINS[Cfg.Skin.Preset] or SKINS[1]
    local n = 0
    for _, p in ipairs(char:GetChildren()) do
        if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Name ~= "MonkeyCape" then
            n = n + 1
            if not skinSaved[p] then skinSaved[p] = {p.Color, p.Material} end
            p.Material = def[3]
            p.Color = def[2] or Color3.fromHSV(((os.clock() * 0.3) + n * 0.09) % 1, 0.85, 1)
        elseif p:IsA("Shirt") or p:IsA("Pants") or p:IsA("ShirtGraphic") then
            if clothSaved[p] == nil then
                clothSaved[p] = p:IsA("Shirt") and p.ShirtTemplate or p:IsA("Pants") and p.PantsTemplate or p.Graphic
            end
            if p:IsA("Shirt") then p.ShirtTemplate = "" elseif p:IsA("Pants") then p.PantsTemplate = "" else p.Graphic = "" end
        end
    end
end, "skin")

local PACKS = {
    {"Levitation", idle = {616006778, 616008087}, walk = 616013216, run = 616010382, jump = 616008936, fall = 616005863, climb = 616003713},
    {"Ninja", idle = {656117400, 656118341}, walk = 656121766, run = 656118852, jump = 656117878, fall = 656115606, climb = 656114359},
    {"Zombie", idle = {616158929, 616160636}, walk = 616168032, run = 616163682, jump = 616161997, fall = 616157476, climb = 616156119},
    {"Robot", idle = {616088211, 616089559}, walk = 616095330, run = 616091570, jump = 616090535, fall = 616087089, climb = 616086039},
    {"Stylish", idle = {616136790, 616138447}, walk = 616146177, run = 616140816, jump = 616139451, fall = 616134815, climb = 616133594},
    {"Superhero", idle = {616111295, 616113536}, walk = 616122287, run = 616117076, jump = 616115533, fall = 616108001, climb = 616104706},
    {"Vampire", idle = {1083445855, 1083450166}, walk = 1083473930, run = 1083462077, jump = 1083455352, fall = 1083443587, climb = 1083439238},
    {"Werewolf", idle = {1083195517, 1083214717}, walk = 1083178339, run = 1083216690, jump = 1083218792, fall = 1083189019, climb = 1083182000},
    {"Mage", idle = {707742142, 707855907}, walk = 707897309, run = 707861613, jump = 707853694, fall = 707829716, climb = 707826056},
    {"Pirate", idle = {750781874, 750782770}, walk = 750785693, run = 750783738, jump = 750782230, fall = 750780242, climb = 750779899},
    {"Toy", idle = {782841498, 782845736}, walk = 782843345, run = 782842708, jump = 782847020, fall = 782846423, climb = 782843869},
    {"Cartoony", idle = {742637544, 742638445}, walk = 742640026, run = 742638842, jump = 742637942, fall = 742637151, climb = 742636889},
    {"Astronaut", idle = {891621366, 891633237}, walk = 891636393, run = 891636393, jump = 891627522, fall = 891617961, climb = 891609353},
    {"Bubbly", idle = {910004836, 910009958}, walk = 910034870, run = 910025107, jump = 910016857, fall = 910001910, climb = 909997997},
    {"Elder", idle = {845397899, 845400520}, walk = 845403856, run = 845386501, jump = 845398858, fall = 845396048, climb = 845392038},
    {"Knight", idle = {657595757, 657568135}, walk = 657552124, run = 657564596, jump = 658409194, fall = 657600338, climb = 658360781}
}
MR.PackCount = #PACKS

function MR.packName(i)
    return (PACKS[i] or PACKS[1])[1]
end

local animSaved = {}
local animApplied = setmetatable({}, {__mode = "k"})

local function animSlot(animate, folder, name)
    local f = animate:FindFirstChild(folder)
    return f and f:FindFirstChild(name)
end

local function animSet(animate, pack)
    local list = {
        {animSlot(animate, "idle", "Animation1"), pack.idle[1]},
        {animSlot(animate, "idle", "Animation2"), pack.idle[2]},
        {animSlot(animate, "walk", "WalkAnim"), pack.walk},
        {animSlot(animate, "run", "RunAnim"), pack.run},
        {animSlot(animate, "jump", "JumpAnim"), pack.jump},
        {animSlot(animate, "fall", "FallAnim"), pack.fall},
        {animSlot(animate, "climb", "ClimbAnim"), pack.climb}
    }
    local n = 0
    for _, e in ipairs(list) do
        local obj, id = e[1], e[2]
        if obj and obj:IsA("Animation") then
            if animSaved[obj] == nil then animSaved[obj] = obj.AnimationId end
            obj.AnimationId = "rbxassetid://" .. id
            n = n + 1
        end
    end
    return n
end

local function animRestart(hum, animate)
    for _, t in ipairs(hum:GetPlayingAnimationTracks()) do t:Stop(0) end
    animate.Disabled = true
    task.wait()
    animate.Disabled = false
end

local function animRestore()
    local animate
    for obj, id in pairs(animSaved) do
        if obj.Parent then
            obj.AnimationId = id
            animate = animate or obj:FindFirstAncestor("Animate")
        end
        animSaved[obj] = nil
    end
    local hum = MR.humanoid()
    if hum and animate and animate:IsA("LocalScript") then pcall(animRestart, hum, animate) end
end

local warned = false

local function animApply()
    local hum, char = MR.humanoid()
    local animate = char and char:FindFirstChild("Animate")
    if not hum or not animate then return end
    if hum.RigType ~= Enum.HumanoidRigType.R15 then
        if not warned and MR.Notify then
            warned = true
            MR.Notify("Animations", "needs an R15 character", "alert")
        end
        return
    end
    local pack = PACKS[Cfg.Anim.Pack] or PACKS[1]
    local n = animSet(animate, pack)
    animApplied[animate] = Cfg.Anim.Pack
    if n == 0 then
        if not warned and MR.Notify then
            warned = true
            MR.Notify("Animations", "this game has no standard Animate script", "alert")
        end
        return
    end
    if animate:IsA("LocalScript") then pcall(animRestart, hum, animate) end
end

MR.loop(0.5, function()
    local hum, char = MR.humanoid()
    local animate = char and char:FindFirstChild("Animate")
    if not Cfg.Anim.Enabled then
        if next(animSaved) then animRestore() end
        if animate then animApplied[animate] = nil end
        warned = false
        return
    end
    if animate and animApplied[animate] ~= Cfg.Anim.Pack then animApply() end
end, "anim")

table.insert(MR.Hooks, function()
    killCape()
    killHat()
    killTrail()
    unhide()
    skinRestore()
    local hum, char = MR.humanoid()
    local animate = char and char:FindFirstChild("Animate")
    for obj, id in pairs(animSaved) do
        if obj.Parent then obj.AnimationId = id end
    end
    if hum and animate and animate:IsA("LocalScript") and next(animSaved) then
        task.spawn(function() pcall(animRestart, hum, animate) end)
    end
end)

return "e05c"
