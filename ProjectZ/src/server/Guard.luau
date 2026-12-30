--!strict
local Protocol = require(game:GetService("ReplicatedStorage").Z.Shared.Protocol)
local Guard = {}
export type Bucket = { last: number, tokens: number, rate: number, seq: number }
function Guard.new(rate: number): Bucket
	return { last = 0, tokens = rate, rate = rate, seq = 0 }
end
function Guard.accept(b: Bucket, now: number, seq: any): boolean
	b.tokens = math.min(b.rate, b.tokens + math.max(0, now - b.last) * b.rate)
	b.last = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	if not Protocol.integer(seq) or seq <= b.seq then
		return false
	end
	b.seq = seq
	return true
end
return Guard
