return function(T, test)
	local Score = T.use(T.C.Score)
	local Synth = T.use(T.C.Synth)
	test("five scores, bounded finite PCM", function()
		local seen = {}
		for id in Score.charts do
			local mix = Synth.new()
			mix:change(id)
			mix.drive = 0.15
			mix.music = 0.4
			local fingerprint = ""
			for i = 0, 127 do
				Score.events(id, i, function(kind, pitch)
					fingerprint ..= kind .. pitch
				end)
			end
			assert(not seen[fingerprint])
			seen[fingerprint] = true
			local clip = mix:mix(24000)
			local max = 0
			for i = 0, 23999 do
				local x = math.abs(buffer.readf32(clip, i * 4))
				assert(x < 1)
				max = math.max(max, x)
			end
			assert(max > 0.08)
		end
	end)
end
