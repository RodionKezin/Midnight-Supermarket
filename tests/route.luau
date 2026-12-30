-- Reuse the walkable set extracted from the generated level by world.luau.
-- A scripted solo worker follows an actual grid path at 8 studs/s. No physics
-- or player navigation is simulated beyond the collision and sight tests.
return function(place, reached, key, visible)
	local server = place.game.ServerScriptService.Server
	local shared = place.game.ReplicatedStorage.Shared
	local Session = place.import(server.Session)
	local Access = place.import(server.Access)
	local Focus = place.import(shared.Focus)
	local Store = place.import(shared.Store)
	local V = place.r.Vector3.new
	local x, z = 9, -32
	local r = Session.new(777, 0)
	assert(r:join("a"))
	local time, distance = 0, 0
	local token = {}
	local function head()
		return V(x, 4.8, z)
	end
	local function advance(duration)
		for _ = 1, math.ceil(duration * 8) do
			time += 0.125
			r:tick(time, { a = head() })
			table.clear(r.out)
		end
	end
	local function walk(id)
		local p = assert(Store.sites[id])
		local source = key(x, z)
		local open = { { x, z, source } }
		local index = 1
		local pred = { [source] = true }
		while index <= #open do
			local pos = open[index]
			index += 1
			local eye = V(pos[1], 4.8, pos[2])
			if Focus.inRange(eye, p) and visible(eye, p) then
				local path = {}
				local ptr = pos
				while ptr[3] ~= source do
					table.insert(path, ptr)
					ptr = pred[ptr[3]]
				end
				for i = #path, 1, -1 do
					x, z = path[i][1], path[i][2]
					distance += 1
					advance(0.125)
				end
				advance(1.5)
				return
			end
			for _, dir in { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } } do
				local xx, zz = pos[1] + dir[1], pos[2] + dir[2]
				local k = key(xx, zz)
				if reached[k] and not pred[k] then
					pred[k] = pos
					table.insert(open, { xx, zz, k })
				end
			end
		end
		error("unreachable during shift " .. id)
	end
	local function interact(keyName, verb, arg)
		advance(0.875)
		local action = verb or "use"
		assert(Access.accept(token, time, action, keyName, arg or "", 1))
		local ok, why = r:act("a", action, keyName, arg or "", time, head(), visible)
		assert(ok, ("t=%.1f: %s %s failed (%s)"):format(time, action, keyName, why or "no reason"))
	end
	local function waitUntil(condition, deadline)
		while not condition() and time < deadline do
			advance(0.375)
		end
		assert(condition(), "deadline " .. deadline)
	end
	local s = r.s
	local w = r.staff.a
	advance(4)
	walk("punch")
	interact("punch")
	walk("till1")
	waitUntil(function()
		return s.customers[1] and s.customers[1].mode == "till"
	end, 48)
	interact("till1")
	interact("till1", "scan", w.till)
	interact("till1", "scan", w.till)
	interact("till1", "cash", w.till)
	advance(3)
	walk("stub")
	interact("stub")
	local first = time
	assert(s.clues.stub and first < 60, "missed the opening minute")
	walk("stock")
	interact("stock")
	interact("stock", "take", "1")
	walk("shelf1")
	interact("shelf1")
	assert(s.stock[1] == 3 and not w.carry)
	walk("archive")
	interact("archive")
	waitUntil(function()
		return s.power
	end, 242)
	walk("breaker")
	interact("breaker")
	for _ = 1, 3 do
		interact("breaker", "switch", tostring(s.power.order[s.power.step]))
	end
	assert(s.fixed)
	waitUntil(function()
		return s.trace
	end, 350)
	walk("cctv")
	interact("cctv")
	interact("cctv", "watch", "4")
	advance(2)
	interact("cctv", "record")
	interact("tape", "evidence", "keep")
	walk("beacon")
	interact("beacon")
	waitUntil(function()
		return s.phase == "closing"
	end, 470)
	interact("ride", "vote")
	advance(26)
	assert(s.phase == "result" and s.outcome == "ride")
	print(
		string.format(
			"OK · scripted solo path · %d steps · transfer at %.1fs · stock, lights, tape, beacon, vote",
			distance,
			first
		)
	)
end
