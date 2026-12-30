-- One route per sound. Imported audio supersedes the local synth only after
-- Roblox actually loads the file. The house instrument never needs a cloud ID.
local House = require(script.Parent.House)
local PCM = require(script.Parent.PCM)
local Monitor = require(script.Parent.Monitor)
local Assets = require(script.Parent.Assets)

local Output = {}
Output.__index = Output

local function voices(parent, key, id)
	local bank = {}
	local looped = PCM.spec[key][4] == true
	for i = 1, (if looped then 1 else 2) do
		local s = Instance.new("Sound")
		s.Name = key
		s.Volume = 0
		s.Looped = looped
		s.SoundId = "rbxassetid://" .. tostring(id)
		s.Parent = parent
		if looped then
			s:Play()
		end
		bank[i] = s
	end
	return bank
end

function Output.new(app)
	local folder = Instance.new("Folder")
	folder.Name = "BirchFallsMix"
	folder.Parent = game:GetService("SoundService")
	local self = setmetatable({
		app = app,
		house = House.new(folder),
		files = {},
		last = {},
	}, Output)
	local count = 0
	for _, key in PCM.order do
		local id = Assets[key]
		if type(id) == "number" and id > 0 and id % 1 == 0 then
			self.files[key] = voices(folder, key, id)
			count += 1
		end
	end
	if count < #PCM.order then
		self.studio = Monitor.start(folder, self.files)
	end
	return self
end

function Output:route(key)
	if not self.app.options.basic then
		local files = self.files[key]
		if files and files[1].IsLoaded then
			return "files"
		end
		local mixer = self.studio
		if mixer and mixer.ready and mixer.bank[key] then
			if key == "overnight" and mixer.printed and mixer.printed * 4 < buffer.len(mixer.bank[key]) then
				local at = if self.last[key] == "studio"
					then mixer.loops[key].index / 4
					else self.house.clock * PCM.rate
				-- Rejoin only with headroom. If synthesis falls behind, the built-in
				-- instrument plays the same bars until more audio is available.
				local lead = if self.last[key] == "studio" then 0.3 else 1.25
				if mixer.printed < at + lead * PCM.rate then
					return "house"
				end
			end
			return "studio"
		end
	end
	return "house"
end

function Output:play(key, gain)
	if gain <= 0 then
		return
	end
	local route = self:route(key)
	if route == "files" then
		local pool = self.files[key]
		local voice = table.remove(pool, 1)
		voice.Volume = gain
		voice:Play()
		table.insert(pool, voice)
	elseif route == "studio" then
		self.studio:play(key, gain)
	else
		self.house:play(key, gain)
	end
end

function Output:volume(key, value)
	local route = self:route(key)
	local mixer = self.studio
	local files = self.files[key]
	if files then
		files[1].Volume = if route == "files" then value else 0
	end
	if mixer then
		local channel = mixer.loops[key]
		if key == "overnight" and channel and self.last[key] ~= route and route == "studio" then
			channel.index = math.floor(self.house.clock * PCM.rate) * 4 % buffer.len(channel.buffer)
		end
		mixer:volume(key, if route == "studio" then value else 0)
	end
	self.house:volume(key, if route == "house" then value else 0)
	self.last[key] = route
end

function Output:step(dt)
	self.house:step(dt)
end

return Output
