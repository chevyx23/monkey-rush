local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg
local L = S.Lighting

Cfg.InfJump = {Enabled = false}
Cfg.HighJump = {Enabled = false, Value = 100}
Cfg.Fullbright = {Enabled = false}
Cfg.Time = {Enabled = false, Value = 14}
Cfg.Gravity = {Enabled = false, Value = 60}
Cfg.FOV = {Enabled = false, Value = 90}
Cfg.AntiAFK = {Enabled = false}

MR.bind(S.UserInputService.JumpRequest, function()
    if not Cfg.InfJump.Enabled then return end
    local hum = MR.humanoid()
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end, "infjump")

local jumpSaved

local function jumpRestore()
    if jumpSaved and jumpSaved.hum.Parent then
        jumpSaved.hum.JumpPower = jumpSaved.power
        jumpSaved.hum.JumpHeight = jumpSaved.height
    end
    jumpSaved = nil
end

MR.loop(0.1, function()
    local hum = MR.humanoid()
    if not Cfg.HighJump.Enabled or not hum then
        if jumpSaved then jumpRestore() end
        return
    end
    if jumpSaved and jumpSaved.hum ~= hum then jumpSaved = nil end
    if not jumpSaved then
        jumpSaved = {hum = hum, power = hum.JumpPower, height = hum.JumpHeight}
    end
    local v = Cfg.HighJump.Value
    if hum.UseJumpPower then
        if hum.JumpPower ~= v then hum.JumpPower = v end
    else
        local h = v * v / (2 * workspace.Gravity)
        if hum.JumpHeight ~= h then hum.JumpHeight = h end
    end
end, "highjump")

local lightSaved, fbOn, timeOn = nil, false, false

local function saveLight()
    lightSaved = {Brightness = L.Brightness, ClockTime = L.ClockTime, FogEnd = L.FogEnd, GlobalShadows = L.GlobalShadows, Ambient = L.Ambient, OutdoorAmbient = L.OutdoorAmbient}
end

local function restoreProps()
    if not lightSaved then return end
    L.Brightness = lightSaved.Brightness
    L.FogEnd = lightSaved.FogEnd
    L.GlobalShadows = lightSaved.GlobalShadows
    L.Ambient = lightSaved.Ambient
    L.OutdoorAmbient = lightSaved.OutdoorAmbient
end

MR.loop(0.25, function()
    local fb, tm = Cfg.Fullbright.Enabled, Cfg.Time.Enabled
    if (fb or tm) and not lightSaved then saveLight() end
    if fb then
        L.Brightness = 2
        L.FogEnd = 1000000
        L.GlobalShadows = false
        L.Ambient = Color3.fromRGB(178, 178, 178)
        L.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        fbOn = true
    elseif fbOn then
        restoreProps()
        fbOn = false
    end
    if tm then
        L.ClockTime = Cfg.Time.Value
        timeOn = true
    elseif timeOn then
        if lightSaved then L.ClockTime = lightSaved.ClockTime end
        timeOn = false
    end
    if not fbOn and not timeOn then lightSaved = nil end
end, "light")

local gravSaved

MR.loop(0.25, function()
    if Cfg.Gravity.Enabled then
        if not gravSaved then gravSaved = workspace.Gravity end
        if workspace.Gravity ~= Cfg.Gravity.Value then workspace.Gravity = Cfg.Gravity.Value end
    elseif gravSaved then
        workspace.Gravity = gravSaved
        gravSaved = nil
    end
end, "gravity")

local fovSaved

MR.bind(S.RunService.RenderStepped, function()
    local cam = workspace.CurrentCamera
    if not cam then return end
    if Cfg.FOV.Enabled then
        if not fovSaved then fovSaved = cam.FieldOfView end
        if cam.FieldOfView ~= Cfg.FOV.Value then cam.FieldOfView = Cfg.FOV.Value end
    elseif fovSaved then
        cam.FieldOfView = fovSaved
        fovSaved = nil
    end
end, "fov")

local okVU, VU = pcall(function() return game:GetService("VirtualUser") end)
if okVU and VU then
    MR.bind(LP.Idled, function()
        if not Cfg.AntiAFK.Enabled then return end
        VU:CaptureController()
        VU:ClickButton2(Vector2.new())
    end, "antiafk")
end

table.insert(MR.Hooks, function()
    restoreProps()
    if timeOn and lightSaved then L.ClockTime = lightSaved.ClockTime end
    if gravSaved then workspace.Gravity = gravSaved end
    jumpRestore()
    local cam = workspace.CurrentCamera
    if fovSaved and cam then cam.FieldOfView = fovSaved end
end)

return "e05b"
