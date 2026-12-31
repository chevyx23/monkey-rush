local MR = ...
local S = MR.S
local UI = MR.UI
local TS = S.TweenService
local HS = game:GetService("HttpService")

local FILE = "MonkeyRush/config.json"
local SKIP = {["Learn payload"] = true}
local Cf = {}
MR.Config = Cf

local function usable()
    return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
end

function UI.clamp()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize / UI.scale
    for _, w in pairs(UI.windows) do
        local f = w.frame
        local x = math.clamp(f.Position.X.Offset, 0, math.max(vp.X - f.Size.X.Offset, 0))
        local y = math.clamp(f.Position.Y.Offset, 0, math.max(vp.Y - 40, 0))
        f.Position = UDim2.fromOffset(x, y)
    end
end
table.insert(UI.scaleHooks, UI.clamp)

local function snapshot()
    local out = {opts = {}, pos = {}, on = {}, themeName = UI.THEMES[UI.themeIndex][1]}
    for _, mod in ipairs(UI.mods) do
        if mod.label then
            local key = mod.win .. "/" .. mod.label
            if mod.opts then
                local t = {}
                for name, api in pairs(mod.opts) do
                    if not SKIP[name] and api.get then t[name] = api.get() end
                end
                out.opts[key] = t
            end
            out.on[key] = mod.enabled and true or false
        end
    end
    for name, w in pairs(UI.windows) do
        local p = w.frame.Position
        out.pos[name] = {p.X.Offset, p.Y.Offset}
    end
    return out
end

function Cf.load()
    if not usable() then return end
    local okE, has = pcall(isfile, FILE)
    if not okE or not has then return end
    local okR, body = pcall(readfile, FILE)
    if not okR or type(body) ~= "string" then return end
    local okD, data = pcall(function() return HS:JSONDecode(body) end)
    if not okD or type(data) ~= "table" then return end
    for _, mod in ipairs(UI.mods) do
        local t = type(data.opts) == "table" and data.opts[mod.win .. "/" .. mod.label]
        if type(t) == "table" and mod.opts then
            for name, v in pairs(t) do
                local api = mod.opts[name]
                if api and not SKIP[name] and (type(v) == "number" or type(v) == "boolean") then
                    local ok, err = pcall(api.set, v)
                    if not ok then MR.log("config", err) end
                end
            end
        end
    end
    if type(data.on) == "table" then
        for _, mod in ipairs(UI.mods) do
            if data.on[mod.win .. "/" .. mod.label] == true and mod.set then
                local ok, err = pcall(mod.set, true)
                if not ok then MR.log("config", err) end
            end
        end
    end
    if type(data.themeName) == "string" then
        for i, t in ipairs(UI.THEMES) do
            if t[1] == data.themeName then
                UI.setTheme(i)
                break
            end
        end
    end
    if type(data.pos) == "table" then
        for name, p in pairs(data.pos) do
            local w = UI.windows[name]
            if w and type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number" then
                w.frame.Position = UDim2.fromOffset(p[1], p[2])
            end
        end
    end
end

local last

function Cf.reset()
    if usable() and type(delfile) == "function" then
        pcall(delfile, FILE)
    end
    last = nil
    Cf.paused = true
    MR.Notify("Settings", "saved settings cleared, re-run the script", "info")
end

Cf.load()
UI.clamp()

local okS, text = pcall(function() return HS:JSONEncode(snapshot()) end)
last = okS and text or nil

MR.loop(2, function()
    if not usable() or MR.Config.paused then return end
    local ok, enc = pcall(function() return HS:JSONEncode(snapshot()) end)
    if not ok or enc == last then return end
    last = enc
    if type(makefolder) == "function" and type(isfolder) == "function" then
        local okF, has = pcall(isfolder, "MonkeyRush")
        if okF and not has then pcall(makefolder, "MonkeyRush") end
    end
    pcall(writefile, FILE, enc)
end, "config-save")

local order = {"Combat", "Visuals", "Movement", "World", "Cosmetics", "Music", "Misc"}
for i, name in ipairs(order) do
    local w = UI.windows[name]
    if w then
        local f = w.frame
        local target = f.Position
        f.Position = target + UDim2.fromOffset(0, -26)
        task.delay((i - 1) * 0.04, function()
            if f.Parent then
                TS:Create(f, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = target}):Play()
            end
        end)
    end
end

return "e13"
