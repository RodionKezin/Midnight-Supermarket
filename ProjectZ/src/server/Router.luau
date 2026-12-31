local Z = game:GetService("ReplicatedStorage").Z
local Rules = require(Z.Config.Rules)
local Protocol = require(Z.Shared.Protocol)
local Data = require(script.Parent.Profile)
local Guard = require(script.Parent.Guard)
local Router = {}

function Router.new(send)
	local app = { players = {}, handlers = {}, send = send }
	local actions = app.handlers
	function app.sync(u)
		if app.profileChanged then
			app.profileChanged(u)
		end
		send(u, "Sync", Data.view(u.p), u.state, u.mock)
	end
	function app.note(u, text)
		send(u, "Notice", text)
	end
	function app.state(u, state)
		local prev = u.state
		if prev == "Online" and state ~= prev and app.withdraw then
			app.withdraw(u, false)
		end
		u.state = state
		if app.onState then
			app.onState(u, prev, state)
		end
		app.sync(u)
	end
	function actions.Hello(u, version)
		if u.greetAt and os.clock() < u.greetAt then
			return
		end
		u.greetAt = os.clock() + 0.75
		if version ~= Rules.Protocol then
			app.note(u, "Обновите клиент игры")
			return
		end
		u.ready = true
		app.sync(u)
	end
	function actions.Setting(u, k, v)
		if Data.setting(u.p, k, v) then
			if k == "guests" and u.garage and u.garage.host == u then
				app.updateGarage(u.garage)
			end
			app.sync(u)
		end
	end
	function actions.Bind(u, k, v)
		if Data.bind(u.p, k, v) then
			app.sync(u)
		end
	end
	function actions.Mode(u, mode)
		if u.state ~= "Menu" and u.state ~= "Story" and u.state ~= "Online" then
			return
		end
		if mode == "Menu" then
			app.state(u, "Menu")
		elseif mode == "Story" or mode == "Online" then
			u.p.lastMode = mode
			app.state(u, if u.p.beast == "" then "Starter" else mode)
		end
	end
	function actions.Starter(u, id)
		if u.state == "Starter" and Data.starter(u.p, id) then
			app.state(u, u.p.lastMode)
		end
	end
	function app.command(player, seq, name, ...)
		local u = app.players[player]
		if not u or not Guard.accept(u.command, os.clock(), seq) or not Protocol.command(name, ...) then
			return
		end
		local act = actions[name]
		if act and (u.ready or name == "Hello") then
			act(u, ...)
		end
	end
	function app.input(player, seq, race, gas, steer, drift, ...)
		local u = app.players[player]
		if
			u
			and u.state == "Race"
			and app.control
			and Guard.accept(u.input, os.clock(), seq)
			and select("#", ...) == 0
			and Protocol.input(race, gas, steer, drift)
		then
			app.control(u, race, gas, steer, drift)
		end
	end
	return app
end
return Router
