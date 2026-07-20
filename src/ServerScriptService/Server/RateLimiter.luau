--!strict
-- Token-bucket rate limiter (T-01/T-03 exploit yüzeyi kapatma). Server-only, saf modül
-- (Instance bağımlılığı yok — Studio dışında da akıl yürütülebilir, D3).
-- Anahtar: (userId, key) -> bucket. Sızıntı önlemi: oyuncu ayrıldığında clearPlayer çağrılır.

local RateLimiter = {}
RateLimiter.__index = RateLimiter

type Bucket = { tokens: number, lastRefill: number }
type Self = {
	capacity: number,
	refillPerSecond: number,
	buckets: { [string]: Bucket },
}
export type RateLimiterInstance = typeof(setmetatable({} :: Self, RateLimiter))

function RateLimiter.new(capacity: number, windowSeconds: number): RateLimiterInstance
	assert(capacity > 0, "RateLimiter: capacity pozitif olmalı")
	assert(windowSeconds > 0, "RateLimiter: windowSeconds pozitif olmalı")
	local self: Self = {
		capacity = capacity,
		refillPerSecond = capacity / windowSeconds,
		buckets = {},
	}
	return setmetatable(self, RateLimiter)
end

local function bucketKey(userId: number, key: string): string
	return `{userId}:{key}`
end

-- true dönerse istek KABUL edilir (token düşülür); false dönerse REDDEDİLDİ (rate limit aşıldı).
function RateLimiter.tryConsume(self: RateLimiterInstance, userId: number, key: string): boolean
	local now = os.clock()
	local id = bucketKey(userId, key)
	local bucket = self.buckets[id]
	if bucket == nil then
		bucket = { tokens = self.capacity, lastRefill = now }
		self.buckets[id] = bucket
	end
	local elapsed = now - bucket.lastRefill
	if elapsed > 0 then
		bucket.tokens = math.min(self.capacity, bucket.tokens + elapsed * self.refillPerSecond)
		bucket.lastRefill = now
	end
	if bucket.tokens >= 1 then
		bucket.tokens -= 1
		return true
	end
	return false
end

-- Oyuncu ayrılınca çağrılır: bucket'ları temizler (bellek büyümesi önlemi).
function RateLimiter.clearPlayer(self: RateLimiterInstance, userId: number)
	local prefix = `{userId}:`
	local toRemove: { string } = {}
	for id in self.buckets do
		if string.sub(id, 1, #prefix) == prefix then
			table.insert(toRemove, id)
		end
	end
	for _, id in toRemove do
		self.buckets[id] = nil
	end
end

table.freeze(RateLimiter)

return RateLimiter
