local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Input = {}
local pad = {

	ButtonX = "Drift",
	ButtonA = "Boost",
	ButtonY = "Evolve",
	ButtonR1 = "Power",
	ButtonL1 = "Trick",
	ButtonR3 = "Camera",
}
function Input.install(app)
	local pressed = {}
	local axis = { x = 0, gas = 0, brake = 0 }
	local captures = {}
	local packet = 0
	local input = game:GetService("ReplicatedStorage").Z:WaitForChild("Input")
	require(script.Parent.Navigation).install(app)
	local controls
	task.spawn(function()
		local scripts = app.player:WaitForChild("PlayerScripts", 15)
		local pm = scripts and scripts:WaitForChild("PlayerModule", 15)
		if pm then
			local ok, module = pcall(require, pm)
			if ok then
				controls = module:GetControls()
				if not app.walking then
					controls:Disable()
				end
			end
		end
	end)
	function app.walk(active)
		app.walking = active
		if controls then
			if active then
				controls:Enable()
			else
				controls:Disable()
			end
		end
	end
	function app.clearInput()
		table.clear(pressed)
		table.clear(captures)
		axis.x, axis.gas, axis.brake = 0, 0, 0
	end
	function app.press(key, down)
		if not down then
			pressed[key] = nil
			return
		end
		if pressed[key] then
			return
		end
		pressed[key] = true
		local session = app.race
		if session and not app.modal then
			if key == "Camera" then
				session.angle = session.angle % 3 + 1
			elseif
				app.state == "Race" and (key == "Boost" or key == "Power" or key == "Evolve" or key == "Trick")
			then
				app.send("Drive", session.spec.id, key)
			end
		end
	end
	local function hold(io, action)
		if not captures[io] then
			captures[io] = action
			app.press(action, true)
		end
	end
	function app.touch(button, action)
		button.Selectable = false
		button.InputBegan:Connect(function(io)
			if
				io.UserInputType == Enum.UserInputType.Touch
				or io.UserInputType == Enum.UserInputType.MouseButton1
			then
				hold(io, action)
			end
		end)
	end
	local function binding(io)
		if not app.p then
			return nil
		end
		local key = io.KeyCode.Name
		if pad[key] then
			return pad[key]
		end
		for action, code in app.p.keys do
			if code == key then
				return action
			end
		end
		return nil
	end
	UIS.InputBegan:Connect(function(io, used)
		if not app.p or GuiService.MenuIsOpen or UIS:GetFocusedTextBox() then
			return
		end
		if app.rebind and io.UserInputType == Enum.UserInputType.Keyboard then
			local name = io.KeyCode.Name
			if name ~= "Escape" and (name == "Space" or name == "LeftShift" or string.match(name, "^[A-Z]$")) then
				app.send("Bind", app.rebind, name)
			end
			app.rebind = nil
			app.draw()
			return
		end
		local isPad = io.UserInputType == Enum.UserInputType.Gamepad1
		if (isPad or not used) and app.navigate(io.KeyCode.Name) then
			return
		end
		if isPad and app.race and not app.modal then
			GuiService.SelectedObject = nil
		elseif used and not (isPad and io.KeyCode == Enum.KeyCode.ButtonX) then
			return
		end
		if app.race and not app.modal then
			local action = binding(io)
			if action then
				hold(io.KeyCode, action)
			end
		elseif app.shortcut then
			app.shortcut(io)
		end
	end)
	UIS.InputChanged:Connect(function(io)
		if io.KeyCode == Enum.KeyCode.Thumbstick1 then
			axis.x = if math.abs(io.Position.X) > 0.13 then io.Position.X else 0
		elseif io.KeyCode == Enum.KeyCode.ButtonR2 then
			axis.gas = io.Position.Z
		elseif io.KeyCode == Enum.KeyCode.ButtonL2 then
			axis.brake = io.Position.Z
		end
	end)
	UIS.InputEnded:Connect(function(io)
		local id = if captures[io] then io else io.KeyCode
		local key = captures[id]
		captures[id] = nil
		if key then
			for _, action in captures do
				if key == action then
					return
				end
			end
			app.press(key, false)
		end
		if io.KeyCode == Enum.KeyCode.Thumbstick1 then
			axis.x = 0
		elseif io.KeyCode == Enum.KeyCode.ButtonR2 then
			axis.gas = 0
		elseif io.KeyCode == Enum.KeyCode.ButtonL2 then
			axis.brake = 0
		end
	end)
	UIS.WindowFocusReleased:Connect(app.clearInput)
	UIS.GamepadDisconnected:Connect(app.clearInput)
	function app.axes(session, dt)
		local settings = app.p.settings
		local gas = if pressed.Brake or axis.brake > 0.08
			then -math.max(axis.brake, if pressed.Brake then 1 else 0)
			elseif pressed.Throttle or (settings.auto and session.now >= -0.32) then 1
			else axis.gas
		local steer = axis.x + (if pressed.Right then 1 else 0) - (if pressed.Left then 1 else 0)
		local blocked = app.modal or GuiService.MenuIsOpen or UIS:GetFocusedTextBox()
		if blocked then
			gas, steer = 0, 0
		end
		local signal = {
			gas = math.clamp(gas, -1, 1),
			steer = math.clamp(steer * settings.sensitivity / 10, -1, 1),
			drift = pressed.Drift == true and not blocked,
		}
		session.inputTime += dt
		if session.inputTime >= 0.05 then
			session.inputTime %= 0.05
			packet += 1
			input:FireServer(packet, session.spec.id, signal.gas, signal.steer, signal.drift)
		end
		return signal
	end
end
return Input
