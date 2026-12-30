local TweenService = game:GetService("TweenService")
local Paths = require(game.ReplicatedStorage.Shared.Paths)
local Doors = {}
Doors.__index = Doors

function Doors.new(leaves)
	for _, leaf in leaves do
		leaf.closed = {}
		for _, p in leaf.model:GetChildren() do
			if p:IsA("BasePart") then
				leaf.closed[p] = p.CFrame
			end
		end
	end
	return setmetatable({ leaves = leaves }, Doors)
end

function Doors:update(now, poses, s)
	local front, back = false, s and s.back or false
	for _, pos in poses do
		if math.abs(pos.X - 5) < 7 and math.abs(pos.Z - 26) < 7 then
			front = true
		end
		-- Never close a powered door on a player.
		if math.abs(pos.X - 0.5) < 3.7 and math.abs(pos.Z + 40) < 1.8 then
			back = true
		end
	end
	if s and s.phase ~= "result" then
		for _, c in s.customers do
			local x, z = Paths.sample(c, now)
			if math.abs(x - 5) < 7 and math.abs(z - 26) < 7 then
				front = true
			end
		end
	end
	for i, leaf in self.leaves do
		local open = if i == 3 then back else front
		if leaf.open ~= open then
			leaf.open = open
			local travel = Vector3.new(if open then leaf.offset else 0, 0, 0)
			for p, cf in leaf.closed do
				TweenService:Create(
					p,
					TweenInfo.new(
						if i == 3 then 0.85 else 0.44,
						Enum.EasingStyle.Sine,
						Enum.EasingDirection.InOut
					),
					{ CFrame = cf + travel }
				):Play()
			end
			leaf.model:SetAttribute("Open", open)
		end
	end
end
return Doors
