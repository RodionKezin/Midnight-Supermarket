local Tween = game:GetService("TweenService")
local Input = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Print = {}
Print.__index = Print
local palette = {
	night = "121C20",
	ink = "252829",
	paper = "F5EEDB",
	faded = "B7BCB4",
	gold = "F4C369",
	wine = "9C3329",
	red = "BB4837",
	verdigris = "2D574E",
	ribbon = "243639",
	mint = "B5F1CC",
	white = "FFF9E9",
	line = "546361",
	rule = "CBBFA7",
	pencil = "685E50",
	biscuit = "E2D7BE",
	bottle = "193C36",
	chassis = "303835",
	black = "0C1112",
	readout = "101F1E",
}
function Print.rgb(color)
	return Color3.fromHex(palette[color] or color)
end

function Print.frame(parent, x, y, w, h, color, alpha)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = Print.rgb(color or "night")
	f.BackgroundTransparency = alpha or 0
	f.Parent = parent
	return f
end

function Print.label(parent, x, y, w, h, words, size, color, font, align, wrap)
	local l = Instance.new("TextLabel")
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, h)
	l.BackgroundTransparency = 1
	l.Font = font or Enum.Font.RobotoMono
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.TextColor3 = Print.rgb(color or "white")
	l.TextScaled = true
	l.TextWrapped = wrap == true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.MinTextSize = if wrap then 12 else 9
	limit.Parent = l
	l.TextSize = size
	l.Text = words
	l.Parent = parent
	return l
end

