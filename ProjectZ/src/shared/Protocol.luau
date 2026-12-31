--!strict
-- Only short ASCII identifiers cross Command. No tables, target positions, amounts or results.
local Specs: { [string]: { string } } = {
	Hello = { "int" },
	Mode = { "id" },
	Starter = { "id" },
	Setting = { "id", "value" },
	Bind = { "id", "id" },
	Race = { "id", "id" },
	Leave = {},
	Drive = { "int", "id" },
	Return = {},
	Queue = { "id", "id" },
	Vote = { "id" },
	Watch = { "int" },
	Rematch = {},
	Board = {},
	Invite = { "int" },
	Decline = { "int" },
	Join = { "int" },
	Ready = {},
	Talk = { "id", "id" },
	Interact = { "id" },
	Travel = { "id" },
	Visit = { "int" },
	Garage = {},
	ExitGarage = {},
	Equip = { "id", "id" },
	Buy = { "id" },
	Skill = { "id" },
	Reset = {},
	Upgrade = {},
	Awaken = {},
	Title = { "id" },
	Profile = { "int" },
	Trial = {},
	Tutorial = {},
	Bond = {},
}
local Protocol = {}
function Protocol.integer(n: any): boolean
	return type(n) == "number" and n >= 0 and n < 2147483648 and n % 1 == 0
end
local function valid(kind: string, x: any): boolean
	if kind == "int" then
		return Protocol.integer(x)
	end
	if kind == "value" then
		return type(x) == "boolean" or Protocol.integer(x)
	end
	return type(x) == "string" and #x > 0 and #x <= 32 and string.match(x, "^[%w_]+$") ~= nil
end
function Protocol.command(action: any, ...: any): boolean
	if type(action) ~= "string" or #action > 20 then
		return false
	end
	local spec = Specs[action]
	if not spec or #spec ~= select("#", ...) then
		return false
	end
	for i, kind in spec do
		if not valid(kind, select(i, ...)) then
			return false
		end
	end
	return true
end
local function axis(n: any): boolean
	return type(n) == "number" and n >= -1 and n <= 1
end
function Protocol.input(race: any, gas: any, steer: any, drift: any): boolean
	return Protocol.integer(race) and axis(gas) and axis(steer) and type(drift) == "boolean"
end
return table.freeze(Protocol)
