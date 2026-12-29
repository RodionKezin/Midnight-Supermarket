-- No runtime dependency on this Studio-only API. Roblox currently disallows
-- writes in published sessions and Team Create. A missing capability must not
-- prevent the rest of the game from starting.
local PCM = require(script.Parent.PCM)
local Mixer = require(script.Parent.Mixer)
local Run = game:GetService("RunService")
local Monitor = {}
local function connect(parent)
	local writer = Instance.new("AudioStreamWriter")
	writer.Parent = parent
	writer.Layout = Enum.AudioChannelLayout.Mono
	writer.WindowSize = Enum.AudioWindowSize.Large
	local device = Instance.new("AudioDeviceOutput")
	device.Parent = parent
	local wire = Instance.new("Wire")
	wire.SourceInstance = writer
	wire.TargetInstance = device
	wire.Parent = parent
	assert(writer.SampleRate == PCM.rate, "Unexpected audio rate")
	return writer
end
function Monitor.start(app, folder, assets)
	if not Run:IsStudio() then
		return nil
	end
	local group = Instance.new("Folder")
	group.Name = "Studio monitor"
	group.Parent = folder
	local ok, writer = pcall(connect, group)
	if not ok then
		group:Destroy()
		return nil
	end
	local mixer = Mixer.new()
	local connection
	local prior, accepted, unchanged = 0, 0, 0
	local active = true
	local function pump(dt)
		local available = writer:Space()
		if available <= prior - accepted then
			unchanged += dt
		else
			unchanged = 0
		end
		assert(unchanged < 4, "Audio stream is not being consumed")
		-- Cap a single update even after a long stall. Keep input latency bounded.
		local frames = math.min(available, math.clamp(math.ceil(dt * PCM.rate + 48), 256, 3072))
		prior, accepted = available, 0
		if frames > 0 then
			accepted = writer:Write({ mixer:render(frames) })
		end
	end
	local function stop()
		if not active then
			return
		end
		active = false
		if connection then
			connection:Disconnect()
		end
		group:Destroy()
		table.clear(mixer.bank)
		table.clear(mixer.shots)
		table.clear(mixer.loops)
		app.audioStatus =
			"Локальный вывод Studio недоступен. Проверьте импорт WAV."
	end
	connection = Run.Heartbeat:Connect(function(dt)
		if not folder.Parent or not pcall(pump, dt) then
			stop()
		end
	end)
	task.spawn(function()
		local function pause()
			task.wait()
		end
		for _, key in PCM.order do
			if not active then
				return
			end
			if assets[key] then
				continue
			end
			local success, data = pcall(PCM.render, key, pause)
			if not success then
				stop()
				return
			end
			if active then
				mixer:load(key, data, PCM.spec[key][4])
			end
		end
	end)
	return mixer
end
return Monitor
