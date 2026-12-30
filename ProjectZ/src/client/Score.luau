-- Original eight-bar themes. The same event stream drives the synth and the built-in instrument.
local Score = {}
local charts = {
	Capital = {
		bpm = 109,
		key = 50,
		roots = { 0, 7, 9, 5, 0, 4, 7, 5 },
		scale = { 0, 2, 4, 6, 7, 9, 11 },
		top = {
			{ 1, 9 },
			{ 4, 11 },
			{ 6, 12 },
			{ 8, 9 },
			{ 11, 14 },
			{ 15, 13 },
			{ 17, 12 },
			{ 20, 8 },
			{ 22, 7 },
			{
				25,
				9,
			},
			{
				29,
				5,
			},
			{
				32,
				7,
			},
		},
	},
	Frontier = {
		bpm = 122,
		key = 45,
		roots = { 0, 3, 5, 0, 8, 5, 2, 7 },
		scale = { 0, 2, 3, 5, 7, 8, 10 },
		top = {
			{ 1, 8 },
			{ 2, 12 },
			{ 5, 10 },
			{ 7, 7 },
			{ 10, 8 },
			{ 12, 5 },
			{ 15, 6 },
			{ 17, 8 },
			{ 22, 9 },
			{
				25,
				12,
			},
			{
				26,
				11,
			},
			{
				28,
				10,
			},
			{
				31,
				9,
			},
		},
	},
	Stadium = {
		bpm = 132,
		key = 48,
		roots = { 0, 9, 5, 7, 0, 2, 5, 7 },
		scale = { 0, 2, 4, 5, 7, 9, 10 },
		top = {
			{ 1, 12 },
			{ 5, 10 },
			{ 6, 9 },
			{ 9, 8 },
			{ 12, 6 },
			{ 14, 9 },
			{ 17, 12 },
			{ 20, 13 },
			{ 21, 12 },
			{
				24,
				8,
			},
			{
				27,
				9,
			},
			{
				29,
				7,
			},
		},
	},
	Sprint = {
		bpm = 156,
		key = 47,
		roots = { 0, 0, 7, 5, 8, 3, 10, 7 },
		scale = { 0, 2, 3, 5, 7, 8, 10 },
		top = {
			{ 1, 8 },
			{ 3, 9 },
			{ 5, 12 },
			{ 7, 14 },
			{ 8, 12 },
			{ 11, 13 },
			{ 14, 12 },
			{ 17, 9 },
			{ 19, 8 },
			{ 20, 7 },
			{ 23, 5 },
			{ 25, 6 },
			{ 28, 7 },
			{ 31, 9 },
		},
	},
	Final = {
		bpm = 164,
		key = 50,
		roots = { 0, 5, 0, 7, 9, 7, 5, 7 },
		scale = { 0, 2, 4, 5, 7, 9, 11 },
		top = {
			{ 1, 12 },
			{ 4, 10 },
			{ 5, 12 },
			{ 7, 9 },
			{ 10, 12 },
			{ 13, 15 },
			{ 15, 14 },
			{ 17, 13 },
			{ 21, 12 },
			{ 22, 10 },
			{ 25, 11 },
			{ 28, 9 },
			{ 29, 12 },
			{ 32, 8 },
		},
	},
}
Score.charts = charts
function Score.beat(theme)
	return 15 / charts[theme].bpm
end
function Score.events(theme, index, emit)
	local spec = charts[theme]
	local t = index % 128
	local step = t % 16
	local bar = math.floor(t / 16)
	local base = spec.key + spec.roots[bar + 1]
	local unit = Score.beat(theme)
	local driving = theme == "Sprint" or theme == "Final"
	local function play(kind, pitch, gain, length)
		emit(kind, pitch, gain, length * unit)
	end
	if step == 0 or step == 6 or step == 11 or (driving and step == 14) then
		play("bass", base - 12 + (if step == 11 then 7 else 0), 0.52, if step == 0 then 5 else 3)
	end
	if step % 4 == 2 then
		play("chime", base + ({ 7, 12, 14, 19 })[math.floor(step / 4) + 1], 0.24, 2.8)
	end
	if step == 0 or step == 8 or (driving and (step == 3 or step == 10)) then
		play("kick", 36, 0.53, 1.41)
	end
	if step == 4 or step == 12 then
		play("brush", 50, if driving then 0.34 else 0.16, 0.98)
	end
	if step % 2 == 1 and (driving or step % 4 == 3) then
		play("hat", 64, 0.13, 0.41)
	end
	for _, pair in spec.top do
		if pair[1] ~= t % 32 + 1 then
			continue
		end
		local degree = pair[2] - 1
		if bar >= 4 and degree % 3 == 1 then
			degree += 2
		end
		local pitch = spec.key + spec.scale[degree % 7 + 1] + 12 * math.floor(degree / 7) + 12
		play("lead", pitch, 0.38, 2.92)
		if theme == "Final" and step % 2 == 0 then
			play("chime", pitch - 12, 0.23, 3.11)
		end
	end
end
return Score
