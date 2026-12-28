repeat task.wait() until game:IsLoaded()
local BASE = "https://raw.githubusercontent.com/chevyx23/monkey-rush/main/"

local function fail(msg)
    warn("[MonkeyRush] " .. msg)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {Title = "Monkey Rush", Text = msg, Duration = 8})
    end)
end

local function fetch(name)
    for attempt = 1, 3 do
        local ok, res = pcall(game.HttpGet, game, BASE .. name .. "?t=" .. os.time() .. "_" .. attempt)
        if ok and type(res) == "string" and #res > 0 and string.sub(res, 1, 3) ~= "404" then
            return res
        end
        task.wait(0.4 * attempt)
    end
end

local manifest = fetch("manifest.txt")
if not manifest then return fail("could not download manifest.txt") end

local order = {}
for name in string.gmatch(manifest, "[%w_]+") do
    order[#order + 1] = name
end
if #order == 0 then return fail("manifest.txt is empty") end

local sources, pending = {}, #order
for i, name in ipairs(order) do
    task.spawn(function()
        sources[i] = fetch(name .. ".lua") or false
        pending = pending - 1
    end)
end
local deadline = os.clock() + 60
while pending > 0 and os.clock() < deadline do task.wait() end
if pending > 0 then return fail("download timed out") end

local compiled = {}
for i, name in ipairs(order) do
    local src = sources[i]
    if not src then return fail("could not download " .. name .. ".lua") end
    local fn, err = loadstring(src, "=" .. name)
    if not fn then return fail("syntax error in " .. name .. ": " .. tostring(err)) end
    compiled[#compiled + 1] = {name = name, fn = fn}
end

local MR = {}
for _, c in ipairs(compiled) do
    local ok, ret = pcall(c.fn, MR)
    if not ok then
        if MR.Unload then pcall(MR.Unload) end
        return fail("runtime error in " .. c.name .. ": " .. tostring(ret))
    end
    if ret ~= c.name then
        if MR.Unload then pcall(MR.Unload) end
        return fail(c.name .. " did not finish (truncated upload?)")
    end
end
