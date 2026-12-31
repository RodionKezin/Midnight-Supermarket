-- Session leases are exchanged through a single atomic UpdateAsync per operation.
local Rules = require(game:GetService("ReplicatedStorage").Z.Config.Rules)
local Data = require(script.Parent.Profile)
local Store = {}
Store.__index = Store

function Store.memory()
	local db = {}
	return {
		UpdateAsync = function(_, key, transform)
			local result = transform(Data.copy(db[key]))
			if result ~= nil then
				db[key] = Data.copy(result)
			end
			return result
		end,
	}
end

function Store.new(adapter, now, pause, hasBudget)
	return setmetatable({ adapter = adapter, now = now, pause = pause, budget = hasBudget }, Store)
end

function Store:update(key, change)
	local reason = "unavailable"
	for attempt = 1, 4 do
		local measured, enough = true, true
		if self.budget then
			measured, enough = pcall(self.budget)
		end
		if measured and enough then
			local cancelled
			local ok, result = pcall(function()
				return self.adapter:UpdateAsync(key, function(record)
					local nextRecord
					nextRecord, cancelled = change(record, self.now())
					return nextRecord
				end)
			end)
			if ok then
				if result then
					return result
				end
				return nil, cancelled or "refused"
			end
			reason = "offline"
		else
			reason = "budget"
		end
		if attempt < 4 then
			self.pause(2 ^ (attempt - 1))
		end
	end
	return nil, reason
end

function Store:open(key, token)
	local record, err = self:update(key, function(old, now)
		if old ~= nil then
			if
				type(old) ~= "table"
				or type(old.data) ~= "table"
				or type(old.untilTime) ~= "number"
				or type(old.owner) ~= "string"
			then
				return nil, "corrupt"
			end
			if old.owner ~= token and old.untilTime > now then
				return nil, "locked"
			end
		end
		local ok, profile = pcall(Data.read, if old then old.data else nil)
		if not ok then
			return nil, "corrupt"
		end
		return { owner = token, untilTime = now + Rules.Lease, data = profile }
	end)
	if not record then
		return nil, err
	end
	return {
		key = key,
		token = token,
		profile = Data.copy(record.data),
		untilTime = record.untilTime,
		writing = false,
		closed = false,
	}
end

function Store:write(session, release)
	if session.closed or session.writing then
		return false, "busy"
	end
	session.writing = true
	local snapshot = Data.copy(session.profile)
	if not pcall(Data.validate, snapshot) then
		session.writing = false
		return false, "invalid"
	end
	local record, err = self:update(session.key, function(old, now)
		if not old or old.owner ~= session.token then
			-- A commit can succeed even if its response was lost.
			if release and old and old.released == session.token then
				return old
			end
			return nil, "lost"
		end
		return {
			owner = if release then "" else session.token,
			untilTime = if release then 0 else now + Rules.Lease,
			released = if release then session.token else nil,
			data = snapshot,
		}
	end)
	session.writing = false
	if record then
		session.closed, session.untilTime = release, record.untilTime
		return true, nil, snapshot
	end
	return false, err
end
return Store
