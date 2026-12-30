-- One bounded input channel. IDs identify world objects, never coordinates,
-- a user, prices, time, or a desired outcome.
local Access = {}
local verbs = {
	sync = true,
	join = true,
	use = true,
	cancel = true,
	scan = true,
	card = true,
	cash = true,
	drop = true,
	take = true,
	adjust = true,
	manifest = true,
	ping = true,
	evidence = true,
	vote = true,
	record = true,
	watch = true,
	switch = true,
}
function Access.accept(bucket, now, verb, key, arg, epoch)
	if typeof(verb) ~= "string" or not verbs[verb] then
		return false
	end
	if type(key) ~= "string" or #key > 24 or type(arg) ~= "string" or #arg > 24 then
		return false
	end
	if type(epoch) ~= "number" or epoch % 1 ~= 0 or epoch < 0 then
		return false
	end
	local balance = math.min(7, (bucket.credit or 7) + (now - (bucket.last or now)) * 5)
	bucket.last = now
	local cost = if verb == "sync" then 4 else 1
	if balance < cost or now < (bucket[verb] or 0) then
		bucket.credit = balance
		return false
	end
	bucket.credit = balance - cost
	bucket[verb] = now + (if verb == "sync" then 1 elseif verb == "cancel" then 0.05 else 0.14)
	return true
end
return Access
