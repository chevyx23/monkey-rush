local MR = ...
local S = MR.S

local T = {}
MR.Targets = T

local cache, stamp = {}, 0

local function aliveHumanoid(model)
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health > 0 then return hum end
end

local nameBoss = setmetatable({}, {__mode = "k"})

local function isBoss(model)
    if model:GetAttribute("Boss") == true or model:GetAttribute("$Boss") == true then return true end
    local c = nameBoss[model]
    if c == nil then
        local n = string.lower(model.Name)
        c = string.find(n, "boss", 1, true) ~= nil or string.find(n, "phantom", 1, true) ~= nil or string.find(n, "slime", 1, true) ~= nil or string.find(n, "king", 1, true) ~= nil
        nameBoss[model] = c
    end
    return c
end

function T.isNamedBoss(model)
    local n = model.Name
    return n == "Slime Zombie" or n == "Zombie King" or n == "Super Phantom"
end

function T.isBossTarget(model)
    if model:GetAttribute("Boss") == true or model:GetAttribute("$Boss") == true then return true end
    return T.isNamedBoss(model)
end

local function isEnemy(model)
    if not model:IsA("Model") then return false end
    if S.Players:GetPlayerFromCharacter(model) then return false end
    if not aliveHumanoid(model) then return false end
    if S.CollectionService:HasTag(model, "Zombie") then return true end
    return isBoss(model)
end

function T.list()
    local now = os.clock()
    if now - stamp < 0.12 then return cache end
    stamp = now
    local out, seen = {}, {}
    local zs = workspace:FindFirstChild("Zombie Storage")
    if zs then
        for _, z in ipairs(zs:GetChildren()) do
            if not seen[z] and isEnemy(z) then
                seen[z] = true
                out[#out + 1] = z
            end
        end
    end
    for _, c in ipairs(workspace:GetChildren()) do
        if not seen[c] and isEnemy(c) then
            seen[c] = true
            out[#out + 1] = c
        end
    end
    cache = out
    return out
end

function T.humanoid(model)
    return model:FindFirstChildOfClass("Humanoid")
end

function T.root(model)
    return model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso") or model.PrimaryPart
end

function T.aim(model, headshot)
    if headshot then
        local head = model:FindFirstChild("Head")
        if head and head:IsA("BasePart") then return head end
    end
    return T.root(model)
end

local R = {}
MR.Rays = R

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = true
params.RespectCanCollide = true
local pStamp = 0

local function refresh()
    local now = os.clock()
    if now - pStamp < 0.12 then return end
    pStamp = now
    local f = {}
    for _, p in ipairs(S.Players:GetPlayers()) do
        if p.Character then f[#f + 1] = p.Character end
    end
    for _, m in ipairs(T.list()) do f[#f + 1] = m end
    params.FilterDescendantsInstances = f
end

function R.cast(origin, vec)
    refresh()
    return workspace:Raycast(origin, vec, params)
end

function R.clear(a, b)
    return R.cast(a, b - a) == nil
end

return "e01"
