--!strict
-- Remote payload şema doğrulaması (CLAUDE.md: yeni remote = threat model satırı + Validators
-- şeması + fuzz testi; üçü olmadan merge edilmez). Yalnız CLIENT -> SERVER yönü doğrulanır;
-- server authority ilkesi gereği client yalnızca niyet gönderir (D6).
-- Kapsanan remote'lar ve threat model satırları: RollRequest (T-01 spam, T-03 malformed payload,
-- T-14/T-15 fuzz matrisi — 04_SECURITY_THREAT_MODEL.md).

local Validators = {}

export type ValidationResult = { ok: boolean, reason: string? }

local function ok(): ValidationResult
	return { ok = true }
end

local function fail(reason: string): ValidationResult
	return { ok = false, reason = reason }
end

-- RollRequest: parametresiz olmalı (D6 — client hiçbir RNG girdisi göndermez; tek exploit
-- yüzeyi istek frekansıdır, RateLimiter ile kapatılır). Beklenmeyen argüman = reddet.
function Validators.validateRollRequest(args: { any }): ValidationResult
	if #args > 0 then
		return fail("RollRequest: beklenmeyen argüman")
	end
	return ok()
end

table.freeze(Validators)

return Validators
