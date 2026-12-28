local MR = ...

local BASE = "https://raw.githubusercontent.com/chevyx23/monkey-rush/main/assets/"
local DIR = "MonkeyRush_assets"
local SIG = "\137PNG"

local Img = {Enabled = true, ids = {}, failed = {}, waiting = {}, slots = {}}
MR.Img = Img

function Img.supported()
    return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function" and type(getcustomasset) == "function" and type(makefolder) == "function" and type(isfolder) == "function"
end

local function fetchFile(name)
    local path = DIR .. "/" .. name .. ".png"
    local okFile, exists = pcall(isfile, path)
    if okFile and exists then
        local okRead, body = pcall(readfile, path)
        if okRead and type(body) == "string" and string.sub(body, 1, 4) == SIG then
            return path
        end
        if type(delfile) == "function" then pcall(delfile, path) end
    end
    local ok, body = pcall(game.HttpGet, game, BASE .. name .. ".png?t=" .. os.time())
    if not ok or type(body) ~= "string" or #body < 70 or string.sub(body, 1, 4) ~= SIG then return nil end
    if not pcall(writefile, path, body) then return nil end
    return path
end

function Img.fetch(name, cb)
    if Img.ids[name] then
        cb(Img.ids[name])
        return
    end
    if Img.failed[name] or not Img.supported() then return end
    local queue = Img.waiting[name]
    if queue then
        queue[#queue + 1] = cb
        return
    end
    Img.waiting[name] = {cb}
    task.spawn(function()
        local okDir, hasDir = pcall(isfolder, DIR)
        if not (okDir and hasDir) then pcall(makefolder, DIR) end
        local path = fetchFile(name)
        local id
        if path then
            local ok, res = pcall(getcustomasset, path)
            if ok and type(res) == "string" and res ~= "" then id = res end
        end
        local list = Img.waiting[name]
        Img.waiting[name] = nil
        if not id then
            Img.failed[name] = true
            return
        end
        Img.ids[name] = id
        if not MR.Alive then return end
        for _, f in ipairs(list) do pcall(f, id) end
    end)
end

function Img.slot(name, parent, props, hide)
    local p = {BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Visible = false}
    for k, v in pairs(props) do p[k] = v end
    local label = MR.new("ImageLabel", p, parent)
    local slot = {label = label, hide = hide or {}, loaded = false}
    function slot.apply()
        local on = slot.loaded and Img.Enabled
        label.Visible = on
        for _, o in ipairs(slot.hide) do o.Visible = not on end
    end
    Img.slots[#Img.slots + 1] = slot
    Img.fetch(name, function(id)
        if label.Parent then
            label.Image = id
            slot.loaded = true
            slot.apply()
        end
    end)
    return slot
end

function Img.setEnabled(v)
    Img.Enabled = v
    for _, s in ipairs(Img.slots) do pcall(s.apply) end
end

return "e07b"
