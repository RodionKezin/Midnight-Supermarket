local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Rules = require(game:GetService("ReplicatedStorage").Z.Config.Rules)
local Store = require(script.Parent.Store)
local Analytics = require(script.Parent.Analytics)
local Guard = require(script.Parent.Guard)

local Sessions = {}
function Sessions.run(app)
	local mock = RunService:IsStudio() and Rules.StudioMemory
	local adapter = if mock then Store.memory() else DataStoreService:GetDataStore(Rules.Store)
	local store = Store.new(adapter, os.time, task.wait, function()
		return mock or DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync) > 0
	end)
	local active, loading, closing, pending = app.players, {}, false, 0
	local function flush(user)
		while user.slot.writing do
			task.wait()
		end
		local ok, reason, stored = store:write(user.slot, true)
		if ok and app.saved and user.id then
			local published = pcall(app.saved, user, stored)
			if not published then
				Analytics.hit("board", "write")
			end
		end
		if not ok then
			Analytics.hit("saveEnd", reason)
			warn("Project Z save failed", reason)
		end
	end
	local function remove(player)
		local user = active[player]
		if not user then
			return
		end
		pending += 1
		active[player] = nil
		local ok, reason = pcall(app.depart, user)
		if not ok then
			warn(reason)
		end
		flush(user)
		pending -= 1
	end
	local function add(player)
		if closing or active[player] or loading[player] or player.Parent ~= Players then
			return
		end
		loading[player] = true
		pending += 1
		local slot, reason = store:open("driver_" .. player.UserId, HttpService:GenerateGUID(false))
		loading[player] = nil
		if not slot then
			Analytics.hit("loadError", reason)
			player:Kick(
				if reason == "locked"
					then "Профиль ещё открыт. Повторите вход через минуту."
					else "Не удалось загрузить профиль. Данные не изменены. Попробуйте ещё раз."
			)
		elseif closing or player.Parent ~= Players then
			flush({ slot = slot })
		else
			local user = {
				player = player,
				slot = slot,
				p = slot.profile,
				id = player.UserId,
				state = "Menu",
				command = Guard.new(14),
				input = Guard.new(35),
				saveAt = os.time() + Rules.SaveEvery + math.random(0, 8),
				mock = mock,
				ready = false,
			}
			active[player] = user
			local ready, problem = pcall(app.arrive, user)
			if not ready then
				Analytics.hit("loadError", "spawn")
				warn("Project Z: player setup failed", problem)
				remove(player)
				if player.Parent == Players then
					player:Kick(
						"Не удалось открыть сессию. Подключись повторно."
					)
				end
			end
		end
		pending -= 1
	end
	local function save(user)
		if active[user.player] ~= user or user.slot.closed then
			return
		end
		local ok, reason, stored = store:write(user.slot, false)
		if ok and app.saved and user.id then
			local published = pcall(app.saved, user, stored)
			if not published then
				Analytics.hit("board", "write")
			end
		end
		if ok or active[user.player] ~= user then
			return
		end
		Analytics.hit("saveRetry", reason)
		if reason == "lost" or reason == "invalid" or os.time() + 20 >= user.slot.untilTime then
			user.player:Kick(
				"Сеанс сохранения прерван. Подключитесь повторно."
			)
		else
			user.saveAt = os.time() + 12
		end
	end
	Players.PlayerRemoving:Connect(remove)
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		task.spawn(add, player)
	end
	task.spawn(function()
		while not closing do
			task.wait(3)
			if closing then
				break
			end
			for _, user in active do
				if os.time() >= user.saveAt and not user.slot.writing then
					user.saveAt = os.time() + Rules.SaveEvery
					task.spawn(save, user)
				end
			end
		end
	end)
	game:BindToClose(function()
		closing = true
		local batch = table.clone(active)
		for player in batch do
			task.spawn(remove, player)
		end
		local deadline = os.clock() + 27
		while (pending > 0 or next(active)) and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end
return Sessions
