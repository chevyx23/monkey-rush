local MR = ...
local S, LP = MR.S, MR.LP
local Cfg = MR.Cfg

Cfg.AirStuck = {Enabled = false}
Cfg.AutoJump = {Enabled = false, Always = false}
Cfg.Spider = {Enabled = false, Speed = 25}
Cfg.AntiVoid = {Enabled = false, Depth = 60}

local function params(char)
    local p = RaycastParams.new()
    p.FilterType = Enum.RaycastFilterType.Exclude
    local ex = {char}
    local fx = workspace:FindFirstChild("MonkeyFx")
    if fx then ex[#ex + 1] = fx end
    local zs = workspace:FindFirstChild("Zombie Storage")
    if zs then ex[#ex + 1] = zs end
    p.FilterDescendantsInstances = ex
    return p
end

local stuckRoot, stuckCF

local function releaseStuck()
    if stuckRoot and stuckRoot.Parent then
        pcall(function() stuckRoot.Anchored = false end)
    end
    stuckRoot, stuckCF = nil, nil
end

MR.bind(S.RunService.Heartbeat, function()
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not Cfg.AirStuck.Enabled or not root then
        if stuckRoot then releaseStuck() end
        return
    end
    if stuckRoot ~= root then
        releaseStuck()
        stuckRoot, stuckCF = root, root.CFrame
        root.Anchored = true
    end
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
end, "airstuck")

MR.bind(S.RunService.Heartbeat, function()
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not hum or not root then return end
    local c = Cfg.AutoJump
    if c.Enabled then
        local grounded = hum.FloorMaterial ~= Enum.Material.Air
        if grounded and hum.MoveDirection.Magnitude > 0.1 then
            if c.Always then
                hum.Jump = true
            else
                local dir = hum.MoveDirection.Unit
                local low = workspace:Raycast(root.Position - Vector3.new(0, 2, 0), dir * 3, params(char))
                if low then
                    local high = workspace:Raycast(root.Position + Vector3.new(0, 3.5, 0), dir * 3, params(char))
                    if not high then hum.Jump = true end
                end
            end
        end
    end
    local sp = Cfg.Spider
    if sp.Enabled and hum.MoveDirection.Magnitude > 0.1 then
        local dir = hum.MoveDirection.Unit
        local hit = workspace:Raycast(root.Position, dir * 2.6, params(char))
        if hit and math.abs(hit.Normal.Y) < 0.5 then
            local v = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(v.X * 0.2, sp.Speed, v.Z * 0.2)
        end
    end
end, "autojump")

local safeCF
local safeAt = 0

MR.bind(S.RunService.Heartbeat, function()
    local c = Cfg.AntiVoid
    if not c.Enabled then
        safeCF = nil
        return
    end
    local hum, char = MR.humanoid()
    local root = char and MR.rootOf(char)
    if not hum or not root then return end
    local now = os.clock()
    if hum.FloorMaterial ~= Enum.Material.Air and now - safeAt > 0.25 then
        safeAt = now
        safeCF = root.CFrame
    end
    if safeCF and root.Position.Y < safeCF.Position.Y - c.Depth then
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = safeCF + Vector3.new(0, 4, 0)
    end
end, "antivoid")

table.insert(MR.Hooks, releaseStuck)

return "e05g"
