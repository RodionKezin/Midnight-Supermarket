-- The shade extends under the Roblox top bar. Buttons stay on the separate
-- safe-inset layer. Gameplay, the register and CCTV have no full-screen veil.
local Print = require(script.Parent.Print)
local Backdrop = {}
Backdrop.__index = Backdrop
local open = { play = true, video = true, cash = true, receipt = true, departure = true }

function Backdrop.new(gui)
	local layer = Instance.new("ScreenGui")
	layer.Name = "Night17_Backdrop"
	layer.ScreenInsets = Enum.ScreenInsets.None
	layer.DisplayOrder = 3
	layer.Enabled = false
	layer.ResetOnSpawn = false
	local shade = Print.frame(layer, 0, 0, 0, 0, "080E13")
	shade.Size = UDim2.fromScale(1, 1)
	local gradient = Print.fade(shade, { { 0, 0.03 }, { 0.31, 0.35 }, { 0.68, 0.91 }, { 1, 1 } })
	layer.Parent = gui.Parent
	return setmetatable({ layer = layer, shade = shade, gradient = gradient }, Backdrop)
end

function Backdrop:update(mode, compact)
	local menu = mode == "title"
	self.layer.Enabled = not open[mode]
	self.gradient.Enabled = menu
	self.gradient.Rotation = if compact then -90 else -24
	self.shade.BackgroundTransparency = if menu then 0.03 else 0.36
end
return Backdrop
