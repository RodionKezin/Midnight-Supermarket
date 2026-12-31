--!strict
local Z = game:GetService("ReplicatedStorage").Z
local Rules = require(Z.Config.Rules)
local Types = require(Z.Shared.Types)
type Profile = Types.Profile
local Data = {}
local Ghost = require(Z.Shared.Ghost)
local Dev = require(Z.Shared.Development)
local Bestiary = require(Z.Config.Bestiary)
local Cars = require(Z.Config.Cars)
local Finish = require(Z.Config.Finish)

function Data.copy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = Data.copy(x)
	end
	return out
end

function Data.bond(): Types.Bond
	return { xp = 0, trust = 0, form = 1, mastery = { 0, 0, 0, 0 }, skills = {}, trial = false }
end

function Data.fresh(): Profile
	return {
		version = Rules.Schema,
		beast = "",
		car = "",
		beasts = {},
		cars = {},
		xp = 0,
		wallet = { coins = 250, tokens = 0, parts = 0, crystals = 0, seals = 0 },
		achievements = {},
		stats = {},
		records = {},
		ghosts = {},
		reputation = {},
		owned = {},
		look = {},
		story = { step = 1, flags = {}, puzzle = 0, progress = 0 },
		online = { rating = 1000, season = Rules.Season, best = 1000, races = 0, wins = 0 },
		settings = table.clone(Rules.Defaults),
		keys = table.clone(Rules.Bindings),
		title = "",
		receipts = {},
		lastMode = "Story",
	}
end

function Data.starter(p: Profile, id: string): boolean
	local starters: { [string]: string } = Rules.Starters
	local car = starters[id]
	if p.beast ~= "" or not car then
		return false
	end
	p.beast, p.car = id, car
	p.beasts[id], p.cars[car] = Data.bond(), 0
	return true
end

local ranges: { [string]: { number } } = {
	music = { 0, 10 },
	sound = { 0, 10 },
	quality = { 1, 3 },
	sensitivity = { 5, 20 },
	buttons = { 8, 14 },
}
function Data.setting(p: Profile, key: string, value: any): boolean
	local defaults: { [string]: any } = Rules.Defaults
	if defaults[key] == nil or type(defaults[key]) ~= type(value) then
		return false
	end
	local bounds = ranges[key]
	if bounds and not (value % 1 == 0 and value >= bounds[1] and value <= bounds[2]) then
		return false
	end
	p.settings[key] = value
	return true
end
function Data.bind(p: Profile, action: string, key: string): boolean
	if not p.keys[action] or not (string.match(key, "^[A-Z]$") or key == "LeftShift" or key == "Space") then
		return false
	end
	for other, name in p.keys do
		if name == key then
			p.keys[other] = p.keys[action]
		end
	end
	p.keys[action] = key
	return true
end

local function check(template: any, value: any)
	assert(type(value) == type(template), "Invalid profile field")
	if type(value) == "table" then
		for k, x in template do
			check(x, value[k])
		end
	elseif type(value) == "number" then
		assert(value >= 0 and value <= 1e12 and value % 1 == 0, "Invalid counter")
	elseif type(value) == "string" then
		assert(#value <= 128, "Bad identifier")
	end
end
local function map(t: any, exemplar: any)
	local n = 0
	for key, v in t do
		n += 1
		assert(type(key) == "string" and #key <= 64 and n <= 2048, "Invalid inventory")
		check(exemplar, v)
	end
end
function Data.validate(p: any)
	check(Data.fresh(), p)
	assert(p.version == Rules.Schema and (p.lastMode == "Story" or p.lastMode == "Online"))
	assert(p.story.step >= 1 and p.story.step <= 4096)
	for _, t in { p.wallet, p.reputation, p.stats, p.records, p.cars } do
		map(t, 0)
	end
	for _, t in { p.owned, p.achievements, p.story.flags } do
		map(t, false)
	end
	for id, record in p.ghosts do
		assert(Ghost.valid(id, record, p.records[id]), "Invalid ghost")
	end
	map(p.look, "")
	map(p.beasts, Data.bond())
	for key, id in p.look do
		local item = Finish.byId[id]
		assert(item and item.slot == key and p.owned[id], "Invalid equipment")
	end
	for id in p.cars do
		assert((Cars :: any)[id] and (p.stats["motor_" .. id] or 0) <= 3, "Invalid tune")
	end
	for id, b in p.beasts do
		assert(Bestiary.byId[id] and #b.mastery == 4, "Invalid companion")
		assert(b.form >= 1 and b.form <= 4 and (b.form < 4 or b.trial))
		map(b.skills, 0)
		local spent = 0
		for name, level in b.skills do
			local spec = Dev.skills[name]
			assert(spec and level > 0 and level <= 2 and (not spec[4] or b.skills[spec[4]]), "Invalid skill")
			spent += level
		end
		assert(spent <= math.min(6, Dev.level(b.xp) - 1), "Invalid skill points")
	end
	if p.beast == "" then
		assert(p.car == "" and next(p.beasts) == nil)
	else
		assert(p.beasts[p.beast] and p.cars[p.car] ~= nil, "Missing equipment")
	end
	for k, v in p.settings do
		assert(Data.setting(p, k, v))
	end
	local seen = {}
	for k, v in p.keys do
		assert(Rules.Bindings[k] and not seen[v] and Data.bind(p, k, v))
		seen[v] = true
	end
	assert(#p.receipts <= 64)
	for i, token in p.receipts do
		assert(type(i) == "number" and i >= 1 and i <= 64)
		check("", token)
	end
end

function Data.read(raw: any): Profile
	if raw == nil then
		return Data.fresh()
	end
	assert(type(raw) == "table", "Unreadable profile")
	local p = Data.copy(raw)
	if p.version == 1 then
		-- v1 kept a single companion, account XP and coin balance.
		local migrated = Data.fresh()
		assert(type(p.starter) == "string" and (p.starter == "" or Data.starter(migrated, p.starter)))
		migrated.wallet.coins, migrated.xp = p.coins, p.xp
		p = migrated
	elseif p.version == 2 then
		p.version, p.ghosts = 3, {}
	end
	if p.version == 3 and type(p.settings) == "table" and p.settings.rumble == nil then
		p.settings.rumble = Rules.Defaults.rumble
	end
	Data.validate(p)
	if p.online.season < Rules.Season then
		p.online = Data.fresh().online
	end
	return p
end

-- Only the UI-facing state travels to the owning client.
function Data.view(p: Profile): any
	local view: any = table.clone(p)
	view.receipts = nil
	view.ghosts = nil
	return view
end
return Data
