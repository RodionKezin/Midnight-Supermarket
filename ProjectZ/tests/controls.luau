return function(_, test)
	local d = require("./Display")()
	local app, t, svc = d.app, d.T, d.services
	local inputs, gui = svc.UserInputService, svc.GuiService
	local E = t.r.Enum
	local function prefer(name)
		inputs.PreferredInput = E.PreferredInput[name]
		inputs:GetPropertyChangedSignal("PreferredInput"):fire()
	end
	local function io(key, x, z, kind)
		return {
			KeyCode = if key == "Unknown" then { Name = key } else E.KeyCode[key],
			UserInputType = E.UserInputType[kind or "Gamepad1"],
			Position = t.r.Vector3.new(x or 0, 0, z or 0),
		}
	end
	local function down(key, kind)
		local obj = io(key, nil, nil, kind)
		inputs.InputBegan:fire(obj, false)
		return obj
	end
	local function touch(title)
		local obj = io("Unknown", 0, 0, "Touch")
		app.content:FindFirstChild(title, true).InputBegan:fire(obj)
		return obj
	end
	local profile = t.use(t.S.Profile)
	local p = profile.fresh()
	profile.starter(p, "Ignis")
	test("early profile acquires gamepad settings without overriding opt-out", function()
		local legacy = profile.fresh()
		legacy.settings.rumble = nil
		assert(profile.read(legacy).settings.rumble)
		legacy.settings.rumble = false
		assert(profile.read(legacy).settings.rumble == false)
	end)
	test("controller preserves menu selection across profile pushes", function()
		app.events.Sync(p, "Menu", true)
		prefer("Gamepad")
		assert(gui.SelectedObject.Name == "STORY MODE")
		gui.SelectedObject = app.content:FindFirstChild("SETTINGS", true)
		app.events.Sync(p, "Menu", true)
		assert(gui.SelectedObject.Name == "SETTINGS" and gui.SelectedObject:IsDescendantOf(app.content))
		d.click("SETTINGS")
		assert(app.page == "Settings" and gui.SelectedObject)
		inputs.InputBegan:fire(io("ButtonB"), true)
		assert(not app.page)
		local yaw = app.stage3.yaw
		inputs.InputChanged:fire(io("Thumbstick2", 0.8))
		app.turnModel(0.1)
		assert(app.stage3.yaw > yaw + 0.18)
		prefer("KeyboardAndMouse")
		assert(not gui.SelectedObject)
	end)
	local driver = t.use(t.Z.Shared.Pilots).entry(1, 1)
	local spec = { id = 40, entries = { driver }, mode = "Tutorial", course = "Crown", laps = 1, countdown = 4 }
	local function signal()
		return app.axes(app.race, 0.05)
	end
	test("multi-touch, two contacts on throttle and blur release", function()
		app.events.Sync(p, "Race", true)
		app.events.Start(spec, 1)
		prefer("Touch")
		app.race.now = 2
		app.raceStep(0.01)
		local a, b, c = touch("Газ"), touch("◀"), touch("Дрифт")
		local s = signal()
		assert(s.gas == 1 and s.steer == -1 and s.drift)
		local p1 = d.packets[1]
		assert(p1[1] == 1 and p1[2] == 40 and p1[3] == 1 and p1[4] == -1 and p1[5])
		inputs.InputEnded:fire(b)
		assert(signal().steer == 0 and signal().gas == 1 and signal().drift)
		touch("Газ")
		inputs.InputEnded:fire(a)
		inputs.InputEnded:fire(c)
		assert(signal().gas == 1 and not signal().drift)
		inputs.WindowFocusReleased:fire()
		assert(signal().gas == 0)
	end)
	test("portrait and landscape touch controls stay inside safe canvas", function()
		local layout = require("./Layout")
		for _, tall in { false, true } do
			app.vertical = tall
			app.w, app.h = if tall then 760 else 1280, if tall then 1230 else 720
			for i = 8, 14 do
				p.settings.buttons = i
				app.draw()
				app.raceStep(0.001)
				assert(layout(app) == 11)
			end
		end
	end)
	test("triggers are analog, brake wins, ability fires once per press", function()
		prefer("Gamepad")
		local g = down("ButtonR2")
		inputs.InputChanged:fire(io("ButtonR2", 0, 0.55))
		inputs.InputChanged:fire(io("Thumbstick1", 0.7))
		local s = signal()
		assert(math.abs(s.gas - 0.55) < 0.001 and math.abs(s.steer - 0.7) < 0.001 and not gui.SelectedObject)
		inputs.InputChanged:fire(io("ButtonL2", 0, 0.35))
		assert(math.abs(signal().gas + 0.35) < 0.001)
		inputs.InputEnded:fire(io("ButtonL2"))
		inputs.InputEnded:fire(g)
		inputs.InputEnded:fire(io("Thumbstick1"))
		assert(signal().gas == 0 and signal().steer == 0)
		local n = #d.calls
		down("ButtonY")
		down("ButtonY")
		assert(#d.calls == n + 1 and d.calls[n + 1][3] == "Evolve")
		inputs.InputEnded:fire(io("ButtonY"))
		inputs.GamepadDisconnected:fire(E.UserInputType.Gamepad1)
	end)
	test("exit defaults to staying, menu does not boost and chat does not drive", function()
		local n = #d.calls
		down("ButtonB")
		assert(app.confirmLeave and gui.SelectedObject.Name == "Остаться")
		down("ButtonA")
		assert(#d.calls == n)
		d.click("Остаться")
		assert(not app.modal and not gui.SelectedObject)
		prefer("KeyboardAndMouse")
		inputs.textbox = true
		down("W", "Keyboard")
		inputs.textbox = nil
		assert(signal().gas == 0)
		down("W", "Keyboard")
		assert(signal().gas == 1)
		down("Backspace", "Keyboard")
		assert(signal().gas == 0)
		d.click("Подтвердить")
		assert(d.calls[n + 1][1] == "Leave")
		down("Backspace", "Keyboard")
	end)
	test("optional controller feedback replaces old pulses and stops on blur", function()
		local samples = {}
		svc.HapticService = {
			IsVibrationSupported = function()
				return true
			end,
			IsMotorSupported = function()
				return true
			end,
			SetMotor = function(_, pad, motor, amp)
				assert(pad == E.UserInputType.Gamepad1 and motor == E.VibrationMotor.Large)
				table.insert(samples, amp)
			end,
		}
		t.use(t.C.Feedback).install(app)
		local c = app.race.cars[1]
		c.boost = 2
		app.feedback()
		assert(#samples == 0)
		prefer("Gamepad")
		app.feedback()
		app.feedback()
		assert(#samples == 1 and samples[1] > 0)
		c.impact = 1
		app.feedback()
		assert(samples[2] > samples[1])
		inputs.WindowFocusReleased:fire()
		assert(samples[3] == 0)
		d.flush()
		assert(#samples == 3)
		p.settings.rumble = false
		app.feedback()
		assert(samples[#samples] == 0)
	end)
	test("private popups support controller dismissal, cancellation and stale timeouts", function()
		app.events.Sync(p, "Online", true)
		prefer("Gamepad")
		app.events.Invitation(5, "Rin")
		assert(gui.SelectedObject.Name == "Позже")
		down("ButtonB")
		assert(not app.invite and not gui.SelectedObject and d.calls[#d.calls][1] == "Decline")
		app.events.Invitation(6, "Rin")
		app.events.InvitationClosed(5)
		assert(app.inviteId == 6)
		app.events.InvitationClosed(6)
		assert(not app.invite)
		app.events.Invitation(7, "Rin")
		app.invite:FindFirstChild("Принять").Activated:fire()
		d.flush()
		assert(not app.invite and d.calls[#d.calls][1] == "Join" and d.calls[#d.calls][2] == 7)
	end)
end
