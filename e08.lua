local MR = ...
local S = MR.S

local blur = MR.new("BlurEffect", {Size = 0}, S.Lighting)
MR.J:add(blur)
MR.Blur = blur
MR.GuiReady = true

return "e08"
