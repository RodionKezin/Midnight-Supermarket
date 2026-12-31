-- The last eight seconds of accepted snapshots are local, including competitors.
-- Decoding for playback does not call Vehicle.step or send any inputs.
local Z = game:GetService("ReplicatedStorage").Z
local Wire = require(Z.Shared.Wire)
local K = require(script.Parent.Kit)
local Replay = {}
local slots = 82
function Replay.record(r, frame, packet)
	local buffer = r.capture
	if not buffer or frame.time <= r.last or frame.time < 0 then
		return
	end
	if buffer.stop and frame.time > buffer.stop then
		return
	end
	local own = frame.cars[if r.index > 0 then r.index else r.view]
	if own.finish or own.out then
		buffer.stop = buffer.stop or frame.time + 0.72
	end
	buffer.head = buffer.head % slots + 1
	buffer.filled = math.min(slots, buffer.filled + 1)
	buffer[buffer.head] = { time = frame.time, data = packet }
end
function Replay.finish(r)
	local cap = r.capture
	if not cap or cap.filled < 4 then
		return nil
	end
	local frames = {}
	for i = 1, cap.filled do
		frames[i] = cap[(cap.head - cap.filled + i - 1) % slots + 1]
	end
	if frames[#frames].time - frames[1].time < 1 then
		return nil
	end
	return { spec = r.spec, view = if r.index > 0 then r.index else r.view, frames = frames }
end
local smooth = {
	"s",
	"x",
	"v",
	"side",
	"yaw",
	"pitch",
	"roll",
	"h",
	"vy",
	"air",
	"bounce",
	"wheel",
	"anim",
	"impact",
	"boost",
	"fall",
}
local function decode(clip, i)
	local f = clip.frames[i]
	if not f.frame then
		f.frame = Wire.decode(f.data, #clip.spec.entries)
	end
	return f.frame
end
function Replay.start(r, clip)
	r.play = { clip = clip, cursor = 1, rate = 0.65 }
	r.now = clip.frames[1].time
	r.view = clip.view
	r.angle = 2
end
function Replay.step(r, dt)
	local p = r.play
	local clip = p.clip
	local frames = clip.frames
	if not p.paused then
		r.now += dt * p.rate
		if r.now > frames[#frames].time then
			r.now = frames[1].time
			p.cursor = 1
			r.camera = nil
		end
	end
	while p.cursor < #frames - 1 and frames[p.cursor + 1].time < r.now do
		p.cursor += 1
	end
	local a, b = decode(clip, p.cursor), decode(clip, p.cursor + 1)
	local k = math.clamp((r.now - a.time) / math.max(0.001, b.time - a.time), 0, 1)
	local frame = if k < 0.5 then a else b
	for i, car in r.cars do
		local first, last = a.cars[i], b.cars[i]
		for key, value in frame.cars[i] do
			car[key] = value
		end
		if math.abs(first.s - last.s) < 62 and not car.out then
			for _, key in smooth do
				car[key] = first[key] + (last[key] - first[key]) * k
			end
		end
		car.shownS, car.shownX = car.s, car.x
	end
	r.brokenMask = frame.broken
	r.world.weather = if frame.weather == 1 then r.track.config.weather else "Clear"
end
function Replay.draw(app, root)
	local r = app.race
	local p = r.play
	local width = math.min(886, app.w - 32)
	local bar = K.box(root, (app.w - width) * 0.5, app.h - 147, width, 135, K.ink, 0.05)
	local fill = K.meter(bar, 0, 0, width, 6, 0, K.gold)
	local tag = K.text(bar, 20, 9, width - 223, 43, "", 20, K.milk, K.heavy)
	local clock = K.text(bar, width - 193, 8, 169, 43, "", 23, K.gold, K.code, "right")
	local w = (width - 32) / 5
	local function control(i, name, action, style)
		K.button(bar, 16 + (i - 1) * w, 60, w - 5, 60, name, action, style)
	end
	control(1, if p.paused then "Пуск" else "Пауза", function()
		p.paused = not p.paused
		app.draw()
	end, "light")
	control(2, if p.rate == 1 then "1×" elseif p.rate == 0.65 then "0,65×" else "0,25×", function()
		p.rate = if p.rate == 0.65 then 0.25 elseif p.rate == 0.25 then 1 else 0.65
		app.draw()
	end)
	control(3, "Пилот", function()
		app.nextCamera(1)
	end, "line")
	control(4, "Ракурс", function()
		r.angle = r.angle % 3 + 1
	end, "line")
	control(5, "К итогам", app.back, "prime")
	app.raceHUD = function()
		local frames = p.clip.frames
		local frac = (r.now - frames[1].time) / (frames[#frames].time - frames[1].time)
		fill.Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1)
		tag.Text = "ПОВТОР      /      " .. r.spec.entries[r.view].name
		clock.Text = K.time(r.now)
	end
end
return Replay
