local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local Shared = game.ReplicatedStorage.Shared
local Store = require(Shared.Store)
local Story = require(Shared.Story)
local PCM = require(script.PCM)
local Monitor = require(script.Monitor)
local Assets = require(script.Assets)
local Sound = {}
Sound.__index = Sound
local V = Vector3.new

local function emitter(parent, key, id)
	local part = Instance.new("Sound")
	part.Name = key
	part.Volume = 0
	part.Looped = PCM.spec[key][4] == true
	part.SoundId = "rbxassetid://" .. tostring(id)
	part.Parent = parent
	if part.Looped then
		part:Play()
	end
	return part
end
function Sound.new(app, map)
	local folder = Instance.new("Folder")
	folder.Name = "BirchFallsMix"
	folder.Parent = SoundService
	local self = setmetatable(
		{ app = app, folder = folder, native = {}, levels = {}, time = 0, stepTime = 0, played = {} },
		Sound
	)
	local count = 0
	for _, key in PCM.order do
		local id = Assets[key]
		if type(id) == "number" and id > 0 and id % 1 == 0 then
			local voices = {}
			local size = if PCM.spec[key][4] then 1 else 2
			for i = 1, size do
				voices[i] = emitter(folder, key, id)
			end
			self.native[key] = voices
			count += 1
		end
	end
	if count < #PCM.order then
		self.monitor = Monitor.start(app, folder, self.native)
	end
	app.audioStatus = if self.monitor
		then "Локальное прослушивание Studio. Для публикации нужны ID."
		elseif
			count == 0
		then "Нет аудио Roblox. Доступны звуковые подсказки."
		else "Подключены файлы Roblox   " .. count .. " из " .. #PCM.order
	self.front = map:FindFirstChild("Door1", true)
	self.rear = map:FindFirstChild("StockDoor", true)
	return self
end
local function attenuation(pos, from)
	if not from then
		return 1
	end
	local distance = (from - pos).Magnitude
	local far = math.clamp(1 - distance / 45, 0, 1)
	local source = Store.zone(from.X, from.Z)
	local listener = Store.zone(pos.X, pos.Z)
	if
		listener ~= source and (listener == "outside" or source == "outside" or pos.Z < -16 or from.Z < -16)
	then
		far *= 0.46
	end
	return far * far
end
function Sound:play(key, pos, caption)
	local spec = PCM.spec[key]
	local now = workspace:GetServerTimeNow()
	local range = attenuation(workspace.CurrentCamera.CFrame.Position, pos)
	if range < 0.018 or now - (self.played[key] or -1) < 0.1 then
		return
	end
	self.played[key] = now
	local gain = spec[3] * range * self.app.options[spec[2]] * 0.1
	if caption and self.app.options.captions then
		self.app.effect = { text = caption, untilTime = now + 1.95 }
	end
	local voices = self.native[key]
	if voices then
		local voice = table.remove(voices, 1)
		voice.Volume = gain
		voice:Play()
		table.insert(voices, voice)
	elseif self.monitor then
		self.monitor:play(key, gain)
	end
end
function Sound:line(data)
	if data.tone == "radio" then
		self:play("dispatch")
	elseif data.tone == "bell" then
		self:play("chime")
	elseif data.tone == "box" then
		self:play("parcel")
	elseif data.tone == "wheels" then
		self:play("cart")
	elseif data.tone == "tape" then
		self:play("vhs")
	end
end

