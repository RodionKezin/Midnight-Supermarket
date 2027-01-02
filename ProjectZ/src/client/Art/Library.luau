local Z = game:GetService("ReplicatedStorage").Z
local Bestiary = require(Z.Config.Bestiary)
local Cars = require(Z.Config.Cars)
local Rules = require(Z.Config.Rules)
local Finish = require(Z.Config.Finish)
local Draft = require(script.Parent.Draft)
local Library = {}
function Library.create(entry, form, custom)
	local id = entry.beast
	local b = Bestiary.byId[id]
	local options = custom or Finish.resolve(entry.look or {})
	local car = entry.car or Rules.Starters[id] or b.car
	local pattern = require(script.Parent.Patterns[id])
	local colors = table.clone(pattern.colors)
	colors.iris = colors.iris or { b.eye, "eye" }
	colors.light = colors.light or { b.light, "light" }
	colors.crest = colors.crest or { b.crest, "enamel" }
	colors.body = { options.skin or colors.body[1], colors.body[2] }
	colors.paint = { options.paint or Cars[car].paint, "enamel" }
	colors.trim = { options.trim or colors.belly[1], "ceramic" }
	colors.hub = { options.hub or colors.crest[1], "alloy" }
	colors.boost = { options.flame or colors.light[1], "light" }
	local sheet = Draft.new(id, form, colors)
	sheet.car = car
	sheet.options = options
	sheet.stock = car == (Rules.Starters[id] or b.car)
		and not (options.skin or options.paint or options.trim or options.hub or options.flame)
	if form == 0 or form == 4 then
		pattern.creature(sheet.root, form == 4)
	else
		local chassis = require(script.Parent.Frame)
		local seat = chassis.build(sheet.root, Cars[car].body, form, pattern)
		pattern.driver(seat, form)
	end
	return sheet
end
return Library
