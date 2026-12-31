return function(T, test)
	local Companion = T.use(T.C.Companions)
	local C, V = T.r.CFrame.new, T.r.Vector3.new
	local function floor(p)
		return V(p.X, p.X * 0.08, p.Z)
	end
	test("on-foot motion respects slope, pace and teleport", function()
		local pet = { rest = 0 }
		local owner = C(0, 3, 0)
		assert(Companion.move(pet, owner, 0.05, floor))
		assert(pet.state == "Idle")
		for _ = 1, 150 do
			Companion.move(pet, owner, 0.05, floor)
		end
		assert(pet.state == "Rest")
		assert(Companion.move(pet, C(3, 3, 0), 0.05, floor) and pet.state == "Run")
		assert(math.abs(pet.pose.Position.Y - pet.pose.Position.X * 0.08) < 0.001)
		assert(Companion.move(pet, C(800, 73, 2), 0.05, floor))
		assert(pet.state == "Surprise" and pet.pose.Position.X > 800)
		assert(not Companion.move(pet, owner, 0.05, function()
			return nil
		end))
		assert(Companion.move(pet, owner, 0.05, floor))
		assert(Companion.move(pet, owner, 0.05, floor, "Greet") and pet.state == "Greet")
	end)
end
