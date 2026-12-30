-- Closed splines. Distances in studs, event positions as fractions of a lap.
local list = {
	{
		id = "Crown",
		name = "Венец столицы",
		region = "Capital",
		style = "Banners",
		description = "Широкая набережная, две арки и прыжок через шлюз.",
		width = 25,
		gates = 12,
		par = 38,
		weather = "Rain",
		time = 15.7,
		knots = {
			{ -350, 18, 70 },
			{ -350, 18, -145 },
			{ -268, 26, -260 },
			{ -70, 45, -287 },
			{ 68, 54, -199 },
			{ 205, 34, -238 },
			{ 380, 22, -170 },
			{ 409, 26, 8 },
			{ 346, 46, 142 },
			{ 146, 66, 158 },
			{ 36, 59, 256 },
			{ -104, 28, 336 },
			{ -290, 17, 286 },
		},
		split = { from = 0.415, to = 0.554, side = -1, width = 36 },
		sections = {
			{ 0.127, 0.22, "bridge" },
			{ 0.255, 0.315, "wet" },
			{ 0.324, 0.39, "tunnel" },
			{ 0.582, 0.662, "bridge" },
			{ 0.724, 0.80, "ice" },
			{ 0.877, 0.94, "wind" },
		},
		events = {
			{ 0.062, 0, "cell" },
			{ 0.16, -0.35, "ramp" },
			{ 0.24, 0.36, "cell" },
			{ 0.28, -0.5, "crate" },
			{ 0.365, 0.32, "bar" },
			{ 0.408, -0.62, "hint" },
			{ 0.563, 0, "cell" },
			{ 0.615, 0.38, "ramp" },
			{ 0.704, 0.56, "crate" },
			{ 0.795, -0.44, "cell" },
			{ 0.84, 0, "bar" },
			{ 0.945, 0.4, "cell" },
		},
	},
}
local byId = {}
for _, course in list do
	assert(not byId[course.id])
	byId[course.id] = course
end
return { list = list, byId = byId }