function Print.fade(target, stops, rotation)
	local gradient = Instance.new("UIGradient")
	local points = {}
	for _, point in stops do
		table.insert(points, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	gradient.Transparency = NumberSequence.new(points)
	gradient.Rotation = rotation or 0
	gradient.Parent = target
	return gradient
end

function Print.corner(target, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = target
	return target
end

function Print.stroke(target, color, alpha, width)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Print.rgb(color)
	stroke.Transparency = alpha or 0
	stroke.Thickness = width or 1
	stroke.Parent = target
	return target
end

-- Same crescent as the grocery sign, cut out of solid colours.
function Print.moon(parent, x, y, d, front, back)
	local moon = Print.corner(Print.frame(parent, x, y, d, d, front), d)
	local inset = d * 0.82
	Print.corner(Print.frame(moon, d - inset, 0, inset, inset, back), d)
	local star = Print.frame(moon, d * 0.54, d * 0.26, d * 0.12, d * 0.12, front)
	star.Rotation = 45
	return moon
end

function Print.brand(parent, x, y, color, background)
	Print.moon(parent, x, y, 21, color, background)
	Print.label(parent, x + 28, y, 124, 21, "MIDNIGHT", 16, color, Enum.Font.GothamBlack)
end

function Print.key(ch)
	if Input:GetLastInputType() == Enum.UserInputType.Gamepad1 then
		return ({ E = "X", Q = "B", M = "Y", R = "LB" })[ch]
	end
	return if Input.TouchEnabled then nil else ch
end

function Print.hint(action, ch)
	local name = Print.key(ch)
	return if name then action .. "   [" .. name .. "]" else action
end

function Print.keycap(parent, x, y, ch, light)
	local key = Print.key(ch)
	if not key then
		return
	end
	local cap = Print.corner(Print.frame(parent, x, y, 28, 25, if light then "white" else "ink"), 4)
	Print.label(
		cap,
		2,
		1,
		24,
		23,
		key,
		15,
		if light then "ink" else "paper",
		Enum.Font.GothamBold,
		Enum.TextXAlignment.Center
	)
	return cap
end

-- Background, text, opacity at rest and on hover (Roblox transparencies).
local styles = {
	normal = { "ribbon", "white", 0, 0 },
	paper = { "wine", "white", 0, 0 },
	on = { "gold", "night", 0, 0 },
	mint = { "mint", "night", 0, 0 },
	dark = { "ink", "white", 0, 0 },
	text = { "rule", "ink", 1, 0.53 },
	quiet = { "ink", "white", 1, 0.16 },
	tab = { "rule", "wine", 1, 0.7 },
	letter = { "biscuit", "ink", 0, 0 },
}
function Print:button(parent, x, y, w, h, title, fn, style, hotkey)
	local look = styles[style or "normal"]
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, h)
	b.AutoButtonColor = false
	b.BorderSizePixel = 0
	local bg = Print.rgb(look[1])
	b.BackgroundColor3 = bg
	b.BackgroundTransparency = look[3]
	b.Text = ""
	local l = Print.label(
		b,
		8,
		2,
		w - 16,
		h - 4,
		title,
		17,
		look[2],
		Enum.Font.GothamBold,
		Enum.TextXAlignment.Center
	)
	l.Name = "Caption"
	local function hover(yes)
		local goals = {
			BackgroundColor3 = if yes then bg:Lerp(Color3.new(1, 1, 1), 0.1) else bg,
			BackgroundTransparency = if yes then look[4] else look[3],
		}
		Tween:Create(b, TweenInfo.new(0.12), goals):Play()
	end
	b.MouseEnter:Connect(function()
		hover(true)
	end)
	b.MouseLeave:Connect(function()
		hover(false)
	end)
	local function activate()
		local app = self.app
		if app.sound and app.mode ~= "cash" and app.mode ~= "play" then
			app.sound:play("key")
		end
		fn()
	end
	b.Activated:Connect(activate)
	b.Parent = parent
	if hotkey then
		self.keys[hotkey] = activate
	end
	if self.remember and self.remember == b.Position then
		self.resume = b
	end
	if not self.first then
		self.first = b
	end
	return b
end

function Print:block(w, h, color, ax, ay, px, py, alpha)
	local f = Print.frame(self.root, 0, 0, w, h, color, alpha)
	f.AnchorPoint = Vector2.new(ax or 0.5, ay or 0.5)
	f.Position = UDim2.fromScale(px or 0.5, py or 0.5)
	local scaler = Instance.new("UIScale")
	local x, y = f.Position.X.Scale, f.Position.Y.Scale
	local function extent(t, a, n)
		local left = if a > 0 then (t * n - 6) / a else math.huge
		local right = if a < 1 then ((1 - t) * n - 6) / (1 - a) else math.huge
		return math.max(0.1, math.min(left, right))
	end
	scaler.Scale =
		math.min(self.scale, extent(x, f.AnchorPoint.X, self.w) / w, extent(y, f.AnchorPoint.Y, self.h) / h)
	scaler.Parent = f
	return f
end

function Print:reveal(f)
	if not self.app.options.motion then
		return
	end
	local goal = f.Position
	f.Position = goal + UDim2.fromOffset(0, 8)
	Tween:Create(f, TweenInfo.new(0.22, Enum.EasingStyle.Quad), { Position = goal }):Play()
end

function Print.new(app, gui)
	return setmetatable({ app = app, root = gui, keys = {} }, Print)
end
function Print:reset()
	self.remember, self.resume = nil, nil
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.root) then
		if self.previous == self.app.mode then
			self.remember = GuiService.SelectedObject.Position
		end
		GuiService.SelectedObject = nil
	end
	self.entering = self.previous ~= self.app.mode
	self.previous = self.app.mode
	self.drag = nil
	self.root:ClearAllChildren()
	self.w = math.max(240, self.root.AbsoluteSize.X)
	self.h = math.max(210, self.root.AbsoluteSize.Y)
	self.compact = self.w / self.h < 1.16 and self.h >= 380
	self.scale = math.clamp(math.min(self.h / 690, self.w / 890), 0.9, 1.34)
	self.app.advice, self.app.deadline, self.app.stamp = nil, nil, nil
	self.app.audioInfo, self.app.testLabel = nil, nil
	self.first = nil
	table.clear(self.keys)
end
function Print:select()
	if self.first and Input:GetLastInputType() == Enum.UserInputType.Gamepad1 then
		GuiService.SelectedObject = self.resume or self.first
	end
end
return Print
