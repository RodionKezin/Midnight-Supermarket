-- One server, multiple independent queues. No persistent state or yields during admission.
local Z = game:GetService("ReplicatedStorage").Z
local Rules = require(Z.Config.Rules)
local Modes = require(Z.Config.Modes)
local Courses = require(Z.Config.Courses)
local Match = {}
local function ballot(lobby)
	local votes, roster = {}, {}
	for _, u in lobby.users do
		votes[u.vote] = (votes[u.vote] or 0) + 1
		table.insert(roster, { name = u.player.DisplayName, beast = u.p.beast, slot = u.slotId })
	end
	local first = lobby.users[1].vote
	for _, c in Courses.list do
		if (votes[c.id] or 0) > votes[first] then
			first = c.id
		end
	end
	return first, votes, roster
end
local function fill(lobby)
	if lobby.mode.ranked or lobby.mode.private then
		return 0
	end
	local n = #lobby.users
	local count = math.max(n, lobby.mode.grid)
	if lobby.mode.id == "Teams" and count % 2 == 1 then
		count += 1
	end
	return count - n
end
function Match.install(app)
	local lobbies = {}
	local id, now = 0, 0
	local function withdraw(u, tell)
		local l = u.offer
		if not l then
			return
		end
		l.invited[u] = nil
		u.offer = nil
		if tell and app.players[u.player] == u then
			app.send(u, "InvitationClosed", l.id)
		end
	end
	app.withdraw = withdraw
	local function revokeAll(lobby)
		for peer in table.clone(lobby.invited) do
			withdraw(peer, true)
		end
	end
	local function notify(lobby)
		if #lobby.users == 0 then
			return
		end
		local course, votes, roster = ballot(lobby)
		local seconds = if lobby.close then math.max(0, math.ceil(lobby.close - now)) else -1
		local info = {
			mode = lobby.mode.id,
			id = lobby.id,
			roster = roster,
			votes = votes,
			winner = course,
			seconds = seconds,
			bots = fill(lobby),
			max = Rules.MaxDrivers,
			invitable = {},
		}
		if lobby.mode.private and not lobby.close and #lobby.users < Rules.MaxDrivers then
			for peer, expiry in lobby.invited do
				if now >= expiry or peer.state ~= "Online" or app.players[peer.player] ~= peer then
					withdraw(peer, true)
				end
			end
			for _, player in app.players do
				if
					player.state == "Online"
					and not player.room
					and not player.offer
					and now >= (player.invitedAt or 0)
				then
					table.insert(info.invitable, { slot = player.slotId, name = player.player.DisplayName })
				end
			end
		end
		table.sort(info.invitable, function(a, b)
			return a.slot < b.slot
		end)
		for i, player in lobby.users do
			app.send(player, "QueueInfo", info, player.vote, i == 1)
		end
		lobby.nextUpdate = now + 1
	end
	function app.dequeue(u, disconnect)
		withdraw(u, false)
		local lobby = u.lobby
		if not lobby then
			return
		end
		if lobby.users[1] == u then
			revokeAll(lobby)
		end
		local index = table.find(lobby.users, u)
		if index then
			table.remove(lobby.users, index)
		end
		u.lobby = nil
		if #lobby.users == 0 then
			lobbies[lobby.id] = nil
		elseif lobby.mode.ranked and #lobby.users < 2 then
			lobby.close = nil
		elseif lobby.mode.private then
			lobby.close = nil
		end
		if not disconnect then
			app.state(u, "Online")
		end
		notify(lobby)
	end
	local function enter(lobby, u, course)
		if u.room or u.lobby or u.state ~= "Online" or #lobby.users >= Rules.MaxDrivers then
			return
		end
		withdraw(u, false)
		u.lobby, u.vote = lobby, course
		table.insert(lobby.users, u)
		if #lobby.users >= Rules.MaxDrivers then
			revokeAll(lobby)
		end
		if not lobby.mode.private and not lobby.close and (#lobby.users >= 2 or not lobby.mode.ranked) then
			lobby.close = now + 12
		end
		app.state(u, "Queue")
		notify(lobby)
	end
	local function start(lobby)
		if (lobby.mode.ranked or lobby.mode.private) and #lobby.users < 2 then
			lobby.close = nil
			return
		end
		local course = ballot(lobby)
		lobbies[lobby.id] = nil
		local avg = 0
		for _, u in lobby.users do
			u.lobby = nil
			avg += u.p.online.rating
		end
		local room = app.start(lobby.users, {
			mode = lobby.mode.id,
			course = course,
			laps = lobby.mode.laps,
			league = true,
			bots = fill(lobby),
			level = math.clamp(0.77 + (avg / #lobby.users - 1000) / 2700, 0.68, 0.98),
			countdown = 6,
		})
		if not room then
			for _, u in lobby.users do
				if app.players[u.player] == u then
					app.state(u, "Online")
				end
			end
		end
	end
	local h = app.handlers
	function h.Queue(u, modeId, course)
		if u.state ~= "Online" or u.lobby or u.room or not Courses.byId[course] then
			return
		end
		local mode = Modes.byId[modeId]
		if not mode then
			return
		end
		if mode.solo then
			app.start({ u }, { mode = mode.id, course = course, laps = 1, bots = 0, league = true })
			return
		end
		local best, distance = nil, math.huge
		if not mode.private then
			for _, l in lobbies do
				if l.mode ~= mode or #l.users >= Rules.MaxDrivers then
					continue
				end
				local delta = math.abs(u.p.online.rating - l.users[1].p.online.rating)
				if delta < distance and (not mode.ranked or delta <= 165 + (now - l.open) * 9) then
					best, distance = l, delta
				end
			end
		end
		if not best then
			id += 1
			best = { id = id, mode = mode, users = {}, invited = {}, open = now, nextUpdate = now }
			lobbies[id] = best
		end
		enter(best, u, course)
	end
	function h.Vote(u, course)
		if u.state ~= "Queue" or not u.lobby or not Courses.byId[course] or u.vote == course then
			return
		end
		if now < (u.voteAt or 0) then
			return
		end
		u.vote, u.voteAt = course, now + 0.35
		notify(u.lobby)
	end
	function h.Ready(u)
		local l = u.lobby
		if l and l.mode.private and l.users[1] == u and not l.close and #l.users >= 2 then
			revokeAll(l)
			l.close = now + 3
			notify(l)
		end
	end
	function h.Invite(u, slot)
		local l = u.lobby
		if
			not l
			or not l.mode.private
			or l.users[1] ~= u
			or l.close
			or #l.users >= Rules.MaxDrivers
			or now < (u.inviteAt or 0)
		then
			return
		end
		for _, peer in app.players do
			if
				peer.slotId == slot
				and peer.state == "Online"
				and not peer.room
				and not peer.offer
				and now >= (peer.invitedAt or 0)
			then
				peer.offer = l
				l.invited[peer] = now + Rules.InviteSeconds
				u.inviteAt, peer.invitedAt = now + 1, now + 12
				app.send(peer, "Invitation", l.id, u.player.DisplayName)
				notify(l)
				return
			end
		end
	end
	function h.Decline(u, lobbyId)
		if u.offer and u.offer.id == lobbyId then
			withdraw(u, false)
		end
	end
	function h.Join(u, lobbyId)
		local l = lobbies[lobbyId]
		if not l or u.offer ~= l or not l.mode.private or not l.invited[u] then
			return
		end
		if u.state ~= "Online" or l.close or now >= l.invited[u] then
			withdraw(u, true)
			return
		end
		enter(l, u, l.users[1].vote)
	end
	function h.Rematch(u)
		local spec = u.lastSpec
		if u.state ~= "Results" or not spec or not spec.league or u.watched then
			return
		end
		app.state(u, "Online")
		h.Queue(u, spec.mode, spec.course)
	end
	function h.Board(u)
		if u.state ~= "Online" or now < (u.boardAt or 0) then
			return
		end
		u.boardAt = now + 1
		local rooms, peers = {}, {}
		for roomId, room in app.rooms do
			local w = room.world
			if w.spec.league and w.mode ~= "Private" then
				table.insert(rooms, { id = roomId, mode = w.mode, course = w.spec.course, drivers = #w.cars })
			end
		end
		for _, peer in app.players do
			if peer.ready and peer ~= u then
				table.insert(peers, {
					slot = peer.slotId,
					name = peer.player.DisplayName,
					state = peer.state,
					beast = peer.p.beast,
				})
			end
		end
		local top, scope, season = app.standings()
		app.send(u, "Board", { rooms = rooms, peers = peers, top = top, scope = scope, season = season })
	end
	function h.Profile(u, slot)
		if u.state ~= "Online" then
			return
		end
		for _, peer in app.players do
			if peer.slotId == slot and peer.ready and peer.p.beast ~= "" then
				local p = peer.p
				app.send(u, "Driver", {
					slot = slot,
					name = peer.player.DisplayName,
					beast = p.beast,
					car = p.car,
					xp = p.xp,
					rating = p.online.rating,
					wins = p.online.wins,
					title = p.title,
					canVisit = p.settings.guests and peer.garage ~= nil and peer.garage.host == peer,
				})
				return
			end
		end
	end
	function app.matchStep(dt)
		now += dt
		for _, l in lobbies do
			if l.close and now >= l.close then
				start(l)
			elseif now >= l.nextUpdate then
				-- Expand ranked pairs which originally fell outside the allowed band.
				if l.mode.ranked and #l.users == 1 then
					for _, other in lobbies do
						if l.id >= other.id or l.mode ~= other.mode or #other.users ~= 1 then
							continue
						end
						local peer = other.users[1]
						if
							math.abs(l.users[1].p.online.rating - peer.p.online.rating)
							< 165 + (now - l.open) * 9
						then
							lobbies[other.id] = nil
							peer.lobby = l
							table.insert(l.users, peer)
							l.close = now + 12
							break
						end
					end
				end
				notify(l)
			end
		end
	end
	app.lobbies = lobbies
end
return Match
