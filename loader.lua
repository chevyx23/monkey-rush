repeat task.wait() until game:IsLoaded()
local chunks = {}
for i = 0, 10 do
    table.insert(chunks, string.format("c%02d.lua", i))
end
local full = {}
for _, name in ipairs(chunks) do
    local url = "https://raw.githubusercontent.com/chevyx23/monkey-rush/main/" .. name .. "?t=" .. tick()
    local ok, src = pcall(game.HttpGet, game, url)
    if ok and src and #src > 5 then
        table.insert(full, src)
    end
end
local combined = table.concat(full, "\n")
local fn, err = loadstring(combined)
if fn then
    fn()
else
    warn("load error: " .. tostring(err))
end
