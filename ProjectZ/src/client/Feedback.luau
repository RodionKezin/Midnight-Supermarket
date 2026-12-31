-- Motor pulses are short, optional and never gate the simulation.
local Haptic = game:GetService("HapticService")
local UIS = game:GetService("UserInputService")
local Feedback = {}
function Feedback.install(app)
	local gamepad, motor = Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Large
	local supported
	local serial = 0
	local function stop()
		serial += 1
		if supported then
			pcall(function()
				Haptic:SetMotor(gamepad, motor, 0)
			end)
		end
	end
	local function pulse(amp, duration)
		if supported == nil then
			local ok, available = pcall(function()
				return Haptic:IsVibrationSupported(gamepad) and Haptic:IsMotorSupported(gamepad, motor)
			end)
			supported = ok and available
		end
		if not supported then
			return
		end
		serial += 1
		local token = serial
		pcall(function()
			Haptic:SetMotor(gamepad, motor, amp)
		end)
		task.delay(duration, function()
			if token == serial then
				stop()
			end
		end)
	end
	local previous = nil
	function app.feedback()
		local r = app.race
		local car = r and r.cars[r.index]
		if not car or not app.p.settings.rumble or not app.padActive or car.out or car.finish then
			if previous then
				stop()
			end
			previous = nil
			return
		end
		if not previous then
			previous = {}
		end
		local impact, boost = car.impact > 0, car.boost > 0
		if impact and not previous.impact then
			pulse(0.56, 0.13)
		elseif car.form > (previous.form or 1) then
			pulse(0.42, 0.16)
		elseif boost and not previous.boost then
			pulse(0.26, 0.08)
		end
		previous.impact, previous.boost, previous.form = impact, boost, car.form
	end
	UIS.GamepadConnected:Connect(function()
		supported = nil
	end)
	UIS.WindowFocusReleased:Connect(stop)
	UIS.GamepadDisconnected:Connect(stop)
end
return Feedback
