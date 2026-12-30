-- Requires the simulated TweenService and BulkMoveTo installed by runtime.
return function(place)
	local game = place.game
	local client = game.StarterPlayer.StarterPlayerScripts.Client
	local server = game.ServerScriptService.Server
	local Session = place.import(server.Session)
	local Mystery = place.import(server.Mystery)
	local Story = place.import(game.ReplicatedStorage.Shared.Story)
	local Scene = place.import(client.Scene)
	local Finale = place.import(client.Finale)
	local map = game.Workspace.BirchFalls
	local r = Session.new(108, 0)
	r:join("solo")
	r:open(0)
	local app = { state = r.s, me = r.staff.solo, options = { low = false, motion = true }, mode = "play" }
	local scene = Scene.new(app, map)
	local p = scene.props
	scene:sync(r.s)
	scene:step(1, 0.2)
	local normal = p.Notice.Print.Lettering.Text
	local hand = p.Minute.CFrame
	local checked = 0
	local t = 2
	for _, key in { "cold", "notice", "minute", "ring", "open", "blank", "fare", "tape" } do
		Mystery.event(r, key, t)
		scene:sync(r.s)
		scene:step(t + 0.1, 0.1)
		if key == "cold" then
			assert(p.Degrees.Print.Lettering.Text == "11.89" and #p.labels > 0 and p.labels[1].Text == "HOME")
		elseif key == "notice" then
			assert(p.Notice.Print.Lettering.Text ~= normal)
		elseif key == "minute" then
			assert(p.Minute.CFrame ~= hand)
		elseif key == "ring" then
			assert(next(p.phone))
			local hasMoved = false
			for i = 1, 38 do
				scene:step(t + i / 10, 0.1)
				for part, cf in p.phone do
					if cf ~= part.CFrame then
						hasMoved = true
					end
				end
			end
			assert(hasMoved)
		elseif key == "open" then
			assert(r.s.back)
		elseif key == "blank" then
			assert(p.PhotoFace.Transparency == 1)
		elseif key == "fare" then
			assert(p.Fare.Print.Enabled)
		elseif key == "tape" then
			assert(not scene.echo)
			app.me.feed = 4
			scene:sync(r.s)
			scene:step(t + 0.3, 0.1)
			assert(scene.echo and scene.sign.Print.Enabled)
			app.me.feed = 2
			scene:sync(r.s)
			assert(not scene.echo)
			app.me.feed = nil
		end
		t = r.s.incident.expires + 1
		Mystery.update(r, t, 0)
		scene:sync(r.s)
		scene:step(t, 0.1)
		assert(not r.s.incident and not r.s.back)
		assert(
			p.PhotoFace.Transparency == 0
				and not p.Fare.Print.Enabled
				and p.Notice.Print.Lettering.Text == normal
		)
		assert(p.Degrees.Print.Lettering.Text == "38 F" and p.labels[1].Text == "FIZZ")
		for part, cf in p.phone do
			assert(part.CFrame == cf)
		end
		checked += 1
	end
	assert(checked == r.s.missed)
	local count = #scene.fx:GetDescendants()
	local endings = 0
	for choice in Story.outcomes do
		local state = Session.new(381, t).s
		state.phase, state.lastScene, state.outcome = "departure", t, choice
		app.state = state
		scene:sync(state)
		for i = 0, 55 do
			local now = t + i * 0.25
			scene:step(now, 0.25)
			for _, portrait in { true, false } do
				local frame, fov = Finale.shot(state, now, true, portrait)
				assert(frame.Position.Magnitude < 120 and fov >= 40 and fov < 100)
			end
		end
		assert(scene.final)
		state.phase = "result"
		scene:sync(state)
		scene:step(t + 15, 0.1)
		assert(not scene.final and #scene.fx:GetDescendants() == count)
		assert(p.PunchTime.Print.Lettering.Text == "23:47")
		endings += 1
	end
	assert(endings == 4)
	scene.fx:Destroy()
	print("OK · eight prop changes and reset, four final sequences, both camera orientations")
end