function Sound:sync(prev, s, old, w)
	if not prev or s.start ~= prev.start then
		self.played = {}
		self.app.effect = nil
		self.brake = false
		return
	end
	if s.phase == "result" then
		return
	end
	if prev.phase == "intro" and s.phase == "work" then
		self:play("punch", V(10, 4, -39), "Щёлкнул табель")
	end
	if (not s.power) ~= not prev.power then
		self:play("relay", nil, "Реле в щите")
	end
	if s.power and prev.power and s.power.step ~= prev.power.step then
		self:play("punch", V(-32, 4, -38))
	end
	if prev.temp ~= s.temp and w then
		self:play("punch", V(-34, 4, 1))
	end
	if (old and old.feed) ~= w.feed or (prev.outcome ~= s.outcome and s.outcome == "seal") then
		self:play("vhs")
	end
	if old and old.carry and not w.carry then
		self:play(if old.carry == "mop" then "mop" elseif old.carry == "cart" then "cart" else "parcel")
	end
	for _, c in s.customers do
		if c.lane and c.scanned > 0 then
			for _, before in prev.customers do
				if c.id == before.id and c.scanned > before.scanned then
					self:play("scan", V(Store.counters[c.lane], 3, 16))
				end
			end
		end
	end
	for i, slip in s.receipts do
		local earlier = prev.receipts[i]
		if slip and (not earlier or slip.number ~= earlier.number) then
			self:play("receipt", V(Store.counters[i] + 3.8, 4, 17), "Шорох бумаги")
		end
	end
	if s.incident and not prev.incident then
		local k = s.incident.key
		if k == "minute" then
			self:play("punch", V(-18, 7, -15), "Неровно тикают часы")
		elseif k == "tape" then
			self:play("vhs", V(32, 4, -36), "Магнитофон перематывает ленту")
		elseif k == "cold" then
			self:play("relay", V(-34, 4, 1), "Щелчок у холодильников")
		end
	end
end
function Sound:step(now, dt)
	self.time += dt
	if self.time < 0.055 then
		return
	end
	local elapsed = self.time
	self.time = 0
	local app = self.app
	local s = app.state
	if s and s.phase == "result" then
		s = nil
	end
	local pos = workspace.CurrentCamera.CFrame.Position
	local zone = Store.zone(pos.X, pos.Z)
	local out = zone == "outside"
	local power = s and s.power
	local rain = if s then Story.weather[s.weather].rain else 1.13
	local age = if s and s.lastScene then now - s.lastScene else 0
	local hush = if s and s.outcome
		then (if age < 2 then 0.04 else 0.38)
		elseif app.mode == "video" then 0.28
		else 1
	local function level(key, target)
		local value = self.levels[key] or 0
		local goal = target * PCM.spec[key][3] * hush * app.options.ambience * 0.1
		value += (goal - value) * (1 - math.exp(-2.4 * elapsed))
		self.levels[key] = value
		if self.native[key] then
			self.native[key][1].Volume = value
		elseif self.monitor then
			self.monitor:volume(key, value)
		end
	end
	local glass = math.clamp((pos.Z - 10) / 16, 0, 1)
	level("rain", rain * (if out then 1 elseif zone == "front" then 0.28 + glass * 0.31 else 0.13))
	level("wind", if out then 0.95 else 0.08)
	level("road", if out then math.clamp((pos.Z + 20) / 70, 0.17, 1) else 0.05 + glass * 0.22)
	local fridge = math.clamp(1 - (V(-34, 4, 0) - pos).Magnitude / 35, 0, 1)
	level("chiller", if power or out then 0 else fridge)
	level("vents", if power or out then 0 elseif pos.Z < -16 then 0.94 else 0.43)
	local front, rear = self.front:GetAttribute("Open"), self.rear:GetAttribute("Open")
	if self.open ~= nil and front ~= self.open then
		self:play("door", V(5, 4, 26), "Шорох входных дверей")
	end
	if self.back ~= nil and rear ~= self.back then
		self:play("door", V(1, 4, -40), "Дверь приёмки")
	end
	self.open, self.back = front, rear
	if s and s.incident and s.incident.key == "ring" and now - (self.played.phone or 0) > 3.77 then
		self:play("phone", V(-31, 4, 24), "Звонит телефон у окна")
	end
	if s and s.outcome and age > 0.31 and not self.brake then
		self.brake = true
		self:play(({ ride = "bus", copy = "receipt", loop = "punch", seal = "relay" })[s.outcome])
	end
	local char = Players.LocalPlayer.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if
		app.mode == "play"
		and h
		and h.FloorMaterial ~= Enum.Material.Air
		and h.MoveDirection.Magnitude > 0.15
	then
		self.stepTime += elapsed
		if self.stepTime > 0.418 then
			self.stepTime %= 0.418
			self:play("step")
			if app.me.carry == "cart" and now - (self.played.cart or 0) > 1 then
				self:play("cart")
			end
		end
	else
		self.stepTime = 0
	end
end
return Sound
