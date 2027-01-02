-- One race owns every cached model. Driver-specific paint and rigs never cross seats.
local Morph = require(script.Parent.Morph)
local Cache = {}

function Cache.new(quality)
	return { own = {}, rivals = {}, nextForm = 2, nextAt = 0, limit = if quality == 1 then 1 else 3 }
end
local function create(r, index, form, cf)
	local own = index == r.index
	local rig = Morph.create(nil, r.cars[index].entry, cf, form, own, nil, r.quality)
	rig.index = index
	return rig
end
function Cache.warm(r, dt)
	local bank = r.bank
	local car = r.cars[r.index]
	if not car or r.now > -0.4 or r.spec.noForms or bank.nextForm > (car.entry.formLimit or 1) then
		return
	end
	bank.nextAt -= dt
	if bank.nextAt > 0 then
		return
	end
	local form = bank.nextForm
	bank.nextAt = 0.32
	bank.nextForm += 1
	if car.form ~= form and not bank.own[form] then
		bank.own[form] = create(r, r.index, form, CFrame.new())
	end
end
local function park(bank, old, own)
	old.model.Parent = nil
	old.last = nil
	if old.effects then
		for _, trail in old.effects.straps do
			trail.Enabled = false
		end
		old.effects.stars.Enabled = false
	end
	if own then
		bank.own[old.form] = old
	else
		table.insert(bank.rivals, old)
		if #bank.rivals > bank.limit then
			table.remove(bank.rivals, 1).model:Destroy()
		end
	end
end
function Cache.select(r, index, form, cf)
	local old = r.rigs[index]
	if old and old.form == form then
		return old
	end
	local bank = r.bank
	local nextRig
	if index == r.index then
		nextRig = bank.own[form]
		bank.own[form] = nil
	else
		for i, rig in bank.rivals do
			if index == rig.index and form == rig.form then
				nextRig = table.remove(bank.rivals, i)
				break
			end
		end
	end
	if old then
		park(bank, old, index == r.index)
	end
	nextRig = nextRig or create(r, index, form, cf)
	nextRig.model.Parent = r.model
	r.rigs[index] = nextRig
	return nextRig
end
function Cache.clear(r)
	for _, pool in { r.rigs, r.bank.own, r.bank.rivals } do
		for _, rig in pool do
			rig.model:Destroy()
		end
		table.clear(pool)
	end
end
return Cache
