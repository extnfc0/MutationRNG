--!strict
-- Remote payload şema doğrulaması (CLAUDE.md: yeni remote = threat model satırı + Validators
-- şeması + fuzz testi; üçü olmadan merge edilmez). Yalnız CLIENT -> SERVER yönü doğrulanır;
-- server authority ilkesi gereği client yalnızca niyet gönderir (D6).
-- Kapsanan remote'lar ve threat model satırları: RollRequest (T-01 spam, T-03 malformed payload,
-- T-14/T-15 fuzz matrisi), EquipRequest/UnequipRequest (T-03 malformed payload, tip/uzunluk
-- doğrulaması; sahiplik kontrolü Validators'ın DIŞINDA InventoryService'te yapılır — burada
-- yalnız payload ŞEKLİ doğrulanır), SalvageRequest (T-06 çift harcama — sahiplik/equipped-son-
-- kopya kontrolü EconomyService'te, T-11 payload fuzz), PurchaseUpgradeRequest (T-06 çift
-- harcama/bakiye race — kontrol ProgressionService'te, T-11 payload fuzz), InspectRequest
-- (T-20 veri ifşası/scraping — yanıt whitelist + hedef-çeşitliliği limiti InspectService'te,
-- burada yalnız payload sekli), GetLeaderboard (T-20 kategorisi — parametresiz, yanıt zaten
-- Top-N whitelist satırları; burada yalnız beklenmeyen argüman reddi), ClaimDailyRewardRequest
-- (T-06 benzeri çift-ödül kontrolü DailyService'te rewardClaimed bayrağıyla; burada yalnız
-- parametresiz şekil) — 04_SECURITY_THREAT_MODEL.md.

local Validators = {}

-- T-14 (04_SECURITY_THREAT_MODEL.md): dev string ile remote çağrısına karşı üst sınır. Gerçek
-- ID'ler (MUT_* ~30 char, Slot/UpgradeId <10 char) bu sınırın çok altında — 64 sağlam bir pay.
-- MRNG-054 güvenlik regresyonu bulgusu: bu sınır tehdit modelinde belgeliydi ama kodda EKSİKTİ
-- (yalnız tip kontrolü vardı) — burada eklendi, tehdit modeli iddiasıyla kod eşitlendi.
local MAX_STRING_ARG_LENGTH = 64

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
	if #(args[1] :: string) > MAX_STRING_ARG_LENGTH then
		return fail("EquipRequest: mutationId çok uzun")
	end
	return ok()
end

-- UnequipRequest: yalnız slot (string). Geçerli Slot değeri olup olmadığı EquipService'te
-- MutationCatalog/Types.Slot'a karşı doğrulanır (burada yalnız tip/uzunluk kontrolü).
function Validators.validateUnequipRequest(args: { any }): ValidationResult
	if #args ~= 1 or type(args[1]) ~= "string" then
		return fail("UnequipRequest: tek argüman (slot: string) gerekli")
	end
	if #(args[1] :: string) > MAX_STRING_ARG_LENGTH then
		return fail("UnequipRequest: slot çok uzun")
	end
	return ok()
end

-- SalvageRequest: yalnız mutationId (string). Sahiplik/equipped-son-kopya kontrolü
-- EconomyService'te yapılır (burada yalnız payload ŞEKLİ) — 04_SECURITY_THREAT_MODEL.md T-06/T-11.
function Validators.validateSalvageRequest(args: { any }): ValidationResult
	if #args ~= 1 or type(args[1]) ~= "string" then
		return fail("SalvageRequest: tek argüman (mutationId: string) gerekli")
	end
	if #(args[1] :: string) > MAX_STRING_ARG_LENGTH then
		return fail("SalvageRequest: mutationId çok uzun")
	end
	return ok()
end

-- PurchaseUpgradeRequest: yalnız upgradeId (string: "Luck"|"RollSpeed"|"Storage"|"ShardGain"|
-- "PotionDuration"|"PotionStrength" — MRNG-084 ile 3 yeni track eklendi). Geçerli upgradeId olup
-- olmadığı ProgressionService'te EconomyConfig.UPGRADES'e karşı doğrulanır (bu fonksiyon yalnız
-- payload ŞEKLİNİ kontrol eder, id listesini DEĞİL).
function Validators.validatePurchaseUpgradeRequest(args: { any }): ValidationResult
	if #args ~= 1 or type(args[1]) ~= "string" then
		return fail("PurchaseUpgradeRequest: tek argüman (upgradeId: string) gerekli")
	end
	if #(args[1] :: string) > MAX_STRING_ARG_LENGTH then
		return fail("PurchaseUpgradeRequest: upgradeId çok uzun")
	end
	return ok()
end

-- InspectRequest: yalnız targetUserId (number, pozitif tamsayı). Hedefin var/uygun olup olmadığı
-- ve yanıtın whitelist alanları InspectService'te belirlenir (T-20) — burada yalnız payload sekli.
function Validators.validateInspectRequest(args: { any }): ValidationResult
	if #args ~= 1 or type(args[1]) ~= "number" then
		return fail("InspectRequest: tek argüman (targetUserId: number) gerekli")
	end
	local targetUserId = args[1] :: number
	if targetUserId <= 0 or targetUserId % 1 ~= 0 then
		return fail("InspectRequest: targetUserId pozitif tamsayı olmalı")
	end
	return ok()
end

-- GetLeaderboard: parametresiz olmalı (GetProfileState ile aynı desen — RollRequest gibi
-- 0-argüman remote'lar için beklenmeyen argüman reddi).
function Validators.validateGetLeaderboardRequest(args: { any }): ValidationResult
	if #args > 0 then
		return fail("GetLeaderboard: beklenmeyen argüman")
	end
	return ok()
end

-- ClaimDailyRewardRequest: parametresiz olmalı (çift-ödül koruması DailyService'te
-- rewardClaimed bayrağıyla yapılır; burada yalnız beklenmeyen argüman reddi).
function Validators.validateClaimDailyRewardRequest(args: { any }): ValidationResult
	if #args > 0 then
		return fail("ClaimDailyRewardRequest: beklenmeyen argüman")
	end
	return ok()
end

-- ZoneUnlockClaimRequest (MRNG-081, T-25 04_SECURITY_THREAT_MODEL.md): yalnız zoneId (string).
-- Geçerli zoneId'nin ZoneConfig.Zones'ta var olup olmadığı VE eşiğin karşılanıp karşılanmadığı
-- Validators'ın DIŞINDA, ZoneProgressionService'te doğrulanır (SalvageRequest/PurchaseUpgradeRequest
-- ile AYNI desen — burada yalnız payload ŞEKLİ).
function Validators.validateZoneUnlockClaimRequest(args: { any }): ValidationResult
	if #args ~= 1 or type(args[1]) ~= "string" then
		return fail("ZoneUnlockClaimRequest: tek argüman (zoneId: string) gerekli")
	end
	if #(args[1] :: string) > MAX_STRING_ARG_LENGTH then
		return fail("ZoneUnlockClaimRequest: zoneId çok uzun")
	end
	return ok()
end

table.freeze(Validators)

return Validators
