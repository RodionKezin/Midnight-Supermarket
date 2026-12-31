-- The paddock print system. A dark rule, short timing marks and a cut racing stripe.
local G = require(game:GetService("ReplicatedStorage").Z.Shared.Geometry)
local UIS = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local Kit = {
	ink = "101D38",
	coal = "1C3152",
	blue = "2458C6",
	ice = "B9D8E7",
	paper = "FFF3D8",
	milk = "FFFCF3",
	gold = "FFBD37",
	orange = "FA5937",
	mint = "56E1BE",
	grey = "7588A3",
	heavy = Enum.Font.GothamBlack,
	bold = Enum.Font.GothamBold,
	body = Enum.Font.GothamMedium,
	code = Enum.Font.RobotoMono,
}
local U = UDim2.fromOffset
local function widget(class, parent, x, y, w, h)
	local node = Instance.new(class)
	node.Name = class
	node.Position = U(x, y)
	node.Size = U(w, h)
	node.BorderSizePixel = 0
	node.BackgroundTransparency = 1
	node.Parent = parent
	return node
end
function Kit.box(root, x, y, w, h, tint, alpha, angle)
	local node = widget("Frame", root, x, y, w, h)
	if tint then
		node.BackgroundColor3 = G.color(tint)
		node.BackgroundTransparency = alpha or 0
	end
	if angle then
		node.Rotation = angle
	end
	return node
end
function Kit.text(root, x, y, w, h, caption, size, tint, font, align, wrapped)
	local label = widget("TextLabel", root, x, y, w, h)
	label.Font = font or Kit.bold
	label.TextColor3 = G.color(tint or Kit.milk)
	label.TextXAlignment = if align == "center"
		then Enum.TextXAlignment.Center
		elseif align == "right" then Enum.TextXAlignment.Right
		else Enum.TextXAlignment.Left
	label.TextWrapped = wrapped or false
	label.TextSize = size
	if not wrapped then
		label.TextScaled = true
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = size
		cap.MinTextSize = 8
		cap.Parent = label
	end
	label.Text = tostring(caption)
	return label
end
function Kit.stripe(root, x, y, h, tint)
	Kit.box(root, x, y, 10, h, tint, nil, 18)
	Kit.box(root, x + 15, y, 4, h, tint, nil, 18)
end
function Kit.flag(root, x, y, unit, tint)
	for i = 0, 3 do
		for j = 0, 2 do
			if (i + j) % 2 == 0 then
				Kit.box(root, x + i * unit - j * 2, y + j * unit, unit, unit, tint)
			end
		end
	end
end
function Kit.button(root, x, y, w, h, label, action, style, glyph)
	local b = widget("TextButton", root, x, y, w, h)
	b.Name = label
	b.AutoButtonColor = false
	b.Text = ""
	b.Selectable = true
	local bg = if style == "prime"
		then Kit.gold
		elseif style == "red" then Kit.orange
		elseif style == "light" then Kit.paper
		else Kit.coal
	local txt = if style == "prime" or style == "light" then Kit.ink else Kit.milk
	b.BackgroundColor3 = G.color(bg)
	b.BackgroundTransparency = if style == "bare" then 1 elseif style == "line" then 0.78 else 0
	local title = Kit.text(
		b,
		if glyph then 52 else 9,
		0,
		w - (if glyph then 65 else 18) - (if style == "prime" and w > 200 then 28 else 0),
		h,
		label,
		math.min(math.floor(h * 0.47), 27),
		txt,
		Kit.heavy,
		if glyph then "left" else "center"
	)
	if glyph then
		Kit.text(b, 8, 0, 36, h, glyph, 21, txt, Kit.code, "center")
	end
	if style == "prime" and w > 200 then
		Kit.stripe(b, w - 31, 8, h - 16, Kit.ink)
	end
	if style == "line" then
		Kit.box(b, 0, h - 2, w, 2, Kit.grey, 0.55)
	end
	local function focus(on)
		local a = if on then 0 elseif style == "bare" then 1 elseif style == "line" then 0.78 else 0
		Tween:Create(b, TweenInfo.new(0.12), {
			BackgroundColor3 = G.color(if on then (if style == "prime" then Kit.milk else Kit.blue) else bg),
			BackgroundTransparency = a,
		}):Play()
		title.TextColor3 = G.color(if on and style ~= "prime" then Kit.milk else txt)
	end
	b.MouseEnter:Connect(function()
		focus(true)
	end)
	b.MouseLeave:Connect(function()
		focus(false)
	end)
	b.SelectionGained:Connect(function()
		focus(true)
	end)
	b.SelectionLost:Connect(function()
		focus(false)
	end)
	if action then
		b.Activated:Connect(function()
			if Kit.click then
				Kit.click()
			end
			action()
		end)
	end
	return b
end
function Kit.pill(root, x, y, w, h, col)
	local item = Kit.box(root, x, y, w, h, col)
	local u = Instance.new("UICorner")
	u.CornerRadius = UDim.new(0.5, 0)
	u.Parent = item
	return item
end
function Kit.meter(root, x, y, w, h, value, col)
	local track = Kit.box(root, x, y, w, h, Kit.grey, 0.5)
	local fill = Kit.box(track, 0, 0, w, h, col)
	fill.Size = UDim2.fromScale(math.clamp(value, 0, 1), 1)
	return fill
end
function Kit.time(seconds)
	if not seconds then
		return "—"
	end
	local ms = math.max(0, math.floor(seconds * 1000 + 0.5))
	return string.format("%d:%02d.%03d", math.floor(ms / 60000), math.floor(ms / 1000) % 60, ms % 1000)
end
-- Keep the minimum design space and move edge controls out to the device's safe insets.
function Kit.viewport(size)
	local vertical = size.X < 0.98 * size.Y
	local w, h = if vertical then 760 else 1280, if vertical then 1230 else 720
	local scale = math.max(0.05, math.min(size.X / w, size.Y / h))
	return math.max(w, math.floor(size.X / scale)), math.max(h, math.floor(size.Y / scale)), scale, vertical
end
function Kit.connect(app)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Legends"
	gui.DisplayOrder = 5
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = app.player:WaitForChild("PlayerGui")
	local full = Kit.box(gui, 0, 0, 1, 1) :: Frame
	full.Size = UDim2.fromScale(1, 1)
	local stage = Kit.box(full, 0, 0, 1280, 720)
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = stage
	app.stage = stage
	if app.touchScreen == nil then
		app.touchScreen = UIS.TouchEnabled
	end
	local function adapt()
		local size = full.AbsoluteSize
		local w, h, zoom, vertical = Kit.viewport(size)
		app.w, app.h, app.vertical = w, h, vertical
		stage.Size = U(w, h)
		scale.Scale = zoom
		if app.draw then
			app.draw()
		end
	end
	full:GetPropertyChangedSignal("AbsoluteSize"):Connect(adapt)
	adapt()
	function app.events.Notice(message)
		if app.toast then
			app.toast:Destroy()
		end
		local top = Kit.box(stage, app.w / 2 - 305, 82, 610, 55, Kit.ink, 0.02)
		app.toast = top
		top.ZIndex = 15
		Kit.box(top, 0, 0, 7, 55, Kit.gold)
		Kit.text(top, 20, 0, 575, 55, message, 21, Kit.paper, Kit.bold, "center")
		task.delay(3.1, function()
			if app.toast == top then
				top:Destroy()
				app.toast = nil
			end
		end)
	end
end
return Kit
