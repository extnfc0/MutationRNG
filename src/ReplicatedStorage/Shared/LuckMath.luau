--!strict
-- Luck'ın nadirlik ağırlıklarına etkisi (MRNG-032, D8). SALT hesaplama; RNG seçimi YAPMAZ.
-- RNGEngine (seçim, server) VE RNGShared (gösterim, client+server) AYNI önbellekli tablodan
-- beslenir — "gösterilen odds = gerçek odds" ilkesi (ADR-005) Luck etkisi altında da korunur.
-- Formül: her katmanın tierWeight'i, katmanın rank'ına (1=COMMON hiç etkilenmez, rank arttıkça
-- etki artar) ve luckLevel'e göre ölçeklenir. Sonuç POZİTİF TAMSAYIYA yuvarlanır (ADR-005).
-- Sonuçlar luckLevel başına ÖNBELLEKLENİR — aynı seviye için tekrar hesaplanmaz (D8).

local RarityConfig = require(script.Parent.RarityConfig)
local EconomyConfig = require(script.Parent.EconomyConfig)
local Types = require(script.Parent.Types)

local LuckMath = {}

export type LuckAdjustedTiers = {
	weightById: { [Types.RarityId]: number },
	orderedWeights: { { id: Types.RarityId, tierWeight: number } }, -- RarityConfig.Tiers sırasıyla birebir
	totalWeight: number,
}

-- MRNG-082: önbellek artık HER İKİ girdiyle (luckLevel + zoneUnlockedCount) anahtarlanır —
-- ikisi de küçük sınırlı tamsayı olduğundan iç içe tablo maliyeti ihmal edilebilir.
local cache: { [number]: { [number]: LuckAdjustedTiers } } = {}

-- MRNG-082: zone-luck terimi (18_0_7_ECONOMY_REVIEW_SPEC.md §9-12). Açılmış (kalıcı) zone
-- SAYISINA göre azalan-getirili ek etkin-ağırlık oranı; ZONE_CAP'e asimptotik yaklaşır, asla
-- aşmaz. n=0 iken 0 döner (regression-zero garantisi: mevcut luck-yalnız davranışla birebir).
local function zoneBonusTerm(n: number): number
	return EconomyConfig.ZONE_CAP * (1 - 1 / (1 + EconomyConfig.ZONE_K * n))
end

local function computeForLevel(luckLevel: number, zoneUnlockedCount: number): LuckAdjustedTiers
	local weightById: { [Types.RarityId]: number } = {}
	local orderedWeights: { { id: Types.RarityId, tierWeight: number } } = {}
	local total = 0
	-- [luck] + [zone] terimleri TOPLAMSAL birleşir, sonra TOTAL_HARD_CAP ile kırpılır (tek üst
	-- sınır — gelecek potion terimi de aynı toplama eklenecek, bu yüzden cap burada uygulanır).
	local combined = math.min(
		EconomyConfig.TOTAL_HARD_CAP,
		EconomyConfig.LUCK_BONUS_PER_LEVEL * luckLevel + zoneBonusTerm(zoneUnlockedCount)
	)
	for _, tier in RarityConfig.Tiers do
		local rankBonus = (tier.rank - 1) * combined
		local adjusted = math.max(1, math.floor(tier.tierWeight * (1 + rankBonus) + 0.5))
		weightById[tier.id] = adjusted
		table.insert(orderedWeights, { id = tier.id, tierWeight = adjusted })
		total += adjusted
	end
	return { weightById = table.freeze(weightById), orderedWeights = table.freeze(orderedWeights), totalWeight = total }
end

-- luckLevel/zoneUnlockedCount negatif olamaz (ProgressionService seviyeleri ve unlockedZones
-- sayımı hep >=0 garanti eder); ikisi de 0 iken RarityConfig.Tiers ile birebir aynı sonucu
-- üretir (zoneUnlockedCount atlanırsa 0 varsayılır — geriye dönük çağrı uyumu).
function LuckMath.getAdjustedTiers(luckLevel: number, zoneUnlockedCount: number?): LuckAdjustedTiers
	assert(luckLevel >= 0, "LuckMath: luckLevel negatif olamaz")
	local zoneCount = zoneUnlockedCount or 0
	assert(zoneCount >= 0, "LuckMath: zoneUnlockedCount negatif olamaz")
	local byZone = cache[luckLevel]
	if byZone == nil then
		byZone = {}
		cache[luckLevel] = byZone
	end
	local cached = byZone[zoneCount]
	if cached == nil then
		cached = computeForLevel(luckLevel, zoneCount)
		byZone[zoneCount] = cached
	end
	return cached
end

return LuckMath
