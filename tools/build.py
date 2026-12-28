import pathlib, sys

HEAD = r'''local function fail(msg)
    warn("[MonkeyRush] " .. msg)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {Title = "Monkey Rush", Text = msg, Duration = 8})
    end)
end
repeat task.wait() until game:IsLoaded()
local order = {}
local SRC = {}
'''

FOOT = r'''local compiled = {}
for _, name in ipairs(order) do
    local fn, err = loadstring(SRC[name], "=" .. name)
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
        return fail(c.name .. " did not finish")
    end
end'''


def build(root):
    root = pathlib.Path(root)
    names = root.joinpath("manifest.txt").read_text(encoding="utf-8").split()
    out = [HEAD]
    for n in names:
        body = root.joinpath(n + ".lua").read_text(encoding="utf-8")
        if "]=====]" in body:
            raise SystemExit(n + " contains the long-string terminator")
        out.append("order[#order + 1] = '" + n + "'\nSRC['" + n + "'] = [=====[" + body + "]=====]\n")
    out.append(FOOT)
    return "".join(out)


if __name__ == "__main__":
    root = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parent.parent
    target = root / "monkey-rush-bundle.lua"
    target.write_text(build(root), encoding="utf-8", newline="")
    print("wrote", target)
