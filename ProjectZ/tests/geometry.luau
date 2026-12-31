return function(T, test)
	local Z, use, C = T.Z, T.use, T.C
	local Chassis, Circuit, Track = use(C.Chassis), use(C.Circuit), use(Z.Shared.Track)
	local V, F = T.r.Vector3.new, T.r.CFrame.new
	for _, course in use(Z.Config.Courses).list do
		test(course.id .. " low-detail route, forks, animated props and unblocked crossings", function()
			local scene = T.r.Instance.new("Folder")
			local track = Track.get(course.id)
			local origin = V(0, 3200, 0)
			local route = Circuit.build(scene, track, origin, 1)
			assert(#route.events == #course.events and #route.props > 0 and route.hint)
			for _, prop in route.props do
				assert(prop.model.PrimaryPart and (prop.origin * prop.motion(123)).Position.Magnitude < 4300)
			end
			local partCount = 0
			for _, piece in route.model:GetDescendants() do
				if not piece:IsA("BasePart") then
					continue
				end
				partCount += 1
				local cf = piece.CFrame
				assert(piece.Anchored and not piece.CanCollide and cf.Position.Magnitude < 4300)
				assert(math.abs(cf.LookVector.Magnitude - 1) < 0.005, "non-finite track frame")
				if
					course.id == "Canals"
					and piece.Material == T.r.Enum.Material.Concrete
					and piece.Size.X > 60
				then
					local center = cf.Position - origin
					assert(not Track.occupied(track, center + V(0, piece.Size.X / 2, 0), track.width + 6, true))
				end
			end
			print("low detail", course.id, partCount)
			assert(partCount > 900 and partCount < 4500)
			assert(Track.open(1) and not Track.open(2))
			local split = course.split
			for i = 0, 100 do
				local s = (split.from + (split.to - split.from) * i / 100) * track.length
				local w = Track.halfWidth(track, s, true)
				assert(w >= 12.999 and w <= track.width)
				for _, d in { -1, 1 } do
					local pos = Track.position(track, s, d * w, 0, true)
					local inner = Track.position(track, s, d * (w - 2.4), 0, true)
					assert((pos - inner).Magnitude >= 2.39)
				end
			end
			scene:Destroy()
		end)
	end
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
