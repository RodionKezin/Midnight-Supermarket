local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Finale = require(script.Parent.Finale)
local Store = require(game.ReplicatedStorage.Shared.Store)
local player = Players.LocalPlayer
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local Camera = {}
Camera.__index = Camera

-- A face Decal renders independently of its Head. The stock camera can also
-- reset a handle's modifier after the character or layered clothes load.
-- Cache only this client's avatar, never the set, props or other players.
local effects =
	{ Beam = true, Trail = true, ParticleEmitter = true, Fire = true, Smoke = true, Sparkles = true }
local function bindAvatar(self)
	local hidden, overlays = {}, {}
	self.hidden, self.overlays = hidden, overlays
	local current, added, removing
	local function hide(o)
		if hidden[o] ~= nil or overlays[o] ~= nil then
			return
		end
		if o:IsA("BasePart") or o:IsA("Decal") or effects[o.ClassName] then
			hidden[o] = o.LocalTransparencyModifier
			o.LocalTransparencyModifier = 1
		elseif o:IsA("SurfaceGui") or o:IsA("Highlight") then
			-- A face plate can keep drawing even when its host is transparent.
			local target = o.Adornee
			if target and target ~= current and not target:IsDescendantOf(current) then
				return
			end
			overlays[o] = o.Enabled
			o.Enabled = false
		end
	end
	local function restore(o)
		local previous = hidden[o]
		if previous ~= nil then
			hidden[o] = nil
			o.LocalTransparencyModifier = previous
		elseif overlays[o] ~= nil then
			o.Enabled = overlays[o]
			overlays[o] = nil
		end
	end
	local function detach(char)
		if current ~= char or not current then
			return
		end
		added:Disconnect()
		removing:Disconnect()
		current = nil
		for o in hidden do
			restore(o)
		end
		for o in overlays do
			restore(o)
		end
	end
	local function attach(char)
		detach(current)
		current = char
		added = char.DescendantAdded:Connect(hide)
		removing = char.DescendantRemoving:Connect(restore)
		for _, o in char:GetDescendants() do
			hide(o)
		end
		self.yaw, self.pitch, self.sway = 0, 0, 0
	end
	player.CharacterRemoving:Connect(detach)
	player.CharacterAdded:Connect(attach)
	if player.Character then
		attach(player.Character)
	end
end

function Camera.new(app)
	local self = setmetatable(
		{ app = app, yaw = 0, pitch = 0, bob = 0, sway = 0, pad = Vector2.zero, origin = os.clock() },
		Camera
	)
	bindAvatar(self)
	Input.TouchStarted:Connect(function(k, used)
		if
			not used
			and k.Position.X > workspace.CurrentCamera.ViewportSize.X * 0.38
			and not self.touch
			and app.mode == "play"
		then
			self.touch = k
		end
	end)
	Input.TouchMoved:Connect(function(k)
		if self.touch == k then
			self:turn(k.Delta.X, k.Delta.Y, 0.0051)
		end
	end)
	Input.TouchEnded:Connect(function(k)
		if self.touch == k then
			self.touch = nil
		end
	end)
	Input.InputChanged:Connect(function(k)
		if k.KeyCode == Enum.KeyCode.Thumbstick2 then
			local a = Vector2.new(k.Position.X, -k.Position.Y)
			self.pad = if a.Magnitude > 0.14 then a else Vector2.zero
		end
	end)
	Input.GamepadDisconnected:Connect(function()
		self.pad = Vector2.zero
	end)
	return self
end

function Camera:turn(x, y, scale)
	local n = scale * self.app.options.sensitivity
	self.yaw -= x * n
	self.pitch = math.clamp(self.pitch - y * n, -1.35, 1.35)
end

function Camera:step(dt)
	-- Runs immediately after CameraModule, including while a menu is open.
	for o in self.hidden do
		if o.LocalTransparencyModifier ~= 1 then
			o.LocalTransparencyModifier = 1
		end
	end
	for o in self.overlays do
		if o.Enabled then
			o.Enabled = false
		end
	end
	local app = self.app
	local cam = workspace.CurrentCamera
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local mouse = app.mode == "play" and not GuiService.MenuIsOpen and not Input:GetFocusedTextBox()
	local lock = mouse and Input.MouseEnabled
	Input.MouseBehavior = if lock then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
	Input.MouseIconEnabled = not lock
	if not mouse then
		player:Move(Vector3.zero)
		self.touch = nil
	end
	cam.CameraType = Enum.CameraType.Scriptable
	local elapsed = os.clock() - self.origin
	local portrait = app.ui.compact
	if not app.state or app.state.phase == "result" then
		local drift = if app.options.motion then math.sin(elapsed * 0.075) * 4 else 0
		cam.CFrame = CFrame.lookAt(V(-22 + drift, 5.05, 65), V(-6, 7.35, 28))
		cam.FieldOfView = if portrait then 79 else 54
	elseif app.mode == "video" and app.me.feed then
		local feed = Store.cameras[app.me.feed]
		cam.CFrame = CFrame.lookAt(V(table.unpack(feed.eye)), V(table.unpack(feed.aim)))
		cam.FieldOfView = if portrait then 78 else 58
	elseif app.mode == "cash" or app.mode == "receipt" then
		local x = Store.counters[app.lane]
		cam.CFrame = if portrait
			then CFrame.lookAt(V(x - 2.1, 9.7, 21.95), V(x - 0.35, 1.27, 16.92))
			else CFrame.lookAt(V(x - 2.85, 8.6, 19.65), V(x + 1.05, 3.67, 15.25))
		cam.FieldOfView = if portrait then 86 else 58
	elseif app.mode == "departure" then
		local pose, fov = Finale.shot(app.state, workspace:GetServerTimeNow(), app.options.motion, portrait)
		cam.CFrame = pose
		cam.FieldOfView = fov
	elseif root and hum and not root.Anchored then
		if mouse then
			local d = Input:GetMouseDelta()
			self:turn(d.X, d.Y, 0.0029)
			self:turn(self.pad.X, self.pad.Y, dt * 2.9)
			hum.AutoRotate = false
			if not hum.Sit then
				root.CFrame = CF(root.Position) * A(0, self.yaw, 0)
			end
		end
		self.bob += dt * 9
		local walking = if mouse and hum.FloorMaterial ~= Enum.Material.Air
			then hum.MoveDirection.Magnitude
			else 0
		self.sway += (walking - self.sway) * math.min(1, dt * 9)
		local k = if app.options.motion then self.sway else 0
		local base = root.Position + V(0, 1.57 + math.sin(self.bob * 2) * 0.033 * k, 0)
		cam.CFrame = CF(base) * A(0, self.yaw, 0) * A(self.pitch, 0, math.sin(self.bob) * 0.009 * k)
		cam.FieldOfView = app.options.fov
	end
	cam.Focus = cam.CFrame * CF(0, 0, -10)
end
return Camera
