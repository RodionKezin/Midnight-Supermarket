-- Evaluate the actual ScreenGui tree with the same AnchorPoint and UIScale
-- arithmetic. This is deliberately not a Roblox font renderer or an input test.
local place = require("./Place")
local game, r = place.game, place.r
local K = r.Enum.KeyCode
local client = game.StarterPlayer.StarterPlayerScripts.Client
local Session = place.import(game.ServerScriptService.Server.Session)
local defaults = { Connect = function() end }
for _, key in { "Activated", "MouseEnter", "MouseLeave", "InputBegan" } do
	r.implementProperty("GuiObject", key, function()
		return defaults
	end)
end
local input = {
	TouchEnabled = false,
	GetLastInputType = function()
		return r.Enum.UserInputType.Keyboard
	end,
}
local services = { UserInputService = input, TweenService = {}, GuiService = {} }
place.overrides.game = {
	ReplicatedStorage = game.ReplicatedStorage,
	GetService = function(_, name)
		return services[name]
	end,
}
local Interface = place.import(client.Interface)
local Print = place.import(client.Print)
local function root(w, h)
	local gui = r.Instance.new("ScreenGui")
	gui.AbsoluteSize = r.Vector2.new(w, h)
	local session = Session.new(17, 0)
	session:join("u1")
	local s = session.s
	s.team = 4
	s.clues = {
		stub = true,
		archive = true,
		board = true,
		flyer = true,
		basket = true,
		phone = true,
		photo = true,
		ruth = true,
		footage = true,
	}
	s.incident = { key = "minute", examined = true }
	s.jobs = { "clean", "collect" }
	s.power = { order = { 2, 1, 3 }, step = 2 }
	s.weather, s.outcome, s.bill = 3, "ride", "107"
	s.stock = { 0, 1, 2, 3, 2, 2 }
	s.reserved[3] = "u3"
	local c = {
		lane = 1,
		items = { "beans", "cells", "towel", "oats" },
		number = 17,
		key = "stranger",
		id = "person1",
		scanned = 2,
		total = 338,
		tender = "cash",
		at = 201,
	}
	local app = {
		state = s,
		report = s,
		me = { id = "u1", slot = 1, feed = 4 },
		marks = 3,
		planAt = r.Vector3.new(10, 4.75, -32),
		customer = c,
		slip = c,
		document = "event:minute",
		count = 2,
		options = {
			sensitivity = 1,
			fov = 80,
			music = 6,
			foley = 8,
			ambience = 7,
			radio = 9,
			motion = false,
			effects = true,
			low = false,
			captions = true,
		},
	}
	app.ui = Print.new(app, gui)
	return app, gui
end
local function outside(a, b)
	return a.x < b.x - 1 or a.y < b.y - 1 or a.x + a.w > b.x + b.w + 1 or a.y + a.h > b.y + b.h + 1
end
local function overlap(a, b)
	return math.min(a.x + a.w, b.x + b.w) > 1 + math.max(a.x, b.x)
		and math.min(a.y + a.h, b.y + b.h) > 1 + math.max(a.y, b.y)
end
local function evaluate(app, gui, w, h)
	local mode = app.mode
	local prefix = string.format("%s at %dx%d ", mode, w, h)
	local buttons = {}
	local panels = {}
	local function walk(obj, parent)
		if not obj:IsA("GuiObject") or not obj.Visible then
			return
		end
		local anchor, pos, size = obj.AnchorPoint, obj.Position, obj.Size
		local uiScale = obj:FindFirstChildOfClass("UIScale")
		local scale = parent.scale * (if uiScale then uiScale.Scale else 1)
		local width = size.X.Scale * parent.w + size.X.Offset * scale
		local height = size.Y.Scale * parent.h + size.Y.Offset * scale
		local a = {
			x = parent.x + parent.w * pos.X.Scale + pos.X.Offset * parent.scale - anchor.X * width,
			y = parent.y + parent.h * pos.Y.Scale + pos.Y.Offset * parent.scale - anchor.Y * height,
			w = width,
			h = height,
			scale = scale,
		}
		assert(not outside(a, parent), prefix .. "overflow " .. obj.Name)
		if obj.Parent == gui and obj ~= app.reticle then
			for _, other in panels do
				assert(not overlap(a, other), prefix .. "overlap between panels")
			end
			table.insert(panels, a)
		end
		if obj:IsA("TextButton") then
			assert(height >= 26 and width >= 31, prefix .. "hitbox " .. obj.Caption.Text .. " " .. height)
			assert(obj.Caption.Text ~= "", prefix .. "unlabelled control")
			for _, other in buttons do
				assert(not overlap(a, other), prefix .. "overlapping buttons")
			end
			table.insert(buttons, a)
		end
		for _, child in obj:GetChildren() do
			walk(child, a)
		end
	end
	for _, child in gui:GetChildren() do
		walk(child, { x = 0, y = 0, w = w, h = h, scale = 1 })
	end
	if mode ~= "departure" then
		assert(#buttons > 0, prefix .. "no buttons")
	end
	if mode == "play" then
		assert(app.ui.keys[K.E] and app.ui.keys[K.R] and app.ui.keys[K.M])
	end
end
local checks = 0
for _, px in
	{
		{ 1920, 1020 },
		{ 1740, 800 },
		{ 1728, 851 },
		{ 2560, 1032 },
		{ 812, 300 },
		{ 1024, 405 },
		{ 540, 490 },
		{ 430, 860 },
		{ 320, 440 },
		{ 1366, 710 },
		{ 1024, 680 },
		{ 834, 1110 },
		{ 768, 375 },
		{ 640, 296 },
		{ 568, 270 },
		{ 512, 270 },
		{ 480, 270 },
		{ 540, 304 },
		{ 620, 358 },
		{ 1180, 820 },
		{ 390, 783 },
		{ 320, 548 },
		{ 360, 640 },
	}
do
	local w, h = table.unpack(px)
	input.TouchEnabled = w < 900
	local app, gui = root(w, h)
	for _, mode in
		{
			"title",
			"brief",
			"settings",
			"sound",
			"play",
			"cash",
			"receipt",
			"stock",
			"dock",
			"chiller",
			"breaker",
			"radio",
			"call",
			"plan",
			"index",
			"vote",
			"note",
			"video",
			"departure",
			"result",
		}
	do
		app.mode = mode
		Interface.draw(app)
		if mode == "play" then
			app.chip.Visible = true
			app.actionButton.Caption.Text = "Отметить приход"
		end
		if mode == "play" or mode == "video" or mode == "cash" or mode == "receipt" then
			app.toast.Visible = true
		end
		evaluate(app, gui, w, h)
		checks += 1
	end
	app.mode = "cash"
	app.customer.scanned = 4
	Interface.draw(app)
	evaluate(app, gui, w, h)
	assert(app.ui.keys[K.One] and app.ui.keys[K.Two] and app.ui.keys[K.Q] and not app.ui.keys[K.E])
	checks += 1
	gui:Destroy()
end
print("OK ·", checks, "GUI layouts including controls, overlays and safe bounds")
