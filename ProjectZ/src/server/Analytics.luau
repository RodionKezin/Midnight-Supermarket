-- Session-local aggregate counters. Only internal identifiers are accepted.
local Analytics = {}
local counts = {}
function Analytics.hit(name, label)
	local key = name .. "/" .. (label or "all")
	counts[key] = (counts[key] or 0) + 1
end
function Analytics.read()
	return table.clone(counts)
end
return Analytics
