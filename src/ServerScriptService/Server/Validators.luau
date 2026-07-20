--!strict
-- Remote payload şema doğrulaması (CLAUDE.md: yeni remote = threat model satırı + Validators
-- şeması + fuzz testi; üçü olmadan merge edilmez). Yalnız CLIENT -> SERVER yönü doğrulanır;
-- server authority ilkesi gereği client yalnızca niyet gönderir (D6).
-- Kapsanan remote'lar ve threat model satırları: RollRequest (T-01 spam, T-03 malformed payload,
-- T-14/T-15 fuzz matrisi), EquipRequest/UnequipRequest (T-03 malformed payload, tip/uzunluk
-- doğrulaması; sahiplik kontrolü Validators'ın DIŞINDA InventoryService'te yapılır — burada
-- yalnız payload ŞEKLİ doğrulanır) — 04_SECURITY_THREAT_MODEL.md.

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

-- EquipRequest: yalnız mutationId (string). Slot client'tan ALINMAZ — MutationCatalog'daki
-- sabit entry.slot'tan sunucu türetir (client'ın yanlış/kötü niyetli slot göndermesi imkansız).
function Validators.validateEquipRequest(args: { any }): ValidationResult
	if #args ~= 1 or type(args[1]) ~= "string" then
		return fail("EquipRequest: tek argüman (mutationId: string) gerekli")
	end
	return ok()
end

-- UnequipRequest: yalnız slot (string). Geçerli Slot değeri olup olmadığı EquipService'te
-- MutationCatalog/Types.Slot'a karşı doğrulanır (burada yalnız tip/uzunluk kontrolü).
function Validators.validateUnequipRequest(args: { any }): ValidationResult
	if #args ~= 1 or type(args[1]) ~= "string" then
		return fail("UnequipRequest: tek argüman (slot: string) gerekli")
	end
	return ok()
end

table.freeze(Validators)

return Validators
