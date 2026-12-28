local MR = ...
local Cfg = MR.Cfg.Bring

local B = {}
MR.Bring = B

local function rotateY(v, ang)
    local c, s = math.cos(ang), math.sin(ang)
    return Vector3.new(v.X * c + v.Z * s, 0, -v.X * s + v.Z * c)
end

function B.spots(origin, forward, count, distance)
    local out = {}
    for i = 1, count do
        local ang = ((i - 1) % 5 - 2) * 0.22
        local dir = rotateY(forward, ang)
        local hit = MR.Rays.cast(origin, dir * distance)
        local d = hit and (hit.Distance - 3) or distance
        local spot
        if d >= 3 then
            local p = origin + dir * d
            if MR.Rays.cast(p, Vector3.new(0, -15, 0)) then spot = p end
        end
        out[i] = spot
    end
    return out
end

local function step()
    local hum, char = MR.humanoid()
    if not hum then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local origin = root.Position
    local look = root.CFrame.LookVector
    local forward = Vector3.new(look.X, 0, look.Z)
    if forward.Magnitude < 0.01 then return end
    forward = forward.Unit
    local pulled = {}
    for _, model in ipairs(MR.Targets.list()) do
        local part = MR.Targets.root(model)
        if part then
            local p = part.Position
            local dx, dz = p.X - origin.X, p.Z - origin.Z
            if math.sqrt(dx * dx + dz * dz) <= Cfg.Reach and MR.Rays.clear(origin, p) then
                pulled[#pulled + 1] = part
            end
        end
    end
    if #pulled == 0 then return end
    local spots = B.spots(origin, forward, #pulled, Cfg.Distance)
    for i, part in ipairs(pulled) do
        local spot = spots[i]
        if spot then
            local cur = part.Position
            local flat = Vector3.new(cur.X - spot.X, 0, cur.Z - spot.Z)
            if flat.Magnitude > 1.5 then
                part.CFrame = CFrame.new(spot, Vector3.new(origin.X, spot.Y, origin.Z))
                part.AssemblyLinearVelocity = Vector3.zero
            end
        end
    end
end

MR.loop(0.1, function()
    if Cfg.Enabled then step() end
end, "bring")

return "e02"
