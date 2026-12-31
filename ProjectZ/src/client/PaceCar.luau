local Z = game:GetService("ReplicatedStorage").Z
local Ghost = require(Z.Shared.Ghost)
local Track = require(Z.Shared.Track)
local G = require(Z.Shared.Geometry)
local Morph = require(script.Parent.Morph)
local Vehicle = require(Z.Shared.Vehicle)
local PaceCar = {}
local C, A = CFrame.new, CFrame.Angles
function PaceCar.attach(r, record)
	if r.spec.mode ~= "Time" or not Ghost.valid(r.spec.course, record, record.ms) then
		return
	end
	local entry = { id = 0, car = record.car, beast = record.beast, look = {} }
	r.pace = { record = record, car = Vehicle.create(entry, 1) }
end
function PaceCar.draw(r)
	local g = r.pace
	if not g then
		return
	end
	local current = Ghost.at(g.record, r.now)
	local car = r.cars[1]
	local overlap = current and math.abs(car.s - current.s) < 6 and math.abs(car.x - current.x) < 5
	if not current or current.fall or overlap or math.abs(car.s - current.s) > 260 then
		if g.actor then
			g.actor.model.Parent = nil
		end
		return
	end
	local cf = C(r.circuit.origin)
		* Track.frame(r.track, current.s, current.x, current.h + 0.14, current.branch)
		* A(0, -current.yaw, 0)
	local k = g.car
	if not g.actor or k.form ~= current.form then
		if g.actor then
			g.actor.model:Destroy()
		end
		g.actor = Morph.create(r.model, k.entry, cf, current.form, false)
		for _, piece in g.actor.model:GetDescendants() do
			if piece:IsA("BasePart") and piece.Transparency < 0.91 then
				piece.Transparency = 0.58
				piece.CastShadow = false
				piece.Color = G.color("75DFFF")
				piece.Material = Enum.Material.SmoothPlastic
			end
		end
	end
	local actor = g.actor
	actor.model.Parent = r.model
	k.s, k.x, k.form, k.h, k.yaw = current.s, current.x, current.form, current.h, current.yaw
	k.boost = if current.boost then 0.6 else 0
	k.v = math.clamp((current.s - (g.previous or current.s)) / math.max(0.0001, r.now - (g.last or 0)), 0, 155)
	g.previous, g.last = current.s, r.now
	Morph.pose(actor, cf, k, r.now, true)
end
function PaceCar.clear(r)
	if r.pace and r.pace.actor then
		r.pace.actor.model:Destroy()
	end
end
return PaceCar
