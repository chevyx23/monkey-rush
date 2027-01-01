local MR = ...
local S = MR.S
local Cfg = MR.Cfg

Cfg.Timer = {Enabled = false, Speed = 1}

local changed = false

local function apply(model, speed)
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then return end
    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
        pcall(function() track:AdjustSpeed(speed) end)
    end
end

local function sweep(speed)
    for _, p in ipairs(S.Players:GetPlayers()) do
        if p.Character then apply(p.Character, speed) end
    end
    local zs = workspace:FindFirstChild("Zombie Storage")
    if zs then
        for _, z in ipairs(zs:GetChildren()) do
            if z:IsA("Model") then apply(z, speed) end
        end
    end
end

MR.loop(0.1, function()
    if Cfg.Timer.Enabled then
        changed = true
        sweep(Cfg.Timer.Speed)
    elseif changed then
        changed = false
        sweep(1)
    end
end, "timer")

table.insert(MR.Hooks, function()
    if changed then sweep(1) end
end)

return "e05k"
