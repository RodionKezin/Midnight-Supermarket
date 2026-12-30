local Tween = game:GetService("TweenService")
local Input = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Print = {}
Print.__index = Print
local palette = {
	night = "0E171A",
	ink = "212A29",
	paper = "EEE4CB",
	faded = "BEBAA8",
	gold = "EFB96E",
	wine = "783837",
	red = "9D4F42",
	verdigris = "31534C",
	ribbon = "202F30",
	mint = "A4E3B4",
	white = "FCF4DE",
	line = "59605A",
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
	l.Font = font or Enum.Font.Code
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.TextColor3 = Print.rgb(color or "white")
	l.TextWrapped = wrap == true
	l.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.MinTextSize = if wrap then 12 else 9
	limit.Parent = l
	l.TextSize = size
	l.Text = words
	l.Parent = parent
	return l
end

function Print.hint(action, ch)
	if Input:GetLastInputType() == Enum.UserInputType.Gamepad1 then
		local pad = ({ E = "X", Q = "B", M = "Y", R = "LB" })[ch]
		return if pad then action .. "   [" .. pad .. "]" else action
	end
	return if Input.TouchEnabled then action else action .. "   [" .. ch .. "]"
end
function Print:button(parent, x, y, w, h, title, fn, style, hotkey)
	local paper = style == "paper"
	local on = style == "on"
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, h)
	b.AutoButtonColor = false
	b.BorderSizePixel = 0
	local bg = Print.rgb(if paper then "wine" elseif on then "gold" else "ribbon")
	b.BackgroundColor3 = bg
	b.Text = ""
	local l = Print.label(
		b,
		8,
		2,
		w - 16,
		h - 4,
		title,
		17,
		if on then "night" else "white",
		Enum.Font.GothamBold,
		Enum.TextXAlignment.Center
	)
	l.Name = "Caption"
	local function hover(yes)
		local color = if yes then bg:Lerp(Color3.new(1, 1, 1), 0.145) else bg
		Tween:Create(b, TweenInfo.new(0.11), { BackgroundColor3 = color }):Play()
	end
	b.MouseEnter:Connect(function()
		hover(true)
	end)
	b.MouseLeave:Connect(function()
		hover(false)
	end)
	b.Activated:Connect(fn)
	b.Parent = parent
	if hotkey then
		self.keys[hotkey] = fn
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
	self.previous = self.app.mode
	self.root:ClearAllChildren()
	self.w = math.max(240, self.root.AbsoluteSize.X)
	self.h = math.max(210, self.root.AbsoluteSize.Y)
	self.compact = self.w / self.h < 1.16 and self.h >= 465
	self.scale = math.clamp(math.min(self.h / 690, self.w / 890), 0.9, 1.34)
	self.app.advice, self.app.deadline, self.app.stamp = nil, nil, nil
	self.first = nil
	table.clear(self.keys)
end
function Print:select()
	if self.first and Input:GetLastInputType() == Enum.UserInputType.Gamepad1 then
		GuiService.SelectedObject = self.resume or self.first
	end
end
return Print
