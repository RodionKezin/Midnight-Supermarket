return function(T, test)
	local Z, use, C = T.Z, T.use, T.C
	local Chassis, Circuit, Track = use(C.Chassis), use(C.Circuit), use(Z.Shared.Track)
	local V, F = T.r.Vector3.new, T.r.CFrame.new
	test("rolled track geometry and chassis", function()
		local scene = T.r.Instance.new("Folder")
		local count = 0
		for id in use(Z.Config.Cars) do
			local car = Chassis.create(scene, { car = id, look = {} }, F(), { detail = true })
			assert(car.model.PrimaryPart and #car.axles == 4 and #car.model:GetDescendants() > 64)
			count += 1
		end
		local circuit = Circuit.build(scene, Track.get("Crown"), V(0, 3200, 0), 2)
		assert(#circuit.model:GetDescendants() > 650)
		local parts = 0
		for _, p in scene:GetDescendants() do
			if p:IsA("BasePart") then
				assert(p.Size.Magnitude > 0 and p.CFrame.Position.Magnitude < 4300 and p.Anchored)
				parts += 1
			end
		end
		print("scene", count, "chassis + Crown", parts, "parts")
		scene:Destroy()
	end)
end
